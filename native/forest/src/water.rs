// Keep the original river vertices and diagonals. Terrain LOD can replace
// every interior point in an 8x8 tile, so use the lowest of ALL 81 samples
// as its floor. A triangle is dry only if every overlapping tile is dry.
use godot::prelude::*;
use std::collections::BTreeMap;

const TILE: usize = 8;
// lake.gdshader: crest and splash <= 1, broken <= -.108+.39+.049+.26.
// Leave an additional 20 cm clearance even for fully developed crests.
const CEILING: f32 = 0.8;

#[derive(Default)]
struct Sheet {
    points: Vec<Vector3>,
    indices: Vec<i32>,
}

#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct AlderWaterGrid {}

#[godot_api]
impl AlderWaterGrid {
    #[func]
    fn shore(
        &self,
        heights: PackedFloat32Array,
        pitch: i32,
        spacing: f32,
        vertices: PackedVector3Array,
        indices: PackedInt32Array,
        offset: Vector3,
        pivot: Vector3,
    ) -> VarArray {
        let mut out = VarArray::new();
        if !(17..=4097).contains(&pitch)
            || pitch % 8 != 1
            || heights.len() != (pitch * pitch) as usize
            || !spacing.is_finite()
            || spacing <= 0.
            || indices.len() % 3 != 0
            || vertices.is_empty()
        {
            return out;
        }
        let n = pitch as usize;
        let count = (n - 1) / TILE;
        let center = (n / 2) as f32;
        let h = heights.as_slice();
        let mut dry = Vec::with_capacity(count * count);
        for z in 0..count {
            for x in 0..count {
                let i = (z * n + x) * TILE;
                dry.push((0..=TILE).all(|j| {
                    h[i + j * n..=i + j * n + TILE]
                        .iter()
                        .all(|&v| v > CEILING + offset.y)
                }));
            }
        }

        let tile = |v: f32| ((v / spacing + center) / TILE as f32).floor() as isize;
        let points = vertices.as_slice();
        let mut sheets = BTreeMap::<(i32, i32), Sheet>::new();
        // Adjacent faces normally refer to the same few vertices. A border
        // vertex may be copied into another draw, never averaged or moved.
        let mut lookup = vec![(None, 0_i32); points.len()];
        for face in indices.as_slice().chunks_exact(3) {
            let ids = [face[0] as usize, face[1] as usize, face[2] as usize];
            if ids.iter().any(|&i| i >= points.len()) {
                return out;
            }
            let [a, b, c] = ids.map(|i| points[i] + offset);
            let x0 = tile(a.x.min(b.x).min(c.x) - 0.01);
            let z0 = tile(a.z.min(b.z).min(c.z) - 0.01);
            let x1 = tile(a.x.max(b.x).max(c.x) + 0.01);
            let z1 = tile(a.z.max(b.z).max(c.z) + 0.01);
            if x0 >= 0
                && z0 >= 0
                && x1 < count as isize
                && z1 < count as isize
                && (z0..=z1).all(|z| (x0..=x1).all(|x| dry[z as usize * count + x as usize]))
            {
                continue;
            }
            let key = (
                ((a.x + b.x + c.x) / 144.).floor() as i32,
                ((a.z + b.z + c.z) / 144.).floor() as i32,
            );
            let sheet = sheets.entry(key).or_default();
            for id in ids {
                let (owner, index) = &mut lookup[id];
                if *owner != Some(key) {
                    *owner = Some(key);
                    *index = sheet.points.len() as i32;
                    sheet.points.push(points[id] - pivot);
                }
                sheet.indices.push(*index);
            }
        }
        for (_, sheet) in sheets {
            out.push(&PackedVector3Array::from(sheet.points).to_variant());
            out.push(&PackedInt32Array::from(sheet.indices).to_variant());
        }
        out
    }
}
