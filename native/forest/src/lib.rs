mod cover;
mod lighting;
mod shoots;
mod visibility;
mod water;

use godot::prelude::*;

struct AlderExtension;

// The Godot binding supplies the extension entry point and ABI conversions.
#[gdextension]
unsafe impl ExtensionLibrary for AlderExtension {}

// Immutable geometry, distances and hysteresis match scripts/forest.gd.
// Only compact indices and changes cross the GDExtension boundary.
struct Tree {
    root: Vector3,
    center: Vector3,
    half: Vector3,
    half_diagonal: f32,
}

struct Batch {
    center: Vector3,
    reach_sq: f64,
    end_sq: [f64; 2],
    trees: Vec<Tree>,
    mask: i64,
    rows: PackedFloat32Array,
}

struct Patch {
    radii: Vector2,
    padding: f64,
}

struct District {
    center: Vector2,
    reach_sq: f64,
    patches: std::ops::Range<usize>,
    active: bool,
}

#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct AlderForestIndex {
    batches: Vec<Batch>,
    districts: Vec<District>,
    patches: Vec<Patch>,
    step: f64,
    rescan: f64,
    keep: f64,
}

const LEAD: f64 = 10.0;
const LOOK_AHEAD: f64 = 11.0;

#[godot_api]
impl AlderForestIndex {
    #[func]
    fn configure(&mut self, step: f64, rescan: f64, keep: f64) {
        self.step = step;
        self.rescan = rescan;
        self.keep = keep;
    }

    #[func]
    fn add_batch(
        &mut self,
        center: Vector3,
        reach: f64,
        exit: Vector2,
        roots: PackedVector3Array,
        centers: PackedVector3Array,
        extents: PackedVector3Array,
    ) -> bool {
        if roots.len() > 63 || roots.len() != centers.len() || roots.len() != extents.len() {
            return false;
        }
        let trees = roots
            .as_slice()
            .iter()
            .zip(centers.as_slice())
            .zip(extents.as_slice())
            .map(|((&root, &center), &half)| Tree {
                root,
                center,
                half,
                half_diagonal: half.length(),
            })
            .collect();
        let end_sq = [exit.x, exit.y].map(|v| (f64::from(v) + self.step + 0.05).powi(2));
        self.batches.push(Batch {
            center,
            reach_sq: reach * reach,
            end_sq,
            trees,
            mask: -1,
            rows: PackedFloat32Array::new(),
        });
        true
    }

    #[func]
    fn bind_rows(&mut self, id: i32, items: VarArray) -> bool {
        let Some(batch) = self.batches.get_mut(id as usize) else {
            return false;
        };
        let rows = cover::instance_rows(items);
        if rows.len() != batch.trees.len() * 16 {
            return false;
        }
        batch.rows = rows;
        true
    }

    // Build each changed MultiMesh in a single pass over set bits.
    // Keep allocation sizes, LOD bounds and source order unchanged.
    #[func]
    fn draw_rows(&self, id: i32) -> PackedFloat32Array {
        let Some(batch) = self.batches.get(id as usize) else {
            return PackedFloat32Array::new();
        };
        if batch.mask <= 0 || batch.rows.is_empty() {
            return PackedFloat32Array::new();
        }
        let mut mask = batch.mask as u64;
        if mask.count_ones() as usize == batch.trees.len() {
            return batch.rows.clone();
        }
        let mut data = PackedFloat32Array::new();
        data.resize(batch.rows.len());
        let src = batch.rows.as_slice();
        for dst in data.as_mut_slice().chunks_exact_mut(16) {
            let start = mask.trailing_zeros() as usize * 16;
            dst.copy_from_slice(&src[start..start + 16]);
            mask &= mask - 1;
            if mask == 0 {
                break;
            }
        }
        data
    }

