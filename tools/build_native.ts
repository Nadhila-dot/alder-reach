// Install the manifest only after the library exists, so an unbuilt checkout
// can still open in Godot and use the script path.
import { copyFileSync, mkdirSync, renameSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const crate = resolve(import.meta.dir, "../native/forest");
const host = {
  darwin: ["macos", "libalder_forest.dylib"],
  win32: ["windows", "alder_forest.dll"],
  linux: ["linux", "libalder_forest.so"],
}[process.platform];
const arch = { arm64: "arm64", x64: "x86_64" }[process.arch];
if (!host || !arch) throw new Error("Unsupported native target");
const [platform, lib] = host;
const dir = resolve(crate, "../bin", platform);
const temp = resolve(dir, lib + ".tmp");
mkdirSync(dir, { recursive: true });

function run(command: string[]) {
  const step = Bun.spawnSync(command, { cwd: crate, stdout: "inherit", stderr: "inherit" });
  if (!step.success) process.exit(step.exitCode || 1);
}

function build(target = "") {
  const args = ["cargo", "build", "--release", "--locked", "--target-dir", "target"];
  if (target) args.push("--target", target);
  run(args);
  return resolve(crate, "target", target, "release", lib);
}

let features = platform + "." + arch;
if (platform === "macos") {
  // Match the official universal Godot template on both Apple Silicon and Intel.
  const other = arch === "arm64" ? "x86_64-apple-darwin" : "aarch64-apple-darwin";
  run(["lipo", "-create", build(), build(other), "-output", temp]);
  run(["codesign", "--force", "--sign", "-", temp]);
  features = platform;
} else {
  copyFileSync(build(), temp);
}
renameSync(temp, resolve(dir, lib));
writeFileSync(resolve(dir, "forest.gdextension"), `[configuration]
entry_symbol = "gdext_rust_init"
compatibility_minimum = "4.5"

[libraries]
${features} = "res://native/bin/${platform}/${lib}"
`);
console.log(`Installed native forest and leaf solvers for ${features}`);
