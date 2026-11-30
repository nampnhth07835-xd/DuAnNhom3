# L'Amour Dining — Website Đặt bàn Nhà hàng Hẹn hò & Kỷ niệm Cặp đôi

Hệ thống đặt bàn nhà hàng hẹn hò & kỷ niệm cặp đôi trọn gói xây dựng bằng **Java 17 · Jakarta EE 10 (Servlets, JSP, JSTL 3.0) · Maven · Microsoft SQL Server (`RomanticDiningStore` — 54 bảng)** theo kiến trúc **MVC 3 lớp**.

## Hướng dẫn khởi chạy
1. Chạy `sqlduaan1.sql` trên SQL Server Management Studio.
2. Chạy tiếp `database/01_init_roles_and_compatibility.sql` để bổ sung vai trò `CUSTOMER`, `CASHIER`, `EVENT_COORDINATOR` và tài khoản khách hàng mẫu.
3. Cấu hình kết nối SQL Server trong `src/main/resources/db.properties`.
4. Build WAR (`mvn clean package`) và triển khai trên **Apache Tomcat 10.1+** (JDK 17+).
