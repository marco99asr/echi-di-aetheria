import { spawn } from "node:child_process";

const services = [
  { name: "gateway", script: "dev:gateway" },
  { name: "zone", script: "dev:zone" },
  { name: "services", script: "dev:services" },
] as const;

const isWindows = process.platform === "win32";
const npmCmd = isWindows ? "npm.cmd" : "npm";
const children = services.map((svc) => {
  process.stdout.write(`[dev:all] Starting @aetheria/${svc.name}...\n`);
  return spawn(npmCmd, ["run", svc.script], {
    stdio: "inherit",
    shell: isWindows,
  });
});

function shutdown(): void {
  for (const child of children) {
    if (!child.killed) {
      child.kill("SIGINT");
    }
  }
  process.exit(0);
}

process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
