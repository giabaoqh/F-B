# GuGuGaGa — Tài liệu hệ thống đặt món & giao hàng tích hợp AI

**GuGuGaGa** là hệ thống đặt món ăn, điều phối giao hàng và quản trị F&B đa nền tảng, xây dựng bằng **Flutter** (app Khách hàng & app Tài xế trên Android/Web), **React + Vite** (trang quản trị Admin Web), **Node.js + Express + Firebase Firestore** (REST API backend), và **Flask + PyTorch MobileNetV2 + Gemini AI** (nhận diện món ăn, quét biên lai, trợ lý AI).

> Đồ án môn **Phát triển ứng dụng di động đa nền tảng** (VKU) — GVHD: ThS. Ngô Lê Quân.

| Thành viên | GitHub | Vai trò |
|---|---|---|
| Nguyễn Gia Bảo | [@giabaoqh](https://github.com/giabaoqh) | Backend, AI & DevOps (Node.js, PyTorch, triển khai) |
| Nguyễn Bảo Quang Minh | [@MinhELY1402](https://github.com/MinhELY1402) | Frontend & Mobile (Flutter, React) |

---

## Cấu trúc dự án

```text
├── Admin/                # Trang quản trị React 19 + Vite 7 (:5173)
├── AI_Service/           # Dịch vụ AI Flask + PyTorch MobileNetV2 nhận diện 30 món (:8000)
├── Backend/              # REST API Node.js + Express + Firebase Firestore (:5000)
├── gugugaga/             # App Khách hàng Flutter — Android APK & Web (:3001)
├── gugugaga shipper/     # App Tài xế Flutter — Android APK & Web (:3002)
├── design-system/        # Bộ token thiết kế UI/UX (MASTER.md)
├── docs/
│   ├── guides/           # Hướng dẫn chạy & tài khoản demo (TAI_KHOAN_DEMO.md, HUONG_DAN.md)
│   ├── management/       # Điều lệ dự án, WBS
│   ├── specs/            # Đặc tả kỹ thuật, mô tả giao diện, thông số AI
│   └── word/             # Bản Word xuất từ tài liệu Markdown
├── scripts/              # Script chạy demo, watchdog tunnel & check_health.ps1
├── tools/                # Công cụ xuất Word & slide
├── tasks/                # Kế hoạch & checklist tác vụ
├── start.sh              # Khởi động toàn bộ hệ thống bằng 1 lệnh (Linux)
├── start.js / start.bat  # Khởi động demo đa nền tảng / Windows
└── README.md
```

---

## Tính năng chính

### 1. App Khách hàng (`gugugaga/` — Android & Web)
- Duyệt thực đơn **30 món ăn Việt Nam** theo danh mục, tìm kiếm món, xem combo, chi tiết món và đánh giá.
- Giỏ hàng tách riêng theo **chi nhánh** (đã tạo sẵn 5 chi nhánh tại Đà Nẵng) và danh sách món yêu thích.
- Thanh toán **Tiền mặt khi nhận hàng (COD)** hoặc **Chuyển khoản ngân hàng VietQR** tạo cục bộ bằng `qr_flutter` (chuẩn EMVCo + CRC16-CCITT, tự động kiểm tra trạng thái thanh toán); hỗ trợ cổng thẻ thử nghiệm khi bật `PAYMENT_SIMULATOR=1`.
- **Theo dõi đơn hàng kiểu Google Maps:** vẽ tuyến đường thực tế có viền trắng nổi bật (ưu tiên Mapbox Driving → OSRM → ước lượng đường thẳng), marker chi nhánh / shipper / khách, hiển thị khoảng cách còn lại (`km`/`m`) và thời gian dự kiến (ETA), thanh tiến trình 4 bước, tự làm mới mỗi 10 giây.
- **Tính năng AI:**
  - **Nhận diện món ăn bằng ảnh:** chụp hoặc chọn ảnh món → AI Service PyTorch MobileNetV2 phân loại 30 món Việt (tự fallback sang Gemini Vision nếu dịch vụ local lỗi) và gợi ý món khớp thực đơn.
  - **Trợ lý AI Chatbot:** tư vấn chọn món theo ngân sách/sở thích bằng Gemini với cơ chế tự chuyển model dự phòng (`gemini-3.5-flash-lite` → `gemini-3.1-flash-lite` → `gemini-3-flash-preview` → `gemini-flash-lite-latest`), hiển thị Markdown và thẻ thêm thẳng vào giỏ.
- Quản lý tài khoản: đăng ký, đăng nhập SĐT/mật khẩu, đăng nhập Google (Android, Firebase `guga-27d3f`), chỉnh sửa hồ sơ, lịch sử đơn, hủy đơn (khi còn `PENDING`), đổi phương thức thanh toán, thông báo và đánh giá đơn hàng.
- Hộp thoại **Địa chỉ server (`ServerGate`)**: đổi URL backend trực tiếp lúc chạy để điện thoại thật kết nối qua Cloudflare Quick Tunnel.

### 2. App Tài xế / Shipper (`gugugaga shipper/` — Android & Web)
- Nhận đơn **đúng theo chi nhánh phụ trách**: chỉ hiện các đơn `ACCEPTED` chưa có tài xế của chi nhánh đó (tự làm mới mỗi 10 giây).
- Xem lộ trình, khoảng cách/ETA trên bản đồ (`flutter_map` + Mapbox/OSRM), la bàn hướng đi và đẩy tọa độ GPS trực tiếp lên server (`POST /api/shipper/location`).
- **Mô phỏng di chuyển GPS (demo trong phòng học):** nút *"Mô phỏng di chuyển (Demo trong phòng)"* tự bước dọc tuyến đường mỗi 2 giây để minh họa icon shipper chạy và số km giảm theo thời gian thực trên app Khách.
- **Quét biên lai đối soát bằng AI:** chụp biên lai/ảnh chuyển khoản (`POST /api/ai/scan-receipt`) để kiểm tra mã đơn, số tiền và trạng thái thanh toán qua Gemini Vision.
- Cập nhật trạng thái giao hàng (`DELIVERED`/`CANCELLED`) và quản lý/ẩn lịch sử giao hàng.

### 3. Trang quản trị Admin (`Admin/` — Web)
- Dashboard KPI tổng quan (số người dùng, đơn hàng, món ăn, doanh thu theo ngày/tuần/tháng/năm), tự động cập nhật mỗi 10 giây.
- **Quản lý đơn hàng:** lọc theo tab trạng thái, chặn xác nhận đơn online chưa thanh toán (`HTTP 409`), nút **Xác nhận** và **Gán tài xế** trực tiếp, tự làm mới mỗi 10 giây kèm nút làm mới tay.
- Đầy đủ CRUD cho **Món ăn**, **Combo**, **Danh mục**, **Tài xế** (kèm xem đánh giá khách hàng), **Chi nhánh** (chọn tọa độ bản đồ Mapbox mặc định ở Đà Nẵng) và **Người dùng** (đồng bộ danh sách chi nhánh thật).
- Hỗ trợ giao diện Sáng/Tối, viền focus bàn phím (WCAG AA), tôn trọng `prefers-reduced-motion`, lưu cài đặt giao diện trên trình duyệt (`localStorage`).

### 4. Dịch vụ AI (`AI_Service/`)
- Mô hình PyTorch **MobileNetV2** tự huấn luyện trên 30 lớp món ăn Việt Nam (`GET /health`, `POST /predict`).
- Bộ script kiểm tra dataset (`audit_dataset.py`) và đánh giá trên tập test sạch (`evaluate.py` → `models/eval_report.json`).

---

## Kiến trúc hệ thống

```text
 App Khách hàng (Flutter) ─┐                        ┌─ Firebase Firestore / Emulator
 App Tài xế (Flutter)     ─┼─► Backend (Express) ───┼─ Cloudinary (lưu trữ ảnh)
 Admin Web (React)        ─┘         │              ├─ VietQR / Casso (thanh toán)
                                     │              └─ Gemini API (chat, OCR, fallback vision)
                                     └─► AI Service (Flask + PyTorch MobileNetV2)
```

---

## Công nghệ sử dụng

### Frontend
**App Khách hàng & App Tài xế (Flutter 3.50.4 / Dart 3.14.4)**
- `provider` (quản lý state — app Khách hàng)
- `http` (gọi REST API)
- `flutter_map`, `latlong2` (bản đồ & vẽ tuyến đường Mapbox / OpenStreetMap)
- `geolocator`, `flutter_compass` (GPS & la bàn)
- `image_picker` (chụp/chọn ảnh cho AI nhận diện & quét biên lai)
- `qr_flutter` (tạo mã VietQR cục bộ)
- `flutter_markdown` (hiển thị phản hồi Markdown từ AI)
- `firebase_core`, `firebase_auth`, `google_sign_in` (đăng nhập Google trên Android)
- `flutter_dotenv`, `shared_preferences` (cấu hình môi trường & lưu phiên)

**Trang quản trị Admin (`Admin/` — React 19 + Vite 7)**
- `react`, `react-router-dom`, `zustand`, `@tanstack/react-query`, `axios`
- `tailwindcss`, `@radix-ui/*` (dialog, tabs, dropdown, avatar chuẩn truy cập)
- `lucide-react` (icon vector), `react-hot-toast` (thông báo)
- `react-map-gl`, `mapbox-gl` (bản đồ chọn tọa độ chi nhánh)

### Backend (`Backend/` — Node.js 20+ / Express 4)
- `express`, `cors`, `cookie-parser`, `dotenv`
- `firebase-admin` (Cloud Firestore & Emulator)
- `jsonwebtoken`, `bcryptjs` / `bcrypt` (xác thực JWT 3 vai trò: Khách hàng, Tài xế, Admin)
- `multer`, `cloudinary` (upload & lưu trữ ảnh)
- `axios`, `form-data` (gọi AI Service & API ngoài)
- `@google/generative-ai` (Gemini Vision & quét biên lai)

### AI Service (`AI_Service/` — Python 3.12+)
- `flask`, `torch`, `torchvision` (MobileNetV2, hỗ trợ CUDA), `pillow`, `numpy`

---

## Hướng dẫn kiểm thử (Testing Instructions)

### 1. Chạy thử trên trình duyệt web (máy tính)
Chạy `./start.sh` tại thư mục gốc rồi mở 3 đường dẫn:
- **Admin Dashboard:** `http://localhost:5173`
- **App Khách hàng (Web):** `http://localhost:3001`
- **App Tài xế (Web):** `http://localhost:3002`

### 2. Dành cho điện thoại Android (file APK demo)
> Lưu ý: Dự án sử dụng **Flutter** (không phải React Native / Expo Go) nên không dùng mã QR Expo Go mà cài trực tiếp file **`.apk`**.

1. Lấy hoặc tự build 2 file APK release (được bỏ qua trong Git để tránh phình repo):
   - **Khách hàng:** `gugugaga/build/app/outputs/flutter-apk/app-release.apk`
   - **Tài xế:** `gugugaga shipper/build/app/outputs/flutter-apk/app-release.apk`
2. Chép 2 file `.apk` vào điện thoại Android (Android 7.0+ / API 24+) và bấm cài *(bật **Cho phép cài đặt từ nguồn không xác định** nếu máy hỏi)*.
3. Trên máy tính, bật server kèm link HTTPS công khai qua Cloudflare Quick Tunnel:
   ```bash
   ./start.sh --tunnel
   ```
   Copy đường dẫn HTTPS in ra trên terminal (ví dụ: `https://xxxx.trycloudflare.com`).
4. Mở app trên điện thoại — do địa chỉ mặc định là `10.0.2.2:5000` (máy ảo), hộp thoại **Địa chỉ server** (`ServerGate`) sẽ tự hiện. Dán đúng link `https://xxxx.trycloudflare.com` rồi bấm **Lưu**.
   - Muốn đổi lại URL sau này: **nhấn giữ chữ `"GuGuGaGa"`** ở màn hình đăng nhập.

### 3. Dành cho thiết bị iOS
- Môi trường phát triển hiện tại chạy trên Linux (không có macOS/Xcode) nên chưa xuất bản file `.ipa` hay mã QR Expo Go.
- Trên iOS có thể kiểm thử qua **Safari** bằng bản Flutter Web chạy qua tunnel, hoặc mở thư mục `gugugaga/` và `gugugaga shipper/` bằng Xcode trên máy Mac rồi chạy `flutter build ios`.

> **Lưu ý:** Đường dẫn Cloudflare Quick Tunnel (`*.trycloudflare.com`) sẽ thay đổi mỗi lần khởi động lại tunnel. Nếu server vừa bật, vui lòng chờ vài giây để Firestore Emulator và Backend `/health` phản hồi `200`. Muốn dùng URL HTTPS cố định, xem mục [Tailscale Funnel](#tailscale-funnel-tùy-chọn-link-https-cố-định).

---

## Cài đặt Backend & Biến môi trường

> **Bảo mật:** Tuyệt đối **không commit** file `.env` và `Backend/serviceAccountKey.json`. Mọi khóa bí mật chỉ đặt ở `Backend/.env`.

### `Backend/.env` (sao chép từ `Backend/.env.example`)
- `PORT` (mặc định `5000`)
- `NODE_ENV` (`development` / `production`)
- `JWT_SECRET`
- `FIREBASE_SERVICE_ACCOUNT_PATH` (ví dụ `./serviceAccountKey.json` — chỉ cần khi dùng Firestore thật; chạy Emulator thì không cần)
- `FIREBASE_AUTH_PROJECT_ID` (ví dụ `guga-27d3f`)
- `CLOUD_NAME`, `CLOUD_KEY`, `CLOUD_SECRET` (Cloudinary)
- `API_KEY` (OpenCage Geocoding API)
- `GEMINI_API_KEY`, `GEMINI_CHAT_MODEL`, `GEMINI_VISION_MODEL` (Google Gemini AI; mặc định `gemini-3.5-flash-lite`)
- `AI_SERVICE_URL` (ví dụ `http://127.0.0.1:8000`)
- `BANK_ID`, `BANK_ACCOUNT_NO`, `BANK_ACCOUNT_NAME` (thông tin ngân hàng VietQR)
- `CASSO_API_KEY`, `CASSO_SECURE_TOKEN` *(tùy chọn — tự động đối soát chuyển khoản)*
- `MOMO_PARTNER_CODE`, `MOMO_ACCESS_KEY`, `MOMO_SECRET_KEY` *(tùy chọn — MoMo sandbox)*
- `PAYMENT_SIMULATOR` (`1` = bật thanh toán mô phỏng khi demo; `0` = tắt khi chạy thật)
- `AUTO_ACCEPT_DEMO`, `ORDER_PAY_TIMEOUT_MIN`

### `Admin/.env`
- `VITE_API_URL` (mặc định `http://localhost:5000/api`)
- `VITE_MAPBOX_TOKEN` (token công khai `pk.*` của Mapbox)

### `gugugaga/.env` và `gugugaga shipper/.env`
- `BASE_URL` (máy ảo Android: `http://10.0.2.2:5000/api`; điện thoại cùng Wi-Fi: `http://<IPv4>:5000/api`; hoặc dán link tunnel trực tiếp trong `ServerGate`)
- `MAPBOX_ACCESS_TOKEN` (chỉ đặt token công khai `pk.*`; để trống sẽ tự dùng bản đồ OpenStreetMap miễn phí)

> **Mẹo địa chỉ IP local:** Nếu chạy backend nội bộ cùng mạng Wi-Fi (không dùng `--tunnel`), thay `localhost` bằng địa chỉ **IPv4** của máy tính (xem bằng `ip a` trên Linux/macOS hoặc `ipconfig` trên Windows), ví dụ `http://192.168.1.56:5000/api`.

---

## Cách khởi động dự án

### Cách A: Chạy trọn bộ bằng 1 lệnh (Khuyến nghị — Linux)
```bash
./start.sh             # Bật AI Service, Firestore Emulator, Backend, Admin & 2 app Flutter Web (bản release + gzip)
./start.sh --tunnel    # Như trên + tạo link HTTPS Cloudflare Quick Tunnel cho điện thoại
./start.sh --rebuild   # Build lại Admin & 2 bản Flutter Web trước khi chạy
./start.sh --real-db   # Kết nối Firestore thật (cần Backend/serviceAccountKey.json)
./start.sh --dev       # Chế độ dev hot-reload (vite + flutter run)
```
Nhấn **`Ctrl+C`** để tắt sạch các dịch vụ và tự động lưu dữ liệu Firestore Emulator vào `.data/firestore/`.

### Cách B: Khởi động thủ công từng dịch vụ

#### 1. Backend (cổng `5000`)
```bash
cd Backend
cp .env.example .env
npm install
npm run seed          # (tùy chọn) nạp dữ liệu mẫu vào Firestore
npm run dev
```

#### 2. AI Service (cổng `8000`)
```bash
cd AI_Service
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python app.py         # tự fallback ImageNet nếu chưa có models/food_classifier.pth
```

#### 3. Admin Web (cổng `5173`)
```bash
cd Admin
npm install
npm run dev
```

#### 4. Hai app Flutter (`gugugaga` & `gugugaga shipper`)
```bash
cd gugugaga           # hoặc "gugugaga shipper"
flutter pub get
flutter run           # hoặc: flutter build apk --release
```

---

## Tài liệu API (Postman / REST)

Hiện chưa xuất bản đường dẫn Postman công khai. Khi kiểm thử bằng **Postman**, tạo biến môi trường:
- `baseUrl` = `http://localhost:5000/api` *(hoặc `https://xxxx.trycloudflare.com/api` khi dùng tunnel)*
- `token` = JWT trả về sau khi đăng nhập (gửi kèm header `Authorization: Bearer {{token}}`)

| Nhóm | Method & Endpoint | Xác thực | Mô tả |
|---|---|---|---|
| **Health** | `GET /health` | Công khai | Kiểm tra trạng thái Backend |
| **Public** | `GET /branches`, `GET /products`, `GET /combos`, `GET /categories` | Công khai | Thực đơn & 5 chi nhánh Đà Nẵng |
| **User Auth** | `POST /user/auth/sign-in`, `sign-up`, `google`, `GET /me`, `PUT /profile` | Công khai / User JWT | Đăng nhập, đăng ký, hồ sơ khách hàng |
| **Giỏ hàng** | `GET /user/carts`, `POST /user/carts/add` | User JWT | Giỏ hàng tách theo chi nhánh |
| **Đơn hàng** | `POST /user/orders/create`, `GET /user/orders`, `GET /user/orders/:id`, `POST /user/orders/:id/cancel` | User JWT | Tạo, xem, theo dõi, hủy đơn |
| **Thanh toán** | `GET /user/orders/payment-config`, `GET /user/orders/:id/check-payment`, `PATCH /user/orders/:id/payment-method` | User JWT | Cấu hình VietQR, kiểm tra & đổi phương thức |
| **Đánh giá & TB** | `POST /user/orders/:id/reviews`, `GET /user/notifications` | User JWT | Đánh giá đơn & thông báo |
| **Shipper** | `POST /shipper/auth/login`, `GET /shipper/orders/available`, `POST /shipper/orders/:id/accept`, `PATCH /shipper/orders/:id/status`, `POST /shipper/location` | Driver JWT | Nhận đơn, cập nhật giao hàng & GPS |
| **Admin** | `POST /admin/auth/sign-in`, `GET /admin/dashboard`, CRUD `/admin/{orders,products,combos,categories,branches,drivers,users}`, `PATCH /admin/orders/:id/status` | Admin JWT | Quản trị toàn hệ thống |
| **AI** | `POST /api/ai/chat`, `POST /api/ai/recognize-food`, `POST /api/ai/scan-receipt` | Công khai | Chatbot, nhận diện 30 món, quét biên lai |

---

## Hướng dẫn sử dụng (User Manual)

### 1. Thiết lập Backend & cơ sở dữ liệu
- **Chế độ Emulator (mặc định với `./start.sh`):** chỉ cần Node.js 20+ và JDK 21+, không cần file service account; dữ liệu được lưu tại `.data/firestore/`.
- **Chế độ Firestore thật (`./start.sh --real-db`):** tải file khóa Admin SDK từ Firebase Console đặt vào `Backend/serviceAccountKey.json` và khai báo `FIREBASE_SERVICE_ACCOUNT_PATH=./serviceAccountKey.json` trong `Backend/.env`.
- Chạy `npm run seed` trong `Backend/` để nạp lại 30 món ăn, 5 chi nhánh Đà Nẵng, 5 khách hàng, 8 tài xế và 1 admin mẫu.

### 2. Tài khoản demo & luồng vận hành Frontend
Danh sách đầy đủ tài khoản, số điện thoại, chi nhánh phụ trách và tọa độ xem tại **[docs/guides/TAI_KHOAN_DEMO.md](docs/guides/TAI_KHOAN_DEMO.md)**.

| Vai trò | Đường dẫn | SĐT mẫu | Mật khẩu |
|---|---|---|---|
| **Admin** | `http://localhost:5173` | `0900000000` | `123456` |
| **Khách hàng** | `http://localhost:3001` / APK Khách | `0912345671` – `0912345675` | `123456` |
| **Tài xế (Shipper)** | `http://localhost:3002` / APK Tài xế | `0911111111` – `0911111118` | `123456` |

**Kịch bản demo khép kín (End-to-End):**
1. **Khách hàng** chọn 1 chi nhánh Đà Nẵng (ví dụ *Chi nhánh Hải Châu*), thêm món (hoặc dùng **AI nhận diện món** / **Trợ lý AI**) và đặt đơn bằng `COD` hoặc `VietQR`.
2. **Admin** (`http://localhost:5173/orders`, tự làm mới 10 giây) bấm **Xác nhận** *(đơn online chưa thanh toán sẽ bị chặn `HTTP 409`)*.
3. **Tài xế** cùng chi nhánh (ví dụ `0911111115` ở *Hải Châu*) nhận đơn và bấm **Mô phỏng di chuyển (Demo trong phòng)** nếu demo trong lớp học.
4. **Khách hàng** mở **Đơn hàng → Theo dõi đơn** để xem tuyến đường kiểu Google Maps, icon shipper di chuyển, số km còn lại và ETA.
5. **Tài xế** bấm hoàn tất giao hàng; KPI trên **Admin Dashboard** tự động cập nhật trong vòng 10 giây.

**Thẻ test mô phỏng (chỉ hoạt động khi `PAYMENT_SIMULATOR=1`):**
- Thẻ thành công: `4111 1111 1111 1111` · Hạn `12/30` · CVV `123` · OTP `123456`
- Thẻ bị từ chối: `4000 0000 0000 0002`

**Đăng nhập Google (Android):** Dùng project Firebase `guga-27d3f`. Khi build/ký APK trên máy mới, cần thêm mã **SHA-1** của keystore đó vào Firebase Console → Project settings → app `com.example.GuGuGaGa`.

---

## Kiểm thử & CI

```bash
cd Backend && npm test                                     # 81 test đơn vị & API
cd Admin && npm run lint && npm run build                  # ESLint + build production Vite
cd gugugaga && flutter analyze && flutter test             # 11 widget/unit test
cd "gugugaga shipper" && flutter analyze && flutter test   # 1 widget test
```

GitHub Actions ([.github/workflows/ci.yml](.github/workflows/ci.yml)) tự động kiểm tra Backend, Admin và 2 app Flutter cho mọi PR vào `develop`/`main`.

---

## Tailscale Funnel (tùy chọn link HTTPS cố định)

Nếu muốn dùng link HTTPS cố định dạng `https://<máy>.<tailnet>.ts.net` thay cho Cloudflare Quick Tunnel:
1. Cài và đăng nhập Tailscale: `sudo systemctl enable --now tailscaled && sudo tailscale up`
2. Bật Funnel trong trang quản trị Tailscale và chạy `sudo tailscale set --operator=$USER`
3. Cài service: `bash scripts/install-demo-services.sh`
4. Xem đường dẫn công khai tại `.demo-data/current-url.txt` và kiểm tra `<link>/health`.

---

## Tài liệu dự án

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
