// Run captures and timings in separate processes so image readback and
// fixed simulation time cannot bias the frame distributions.
import { resolve } from "node:path";
import { mkdir } from "node:fs/promises";

const engine = process.env.GODOT || "godot";
const dir = resolve(Bun.argv[2] || "previews/measurements");
const options = Bun.argv.slice(3);
const preset = options.filter(x => ["--economy","--gi","--adaptive","--low-spec","--no-occlusion"].includes(x));
const driver = options.includes("--vulkan") ? ["--rendering-driver","vulkan"] : [];
const capture = !options.includes("--timing-only");
const timing = !options.includes("--capture-only");
const manual = options.includes("--manual");
const forest = options.includes("--forest");
if (preset.filter(p => p !== "--no-occlusion").length > 1 || (!capture && !timing))
  throw Error("Choose one preset and one measurement mode");

async function run(folder: string, flags: string[], views: number) {
  const dest = resolve(dir, folder);
  const stills = flags.includes("--capture");
  await mkdir(dest, {recursive:true});
  const file = resolve(dest, stills ? "poses.csv" : "results.csv");
  if (await Bun.file(file).exists()) throw Error("Output already exists. Choose a fresh folder.");
  const args = [engine, "--path", process.cwd(), "--audio-driver","Dummy","--disable-vsync",
    "--windowed","--quit-after","22000","--resolution","128x72", "--position","8,40",...driver,
    ...(manual ? ["--disable-render-loop"] : []),
    ...(stills ? ["--fixed-fps","30"] : []),"res://tests/graphics.tscn","--","--baked",
    ...(manual ? ["--manual"] : []), ...preset, ...flags];
  const task = Bun.spawn(args,{env:{...process.env,ALDER_BENCH:dest},stdout:"pipe",stderr:"pipe"});
  const [code,out,err] = await Promise.all([task.exited, new Response(task.stdout).text(), new Response(task.stderr).text()]);
  await Bun.write(resolve(dest,"log"),[JSON.stringify(args),out,err].join("\n"));
  console.log(out);
  if (err) console.error(err);
  // Reopen after the subprocess writes the report. Bun caches the initial stat.
  const report = Bun.file(file);
  if (code || /ERROR:/.test(out+err) || !(await report.exists())) throw Error(`Benchmark failed in ${folder} (exit ${code}). See ${dest}/log`);
  const rows = (await report.text()).trim().split("\n").slice(1);
  if (rows.length !== views) throw Error("Incomplete render in "+folder);
  for (const row of rows) {
    const [name,n] = row.split(",");
    if (stills && !(await Bun.file(resolve(dest,name+".jpg")).exists())) throw Error("Missing image "+name);
    if (!stills && n !== "120") throw Error("Incomplete timing for "+name);
  }
  if (!stills && rows.every(row => Number(row.split(",")[8])===0))
    console.log("GPU timestamps unavailable on this renderer. Zero denotes missing data.");
}
if (capture && forest) {
  await run("forest", ["--capture","--forest"], 18);
} else if (capture) {
  await run("views", ["--capture"], 10);
  await run("details", ["--capture","--details"], 5);
  await run("woodland", ["--capture","--woods"], 12);
  await run("interior", ["--capture","--interior"], 8);
  await run("habitat", ["--capture","--habitat"], 10);
}
if (timing) {
  if (forest) await run("retina", ["--retina"], 3);
  else await run("timing", [], 10);
}