    #[func]
    fn tree_changes(&mut self, eye: Vector3, planes: Array<Plane>, lean: bool) -> PackedInt64Array {
        let frustum: Vec<_> = planes.iter_shared().map(|p| (p, p.normal.abs())).collect();
        let mut changed = Vec::new();
        for (id, batch) in self.batches.iter_mut().enumerate() {
            if f64::from(eye.distance_squared_to(batch.center)) > batch.reach_sq {
                continue;
            }
            let mut mask = 0_i64;
            for (bit, t) in batch.trees.iter().enumerate() {
                if f64::from(eye.distance_squared_to(t.root)) >= batch.end_sq[lean as usize] {
                    continue;
                }
                let margin = self.step
                    + 0.35
                    + 0.116 * (f64::from(eye.distance_to(t.center)) + f64::from(t.half_diagonal));
                if frustum.iter().all(|(p, axes)| {
                    f64::from(p.distance_to(t.center)) <= f64::from(axes.dot(t.half)) + margin
                }) {
                    mask |= 1_i64 << bit;
                }
            }
            if mask != batch.mask {
                changed.extend([id as i64, mask]);
                batch.mask = mask;
            }
        }
        changed.into()
    }

    #[func]
    fn add_district(
        &mut self,
        center: Vector2,
        ranges: PackedVector2Array,
        spans: PackedFloat64Array,
    ) -> bool {
        if ranges.len() != spans.len() {
            return false;
        }
        let first = self.patches.len();
        let mut reach = 0.0_f64;
        for (&radii, &padding) in ranges.as_slice().iter().zip(spans.as_slice()) {
            reach = reach.max(f64::from(radii.x.max(radii.y)) + padding);
            self.patches.push(Patch { radii, padding });
        }
        // One extra metre covers f32 distance rounding at the outer bound.
        let reach_sq = (reach + LEAD + LOOK_AHEAD + self.keep + 1.0).powi(2);
        self.districts.push(District {
            center,
            reach_sq,
            patches: first..self.patches.len(),
            active: false,
        });
        true
    }

    #[func]
    fn plan(
        &mut self,
        eye: Vector2,
        heading: Vector2,
        resident: PackedByteArray,
        lean: bool,
        dirty: bool,
        warp: bool,
    ) -> VarDictionary {
        let mut result = VarDictionary::new();
        let live = resident.as_slice();
        if live.len() != self.patches.len() {
            return result;
        }
        let mut enter = Vec::new();
        let mut leave = Vec::new();
        let mut retire = Vec::new();
        let mut show = Vec::new();
        let mut pending = Vec::new();
        for (id, zone) in self.districts.iter_mut().enumerate() {
            let offset = zone.center - eye;
            if !zone.active && f64::from(offset.length_squared()) > zone.reach_sq {
                continue;
            }
            let distance = f64::from(offset.length());
            let ahead =
                (f64::from(heading.dot(offset)) / distance.max(0.01)).clamp(0.0, 1.0) * LOOK_AHEAD;
            let mut active = false;
            for index in zone.patches.clone() {
                let patch = &self.patches[index];
                let radius = f64::from(if lean { patch.radii.y } else { patch.radii.x });
                let gap = distance - radius - patch.padding;
                let loaded = live[index] != 0;
                let limit = LEAD + ahead + if loaded { self.keep } else { 0.0 };
                if radius <= 0.0 || gap > limit {
                    if loaded {
                        retire.push(index as i32);
                    }
                    continue;
                }
                active = true;
                if loaded {
                    if dirty {
                        show.push(index as i32);
                    }
                } else if warp || gap <= self.rescan + 1.0 {
                    show.push(index as i32);
                } else {
                    pending.push((gap - ahead, index as i32));
                }
            }
            if zone.active != active {
                if active {
                    enter.push(id as i32);
                } else {
                    leave.push(id as i32);
                }
                zone.active = active;
            }
        }
        // The GDScript uploader pops the nearest item from the back.
        pending.sort_by(|a, b| b.0.total_cmp(&a.0));
        result.set(
            "pending",
            PackedInt32Array::from(pending.into_iter().map(|p| p.1).collect::<Vec<_>>()),
        );
        result.set("show", PackedInt32Array::from(show));
        result.set("retire", PackedInt32Array::from(retire));
        result.set("enter", PackedInt32Array::from(enter));
        result.set("leave", PackedInt32Array::from(leave));
        result
    }
}
