import { $ } from "bun";
import { readdirSync, statSync, writeFileSync, mkdirSync, cpSync } from "node:fs";
import { join, relative } from "node:path";

await $`bunx --bun prisma generate`;
await $`bunx --bun prisma migrate diff --from-empty --to-schema apps/api/prisma/schema.prisma --script > apps/api/prisma/sqlite/init.sql`;
{
  const f = "apps/api/prisma/sqlite/init.sql";
  const sql = (await Bun.file(f).text()).replace(/DEFAULT (\{[^\n]*?\}|\[[^\n]*?\])(,?)$/gm, (_m, v, c) => `DEFAULT '${v}'${c}`);
  await Bun.write(f, sql);
}
await $`bun run --cwd apps/web build`;

const dist = "apps/web/dist";
const files: string[] = [];
const walk = (d: string) => readdirSync(d).forEach((n) => {
  const p = join(d, n);
  statSync(p).isDirectory() ? walk(p) : files.push(p);
});
walk(dist);
let src = "";
const entries: string[] = [];
files.forEach((f, i) => {
  src += `import a${i} from "../web/dist/${relative(dist, f).replace(/\\/g, "/")}" with { type: "file" };\n`;
  entries.push(`  "/${relative(dist, f).replace(/\\/g, "/")}": a${i},`);
});
src += `export const assets: Record<string, string> = {\n${entries.join("\n")}\n};\n`;
writeFileSync("apps/desktop/assets.gen.ts", src);

const out = "release/Installments-Windows";
mkdirSync(out, { recursive: true });
await $`bun build apps/desktop/main.ts --compile --minify --target=bun-windows-x64 --outfile ${out}/Installments.exe`;
cpSync("windows/README-Windows.txt", `${out}/README.txt`);
cpSync("windows/settings.env.example", `${out}/settings.env.example`);
console.log("Built", out);
