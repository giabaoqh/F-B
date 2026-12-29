# GuGuGaGa — Hướng dẫn tự chạy server trên máy của bạn

GuGuGaGa là hệ thống đặt món ăn gồm 2 app Android (**Khách hàng**, **Tài xế**), một trang **quản trị** và một **server**. Gói này giúp bạn tự bật server trên máy của mình rồi dùng thử cả 2 app.

Máy bạn sẽ chạy:

| Thành phần | Cổng | Việc |
|---|---|---|
| Backend (API) | 5000 | Server mà 2 app kết nối vào |
| Firestore Emulator | 8085 | Cơ sở dữ liệu giả lập chạy ngay trên máy (**không cần tài khoản Firebase**) |
| Trang quản trị | 5173 | Mở bằng trình duyệt ngay trên máy này |

Dữ liệu (đơn hàng, tài khoản…) lưu trong thư mục `.data/` và còn nguyên sau khi tắt rồi bật lại.

---

## 1. Cài trước (một lần)

| Cần | Bản | Tải ở đâu |
|---|---|---|
| Node.js | 20 trở lên (bản LTS) | https://nodejs.org |
| Java (JDK) | **21 trở lên** | https://adoptium.net (Temurin 21) |
| cloudflared *(tuỳ chọn)* | bản mới nhất | https://github.com/cloudflare/cloudflared/releases |

Cài xong thì **đóng và mở lại** cửa sổ dòng lệnh. Kiểm tra bằng `node -v` (phải ≥ 20) và `java -version` (phải ≥ 21).

Lần chạy đầu tiên cần **Internet** (tải thư viện và Firestore Emulator, khoảng vài trăm MB). Các lần sau chạy được cả khi không có mạng ngoài.

## 2. Bật server

- **Windows:** nhấp đúp `start.bat`.
- **macOS / Linux:** mở Terminal trong thư mục này và gõ `./start.sh`.

Chờ vài phút ở lần đầu. Khi thấy khung **SERVER ĐÃ CHẠY**, server đã sẵn sàng và nó in ra các địa chỉ để nhập vào app. **Giữ cửa sổ đó mở** trong lúc dùng; nhấn **Ctrl+C** để tắt (dữ liệu được lưu trước khi tắt).

## 3. Cài app lên điện thoại Android

Tải 2 file APK (Android 7.0 trở lên, chip arm64) tại: https://github.com/MinhELY1402/GuGuGaGa-F-B/releases/tag/v1.1.0-beta

- `GuGuGaGa-KhachHang-v1.1.0-beta.apk` — app Khách hàng
- `GuGuGaGa-TaiXe-v1.1.0-beta.apk` — app Tài xế

Chép vào điện thoại và mở để cài; nếu máy hỏi thì cho phép "cài từ nguồn không xác định". *(Kiểm tra file nguyên vẹn bằng `SHA256SUMS.txt` cũng ở trang đó.)*

## 4. Cho điện thoại biết địa chỉ server

Lần đầu mở app sẽ hỏi **"Địa chỉ server"**. Muốn đổi về sau: ở màn hình đăng nhập, **nhấn giữ chữ "GuGuGaGa"**.

Chọn cách phù hợp:

### Cách A — Điện thoại và máy tính cùng Wi-Fi (không cần cài thêm)
Nhập địa chỉ dạng `http://192.168.x.x:5000` (script in ra ở mục "Cùng mạng Wi-Fi"; nếu có nhiều dòng, thử từng dòng, thường là dòng bắt đầu bằng `192.168` hoặc `10.`).

- Cách này **chỉ dùng được cho app Khách hàng**. App Tài xế của bản này chặn kết nối `http`, nên app Tài xế cần Cách B.
- Nếu không kết nối được: tạm cho phép Node.js qua tường lửa (Windows sẽ hiện hộp thoại khi chạy lần đầu, chọn **Mạng riêng / Private**).

### Cách B — Có địa chỉ https công khai (dùng được cho cả 2 app, từ bất kỳ mạng nào)
Cần cài **cloudflared**, rồi chạy server kèm `--tunnel`:

- Windows: mở cửa sổ dòng lệnh (cmd) trong thư mục này và gõ `start.bat --tunnel`
- macOS / Linux: `./start.sh --tunnel`

Script in ra địa chỉ dạng `https://xxxx.trycloudflare.com`. Nhập địa chỉ đó vào app. **Địa chỉ này đổi mỗi lần bật lại**, nên mỗi lần phải nhập lại trong app.

