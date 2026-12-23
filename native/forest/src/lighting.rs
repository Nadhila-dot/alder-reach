// Static transport over the FINAL regular grid (after railway grading).
// Store elevation, cosine-weighted open sky and X/Z first moments of the
// diffuse terrain response. Lighting, weather and the camera remain live.
use godot::prelude::*;
use std::thread;

#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct AlderLightBake {}

const DIRS: [(isize, isize); 8] = [
    (1, 0),
    (1, 1),
    (0, 1),
    (-1, 1),
    (-1, 0),
    (-1, -1),
    (0, -1),
    (1, -1),
];

struct Landscape<'a> {
    heights: &'a [f32],
    shelter: &'a [u8],
    pitch: usize,
    width: usize,
    step: f32,
}

impl Landscape<'_> {
    fn probe(&self, x: usize, z: usize) -> [f32; 4] {
        let pad = (self.pitch - self.width) / 2;
        let index = (z + pad) * self.pitch + x + pad;
        let height = self.heights[index];
        let shade = self.shelter[(z * 2).min(2 * self.width - 3) * (self.width - 1) * 2
            + (2 * x).min(2 * self.width - 3)] as f32
            / 255.;
        let mut open = 0.;
        let mut east = 0.;
        let mut south = 0.;
        for (dx, dz) in DIRS {
            let stride = dx + dz * self.pitch as isize;
            let unit = if dx == 0 || dz == 0 {
                1.
            } else {
                std::f32::consts::FRAC_1_SQRT_2
            };
            let mut horizon = 0_f32;
            for d in [1, 2, 3, 5, 8, 12, 18, 26, 36] {
                let other = self.heights[(index as isize + stride * d) as usize];
                horizon = horizon.max((other - height - 0.35) * unit / (self.step * d as f32));
            }
            // cos^2(elevation) integrates the unblocked Lambertian hemisphere.
            let sky = 1. / (1. + horizon * horizon);
            open += sky;
            east += dx as f32 * unit * (1. - sky);
            south += dz as f32 * unit * (1. - sky);
        }
        [
            height,
            open * 0.125 * (1. - 0.62 * shade),
            east * 0.125,
            south * 0.125,
        ]
    }
}

#[godot_api]
impl AlderLightBake {
    #[func]
    fn transport(
        &self,
        heights: PackedFloat32Array,
        shelter: PackedByteArray,
        pitch: i32,
        width: i32,
        step: f32,
    ) -> PackedFloat32Array {
        if !(3..=4097).contains(&width)
            || !(width + 72..=8193).contains(&pitch)
            || (pitch - width) % 2 != 0
            || !step.is_finite()
            || step <= 0.
        {
            return PackedFloat32Array::new();
        }
        let (pitch, width) = (pitch as usize, width as usize);
        if heights.len() != pitch * pitch || shelter.len() != 4 * (width - 1) * (width - 1) {
            return PackedFloat32Array::new();
        }
        let land = Landscape {
            heights: heights.as_slice(),
            shelter: shelter.as_slice(),
            pitch,
            width,
            step,
        };
        let mut result = PackedFloat32Array::new();
        result.resize(width * width * 4);
        let threads = thread::available_parallelism()
            .map_or(1, |n| n.get())
            .min(8);
        let rows = width.div_ceil(threads);
        // Only borrowed numeric slices cross worker threads, no engine calls.
        thread::scope(|scope| {
            for (block, chunk) in result
                .as_mut_slice()
                .chunks_mut(rows * width * 4)
                .enumerate()
            {
                let land = &land;
                scope.spawn(move || {
                    for (i, dest) in chunk.chunks_exact_mut(4).enumerate() {
                        dest.copy_from_slice(&land.probe(i % width, block * rows + i / width));
                    }
                });
            }
        });
        result
    }
}
