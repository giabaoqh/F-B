#!/usr/bin/env node
// GuGuGaGa - bật server trên máy của bạn (Windows / macOS / Linux).
//   Firestore Emulator (dữ liệu lưu ở .data/)  +  Backend (cổng 5000)  +  Trang quản trị (cổng 5173)
//   Thêm  --tunnel  để có địa chỉ https công khai (cần cài cloudflared) - dùng cho điện thoại ở mạng khác.
// Cần: Node.js 20+, Java (JDK) 21+. Xem docs/guides/HUONG_DAN.md.
"use strict";
const { spawn, spawnSync, execSync } = require("child_process");
const fs = require("fs");
const path = require("path");
const os = require("os");
const http = require("http");
const crypto = require("crypto");

const ROOT = __dirname;
const BACKEND = path.join(ROOT, "Backend");
const DATA = path.join(ROOT, ".data");
const LOGS = path.join(DATA, "logs");
const EMU_PORT = Number(process.env.EMU_PORT || 8085);
const API_PORT = Number(process.env.API_PORT || 5000);
const ADMIN_PORT = Number(process.env.ADMIN_PORT || 5173);
const PROJECT_ID = "demo-gugugaga";
const WANT_TUNNEL = process.argv.includes("--tunnel");
const IS_WIN = process.platform === "win32";
const FIREBASE_TOOLS = "firebase-tools@13";

const log = (m) => console.log(m);
const fail = (m) => { console.error("\n[LỖI] " + m + "\n"); process.exit(1); };
const children = [];
let shuttingDown = false;

// ---------- 1. Kiểm tra yêu cầu ----------
function checkNode() {
  const major = Number(process.versions.node.split(".")[0]);
  if (major < 20) fail(`Cần Node.js 20 trở lên (đang là ${process.versions.node}). Tải tại https://nodejs.org`);
}

function javaMajor(javaBin) {
  const r = spawnSync(javaBin, ["-version"], { encoding: "utf8" });
  if (r.error) return 0;
  const m = /version "(\d+)(?:\.(\d+))?/.exec((r.stderr || "") + (r.stdout || ""));
  if (!m) return 0;
  return m[1] === "1" ? Number(m[2] || 0) : Number(m[1]);
}

function findJava() {
  const candidates = [];
  if (process.env.JAVA_HOME) candidates.push(path.join(process.env.JAVA_HOME, "bin", IS_WIN ? "java.exe" : "java"));
  candidates.push("java");
  for (const base of ["/usr/lib/jvm", "C:\\Program Files\\Java", "C:\\Program Files\\Eclipse Adoptium", "C:\\Program Files\\Microsoft"]) {
    try {
      for (const d of fs.readdirSync(base)) candidates.push(path.join(base, d, "bin", IS_WIN ? "java.exe" : "java"));
    } catch { /* thư mục không tồn tại */ }
  }
  if (process.platform === "darwin") {
    try {
      const home = execSync("/usr/libexec/java_home -v 21+", { encoding: "utf8" }).trim();
      if (home) candidates.unshift(path.join(home, "bin", "java"));
    } catch { /* chưa cài */ }
  }
  for (const c of candidates) {
    if (javaMajor(c) >= 21) return c;
  }
  return null;
}

function checkJava() {
  const java = findJava();
  if (!java) {
    fail("Chưa có Java (JDK) 21 trở lên - Firestore Emulator cần nó.\n" +
      "  Cài Temurin JDK 21 tại https://adoptium.net rồi mở lại cửa sổ dòng lệnh.");
  }
  if (path.isAbsolute(java)) {
    const javaHome = path.dirname(path.dirname(java));
    process.env.JAVA_HOME = javaHome;
    process.env.PATH = path.join(javaHome, "bin") + path.delimiter + process.env.PATH;
  }
}

// ---------- 2. Tiện ích ----------
function run(cmd, args, opts = {}) {
  // shell:true để npm/npx chạy được trên Windows (npm.cmd)
  return spawnSync(cmd, args, { stdio: "inherit", shell: IS_WIN, ...opts });
}