## 5. Tài khoản mẫu (mật khẩu đều là `123456`)

| Vai trò | Số điện thoại | Dùng ở |
|---|---|---|
| Khách hàng | `0912345671` | App Khách hàng |
| Tài xế | `0911111111` | App Tài xế |
| Quản trị | `0900000000` | Trang quản trị: http://localhost:5173 |

## 6. Thử một vòng đặt món

1. App **Khách hàng**: đăng nhập → chọn món → giỏ hàng → đặt đơn.
2. Trang **quản trị**: vào mục đơn hàng → xác nhận đơn.
3. App **Tài xế**: đăng nhập → nhận đơn → giao xong.
4. App Khách hàng: xem đơn chuyển sang "Đã giao".

**Thanh toán online** trong bản này là **mô phỏng, không trừ tiền thật**. Thẻ thử: `4111 1111 1111 1111`, hạn `12/30`, CVV `123`, mã OTP `123456`. Thẻ bị từ chối: `4000 0000 0000 0002`. Mọi số thẻ khác đều bị chặn.

## 7. Những gì không có trong bản tự host này

| Tính năng | Lý do / cách bật |
|---|---|
| Chatbot AI, quét biên lai | Cần khoá Gemini miễn phí (https://aistudio.google.com/apikey). Dán vào `GEMINI_API_KEY=` trong `Backend/.env` rồi bật lại server |
| Tải ảnh món mới lên (quản trị) | Cần tài khoản Cloudinary miễn phí, điền `CLOUD_NAME`, `CLOUD_KEY`, `CLOUD_SECRET` trong `Backend/.env`. Ảnh các món mẫu có sẵn nên vẫn hiển thị bình thường |
| Quét món bằng camera (mô hình AI riêng) | Dịch vụ AI không nằm trong gói này |
| Đăng nhập bằng Google | Chỉ chạy với app ký bằng khoá của nhóm phát triển |
| Chuyển khoản ngân hàng tự đối soát (Casso) | Cần tài khoản Casso thật; dùng thanh toán mô phỏng ở mục 6 để thử |

Các tính năng trên thiếu khoá thì chỉ riêng chức năng đó không dùng được, phần còn lại vẫn chạy bình thường.

## 8. Lưu ý an toàn

- `Backend/.env` do script tự tạo với `JWT_SECRET` ngẫu nhiên. **Đừng gửi file này cho ai** nếu bạn đã điền khoá thật vào.
- Mật khẩu của các tài khoản mẫu là `123456` và ai cũng biết. Khi bật `--tunnel`, **bất kỳ ai có địa chỉ https** đều đăng nhập được bằng các tài khoản này. Chỉ bật khi cần thử và tắt ngay sau đó, và đừng nhập thông tin nhạy cảm vào.
- Đây là bản **dùng thử/demo**, chưa phải bản chạy thật cho cửa hàng.

## 9. Sự cố thường gặp

| Hiện tượng | Cách xử lý |
|---|---|
| "Chưa có Java (JDK) 21…" | Cài Temurin JDK 21, đóng và mở lại cửa sổ dòng lệnh |
| "Cổng 5000 (hoặc 8085, 5173) đang được dùng" | Server này đã chạy sẵn, hoặc chương trình khác chiếm cổng. Tắt nó đi rồi chạy lại. Trang quản trị chỉ chạy đúng khi Backend ở cổng **5000**, nên đừng đổi cổng này |
| Kẹt lâu ở "Bật Firestore Emulator" | Lần đầu đang tải file, đợi thêm. Quá 5 phút thì xem `.data/logs/emulator.log` |
| App báo không kết nối được server | Kiểm tra địa chỉ đã đúng chưa; với Cách A, điện thoại và máy tính phải cùng Wi-Fi và tường lửa không chặn Node.js |
| App Tài xế không kết nối ở Cách A | Đúng như mục 4: dùng Cách B (`--tunnel`) |
| Muốn xoá hết dữ liệu, bắt đầu lại | Tắt server, xoá thư mục `.data`, bật lại (sẽ nạp lại dữ liệu mẫu) |
| Gặp lỗi khác | Xem các file trong `.data/logs/` (`backend.log`, `emulator.log`, …) |

## 10. Mã nguồn

Mã nguồn đầy đủ của dự án: https://github.com/MinhELY1402/GuGuGaGa-F-B
