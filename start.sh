#!/usr/bin/env bash
# Bấm 1 phát chạy cả 3 giao diện GuGuGaGa (TỐC ĐỘ CAO - bản release có gzip + cache):
#   1) Admin Dashboard : http://localhost:5173  (+ Backend :5000, DB :8085, AI Service :8000)
#   2) App Khách hàng  : http://localhost:3001  (gugugaga - Flutter Web release)
#   3) App Tài xế      : http://localhost:3002  (gugugaga shipper - Flutter Web release)
#
# Cách dùng:
#   ./start.sh             -> Chạy bản release siêu nhanh (Firestore Emulator local) + mở 3 tab
#   ./start.sh --rebuild   -> Build lại Admin + 2 app Flutter Web trước khi chạy (khi vừa sửa code)
#   ./start.sh --dev       -> Chế độ dev hot-reload (vite + flutter run -d web-server)
#   ./start.sh --real-db   -> Dùng Firestore THẬT (guga-27d3f) thay cho Emulator
#   ./start.sh --tunnel    -> Tạo thêm link HTTPS công khai (Cloudflare Quick Tunnel) cho điện thoại
#   ./start.sh --no-open   -> Không tự mở tab trình duyệt
#
# Nhấn Ctrl+C để tắt sạch các dịch vụ do script này bật (dịch vụ đã chạy sẵn sẽ được dùng lại).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
DATA="$ROOT/.data"
LOG_DIR="$DATA/logs"
EMU_PORT="${EMU_PORT:-8085}"
API_PORT="${API_PORT:-5000}"
ADMIN_PORT="${ADMIN_PORT:-5173}"
AI_PORT="${AI_PORT:-8000}"
CUSTOMER_PORT="${CUSTOMER_PORT:-3001}"
SHIPPER_PORT="${SHIPPER_PORT:-3002}"
PROJECT_ID="demo-gugugaga"
mkdir -p "$DATA/firestore" "$LOG_DIR"

MODE="emulator"
WANT_TUNNEL=0
OPEN_BROWSER=1
DEV_MODE=0
REBUILD=0
for arg in "$@"; do
  case "$arg" in
    --real-db) MODE="real" ;;
    --tunnel) WANT_TUNNEL=1 ;;
    --no-open) OPEN_BROWSER=0 ;;
    --dev) DEV_MODE=1 ;;
    --rebuild) REBUILD=1 ;;
    -h|--help)
      sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "[LỖI] Tham số không hỗ trợ: $arg (dùng --rebuild, --dev, --real-db, --tunnel hoặc --no-open)"
      exit 1
      ;;
  esac
done

PIDS=()
STARTED_EMU=0

http_ok() { curl -sf -m 2 "$1" >/dev/null 2>&1; }
port_in_use() { ss -ltn 2>/dev/null | grep -q ":${1} "; }

wait_http() {
  local name="$1" url="$2" max_wait="${3:-180}"
  for _ in $(seq 1 "$max_wait"); do
    if http_ok "$url"; then
      echo "  [OK] $name -> $url"
      return 0
    fi
    sleep 1
  done
  echo "  [CẢNH BÁO] $name chưa phản hồi sau ${max_wait}s ($url) — xem log trong .data/logs/"
  return 0
}

find_java() {
  if [[ -n "${JAVA_HOME:-}" && -x "$JAVA_HOME/bin/java" ]]; then
    export PATH="$JAVA_HOME/bin:$PATH"
    return 0
  fi
  for j in /usr/lib/jvm/java-2[1-9]-openjdk /usr/lib/jvm/java-*-openjdk; do
    if [[ -x "$j/bin/java" ]] && "$j/bin/java" -version 2>&1 | grep -qE 'version "(2[1-9]|[3-9][0-9])'; then
      export JAVA_HOME="$j"
      export PATH="$JAVA_HOME/bin:$PATH"
      return 0
    fi
  done
  command -v java >/dev/null 2>&1
}

export_emulator() {
  (cd "$DATA" && timeout 60 npx -y firebase-tools@13 emulators:export firestore --force \
    --project "$PROJECT_ID" >> "$LOG_DIR/export.log" 2>&1) || true
}