function start(name, cmd, args, opts = {}) {
  const out = fs.openSync(path.join(LOGS, name + ".log"), "a");
  const child = spawn(cmd, args, { stdio: ["ignore", out, out], shell: IS_WIN && cmd !== process.execPath, windowsHide: true, ...opts });
  child.on("exit", (code) => {
    if (!shuttingDown) {
      console.error(`\n[LỖI] Tiến trình "${name}" đã dừng (mã ${code}). Xem log: .data/logs/${name}.log`);
      shutdown(1);
    }
  });
  children.push(child);
  return child;
}

function killTree(child) {
  if (!child || child.exitCode !== null) return;
  try {
    if (IS_WIN) execSync(`taskkill /pid ${child.pid} /T /F`, { stdio: "ignore" });
    else child.kill("SIGTERM");
  } catch { /* đã tắt */ }
}

function waitFor(testFn, timeoutMs, what) {
  const t0 = Date.now();
  return new Promise((resolve, reject) => {
    const tick = async () => {
      try { if (await testFn()) return resolve(); } catch { /* thử lại */ }
      if (Date.now() - t0 > timeoutMs) return reject(new Error(`Quá thời gian chờ ${what}`));
      setTimeout(tick, 1000);
    };
    tick();
  });
}

const httpOk = (url) => new Promise((resolve) => {
  http.get(url, (res) => { res.resume(); resolve(res.statusCode === 200); }).on("error", () => resolve(false));
});

function portInUse(port) {
  return new Promise((resolve) => {
    const s = require("net").createServer();
    s.once("error", () => resolve(true));
    s.once("listening", () => s.close(() => resolve(false)));
    s.listen(port, "0.0.0.0");
  });
}

function lanAddresses() {
  const out = [];
  for (const list of Object.values(os.networkInterfaces())) {
    for (const i of list || []) if (i.family === "IPv4" && !i.internal) out.push(i.address);
  }
  return out;
}

// ---------- 3. Cấu hình ----------
function ensureEnv() {
  const envPath = path.join(BACKEND, ".env");
  if (fs.existsSync(envPath)) return;
  const secret = crypto.randomBytes(32).toString("hex");
  fs.writeFileSync(envPath, [
    "# File này do start.js tạo tự động. Có thể sửa; xoá đi để tạo lại.",
    `PORT=${API_PORT}`,
    "NODE_ENV=development",
    `JWT_SECRET=${secret}`,
    "",
    "# Cổng thanh toán MÔ PHỎNG (thẻ test 4111 1111 1111 1111, không trừ tiền thật)",
    "PAYMENT_SIMULATOR=1",
    "",
    "# TUỲ CHỌN - để trống thì tính năng tương ứng không hoạt động, phần còn lại vẫn chạy bình thường:",
    "# Chatbot AI và quét biên lai/nhận diện món: lấy key miễn phí tại https://aistudio.google.com/apikey",
    "GEMINI_API_KEY=",
    "# Tải ảnh món lên (trang quản trị): tài khoản miễn phí tại https://cloudinary.com",
    "CLOUD_NAME=",
    "CLOUD_KEY=",
    "CLOUD_SECRET=",
    "",
  ].join("\n"));
  log("Đã tạo Backend/.env (JWT_SECRET ngẫu nhiên, cổng thanh toán mô phỏng bật).");
}

// ---------- 4. Tắt gọn ----------
function exportData() {
  const r = spawnSync("npx", ["-y", FIREBASE_TOOLS, "emulators:export", "firestore", "--force", "--project", PROJECT_ID],
    { cwd: DATA, shell: IS_WIN, encoding: "utf8", timeout: 90000 });
  fs.appendFileSync(path.join(LOGS, "export.log"), (r.stdout || "") + (r.stderr || ""));
  return r.status === 0;
}

