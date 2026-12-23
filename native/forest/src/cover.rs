// The meadow shader fades each UV2 root in XZ. Grass cards fade the whole
// instance in 3D. Keep the original instance order and don't touch mesh LODs.
use super::visibility::{Relief, View};
use godot::prelude::*;
use std::collections::BTreeMap;

const STRIDE: usize = 16;
const ROUNDING: f32 = 0.02;
struct Clump {
    root: Vector3,
    pad: f32,
    center: Vector3,
    half: Vector3,
}

struct Cell {
    source: PackedFloat32Array,
    clumps: Vec<Clump>,
    meadow: bool,
    ranges: Vector2,
    bounds: Aabb,
    envelope: Option<Aabb>,
    selected: Vec<usize>,
    scratch: Vec<usize>,
    submitted: bool,
}

impl Cell {
    fn select(&mut self, eye: Vector3, lean: bool, step: f32, view: &View) -> bool {
        let reach = if lean { self.ranges.y } else { self.ranges.x } + step + ROUNDING;
        self.scratch.clear();
        let clip = match self.envelope {
            Some(b) => view.classify(b.center(), b.size * 0.5),
            None => Some(0), // caster or no camera
        };
        if let Some(mask) = clip {
            for (index, item) in self.clumps.iter().enumerate() {
                let mut delta = item.root - eye;
                if self.meadow {
                    delta.y = 0.;
                }
                if self.ranges.x > 0. && delta.length_squared() > (reach + item.pad).powi(2) {
                    continue;
                }
                if !view.outside(mask, item.center, item.half) {
                    self.scratch.push(index);
                }
            }
        }
        if self.submitted && self.selected == self.scratch {
            return false;
        }
        self.submitted = true;
        std::mem::swap(&mut self.selected, &mut self.scratch);
        true
    }

    fn pack(&self) -> PackedFloat32Array {
        let source = self.source.as_slice();
        if self.selected.len() == self.clumps.len() {
            return self.source.clone();
        }
        let mut result = PackedFloat32Array::new();
        // Keep the GPU allocation constant. Only the visible prefix is drawn.
        if self.selected.is_empty() {
            return result;
        }
        result.resize(source.len());
        for (dst, &i) in result
            .as_mut_slice()
            .chunks_exact_mut(STRIDE)
            .zip(&self.selected)
        {
            dst.copy_from_slice(&source[i * STRIDE..][..STRIDE]);
        }
        result
    }
}

// Keep only live cells. Packed arrays share the terrain cache until written.
// Each scan crosses the Godot boundary once plus one call per changed cell.
#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct AlderGroundCover {
    cells: BTreeMap<i32, Cell>,
    view: View,
    relief: Relief,
}

#[godot_api]
impl AlderGroundCover {
    // Convert live and trackside plants once, before they get a MultiMesh.
    // Fetching the MultiMesh buffer later can force a GPU readback.
    #[func]
    fn pack_items(&self, items: VarArray) -> PackedFloat32Array {
        instance_rows(items)
    }

    #[func]
    fn attach(
        &mut self,
        slot: i32,
        source: PackedFloat32Array,
        meadow: bool,
        ranges: Vector2,
        mesh: Aabb,
    ) -> bool {
        self.attach_view(slot, source, meadow, ranges, mesh, false, false)
    }

    #[func]
    fn set_relief(&mut self, heights: PackedFloat32Array, pitch: i32, spacing: f32) -> bool {
        self.relief.set(heights, pitch, spacing)
    }

    #[func]
    fn set_view(&mut self, origin: Vector3, planes: Array<Plane>, travel: f32) {
        self.view.set(origin, planes, travel);
    }