cleanup() {
  trap - EXIT INT TERM
  if [[ ${#PIDS[@]} -eq 0 ]]; then
    return 0
  fi
  echo ""
  echo "Đang tắt toàn bộ dịch vụ do start.sh bật..."
  if [[ "$STARTED_EMU" -eq 1 ]]; then
    echo "  Lưu dữ liệu Firestore Emulator vào .data/firestore..."
    export_emulator
  fi
  for ((i=${#PIDS[@]}-1; i>=0; i--)); do
    pid="${PIDS[$i]}"
    kill -TERM "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
  done
  sleep 1
  for ((i=${#PIDS[@]}-1; i>=0; i--)); do
    pid="${PIDS[$i]}"
    kill -KILL "-$pid" 2>/dev/null || kill -KILL "$pid" 2>/dev/null || true
  done
  echo "Đã tắt xong."
}
trap cleanup EXIT INT TERM

# Server tĩnh Node.js siêu nhẹ: gzip (cache RAM), ETag/304, Cache-Control chuẩn, SPA fallback.
start_static_server() {
  local dir="$1" port="$2" log_file="$3"
  setsid node - "$dir" "$port" >"$log_file" 2>&1 <<'NODE' &
const http = require("http");
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const root = path.resolve(process.argv[2]);
const port = Number(process.argv[3]);
const mime = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".webp": "image/webp",
  ".ico": "image/x-icon",
  ".wasm": "application/wasm",
  ".ttf": "font/ttf",
  ".otf": "font/otf",
  ".woff": "font/woff",
  ".woff2": "font/woff2",
};
const compressible = new Set([".html", ".js", ".mjs", ".css", ".json", ".svg", ".wasm", ".ttf", ".otf"]);
const gzCache = new Map();

const server = http.createServer((req, res) => {
  const urlPath = decodeURIComponent((req.url || "/").split("?")[0]);
  let file = path.normalize(path.join(root, urlPath));
  if (!file.startsWith(root)) {
    res.writeHead(403);
    return res.end("Forbidden");
  }
  if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    file = path.join(root, "index.html");
  }
  let stat;
  try {
    stat = fs.statSync(file);
  } catch {
    res.writeHead(404);
    return res.end("Not found");
  }
  const ext = path.extname(file).toLowerCase();
  const base = path.basename(file);
  const etag = `W/"${stat.size}-${Math.floor(stat.mtimeMs)}"`;
  const isEntry = base === "index.html" || base === "flutter_bootstrap.js" || base === "manifest.json";
  const cacheControl = isEntry ? "no-cache" : "public, max-age=3600";

  if (req.headers["if-none-match"] === etag) {
    res.writeHead(304, { ETag: etag, "Cache-Control": cacheControl });
    return res.end();
  }

  const acceptGz = String(req.headers["accept-encoding"] || "").includes("gzip");
  const headers = {
    "Content-Type": mime[ext] || "application/octet-stream",
    "Cache-Control": cacheControl,
    ETag: etag,
  };

  if (acceptGz && compressible.has(ext) && stat.size > 512 && stat.size < 16 * 1024 * 1024) {
    const cacheKey = `${file}:${stat.mtimeMs}`;
    let buf = gzCache.get(cacheKey);
    if (!buf) {
      buf = zlib.gzipSync(fs.readFileSync(file), { level: 6 });
      gzCache.set(cacheKey, buf);
    }
    headers["Content-Encoding"] = "gzip";
    headers["Content-Length"] = buf.length;
    headers["Vary"] = "Accept-Encoding";
    res.writeHead(200, headers);
    return res.end(buf);
  }

  headers["Content-Length"] = stat.size;
  res.writeHead(200, headers);
  fs.createReadStream(file).pipe(res);
});
server.listen(port, "127.0.0.1", () => console.log(`Serving ${root} on http://127.0.0.1:${port}`));
NODE
  PIDS+=($!)
}

ensure_admin_build() {
  if [[ "$REBUILD" -eq 1 || ! -f "$ROOT/Admin/dist/index.html" ]]; then
    echo "  [*] Đang build Admin Web (release)..."
    (cd "$ROOT/Admin" && npm run build >>"$LOG_DIR/admin-build.log" 2>&1)
  fi
}

ensure_flutter_web_build() {
  local app_dir="$1" label="$2"
  if [[ "$REBUILD" -eq 1 || ! -f "$app_dir/build/web/index.html" ]]; then
    echo "  [*] Đang build $label (Flutter Web release, nhúng CanvasKit local)..."
    (cd "$app_dir" && flutter build web --release --no-web-resources-cdn >>"$LOG_DIR/flutter-build.log" 2>&1)
  fi
}

echo "========================================================"
MODE_LABEL="$([[ "$DEV_MODE" -eq 1 ]] && echo "DEV" || echo "FAST RELEASE")"
echo "  KHỞI ĐỘNG TRỌN BỘ GUGUGAGA (${MODE^^} · $MODE_LABEL)"
echo "========================================================"

# 1. AI Service (8000)
if http_ok "http://127.0.0.1:$AI_PORT/health"; then
  echo "[1/5] AI Service đã chạy sẵn -> http://127.0.0.1:$AI_PORT/health (dùng lại)"
else
  AI_PYTHON="$ROOT/AI_Service/.venv/bin/python"
  [[ -x "$AI_PYTHON" ]] || { echo "[LỖI] Không thấy $AI_PYTHON"; exit 1; }
  echo "[1/5] Bật AI Service (cổng $AI_PORT)..."
  setsid bash -c "cd '$ROOT/AI_Service' && exec '$AI_PYTHON' app.py" >"$LOG_DIR/ai.log" 2>&1 &
  PIDS+=($!)
fi

# 2. Backend (5000) + Database
if http_ok "http://127.0.0.1:$API_PORT/health"; then
  echo "[2/5] Backend đã chạy sẵn -> http://127.0.0.1:$API_PORT/health (dùng lại)"
else
  if [[ "$MODE" == "emulator" ]]; then
    if ! port_in_use "$EMU_PORT"; then
      find_java || { echo "[LỖI] Cần Java (JDK) 21+ để chạy Firestore Emulator."; exit 1; }
      cat > "$DATA/firebase.json" <<EOF
{ "emulators": { "firestore": { "host": "127.0.0.1", "port": $EMU_PORT }, "ui": { "enabled": false } } }
EOF
      IMPORT_ARGS=()
      [[ -f "$DATA/firestore/firebase-export-metadata.json" ]] && IMPORT_ARGS=(--import firestore)
      echo "[2/5] Bật Firestore Emulator (cổng $EMU_PORT)..."
      : > "$LOG_DIR/emulator.log"
      setsid bash -c "cd '$DATA' && exec npx -y firebase-tools@13 emulators:start --only firestore --project '$PROJECT_ID' ${IMPORT_ARGS[*]-}" >"$LOG_DIR/emulator.log" 2>&1 &
      PIDS+=($!)
      STARTED_EMU=1
      for _ in $(seq 1 180); do
        grep -q "All emulators ready" "$LOG_DIR/emulator.log" 2>/dev/null && break
        if grep -q "Error:" "$LOG_DIR/emulator.log" 2>/dev/null; then
          tail -n 20 "$LOG_DIR/emulator.log"
          exit 1
        fi
        sleep 1
      done
      if [[ ${#IMPORT_ARGS[@]} -eq 0 ]]; then
        echo "  Nạp dữ liệu mẫu vào Firestore Emulator..."
        (cd "$ROOT/Backend" && FIRESTORE_EMULATOR_HOST="127.0.0.1:$EMU_PORT" FIREBASE_PROJECT_ID="$PROJECT_ID" node seed-firestore.js >"$LOG_DIR/seed.log" 2>&1)
      fi
    fi
    echo "      Bật Backend nối Emulator (cổng $API_PORT)..."
    setsid bash -c "cd '$ROOT/Backend' && FIRESTORE_EMULATOR_HOST='127.0.0.1:$EMU_PORT' FIREBASE_PROJECT_ID='$PROJECT_ID' PORT='$API_PORT' exec node src/server.js" >"$LOG_DIR/backend.log" 2>&1 &
    PIDS+=($!)
  else
    [[ -f "$ROOT/Backend/serviceAccountKey.json" ]] || { echo "[LỖI] Thiếu Backend/serviceAccountKey.json để chạy --real-db"; exit 1; }
    echo "[2/5] Bật Backend nối Firestore THẬT guga-27d3f (cổng $API_PORT)..."
    setsid bash -c "cd '$ROOT/Backend' && PORT='$API_PORT' exec npm start" >"$LOG_DIR/backend-real.log" 2>&1 &
    PIDS+=($!)
  fi
fi

# 3. Admin Dashboard (5173)
if http_ok "http://127.0.0.1:$ADMIN_PORT/"; then
  echo "[3/5] Admin Dashboard đã chạy sẵn -> http://localhost:$ADMIN_PORT (dùng lại)"
elif [[ "$DEV_MODE" -eq 1 ]]; then
  echo "[3/5] Bật Admin Dashboard dev (cổng $ADMIN_PORT)..."
  setsid bash -c "cd '$ROOT/Admin' && exec npm run dev -- --host 127.0.0.1 --port '$ADMIN_PORT'" >"$LOG_DIR/admin-dev.log" 2>&1 &
  PIDS+=($!)
else
  ensure_admin_build
  echo "[3/5] Bật Admin Dashboard release + gzip (cổng $ADMIN_PORT)..."
  start_static_server "$ROOT/Admin/dist" "$ADMIN_PORT" "$LOG_DIR/admin-static.log"
fi

# 4. App Khách hàng (3001)
if http_ok "http://127.0.0.1:$CUSTOMER_PORT/"; then
  echo "[4/5] App Khách hàng đã chạy sẵn -> http://localhost:$CUSTOMER_PORT (dùng lại)"
elif [[ "$DEV_MODE" -eq 1 ]]; then
  command -v flutter >/dev/null 2>&1 || { echo "[LỖI] Chưa cài flutter trên PATH."; exit 1; }
  [[ -f "$ROOT/gugugaga/.env" ]] || touch "$ROOT/gugugaga/.env"
  echo "[4/5] Bật App Khách hàng dev (cổng $CUSTOMER_PORT)..."
  setsid bash -c "cd '$ROOT/gugugaga' && exec bash -c 'tail -f /dev/null | flutter run -d web-server --web-hostname 127.0.0.1 --web-port $CUSTOMER_PORT'" >"$LOG_DIR/customer.log" 2>&1 &
  PIDS+=($!)
else
  command -v flutter >/dev/null 2>&1 || { echo "[LỖI] Chưa cài flutter trên PATH."; exit 1; }
  [[ -f "$ROOT/gugugaga/.env" ]] || touch "$ROOT/gugugaga/.env"
  ensure_flutter_web_build "$ROOT/gugugaga" "App Khách hàng"
  echo "[4/5] Bật App Khách hàng release + gzip (cổng $CUSTOMER_PORT)..."
  start_static_server "$ROOT/gugugaga/build/web" "$CUSTOMER_PORT" "$LOG_DIR/customer-static.log"
fi

# 5. App Tài xế (3002)
if http_ok "http://127.0.0.1:$SHIPPER_PORT/"; then
  echo "[5/5] App Tài xế đã chạy sẵn -> http://localhost:$SHIPPER_PORT (dùng lại)"
elif [[ "$DEV_MODE" -eq 1 ]]; then
  [[ -f "$ROOT/gugugaga shipper/.env" ]] || touch "$ROOT/gugugaga shipper/.env"
  echo "[5/5] Bật App Tài xế dev (cổng $SHIPPER_PORT)..."
  setsid bash -c "cd '$ROOT/gugugaga shipper' && exec bash -c 'tail -f /dev/null | flutter run -d web-server --web-hostname 127.0.0.1 --web-port $SHIPPER_PORT'" >"$LOG_DIR/shipper.log" 2>&1 &
  PIDS+=($!)
else
  [[ -f "$ROOT/gugugaga shipper/.env" ]] || touch "$ROOT/gugugaga shipper/.env"
  ensure_flutter_web_build "$ROOT/gugugaga shipper" "App Tài xế"
  echo "[5/5] Bật App Tài xế release + gzip (cổng $SHIPPER_PORT)..."
  start_static_server "$ROOT/gugugaga shipper/build/web" "$SHIPPER_PORT" "$LOG_DIR/shipper-static.log"
fi

# Tunnel (tuỳ chọn)
TUNNEL_URL=""
if [[ "$WANT_TUNNEL" -eq 1 ]]; then
  if command -v cloudflared >/dev/null 2>&1; then
    echo "[+] Tạo link HTTPS công khai (Cloudflare Quick Tunnel)..."
    : > "$LOG_DIR/tunnel.log"
    setsid cloudflared tunnel --no-autoupdate --url "http://127.0.0.1:$API_PORT" >"$LOG_DIR/tunnel.log" 2>&1 &
    PIDS+=($!)
    for _ in $(seq 1 60); do
      TUNNEL_URL="$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$LOG_DIR/tunnel.log" | head -1 || true)"
      [[ -n "$TUNNEL_URL" ]] && break
      sleep 1
    done
    [[ -n "$TUNNEL_URL" ]] && echo "$TUNNEL_URL" > "$DATA/current-url.txt"
  else
    echo "[CẢNH BÁO] Chưa cài cloudflared nên bỏ qua --tunnel."
  fi
fi

echo ""
echo "Đang chờ các dịch vụ sẵn sàng..."
wait_http "AI Service    " "http://127.0.0.1:$AI_PORT/health" 60
wait_http "Backend       " "http://127.0.0.1:$API_PORT/health" 60
wait_http "Admin Web     " "http://127.0.0.1:$ADMIN_PORT/" 60
wait_http "App Khách hàng" "http://127.0.0.1:$CUSTOMER_PORT/" 180
wait_http "App Tài xế    " "http://127.0.0.1:$SHIPPER_PORT/" 180

if [[ "$OPEN_BROWSER" -eq 1 ]] && command -v xdg-open >/dev/null 2>&1 && [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
  xdg-open "http://localhost:$ADMIN_PORT" >/dev/null 2>&1 || true
  xdg-open "http://localhost:$CUSTOMER_PORT" >/dev/null 2>&1 || true
  xdg-open "http://localhost:$SHIPPER_PORT" >/dev/null 2>&1 || true
fi

echo ""
echo "==================== CẢ 3 ĐÃ CHẠY ===================="
echo "  1. Admin Dashboard : http://localhost:$ADMIN_PORT"
echo "  2. App Khách hàng  : http://localhost:$CUSTOMER_PORT"
echo "  3. App Tài xế      : http://localhost:$SHIPPER_PORT"
echo "  ----------------------------------------------------"
echo "  Backend API        : http://localhost:$API_PORT/health"
echo "  AI Service (30 món): http://localhost:$AI_PORT/health"
[[ -n "$TUNNEL_URL" ]] && echo "  Tunnel URL         : $TUNNEL_URL"
if [[ "$MODE" == "emulator" ]]; then
  echo "  Tài khoản mẫu (pass: 123456):"
  echo "    Admin : 0900000000  |  Khách : 0912345671  |  Tài xế : 0911111111"
  echo "  Thẻ test mô phỏng: 4111 1111 1111 1111 | 12/30 | CVV 123 | OTP 123456"
else
  echo "  Database           : Firestore THẬT (guga-27d3f)"
fi
echo "  Chế độ web         : $MODE_LABEL (cập nhật code mới thì chạy ./start.sh --rebuild)"
echo "  Log chi tiết       : .data/logs/"
if [[ ${#PIDS[@]} -eq 0 ]]; then
  echo "  (Tất cả dịch vụ đã chạy sẵn từ trước.)"
  echo "======================================================"
  exit 0
fi
echo "  Nhấn Ctrl+C để tắt sạch các dịch vụ do script này bật."
echo "======================================================"

wait -n "${PIDS[@]}" || true