let exportTimer = null;
function shutdown(code = 0) {
  if (shuttingDown) return;
  shuttingDown = true;
  clearInterval(exportTimer);
  log("\nĐang tắt và lưu dữ liệu...");
  if (children.some((c) => c.__emulator && c.exitCode === null)) {
    log(exportData() ? "  Đã lưu dữ liệu vào thư mục .data/firestore" : "  Lưu dữ liệu thất bại - xem .data/logs/export.log");
  }
  for (const c of children.slice().reverse()) killTree(c);
  setTimeout(() => process.exit(code), 800);
}
process.on("SIGINT", () => shutdown(0));
process.on("SIGTERM", () => shutdown(0));
if (IS_WIN) process.on("SIGBREAK", () => shutdown(0));

// ---------- 5. Trang quản trị (file tĩnh) ----------
function serveAdmin() {
  const dist = path.join(ROOT, "Admin", "dist");
  if (!fs.existsSync(dist)) { log("  (Bỏ qua trang quản trị: không thấy thư mục Admin/dist)"); return; }
  const types = { ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".css": "text/css", ".svg": "image/svg+xml",
    ".png": "image/png", ".jpg": "image/jpeg", ".ico": "image/x-icon", ".json": "application/json", ".woff2": "font/woff2" };
  const server = http.createServer((req, res) => {
    const urlPath = decodeURIComponent((req.url || "/").split("?")[0]);
    let file = path.normalize(path.join(dist, urlPath));
    if (!file.startsWith(dist)) { res.writeHead(403); return res.end(); }
    if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) file = path.join(dist, "index.html"); // SPA
    res.writeHead(200, { "Content-Type": types[path.extname(file)] || "application/octet-stream" });
    fs.createReadStream(file).pipe(res);
  });
  server.listen(ADMIN_PORT, "127.0.0.1");
}

