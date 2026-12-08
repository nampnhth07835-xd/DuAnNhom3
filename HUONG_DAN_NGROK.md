# Hướng dẫn cài lại và chạy ngrok (cho điện thoại quét mã QR thanh toán)

## ngrok dùng để làm gì?

Khi khách quét **mã QR thanh toán**, điện thoại mở một đường link tới web để xác nhận chuyển khoản.
Web chạy ở `localhost:8080` trên máy tính nên điện thoại không vào được. ngrok tạo một địa chỉ công khai
(dạng `https://xxx.ngrok-free.dev`) trỏ về máy bạn, nhờ đó điện thoại ở bất kỳ mạng nào cũng mở được.

> **Không muốn dùng ngrok?** Nếu điện thoại và máy tính **cùng mạng Wi-Fi**, có thể bỏ qua ngrok.
> Để trống tham số "Địa chỉ web cho điện thoại quét QR" (bước 6), web sẽ tự dùng IP Wi-Fi của máy
> (dạng `http://192.168.x.x:8080/...`). Khi đó Windows Firewall phải cho phép cổng 8080.

---

## Bước 1. Tải và cài ngrok

**Cách 1: dùng winget (nhanh nhất).** Mở PowerShell rồi chạy:
```powershell
winget install ngrok.ngrok
```
Cài xong, **đóng PowerShell và mở lại**, rồi kiểm tra:
```powershell
ngrok version
```
Thấy hiện `ngrok version 3.x.x` là được.

**Cách 2: tải thủ công.**
1. Vào https://ngrok.com/download, chọn **Windows**, tải file `.zip`.
2. Giải nén ra được file `ngrok.exe`, chép vào một thư mục cố định, ví dụ `C:\ngrok`.
3. Mở PowerShell **tại thư mục đó** (hoặc thêm `C:\ngrok` vào biến môi trường PATH) để chạy lệnh `ngrok`.

**Muốn cài lại từ đầu** (khi ngrok lỗi):
```powershell
winget uninstall ngrok.ngrok
```
```powershell
winget install ngrok.ngrok
```

## Bước 2. Tạo tài khoản và gắn mã xác thực (authtoken)

1. Đăng ký hoặc đăng nhập miễn phí tại https://dashboard.ngrok.com/signup.
2. Vào **Getting Started → Your Authtoken** (https://dashboard.ngrok.com/get-started/your-authtoken) và bấm **Copy**.
3. Chạy lệnh sau, thay `<authtoken>` bằng mã vừa copy:
   ```powershell
   ngrok config add-authtoken <authtoken>
   ```
   Lệnh này chỉ cần chạy **một lần** trên mỗi máy. Mã được lưu lại để dùng cho các lần sau.

> Mỗi người trong nhóm dùng **tài khoản ngrok riêng**. Không dùng chung authtoken.

## Bước 3. Lấy tên miền cố định miễn phí

Mỗi tài khoản miễn phí được **1 tên miền cố định**. Có tên miền cố định thì link không đổi mỗi lần chạy, nên không phải sửa lại tham số web.

1. Vào **Universal Gateway → Domains** (https://dashboard.ngrok.com/domains).
2. Tài khoản mới thường đã có sẵn 1 domain. Nếu chưa có, bấm **+ New Domain**.
3. Copy tên miền, dạng `ten-ngau-nhien.ngrok-free.dev` (hoặc `.ngrok-free.app`).

## Bước 4. Chạy web trước, rồi chạy ngrok

1. Chạy Tomcat trong IntelliJ, đảm bảo web mở được ở `http://localhost:8080/romantic-dining-store`.
2. Mở PowerShell và chạy, thay bằng tên miền của bạn ở bước 3:
   ```powershell
   ngrok http --url=ten-mien-cua-ban.ngrok-free.dev 8080
   ```
   Không có tên miền cố định thì chạy `ngrok http 8080`. Khi đó link sẽ **đổi mỗi lần chạy**.
3. Thấy dòng `Session Status  online` và `Forwarding  https://... -> http://localhost:8080` là thành công.
4. **Giữ nguyên cửa sổ PowerShell này** trong lúc demo. Đóng cửa sổ hoặc bấm `Ctrl+C` là ngrok tắt và điện thoại sẽ không vào được nữa.

## Bước 5. Thử trên điện thoại

Mở trình duyệt điện thoại và vào:
```
https://ten-mien-cua-ban.ngrok-free.dev/romantic-dining-store
```
Bản miễn phí sẽ hiện trang cảnh báo **"You are about to visit..."**. Bấm **Visit Site** là vào được web.

## Bước 6. Web tự dùng link ngrok của máy bạn

**Không cần nhập gì.** Khi tạo mã QR, web tự hỏi ngrok đang chạy trên **chính máy đó** (qua `http://127.0.0.1:4040`)
và dùng đúng link ngrok của máy đó. Chỉ cần ngrok đang chạy (bước 4) **trước khi bấm tạo mã QR**.

Ô **"Địa chỉ web cho điện thoại quét QR"** (Quản lý → Tham số hệ thống → Thanh toán QR) chỉ dùng khi máy **không** chạy ngrok.
Khi đó để trống thì web tự dùng IP Wi-Fi, hoặc bạn nhập địa chỉ cố định.

> Cần web bản mới (đã `git pull` + Build + restart Tomcat). Bản cũ chưa có tính năng tự dò này, nên phải sửa tay
> ô trên thành `https://ten-mien-cua-ban.ngrok-free.dev/romantic-dining-store`.
>
> Tạo mã QR khi ngrok **chưa chạy** thì mã đó vẫn dẫn tới địa chỉ cũ. Hãy bật ngrok rồi **tạo lại mã QR**.

---

## Lỗi thường gặp

| Hiện tượng | Cách xử lý |
|---|---|
| `'ngrok' is not recognized...` | Chưa cài, hoặc chưa mở lại PowerShell sau khi cài. Làm lại bước 1. |
| `ERR_NGROK_4018` / `authentication failed` | Chưa gắn authtoken hoặc gắn sai. Làm lại bước 2. |
| `ERR_NGROK_108` / `limited to 1 simultaneous ngrok agent session` | ngrok đang chạy ở cửa sổ khác. Đóng cửa sổ đó, hoặc chạy `taskkill /IM ngrok.exe /F`, rồi chạy lại. |
| `ERR_NGROK_334` / domain đang được dùng | Tên miền này đang chạy ở máy khác hoặc tài khoản khác. Dùng tên miền của **chính tài khoản bạn**. |
| `ERR_NGROK_8012` / điện thoại báo không kết nối được `localhost:8080` | Tomcat chưa chạy, hoặc chạy cổng khác. Bật Tomcat rồi thử lại. |
| Quét QR ra **"Không tìm thấy giao dịch thanh toán hợp lệ"** | Mã QR đang dẫn điện thoại sang **máy khác** (thường là link ngrok của máy chủ dự án còn lưu trong database sau khi đồng bộ). Cập nhật web bản mới (`git pull`, Build, restart Tomcat), bật ngrok, rồi **tạo lại mã QR**. Với web bản cũ: sửa ô "Địa chỉ web cho điện thoại quét QR" thành link ngrok của chính máy bạn. |
| Quét QR mở ra trang lỗi / link lạ | Ngrok chưa chạy, hoặc ô "Địa chỉ web cho điện thoại quét QR" sai. Xem bước 6. |
| Gõ lệnh trong PowerShell rồi mở link trên **máy tính** không thấy gì | ngrok chỉ tạo đường hầm. Hãy mở link bằng trình duyệt (bước 5), không phải trong PowerShell. |
