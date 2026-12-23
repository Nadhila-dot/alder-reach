use godot::prelude::*;

struct Shoot {
    origin: Vector3,
    length: f64,
    pose: Transform3D,
    sag: Vector3,
    color: Color,
}

struct Cluster {
    center: Vector3,
    radius: f64,
    range: std::ops::Range<usize>,
}

struct Form {
    shoots: Vec<Shoot>,
    clusters: Vec<Cluster>,
}

impl Form {
    // Decode the baked shape once. Every copy of this tree shares it.
    fn read(origins: &[Vector3], specs: VarArray, runs: VarArray) -> Option<Self> {
        if origins.len() != specs.len() {
            return None;
        }
        let mut shoots = Vec::with_capacity(specs.len());
        for (&origin, spec) in origins.iter().zip(specs.iter_shared()) {
            let spec = spec.try_to::<VarArray>().ok()?;
            shoots.push(Shoot {
                origin,
                pose: spec.get(0)?.try_to().ok()?,
                sag: spec.get(1)?.try_to().ok()?,
                color: spec.get(2)?.try_to().ok()?,
                length: spec.get(3)?.try_to().ok()?,
            });
        }
        let mut clusters = Vec::with_capacity(runs.len());
        for run in runs.iter_shared() {
            let run = run.try_to::<VarArray>().ok()?;
            let start = run.get(2)?.try_to::<i64>().ok()?;
            let end = run.get(3)?.try_to::<i64>().ok()?;
            if start < 0 || end < start || end as usize > shoots.len() {
                return None;
            }
            clusters.push(Cluster {
                center: run.get(0)?.try_to().ok()?,
                radius: run.get(1)?.try_to().ok()?,
                range: start as usize..end as usize,
            });
        }
        Some(Self { shoots, clusters })
    }
}

#[derive(Default)]
struct View {
    radius: f64,
    step: f64,
    fx: f64,
    fy: f64,
    sx: f64,
    sy: f64,
    economy: bool,
}

impl View {
    fn contains(&self, p: Vector3, extent: f64) -> bool {
        let z = f64::from(p.z);
        f64::from(p.length_squared()) <= (self.radius + extent).powi(2)
            && z <= extent
            && f64::from(p.x.abs()) + z * self.fx <= self.sx * extent
            && f64::from(p.y.abs()) + z * self.fy <= self.sy * extent
    }
}

// Six broadleaf pools and two needle pools. Only packed instance data crosses
// back to Godot, in the same tree and shoot order as the script traversal.
#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct AlderShootBuffer {
    forms: Vec<Form>,
    view: View,
    pools: [Vec<f32>; 8],
    near: bool,
}

#[godot_api]
impl AlderShootBuffer {
    #[func]
    fn add_form(&mut self, origins: PackedVector3Array, specs: VarArray, runs: VarArray) -> i32 {
        let Some(form) = Form::read(origins.as_slice(), specs, runs) else {
            return -1;
        };
        self.forms.push(form);
        self.forms.len() as i32 - 1
    }

    #[func]
    fn begin_view(&mut self, radius: f64, step: f64, fx: f64, fy: f64, economy: bool) {
        self.view = View {
            radius,
            step,
            fx,
            fy,
            economy,
            sx: (1.0 + fx * fx).sqrt(),
            sy: (1.0 + fy * fy).sqrt(),
        };
        self.near = false;
        for pool in &mut self.pools {
            pool.clear();
        }
    }

    #[func]
    fn include_form(
        &mut self,
        id: i32,
        local_view: Transform3D,
        pose: Transform3D,
        scale: f64,
        tint: Color,
        group: i32,
    ) {
        let Some(form) = self.forms.get(id as usize) else {
            return;
        };
        let view = &self.view;
        let (close, mid) = if view.economy {
            (1.12, 2.29)
        } else {
            (1.54, 3.12)
        };
        for run in &form.clusters {
            if !view.contains(local_view * run.center, run.radius * scale + view.step) {
                continue;
            }
            for i in run.range.clone() {
                let shoot = &form.shoots[i];
                let p = local_view * shoot.origin;
                let extent = shoot.length * scale + view.step;
                if !view.contains(p, extent) {
                    continue;
                }
                let distance = f64::from(p.length()) - extent * 0.69;
                self.near |= distance < 3.8;
                let level = if group == 6 {
                    6
                } else if distance < close {
                    0
                } else if distance < mid {
                    2
                } else {
                    4
                };
                let tr = pose * shoot.pose;
                let [x, y, z] = tr.basis.rows;
                let sag = pose.basis * shoot.sag;
                let color = shoot.color * tint;
                // MultiMesh writes three rows, RGBA, then wind displacement.
                self.pools[level + i % 2].extend_from_slice(&[
                    x.x,
                    x.y,
                    x.z,
                    tr.origin.x,
                    y.x,
                    y.y,
                    y.z,
                    tr.origin.y,
                    z.x,
                    z.y,
                    z.z,
                    tr.origin.z,
                    color.r,
                    color.g,
                    color.b,
                    color.a,
                    sag.x,
                    sag.y,
                    sag.z,
                    tr.origin.y - pose.origin.y,
                ]);
            }
        }
    }

    #[func]
    fn near_foliage(&self) -> bool {
        self.near
    }

    #[func]
    fn buffers(&self) -> Array<PackedFloat32Array> {
        self.pools
            .iter()
            .map(|pool| PackedFloat32Array::from(pool.as_slice()))
            .collect()
    }
}