// ---------- 6. Chạy ----------
async function main() {
  log("GuGuGaGa - đang bật server...\n");
  checkNode();
  checkJava();
  fs.mkdirSync(LOGS, { recursive: true });
  for (const p of [EMU_PORT, API_PORT, ADMIN_PORT]) {
    if (await portInUse(p)) fail(`Cổng ${p} đang được chương trình khác dùng (có thể server này đã chạy sẵn rồi). Tắt nó đi hoặc đặt cổng khác, xem docs/guides/HUONG_DAN.md mục "Sự cố".`);
  }

  if (!fs.existsSync(path.join(BACKEND, "node_modules"))) {
    log("Cài thư viện Backend (lần đầu, cần Internet, khoảng 1-2 phút)...");
    const r = run("npm", ["ci", "--omit=dev", "--no-audit", "--no-fund"], { cwd: BACKEND });
    if (r.status !== 0) fail("Cài thư viện thất bại. Kiểm tra Internet rồi chạy lại.");
  }
  ensureEnv();

  fs.writeFileSync(path.join(DATA, "firebase.json"),
    JSON.stringify({ emulators: { firestore: { host: "127.0.0.1", port: EMU_PORT }, ui: { enabled: false } } }));

  // Firestore Emulator
  const hasData = fs.existsSync(path.join(DATA, "firestore", "firebase-export-metadata.json"));
  log("Bật Firestore Emulator (lần đầu sẽ tải khoảng 60MB, hãy đợi)...");
  const emuLog = path.join(LOGS, "emulator.log");
  fs.writeFileSync(emuLog, "");
  const emuArgs = ["-y", FIREBASE_TOOLS, "emulators:start", "--only", "firestore", "--project", PROJECT_ID];
  if (hasData) emuArgs.push("--import", "firestore"); // đường dẫn tương đối theo cwd=.data (tránh lỗi khoảng trắng trong đường dẫn trên Windows)
  const emu = start("emulator", "npx", emuArgs, { cwd: DATA });
  emu.__emulator = true;
  await waitFor(() => {
    const t = fs.readFileSync(emuLog, "utf8");
    if (/Error:/.test(t) && !/All emulators ready/.test(t)) throw new Error(t.slice(-600));
    return /All emulators ready/.test(t);
  }, 300000, "Firestore Emulator").catch((e) => fail(e.message + "\nXem .data/logs/emulator.log"));

  const env = { ...process.env, FIRESTORE_EMULATOR_HOST: `127.0.0.1:${EMU_PORT}`, FIREBASE_PROJECT_ID: PROJECT_ID, PORT: String(API_PORT) };

  // Dữ liệu mẫu (chỉ lần đầu)
  if (!hasData) {
    log("Nạp dữ liệu mẫu (món ăn, chi nhánh, tài khoản thử)...");
    const r = spawnSync(process.execPath, ["seed-firestore.js"], { cwd: BACKEND, env, encoding: "utf8" });
    fs.writeFileSync(path.join(LOGS, "seed.log"), (r.stdout || "") + (r.stderr || ""));
    if (r.status !== 0) fail("Nạp dữ liệu mẫu thất bại. Xem .data/logs/seed.log");
  }

  // Backend
  log("Bật Backend...");
  start("backend", process.execPath, ["src/server.js"], { cwd: BACKEND, env });
  await waitFor(() => httpOk(`http://127.0.0.1:${API_PORT}/health`), 60000, "Backend")
    .catch(() => fail("Backend không lên. Xem .data/logs/backend.log"));

  serveAdmin();
  exportTimer = setInterval(() => { try { exportData(); } catch { /* bỏ qua */ } }, 10 * 60 * 1000);

  // Tunnel (tuỳ chọn)
  let tunnelUrl = "";
  if (WANT_TUNNEL) {
    const has = spawnSync("cloudflared", ["--version"], { shell: IS_WIN, encoding: "utf8" });
    if (has.status !== 0) {
      log("\n[!] Không tìm thấy cloudflared nên chưa tạo được địa chỉ https. Cài tại https://github.com/cloudflare/cloudflared/releases rồi chạy lại với --tunnel.");
    } else {
      log("Tạo địa chỉ công khai (Cloudflare Quick Tunnel)...");
      const tlog = path.join(LOGS, "tunnel.log");
      fs.writeFileSync(tlog, "");
      start("tunnel", "cloudflared", ["tunnel", "--no-autoupdate", "--url", `http://localhost:${API_PORT}`]);
      await waitFor(() => {
        const m = /https:\/\/[a-z0-9-]+\.trycloudflare\.com/.exec(fs.readFileSync(tlog, "utf8"));
        if (m) tunnelUrl = m[0];
        return !!m;
      }, 60000, "tunnel").catch(() => log("[!] Không lấy được địa chỉ tunnel, xem .data/logs/tunnel.log"));
      if (tunnelUrl) fs.writeFileSync(path.join(DATA, "current-url.txt"), tunnelUrl + "\n");
    }
  }

  const lan = lanAddresses();
  log("\n==================== SERVER ĐÃ CHẠY ====================");
  log(`Trang quản trị (trên máy này) : http://localhost:${ADMIN_PORT}   (admin: 0900000000 / 123456)`);
  log(`Kiểm tra backend              : http://localhost:${API_PORT}/health`);
  log("\nĐịa chỉ server để nhập vào app trên điện thoại:");
  if (tunnelUrl) log(`  - Từ Internet (https, dùng cho cả 2 app) : ${tunnelUrl}`);
  for (const ip of lan) log(`  - Cùng mạng Wi-Fi (chỉ app Khách hàng)    : http://${ip}:${API_PORT}`);
  if (!tunnelUrl && !WANT_TUNNEL) log("  (Muốn dùng từ mạng khác / cho app Tài xế: chạy lại với --tunnel, xem docs/guides/HUONG_DAN.md)");
  log("\nTài khoản mẫu (mật khẩu 123456): khách 0912345671 · tài xế 0911111111 · admin 0900000000");
  log("Nhấn Ctrl+C để tắt (dữ liệu được lưu lại).");
  log("========================================================\n");
}

main().catch((e) => fail(e.message || String(e)));
