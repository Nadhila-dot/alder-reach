// Camera-space rejection for instanced draws. No graphics-device readbacks.
// Godot frustum plane normals point out. Reserve the translation between
// scans and bound changes of the unit normals by their chord length.
use godot::prelude::*;

#[derive(Default)]
pub(super) struct View {
    origin: Vector3,
    planes: Vec<(Plane, Vector3)>,
    travel: f32,
}

impl View {
    pub fn set(&mut self, origin: Vector3, planes: Array<Plane>, travel: f32) {
        self.origin = origin;
        self.travel = travel + 0.06;
        self.planes.clear();
        self.planes
            .extend(planes.iter_shared().map(|p| (p, p.normal.abs())));
    }

    // Reject whole cells first. For boundary cells only retain planes
    // intersecting the enclosing box, then test the individual clumps.
    pub fn classify(&self, center: Vector3, half: Vector3) -> Option<u8> {
        let mut mask = 0;
        if self.planes.is_empty() {
            return Some(0);
        }
        let margin = self.travel + 0.116 * (self.origin.distance_to(center) + half.length());
        for (i, (plane, axes)) in self.planes.iter().take(6).enumerate() {
            let d = plane.distance_to(center);
            let r = axes.dot(half);
            if d > r + margin {
                return None;
            }
            if d > -r {
                mask |= 1 << i;
            }
        }
        Some(mask)
    }

    #[inline]
    pub fn outside(&self, mut mask: u8, center: Vector3, half: Vector3) -> bool {
        if mask == 0 {
            return false;
        }
        let margin = self.travel + 0.116 * (self.origin.distance_to(center) + half.length());
        while mask != 0 {
            let (plane, axes) = &self.planes[mask.trailing_zeros() as usize];
            if plane.distance_to(center) > axes.dot(half) + margin {
                return true;
            }
            mask &= mask - 1;
        }
        false
    }
}

// The relief texture is sampled bilinearly. Bound every texel that can
// participate, including both ends of the UV2 square on steep ground.
#[derive(Default)]
pub(super) struct Relief {
    data: PackedFloat32Array,
    pitch: usize,
    density: f32,
}

impl Relief {
    pub fn set(&mut self, data: PackedFloat32Array, pitch: i32, step: f32) -> bool {
        if !(2..=8193).contains(&pitch)
            || data.len() != (pitch * pitch) as usize
            || !step.is_finite()
            || step <= 0.
        {
            return false;
        }
        self.pitch = pitch as usize;
        self.data = data;
        self.density = step.recip();
        true
    }

    pub fn range(&self, p: Vector3, half: Vector3) -> Option<(f32, f32)> {
        if self.pitch == 0 {
            return None;
        }
        let end = (self.pitch - 1) as f32;
        let texel = |v: f32| (v * self.density + end * 0.5).clamp(0., end);
        let left = texel(p.x - half.x).floor() as usize;
        let right = texel(p.x + half.x).ceil() as usize;
        let top = texel(p.z - half.z).floor() as usize;
        let bottom = texel(p.z + half.z).ceil() as usize;
        let mut low = f32::INFINITY;
        let mut high = f32::NEG_INFINITY;
        let data = self.data.as_slice();
        for z in top..=bottom {
            let row = z * self.pitch;
            for &h in &data[row + left..=row + right] {
                low = low.min(h);
                high = high.max(h);
            }
        }
        Some((low, high))
    }
}

// Each 8x8 tile is aligned with the coarsest terrain triangles. Lower a
// slope-matched plane under *all* its samples, including the fans that
// stitch adjacent LODs. Interpolation cannot rise above the rendered mesh.
// Shared corners take the lower of their incident planes to keep it closed.
const TILE: usize = 8;
#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct AlderTerrainOcclusion {}

#[godot_api]
impl AlderTerrainOcclusion {
    #[func]
    fn surface(
        &self,
        heights: PackedFloat32Array,
        pitch: i32,
        half: i32,
        spacing: f32,
    ) -> VarArray {
        let mut result = VarArray::new();
        if !(17..=8193).contains(&pitch)
            || pitch % 2 == 0
            || heights.len() != (pitch * pitch) as usize
            || half < 8
            || half > pitch / 2
            || !spacing.is_finite()
            || spacing <= 0.
        {
            return result;
        }
        let h = heights.as_slice();
        let n = pitch as usize;
        let center = n / 2;
        let first = (center - half as usize).div_ceil(TILE) * TILE;
        let last = (center + half as usize) / TILE * TILE;
        let side = (last - first) / TILE + 1;
        let mut points = Vec::with_capacity(side * side);
        let mut indices = Vec::with_capacity((side - 1).pow(2) * 6);
        let coord = |i| (i as f32 - center as f32) * spacing;
        for z in (first..=last).step_by(TILE) {
            for x in (first..=last).step_by(TILE) {
                points.push(Vector3::new(coord(x), f32::INFINITY, coord(z)));
            }
        }
        for row in 0..side - 1 {
            for col in 0..side - 1 {
                let k = (first + row * TILE) * n + first + col * TILE;
                let [a, b, c, d] = [k, k + TILE, k + n * TILE, k + n * TILE + TILE].map(|i| h[i]);
                let sx = (b - a + d - c) / (2 * TILE) as f32;
                let sz = (c - a + d - b) / (2 * TILE) as f32;
                let mut base = f32::INFINITY;
                for z in 0..=TILE {
                    let offset = k + z * n;
                    for x in 0..=TILE {
                        base = base.min(h[offset + x] - sx * x as f32 - sz * z as f32);
                    }
                }
                let i = row * side + col;
                for (id, x, z) in [
                    (i, 0, 0),
                    (i + 1, TILE, 0),
                    (i + side, 0, TILE),
                    (i + side + 1, TILE, TILE),
                ] {
                    points[id].y = points[id]
                        .y
                        .min(base + sx * x as f32 + sz * z as f32 - 0.12);
                }
                indices
                    .extend([i, i + 1, i + side, i + side, i + 1, i + side + 1].map(|v| v as i32));
            }
        }
        result.push(&PackedVector3Array::from(points).to_variant());
        result.push(&PackedInt32Array::from(indices).to_variant());
        result
    }
}
