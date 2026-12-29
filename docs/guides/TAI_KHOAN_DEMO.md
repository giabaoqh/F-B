# Danh sách tài khoản demo & chi nhánh GuGuGaGa

> Dữ liệu đang nằm trên **Firestore Emulator local** (không đụng Firestore thật `guga-27d3f`) và đã đồng bộ vào [seed-firestore.js](../../Backend/seed-firestore.js).  
> Khi tắt `./start.sh` bằng `Ctrl+C`, dữ liệu sẽ được tự động lưu vào `.data/firestore/`.

---

## 1. Quản trị (Admin Dashboard)
- Đường dẫn: `http://localhost:5173`

| Họ tên | Số điện thoại | Email | Mật khẩu |
| --- | --- | --- | --- |
| Admin | `0900000000` | `admin@example.com` | `123456` |

---

## 2. Khách hàng (Customer App)
- Web: `http://localhost:3001`
- APK: `gugugaga/build/app/outputs/flutter-apk/app-release.apk`

| Họ tên | Số điện thoại đăng nhập | Email | Mật khẩu | Địa chỉ mẫu |
| --- | --- | --- | --- | --- |
| Nguyen Van A | `0912345671` | `a@example.com` | `123456` | 123 duong ABC |
| Trần Thị Bích | `0912345672` | `bich@example.com` | `123456` | 45 Bạch Đằng, Hải Châu, Đà Nẵng |
| Lê Hoàng Nam | `0912345673` | `nam@example.com` | `123456` | 102 Võ Nguyên Giáp, Sơn Trà, Đà Nẵng |
| Phạm Minh Thảo | `0912345674` | `thao@example.com` | `123456` | 78 Nguyễn Tri Phương, Thanh Khê, Đà Nẵng |
| Đỗ Quốc Huy | `0912345675` | `huy@example.com` | `123456` | 15 Nguyễn Lương Bằng, Liên Chiểu, Đà Nẵng |

---

## 3. Tài xế / Shipper (Shipper App)
- Web: `http://localhost:3002`
- APK: `gugugaga shipper/build/app/outputs/flutter-apk/app-release.apk`

| Họ tên | Số điện thoại đăng nhập | Mật khẩu | Chi nhánh phụ trách |
| --- | --- | --- | --- |
| Tai xe Minh | `0911111111` | `123456` | Chi nhánh Đà Nẵng (Ngũ Hành Sơn) |
| Tai xe Lan | `0911111112` | `123456` | Chi nhánh Đà Nẵng (Ngũ Hành Sơn) |
| Tai xe Hung | `0911111113` | `123456` | Chi nhánh Đà Nẵng (Ngũ Hành Sơn) |
| Tai xe Mai | `0911111114` | `123456` | Chi nhánh Đà Nẵng (Ngũ Hành Sơn) |
| Tai xe Khoi | `0911111115` | `123456` | Chi nhánh Hải Châu |
| Tai xe Ngoc | `0911111116` | `123456` | Chi nhánh Sơn Trà |
| Tai xe Tuan | `0911111117` | `123456` | Chi nhánh Thanh Khê |
| Tai xe Vy | `0911111118` | `123456` | Chi nhánh Liên Chiểu |

> **Mẹo demo:** Khi khách đặt đơn ở chi nhánh nào và Admin đã bấm **Xác nhận**, tài xế thuộc đúng chi nhánh đó sẽ thấy đơn ở mục chờ nhận.

---

## 4. Chi nhánh (không có tài khoản/mật khẩu đăng nhập)

| Tên chi nhánh | Số điện thoại liên hệ | Địa chỉ | Tọa độ (lat, lng) |
| --- | --- | --- | --- |
| Chi nhánh Đà Nẵng | `02811112222` | 470 Trần Đại Nghĩa, Hòa Quý, Ngũ Hành Sơn, Đà Nẵng | `15.9753, 108.2524` |
| Chi nhánh Hải Châu | `02363881122` | 123 Nguyễn Văn Linh, Nam Dương, Hải Châu, Đà Nẵng | `16.0604, 108.2155` |
| Chi nhánh Sơn Trà | `02363882233` | 56 Võ Văn Kiệt, An Hải Bắc, Sơn Trà, Đà Nẵng | `16.0619, 108.2414` |
| Chi nhánh Thanh Khê | `02363883344` | 245 Điện Biên Phủ, Chính Gián, Thanh Khê, Đà Nẵng | `16.0659, 108.1873` |
| Chi nhánh Liên Chiểu | `02363884455` | 89 Tôn Đức Thắng, Hòa Minh, Liên Chiểu, Đà Nẵng | `16.0593, 108.1699` |
