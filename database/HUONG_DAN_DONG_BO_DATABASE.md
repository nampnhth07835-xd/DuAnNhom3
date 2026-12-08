# Hướng dẫn đồng bộ database cho cả nhóm

File `RomanticDiningStore_FULL.sql` là **bản sao đầy đủ** database đang chạy của máy chủ dự án:
65 bảng, đủ cột mới (giờ vào/rời bàn, phí quá giờ, tham số hệ thống...) và toàn bộ dữ liệu:
tài khoản, bàn, khung giờ, thực đơn, bánh, quà, kịch bản, đơn đặt bàn, thanh toán...

Chạy file này xong, database trên máy bạn **giống hệt** máy chủ dự án: cùng dữ liệu, cùng tài khoản đăng nhập, cùng giờ mở cửa.

> **Lưu ý:** script sẽ **XÓA database `RomanticDiningStore` cũ** trên máy bạn rồi tạo lại từ đầu.
> Dữ liệu bạn tự nhập trước đó trên máy mình sẽ mất.

## Các bước (làm một lần)

1. **Lấy code mới nhất**
   ```powershell
   git pull
   ```
2. **Tắt Tomcat** trong IntelliJ (nút Stop). Nếu web đang chạy, script vẫn chạy được vì nó tự ngắt kết nối, nhưng nên tắt cho chắc.
3. **Chạy script trong SQL Server Management Studio (SSMS):**
   - Mở SSMS, đăng nhập vào SQL Server của máy bạn.
   - Vào **File → Open → File...**, chọn `database/RomanticDiningStore_FULL.sql` trong thư mục dự án.
   - Bấm **Execute** (F5) và chờ khoảng 10–30 giây.
   - Thấy dòng `Da tao xong database [RomanticDiningStore]: 65 bang, ... dong du lieu.` là xong.

   Cách khác, dùng dòng lệnh (thay `<mat-khau>` bằng mật khẩu `sa` của bạn):
   ```powershell
   sqlcmd -S localhost -U sa -P <mat-khau> -i database\RomanticDiningStore_FULL.sql -f 65001
   ```
4. **Kiểm tra `src/main/resources/db.properties`:** sửa cho đúng SQL Server **của bạn**.
   - `db.name=RomanticDiningStore`: giữ nguyên.
   - `db.host`, `db.port`, `db.username`, `db.password`: điền theo máy bạn.

   Để lần sau `git pull` không ghi đè và bạn không lỡ commit file này:
   ```powershell
   git update-index --skip-worktree src/main/resources/db.properties
   ```
5. Trong IntelliJ bấm **Build → Build Project** (Ctrl+F9), rồi **Run Tomcat**.
6. **Đăng nhập** bằng đúng các tài khoản đang dùng trên máy chủ dự án. Mật khẩu giống hệt, vì đã được sao chép.
7. Vào trang Quản lý, mục **Tham số hệ thống → "Địa chỉ web cho điện thoại quét QR"** (`public_base_url`).
   Mục này đang trỏ tới link ngrok của máy chủ dự án. Web bản mới tự dùng link ngrok của máy bạn khi ngrok đang chạy; nếu không chạy ngrok thì xóa trống ô này (web tự dùng IP Wi-Fi).
   Cách cài và chạy ngrok xem trong [HUONG_DAN_NGROK.md](../HUONG_DAN_NGROK.md).

## Chức năng mới thì sao?

Chức năng nằm trong **code**, nên chỉ cần `git pull` rồi Build. Khi khởi động, web tự thêm các cột/bảng còn thiếu vào database (`SchemaUpgrader`).
File `.sql` này dùng để đồng bộ **dữ liệu**.

## Khi dữ liệu trên máy chủ dự án thay đổi

Người giữ máy chủ dự án xuất lại file `RomanticDiningStore_FULL.sql` và gửi cho nhóm, sau đó mọi người làm lại **bước 2 → 5**.

## Gặp lỗi?

- **"Cannot drop database because it is currently in use"**: tắt Tomcat và đóng các cửa sổ query khác trong SSMS đang mở database này, rồi chạy lại.
- **Đăng nhập web báo lỗi kết nối**: kiểm tra lại `db.properties` (bước 4) và xem SQL Server đã bật chưa (Services → SQL Server (MSSQLSERVER)).
- **Ô giờ hiện "SA/CH" hoặc "AM/PM"**: đây là định dạng giờ theo ngôn ngữ của Windows, không phải lỗi. Dữ liệu vẫn lưu dạng 24 giờ.