    #[func]
    fn attach_view(
        &mut self,
        slot: i32,
        source: PackedFloat32Array,
        meadow: bool,
        ranges: Vector2,
        mesh: Aabb,
        clip: bool,
        follows_ground: bool,
    ) -> bool {
        if source.is_empty() || source.len() % STRIDE != 0 || slot < 0 {
            return false;
        }
        let mut bounds = None::<Aabb>;
        let mut envelope = None::<Aabb>;
        // The vertex shaders shrink around the root. Include wind, bending
        // and the tallest sedge before transforming the local box.
        let height = mesh.end().y.max(0.);
        let bend = 0.19 + 0.09 * height * height;
        let local = mesh.expand(Vector3::ZERO).grow(bend);
        let local = if meadow {
            local.grow(0.5 * height + 0.25)
        } else {
            local
        };
        let mut clip = clip;
        let clumps: Vec<_> = source
            .as_slice()
            .chunks_exact(STRIDE)
            .map(|row| {
                // UV2 ranges from -.61 to +.61 along both axes (botany.gd).
                // Bound the transformed square even with unequal scale or shear.
                let pad = if meadow {
                    let x = row[0].abs() + row[2].abs();
                    let z = row[8].abs() + row[10].abs();
                    0.61 * (x * x + z * z).sqrt()
                } else {
                    0.
                };
                let root = Vector3::new(row[3], row[7], row[11]);
                let axis = |i: usize| Vector3::new(row[i], row[i + 1], row[i + 2]);
                let pose = Transform3D::new(Basis::from_rows(axis(0), axis(4), axis(8)), root);
                let world = pose * mesh;
                bounds = Some(bounds.map_or(world, |b| b.merge(world)));
                let mut hull = pose * local;
                if clip && follows_ground {
                    // The sampled offset is applied along local Y. Sloped
                    // transforms and windfall may also move horizontally.
                    let mut half = hull.size * 0.5 + (hull.center() - root).abs();
                    half.x = half.x.max(pad);
                    half.z = half.z.max(pad);
                    if let Some((lo, hi)) = self.relief.range(root, half) {
                        let up = pose.basis.col_b();
                        let shift = up * (lo - root.y - 0.06);
                        let rise = up * (hi - root.y + 0.06);
                        // Cards normalise Y, fallen branches use it directly.
                        let norm = 1.0 / up.length().max(0.001).min(1.);
                        let offset = Aabb::new(Vector3::ZERO, Vector3::ZERO)
                            .expand(shift * norm)
                            .expand(rise * norm);
                        hull.position += offset.position;
                        hull.size += offset.size;
                    } else {
                        clip = false;
                    }
                }
                if clip {
                    envelope = Some(envelope.map_or(hull, |b| b.merge(hull)));
                }
                Clump {
                    root,
                    pad,
                    center: hull.center(),
                    half: hull.size * 0.5,
                }
            })
            .collect();
        self.cells.insert(
            slot,
            Cell {
                selected: Vec::with_capacity(clumps.len()),
                scratch: Vec::with_capacity(clumps.len()),
                source,
                clumps,
                meadow,
                ranges,
                bounds: bounds.unwrap_or_default(),
                envelope: if clip { envelope } else { None },
                submitted: false,
            },
        );
        true
    }

    #[func]
    fn bounds(&self, slot: i32) -> Aabb {
        self.cells.get(&slot).map(|c| c.bounds).unwrap_or_default()
    }

    #[func]
    fn detach(&mut self, slot: i32) {
        self.cells.remove(&slot);
    }

    #[func]
    fn scan(&mut self, eye: Vector3, lean: bool, step: f32, new_only: bool) -> PackedInt32Array {
        let mut changes = Vec::new();
        for (&id, cell) in &mut self.cells {
            if new_only && cell.submitted {
                continue;
            }
            if cell.select(eye, lean, step, &self.view) {
                changes.extend([id, cell.selected.len() as i32]);
            }
        }
        changes.into()
    }

    #[func]
    fn packed(&self, slot: i32) -> PackedFloat32Array {
        self.cells.get(&slot).map(Cell::pack).unwrap_or_default()
    }
}

pub(super) fn instance_rows(items: VarArray) -> PackedFloat32Array {
    if items.len() % 2 != 0 {
        return PackedFloat32Array::new();
    }
    let mut out = PackedFloat32Array::new();
    out.resize(items.len() / 2 * STRIDE);
    let mut iter = items.iter_shared();
    for row in out.as_mut_slice().chunks_exact_mut(STRIDE) {
        let Some(t) = iter.next().and_then(|v| v.try_to::<Transform3D>().ok()) else {
            return PackedFloat32Array::new();
        };
        let Some(c) = iter.next().and_then(|v| v.try_to::<Color>().ok()) else {
            return PackedFloat32Array::new();
        };
        let [a, b, d] = t.basis.rows;
        row.copy_from_slice(&[
            a.x, a.y, a.z, t.origin.x, b.x, b.y, b.z, t.origin.y, d.x, d.y, d.z, t.origin.z, c.r,
            c.g, c.b, c.a,
        ]);
    }
    out
}
