// corpus:guide/secrets
// corpus:decision/26-12-06-services-reach-a-command-through-yo-with
import type { Command } from "commander";
import pc from "picocolors";
import { readFile } from "node:fs/promises";
import { error } from "../utils.ts";

const MANIFEST = "/etc/yo/services.json";

type Services = Record<string, Record<string, string>>;

async function load(): Promise<Services> {
  try {
    return JSON.parse(await readFile(MANIFEST, "utf-8"));
  } catch {
    return {};
  }
}

function list(services: Services) {
  for (const [name, vars] of Object.entries(services)) {
    console.log(`${pc.bold(name)}  ${pc.dim(Object.keys(vars).join(" "))}`);
  }
}

// The secrets enter one process's environment, the command's, and leave
// with it: no shell, agent or install script ever holds them ambiently.
async function env(service: string, vars: Record<string, string>) {
  const out: Record<string, string> = {};
  for (const [name, path] of Object.entries(vars)) {
    try {
      out[name] = (await readFile(path, "utf-8")).trimEnd();
    } catch (e) {
      const code = (e as NodeJS.ErrnoException).code;
      const why = code === "ENOENT"
        ? "missing: add it with sops and switch"
        : "unreadable here: an agent's sandbox lets only `yo with` past, and a session sees that exclusion from its start";
      error(`${service}: ${name} at ${path} is ${why}`);
      process.exit(1);
    }
  }
  return out;
}

export default function register(program: Command) {
  program
    .command("with")
    .description("Run a command with one service's secrets in its environment")
    .argument("[service]", "a service from /etc/yo/services.json")
    .argument("[cmd...]", "the command, after --")
    .passThroughOptions()
    .action(async (service?: string, args: string[] = []) => {
      const services = await load();
      // passThroughOptions keeps the `--` that ends yo's own options
      const cmd = args[0] === "--" ? args.slice(1) : args;

      if (!service) {
        list(services);
        return;
      }

      const vars = services[service];
      if (!vars) {
        error(`no service "${service}"; there are: ${Object.keys(services).join(", ")}`);
        process.exit(1);
      }
      if (cmd.length === 0) {
        error(`yo with ${service} -- <cmd> [args...]`);
        process.exit(1);
      }

      const proc = Bun.spawn(cmd, {
        env: { ...process.env, ...(await env(service, vars)) },
        stdio: ["inherit", "inherit", "inherit"],
      });
      // the terminal's ^C reaches the command itself; yo waits for its exit
      process.on("SIGINT", () => {});
      process.exit(await proc.exited);
    });
}
