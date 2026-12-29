// Windows desktop entry: single exe = API + web UI + SQLite.
import { dirname, join } from "node:path";
import { existsSync, mkdirSync } from "node:fs";
import { Database } from "bun:sqlite";
import initSql from "../api/prisma/sqlite/init.sql" with { type: "text" };
import { assets } from "./assets.gen";

const compiled = !process.execPath.toLowerCase().match(/bun(\.exe)?$/);
const baseDir = compiled ? dirname(process.execPath) : process.cwd();
const dataDir = join(baseDir, "data");
mkdirSync(dataDir, { recursive: true });
const dbFile = join(dataDir, "installments.db");
const PORT = Number(process.env.PORT ?? 8080);
const origin = `http://127.0.0.1:${PORT},http://localhost:${PORT}`;
process.env.DATABASE_URL = "file:" + dbFile.replace(/\\/g, "/");
process.env.APP_ORIGIN ??= origin;
process.env.TZ ??= "Asia/Tehran";

// Load optional settings.env next to the exe (SMS keys, etc.)
const envFile = join(baseDir, "settings.env");
if (existsSync(envFile)) {
  for (const line of (await Bun.file(envFile).text()).split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$/);
    if (m && process.env[m[1]] === undefined) process.env[m[1]] = m[2];
  }
}

// Create schema on first run.
{
  const raw = new Database(dbFile, { create: true });
  const exists = raw.query("SELECT name FROM sqlite_master WHERE type='table' AND name='User'").get();
  if (!exists) raw.exec(initSql);
  raw.close();
}

const { db } = await import("../api/src/db");
const { app } = await import("../api/src/index");

await db.settings.upsert({ where: { id: 1 }, create: { id: 1 }, update: {} });
if (!(await db.user.findUnique({ where: { username: "admin" } }))) {
  const password = process.env.ADMIN_PASSWORD || "admin@12345";
  await db.user.create({
    data: { username: "admin", name: "مدیر سیستم", role: "ADMIN", passwordHash: await Bun.password.hash(password) },
  });
  console.log(`کاربر admin با رمز ${password} ساخته شد. لطفاً بعد از ورود رمز را تغییر دهید.`);
}

const types: Record<string, string> = {
  html: "text/html; charset=utf-8", js: "text/javascript", css: "text/css",
  woff: "font/woff", woff2: "font/woff2", svg: "image/svg+xml", png: "image/png", ico: "image/x-icon", json: "application/json",
};
function staticFile(path: string) {
  const f = assets[path] ?? assets["/index.html"];
  const key = assets[path] ? path : "/index.html";
  const ext = key.split(".").pop()!;
  return new Response(Bun.file(f), { headers: { "Content-Type": types[ext] ?? "application/octet-stream" } });
}

const server = Bun.serve({
  port: PORT,
  hostname: process.env.HOST ?? "127.0.0.1",
  maxRequestBodySize: 25 * 1024 * 1024,
  fetch(req) {
    const url = new URL(req.url);
    if (url.pathname.startsWith("/api/")) return app.handle(req);
    return staticFile(url.pathname);
  },
});

const url = `http://127.0.0.1:${server.port}`;
console.log("دفترچه اقساط اجرا شد: " + url);
console.log("پایگاه داده: " + dbFile);
console.log("برای بستن برنامه این پنجره را ببندید.");
if (process.platform === "win32" && !process.env.NO_BROWSER)
  Bun.spawn(["cmd", "/c", "start", "", url], { stdout: "ignore", stderr: "ignore" });

// Background SMS reminders (no-op unless configured).
const { planReminders, dispatchSms, syncSmsDelivery } = await import("../api/src/sms");
setInterval(async () => {
  try { await planReminders(); await dispatchSms(); await syncSmsDelivery(); } catch (e) {
    console.error("SMS worker:", e instanceof Error ? e.message : e);
  }
}, 30000);
