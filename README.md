# L'Amour Dining — Website Đặt bàn Nhà hàng Hẹn hò & Kỷ niệm Cặp đôi

Hệ thống đặt bàn nhà hàng hẹn hò & kỷ niệm cặp đôi trọn gói xây dựng bằng **Java 17 · Jakarta EE 10 (Servlets, JSP, JSTL 3.0) · Maven · Microsoft SQL Server (`RomanticDiningStore` — 54 bảng)** theo kiến trúc **MVC 3 lớp**.

## Hướng dẫn khởi chạy
1. Chạy `sqlduaan1.sql` trên SQL Server Management Studio.
2. Chạy lần lượt các file trong `database/`:
   - `01_init_roles_and_compatibility.sql`: 3 vai trò `ADMIN`, `STAFF`, `CUSTOMER` và tài khoản khách mẫu.
   - `02_svg_floorplan_upgrade.sql`, `03_upgrade_v2.sql`: sơ đồ bàn, giờ tự do, thanh toán QR.
   - `04_booking_flow_upgrade.sql`: giờ đến tự chọn, hạn chuyển khoản cọc 10 phút, kênh đặt bàn (ứng dụng cũng tự chạy khi khởi động).
3. Cấu hình kết nối SQL Server trong `src/main/resources/db.properties`.
4. Build WAR (`mvn clean package`) và triển khai trên **Apache Tomcat 10.1+** (JDK 17+).
