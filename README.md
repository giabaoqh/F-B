# GuGuGaGa: Full Stack Food Ordering & Delivery Application Documentation

**GuGuGaGa** is a multi-platform F&B ordering, delivery dispatch, and management system built with **Flutter** (Customer & Shipper mobile/web apps), **React + Vite** (Admin web dashboard), **Node.js + Express + Firebase Firestore** (backend REST API), and **Flask + PyTorch MobileNetV2 + Gemini AI** (dish recognition, receipt OCR, and AI assistant).

> Đồ án môn **Quản trị Dự án Phần mềm** (VKU) — GVHD: TS. Nguyễn Thanh Tuấn.  
> Kế thừa từ Đồ án chuyên ngành 1 theo **Pathway 1** (xem [docs/00_Project_History.md](docs/00_Project_History.md)).

| Thành viên | GitHub | Vai trò |
|---|---|---|
| Nguyễn Gia Bảo | [@giabaoqh](https://github.com/giabaoqh) | Backend, AI & DevOps (Node.js, PyTorch, Deployment) |
| Nguyễn Bảo Quang Minh | [@MinhELY1402](https://github.com/MinhELY1402) | Frontend & Mobile (Flutter, React) |

---

## Project Structure

```text
├── Admin/                # React 19 + Vite 7 Admin Dashboard (:5173)
├── AI_Service/           # Flask + PyTorch MobileNetV2 30-dish classifier (:8000)
├── Backend/              # Node.js + Express + Firebase Firestore API (:5000)
├── gugugaga/             # Flutter Customer App — Android APK & Web (:3001)
├── gugugaga shipper/     # Flutter Shipper App — Android APK & Web (:3002)
├── design-system/        # UI/UX design tokens (MASTER.md)
├── docs/
│   ├── guides/           # Hướng dẫn chạy & tài khoản demo (TAI_KHOAN_DEMO.md, HUONG_DAN.md)
│   ├── management/       # Project Charter, WBS
│   ├── specs/            # SPEC, mô tả chức năng giao diện, thông số AI
│   └── word/             # Bản Word xuất từ tài liệu Markdown
├── scripts/              # Script demo, tunnel watchdog & check_health.ps1
├── tools/                # Công cụ xuất Word & slide
├── tasks/                # Kế hoạch & checklist tác vụ
├── start.sh              # Chạy toàn bộ hệ thống 1 lệnh (Linux)
├── start.js / start.bat  # Chạy demo đa nền tảng / Windows
└── README.md
```

---

## Features

### 1. Customer App (`gugugaga/` — Android & Web)
- Browse 30 Vietnamese dishes by category, search dishes, view combos, product details, and reviews.
- Add products/combos to cart scoped by **branch** (5 Da Nang branches seeded for demo) and manage favorites.
- Checkout with **Cash on Delivery (COD)** or **local EMVCo VietQR bank transfer** (`qr_flutter`, CRC16-CCITT, auto-polling payment status); test payment simulator supported when `PAYMENT_SIMULATOR=1`.
- **Order Tracking (Google Maps-style):** live route polyline with white halo (Mapbox Driving → OSRM → Haversine estimate fallback), branch/shipper/customer markers, remaining distance (`km`/`m`) & ETA, 4-step order progress stepper, auto-refresh every 10s.
- **AI Features:**
  - **AI Dish Recognition:** pick/capture a food photo → Flask PyTorch MobileNetV2 classifies 30 Vietnamese dishes (with Gemini Vision fallback) and returns matching menu items.
  - **AI Chatbot Assistant:** Gemini-powered food advisor with automatic multi-model fallback (`gemini-3.5-flash-lite` → `gemini-3.1-flash-lite` → `gemini-3-flash-preview` → `gemini-flash-lite-latest`), markdown responses, and add-to-cart suggestion cards.
- Account management: registration, phone/password login, Google Sign-In (Android Firebase project `guga-27d3f`), profile editing, order history, order cancellation (while `PENDING`), payment method switching, notifications, and reviews.
- Runtime server switcher (`ServerGate`) for connecting a physical phone to a Cloudflare Quick Tunnel URL.

### 2. Shipper App (`gugugaga shipper/` — Android & Web)
- Branch-scoped order feed: shippers only see `ACCEPTED` unassigned orders belonging to their assigned branch (auto-refresh every 10s).
- Accept orders, view delivery route & distance/ETA (`flutter_map` + Mapbox/OSRM), compass heading, and push live GPS updates (`POST /api/shipper/location`).
- **Indoor Demo GPS Simulation:** built-in *"Mô phỏng di chuyển (Demo trong phòng)"* button steps smoothly along the delivery route every 2s so customer tracking animates live during classroom presentations.
- **AI Receipt Scan:** capture receipt/transfer screenshot (`POST /api/ai/scan-receipt`) to cross-check order ID, amount, and payment status via Gemini Vision.
- Mark orders delivered/cancelled and manage/hide delivery history.

### 3. Admin Panel (`Admin/` — Web)
- Dashboard KPIs (total users, orders, products, revenue by day/week/month/year) with 10s auto-refresh.
- **Order Management:** status filter tabs, unpaid online order guard (`HTTP 409`), direct **Xác nhận** and **Gán tài xế** actions, 10s live auto-refresh + manual refresh button.
- Full CRUD for **Products**, **Combos**, **Categories**, **Drivers** (with customer review viewer), **Branches** (interactive Mapbox coordinate picker defaulting to Da Nang), and **Users** (synced with real branches API).
- Light/Dark mode toggle, accessible keyboard focus rings, reduced-motion support, and local browser settings persistence.

### 4. AI Service (`AI_Service/`)
- Custom PyTorch **MobileNetV2** classifier trained on 30 Vietnamese food classes (`GET /health`, `POST /predict`).
- Dataset audit (`audit_dataset.py`) and clean test-split evaluation (`evaluate.py` → `models/eval_report.json`).

---

## Architecture

```
 Flutter Customer App ─┐                       ┌─ Firebase Firestore / Emulator
 Flutter Shipper App  ─┼─► Backend (Express) ──┼─ Cloudinary (images)
 Admin Web (React)    ─┘        │              ├─ VietQR / Casso (payments)
                                │              └─ Gemini API (chat, OCR, fallback vision)
                                └─► AI Service (Flask + PyTorch MobileNetV2)
```

---

## Technology Stack

### Frontend Libraries

**Customer & Shipper Apps (Flutter 3.50.4 / Dart 3.14.4)**
- `provider` (state management — Customer app)
- `http` (REST API client)
- `flutter_map` & `latlong2` (interactive maps & polylines, Mapbox/OpenStreetMap)
- `geolocator` & `flutter_compass` (GPS tracking & heading)
- `image_picker` (camera/gallery for AI recognition & receipt scan)
- `qr_flutter` (local EMVCo VietQR generation)
- `flutter_markdown` (AI chat rendering)
- `firebase_core`, `firebase_auth`, `google_sign_in` (Customer Google Sign-In)
- `flutter_dotenv` & `shared_preferences` (runtime config & session persistence)

**Admin Web (`Admin/` — React 19 + Vite 7)**
- `react`, `react-router-dom`, `zustand`, `@tanstack/react-query`, `axios`
- `tailwindcss`, `@radix-ui/*` (accessible dialogs, tabs, dropdowns, avatars)
- `lucide-react` (vector icons), `react-hot-toast` (notifications)
- `react-map-gl` & `mapbox-gl` (branch coordinate picker)

### Backend Libraries (`Backend/` — Node.js 20+ / Express 4)
- `express`, `cors`, `cookie-parser`, `dotenv`
- `firebase-admin` (Cloud Firestore & Emulator)
- `jsonwebtoken`, `bcryptjs` / `bcrypt` (JWT 3-role auth: Customer, Driver, Admin)
- `multer` & `cloudinary` (image upload & cloud media storage)
- `axios` & `form-data` (AI Service proxy & external APIs)
- `@google/generative-ai` (Gemini Vision & receipt OCR)

### AI Service (`AI_Service/` — Python 3.12+)
- `flask`, `torch`, `torchvision` (MobileNetV2, CUDA supported), `pillow`, `numpy`

---

## Testing Instructions

### 1. Quick Web Testing (Desktop Browser)
Run `./start.sh` from the project root and open:
- **Admin Dashboard:** `http://localhost:5173`
- **Customer App (Web):** `http://localhost:3001`
- **Shipper App (Web):** `http://localhost:3002`

### 2. For Android Users (Physical Phone Demo APK)
> Note: This project uses **Flutter** (not React Native / Expo Go), so testing on Android uses standalone **`.apk`** files rather than an Expo Go QR code.

1. Locate or build the release APKs (generated locally, ignored by Git):
   - **Customer:** `gugugaga/build/app/outputs/flutter-apk/app-release.apk`
   - **Shipper:** `gugugaga shipper/build/app/outputs/flutter-apk/app-release.apk`
   - Prebuilt beta releases (upstream): [v1.1.0-beta Releases](https://github.com/MinhELY1402/GuGuGaGa-F-B/releases/tag/v1.1.0-beta)
2. Copy the `.apk` files to your Android phone (Android 7.0+ / API 24+) and install (*enable "Install unknown apps"* if prompted).
3. On your computer, expose the local backend over HTTPS via Cloudflare Quick Tunnel:
   ```bash
   ./start.sh --tunnel
   ```
   Copy the printed URL (e.g., `https://xxxx.trycloudflare.com`).
4. Open the app on your phone: the **Địa chỉ server** (`ServerGate`) dialog opens automatically if the default emulator URL (`10.0.2.2:5000`) is unreachable. Paste the HTTPS tunnel URL and tap **Lưu**.
   - To change the URL later, **long-press `"GuGuGaGa"`** on the Login screen (or tap the server settings button).

### 3. For iOS Users
- Building signed `.ipa` binaries requires macOS and Xcode (this development environment runs Linux, so no iOS binary or Expo Go QR is included).
- On iOS devices, test via **Safari** using the Flutter Web builds served through a tunnel, or open `gugugaga/` / `gugugaga shipper/` in Xcode on a Mac and run `flutter build ios`.

> **Note:** When using `./start.sh --tunnel` (Cloudflare Quick Tunnel), the `*.trycloudflare.com` URL changes each time the tunnel restarts. If the server was just started, wait a few seconds for the Firestore Emulator and Backend `/health` check to return `200`. For a persistent HTTPS URL, see [Tailscale Funnel](#tailscale-funnel-optional-fixed-https-url) below.

---

## Backend & Frontend Setup

### Environment Variables

> **Security:** Never commit `.env` files or `Backend/serviceAccountKey.json`. Place secret keys **only** in `Backend/.env`.

#### `Backend/.env` (copy from `Backend/.env.example`)
- `PORT` (default `5000`)
- `NODE_ENV` (`development` / `production`)
- `JWT_SECRET`
- `FIREBASE_SERVICE_ACCOUNT_PATH` (e.g., `./serviceAccountKey.json` — required only for real Firestore; not needed with Firestore Emulator)
- `FIREBASE_AUTH_PROJECT_ID` (e.g., `guga-27d3f`)
- `CLOUD_NAME`, `CLOUD_KEY`, `CLOUD_SECRET` (Cloudinary media uploads)
- `API_KEY` (OpenCage Geocoding API)
- `GEMINI_API_KEY`, `GEMINI_CHAT_MODEL`, `GEMINI_VISION_MODEL` (Google Gemini AI; default `gemini-3.5-flash-lite`)
- `AI_SERVICE_URL` (e.g., `http://127.0.0.1:8000` for local PyTorch classifier)
- `BANK_ID`, `BANK_ACCOUNT_NO`, `BANK_ACCOUNT_NAME` (VietQR bank info)
- `CASSO_API_KEY`, `CASSO_SECURE_TOKEN` (optional — automatic bank transfer reconciliation)
- `MOMO_PARTNER_CODE`, `MOMO_ACCESS_KEY`, `MOMO_SECRET_KEY` (optional — MoMo sandbox)
- `PAYMENT_SIMULATOR` (`1` enables demo payment simulation, `0` disables for production)
- `AUTO_ACCEPT_DEMO`, `ORDER_PAY_TIMEOUT_MIN`

#### `Admin/.env`
- `VITE_API_URL` (default `http://localhost:5000/api`)
- `VITE_MAPBOX_TOKEN` (public `pk.*` Mapbox token for branch coordinate picker)

#### `gugugaga/.env` and `gugugaga shipper/.env`
- `BASE_URL` (emulator: `http://10.0.2.2:5000/api`; physical device on same LAN: `http://<YOUR_IPV4>:5000/api`; or paste tunnel URL in `ServerGate` at runtime)
- `MAPBOX_ACCESS_TOKEN` (public `pk.*` token only; leave empty to fall back to OpenStreetMap tiles)

> **Note:** On a physical phone on the same Wi-Fi without `--tunnel`, use your computer's **IPv4 address** instead of `localhost` (find it via `ip a` on Linux/macOS or `ipconfig` on Windows), e.g., `http://192.168.1.56:5000/api`.

---

## Starting the Project

### Option A: One-Command Launcher (Recommended — Linux)
```bash
./start.sh             # Start AI Service, Firestore Emulator, Backend, Admin & both Flutter Web apps (fast release + gzip)
./start.sh --tunnel    # Same as above + Cloudflare Quick Tunnel HTTPS link for physical phones
./start.sh --rebuild   # Rebuild Admin + both Flutter Web release bundles before starting
./start.sh --real-db   # Connect Backend to real Firestore (requires Backend/serviceAccountKey.json)
./start.sh --dev       # Hot-reload dev mode (vite + flutter run)
```
Press `Ctrl+C` to stop cleanly and automatically export Firestore Emulator data to `.data/firestore/`.

### Option B: Manual Per-Service Setup

#### Starting the Backend
```bash
cd Backend
cp .env.example .env
npm install
npm run seed          # optional: seed demo data into Firestore
npm run dev           # http://localhost:5000
```

#### Starting the AI Service
```bash
cd AI_Service
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python app.py         # http://localhost:8000 (falls back to ImageNet if models/food_classifier.pth is absent)
```

#### Starting the Admin Web Dashboard
```bash
cd Admin
npm install
npm run dev           # http://localhost:5173
```

#### Starting the Flutter Frontends
```bash
cd gugugaga           # or "gugugaga shipper"
flutter pub get
flutter run           # or: flutter build apk --release
```

---

## API Documentation (Postman / REST)

There is no hosted Postman public URL published yet. To explore the API in **Postman**, create an environment variable:
- `baseUrl` = `http://localhost:5000/api` (or your `https://xxxx.trycloudflare.com/api` tunnel URL)
- `token` = JWT returned from the login endpoints (sent as header `Authorization: Bearer {{token}}`)

| Group | Method & Path | Auth | Description |
|---|---|---|---|
| **Health** | `GET /health` | Public | Backend health check |
| **Public** | `GET /branches`, `GET /products`, `GET /combos`, `GET /categories` | Public | Catalog & Da Nang branches |
| **User Auth** | `POST /user/auth/sign-in`, `sign-up`, `google`, `GET /me`, `PUT /profile` | Public / User JWT | Customer auth & profile |
| **Cart** | `GET /user/carts`, `POST /user/carts/add` | User JWT | Branch-scoped shopping cart |
| **Orders** | `POST /user/orders/create`, `GET /user/orders`, `GET /user/orders/:id`, `POST /user/orders/:id/cancel` | User JWT | Create, list, track, cancel orders |
| **Payment** | `GET /user/orders/payment-config`, `GET /user/orders/:id/check-payment`, `PATCH /user/orders/:id/payment-method` | User JWT | VietQR config, polling & payment switch |
| **Reviews & Notifs** | `POST /user/orders/:id/reviews`, `GET /user/notifications` | User JWT | Order reviews & notifications |
| **Shipper** | `POST /shipper/auth/login`, `GET /shipper/orders/available`, `POST /shipper/orders/:id/accept`, `PATCH /shipper/orders/:id/status`, `POST /shipper/location` | Driver JWT | Dispatch, delivery status & live GPS |
| **Admin** | `POST /admin/auth/sign-in`, `GET /admin/dashboard`, CRUD `/admin/{orders,products,combos,categories,branches,drivers,users}`, `PATCH /admin/orders/:id/status` | Admin JWT | Full back-office management |
| **AI** | `POST /api/ai/chat`, `POST /api/ai/recognize-food`, `POST /api/ai/scan-receipt` | Public | Chatbot, 30-dish photo recognition, receipt OCR |

---

## User Manual

### 1. Backend & Database Setup
- **Emulator mode (default via `./start.sh`):** Requires Node 20+ and JDK 21+. No Firebase service account needed; data persists locally under `.data/firestore/`.
- **Real Firestore mode (`./start.sh --real-db`):** Place your Firebase Admin SDK JSON at `Backend/serviceAccountKey.json` and set `FIREBASE_SERVICE_ACCOUNT_PATH=./serviceAccountKey.json` in `Backend/.env`.
- Run `npm run seed` inside `Backend/` to reset and seed 30 dishes, 5 Da Nang branches, 5 customers, 8 drivers, and 1 admin account.

### 2. Frontend Demo Accounts & Workflow
Full list of accounts, phone numbers, branch assignments, and branch addresses is documented in **[docs/guides/TAI_KHOAN_DEMO.md](docs/guides/TAI_KHOAN_DEMO.md)**.

| Role | Entry | Demo Phone | Password |
|---|---|---|---|
| **Admin** | `http://localhost:5173` | `0900000000` | `123456` |
| **Customer** | `http://localhost:3001` / Customer APK | `0912345671` – `0912345675` | `123456` |
| **Shipper** | `http://localhost:3002` / Shipper APK | `0911111111` – `0911111118` | `123456` |

**Standard End-to-End Demo Flow:**
1. **Customer** picks a Da Nang branch (e.g., *Chi nhánh Hải Châu*), adds a dish (or uses **AI nhận diện món** / **Trợ lý AI**), checks out with `COD` or `VietQR`.
2. **Admin** (`http://localhost:5173/orders`, auto-refreshes every 10s) clicks **Xác nhận** (unpaid online orders are blocked with `HTTP 409` until paid).
3. **Shipper** assigned to the same branch (e.g., `0911111115` for *Hải Châu*) sees the order, accepts it, and optionally taps **Mô phỏng di chuyển (Demo trong phòng)** to animate GPS along the route.
4. **Customer** opens **Đơn hàng → Theo dõi đơn** to see the Google Maps-style polyline, live moving shipper pin, remaining km, and ETA.
5. **Shipper** marks the order **Đã giao**; **Admin** KPIs update automatically within 10s.

**Test Payment Card (Simulator — when `PAYMENT_SIMULATOR=1`):**
- Approved: `4111 1111 1111 1111` · Expiry `12/30` · CVV `123` · OTP `123456`
- Declined: `4000 0000 0000 0002`

**Google Sign-In (Android):** Uses Firebase project `guga-27d3f`. When signing an APK with a different machine's debug or release keystore, add that keystore's **SHA-1** fingerprint under Firebase Console → Project settings → `com.example.GuGuGaGa`.

---

## Testing & CI

```bash
cd Backend && npm test                                     # 81 unit & API tests
cd Admin && npm run lint && npm run build                  # ESLint + Vite production build
cd gugugaga && flutter analyze && flutter test             # 11 widget/unit tests
cd "gugugaga shipper" && flutter analyze && flutter test   # 1 widget test
```

GitHub Actions ([.github/workflows/ci.yml](.github/workflows/ci.yml)) checks Backend, Admin, and both Flutter apps on PRs to `develop`/`main`.

---

## Tailscale Funnel (Optional Fixed HTTPS URL)

For a fixed `https://<machine>.<tailnet>.ts.net` URL instead of ephemeral Cloudflare Quick Tunnel links:
1. Install and sign in to Tailscale: `sudo systemctl enable --now tailscaled && sudo tailscale up`
2. Enable Funnel in Tailscale admin console and run `sudo tailscale set --operator=$USER`
3. Install services: `bash scripts/install-demo-services.sh`
4. Read the public URL from `.demo-data/current-url.txt` and verify `<url>/health`.

---

## Project Management Documentation

| Tài liệu | Nội dung |
|---|---|
| [docs/guides/TAI_KHOAN_DEMO.md](docs/guides/TAI_KHOAN_DEMO.md) | Tài khoản đăng nhập demo (Admin, Khách, Shipper) & 5 chi nhánh Đà Nẵng |
| [docs/guides/HUONG_DAN.md](docs/guides/HUONG_DAN.md) | Hướng dẫn chạy server demo nhanh |
| [docs/specs/SPEC.md](docs/specs/SPEC.md) | Đặc tả kỹ thuật hệ thống |
| [docs/specs/chuc_nang_giao_dien.md](docs/specs/chuc_nang_giao_dien.md) | Mô tả chức năng các màn hình |
| [docs/specs/vi_tri_thong_so_ai.md](docs/specs/vi_tri_thong_so_ai.md) | Vị trí cấu hình & thông số AI |
| [AI_Service/README.md](AI_Service/README.md) | Hướng dẫn kiểm tra dữ liệu và đánh giá AI |
| [docs/management/Project-Charter.md](docs/management/Project-Charter.md) | Điều lệ dự án |
| [docs/management/WBS_Project_Management.md](docs/management/WBS_Project_Management.md), [docs/03](docs/03_WBS_and_WBS_Dictionary.md) | WBS, MoSCoW, RACI, PERT/CPM, Gantt |
| [docs/00_Project_History.md](docs/00_Project_History.md) | Lịch sử dự án |
| [docs/01_Final_Technical_Report.md](docs/01_Final_Technical_Report.md) | Báo cáo tổng kết |
| [docs/02_Project_Management_Plan.md](docs/02_Project_Management_Plan.md) | Kế hoạch quản lý dự án |
| [docs/04](docs/04_Risk_Register_Evolution.md) | Sổ đăng ký rủi ro |
| [docs/05](docs/05_Sprint_Retrospectives.md) | Biên bản sprint / retro |
| [docs/06](docs/06_Scope_Change_Control_Record.md) | Kiểm soát thay đổi CR-01 / CR-02 |
| [docs/07](docs/07_Stakeholder_Acceptance_Signoff.md) | Kịch bản & biên bản UAT |
| [docs/08](docs/08_Presentation_Slide_Deck.md), [docs/GuGuGaGa_Slide_Bao_Ve.pptx](docs/GuGuGaGa_Slide_Bao_Ve.pptx) | Slide bảo vệ |
| [docs/Major_Assignment_SPM_GuGuGaGa_v2.docx](docs/Major_Assignment_SPM_GuGuGaGa_v2.docx) | Báo cáo Major Assignment theo mẫu VKU |
| [docs/09](docs/09_Evidence_Package_Checklist.md) | Gói bằng chứng kiểm toán |
