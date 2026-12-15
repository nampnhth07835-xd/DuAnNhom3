# L'Amour / RomanticDining – ERD, luồng nghiệp vụ và danh sách rà soát

> Ngày lập: 14/12/2026 · Nguồn đối chiếu: mã nguồn hiện tại trong `C:\Users\admin\IdeaProjects\New folder` (nhánh `main`, commit `1b45c98`), file `config/SchemaUpgrader.java`, thư mục `database/*.sql` và **schema thật** của CSDL `RomanticDiningStore` (chỉ đọc qua `sys.*` / `INFORMATION_SCHEMA`).
>
> Mọi sơ đồ viết bằng **Mermaid**, sửa trực tiếp trong file `.md` này. Xem dạng hình: mở `docs/ERD_va_luong_nghiep_vu.html` bằng trình duyệt (cần mạng để tải thư viện Mermaid), hoặc dùng Markdown preview của IntelliJ / GitHub.

**Mục lục**

1. [Tổng quan hệ thống](#1-tổng-quan-hệ-thống)
2. [ERD mức khái niệm (ký pháp Chen)](#2-erd-mức-khái-niệm-ký-pháp-chen)
3. [ERD mức logic / vật lý (Crow's Foot)](#3-erd-mức-logic--vật-lý-crows-foot)
4. [Sơ đồ trạng thái](#4-sơ-đồ-trạng-thái)
5. [Luồng hoạt động chính](#5-luồng-hoạt-động-chính)
6. [Danh sách rà soát cần sửa](#6-danh-sách-rà-soát-cần-sửa)

---

## 1. Tổng quan hệ thống

### 1.1 Kiến trúc

```mermaid
flowchart LR
    subgraph Client["Trình duyệt"]
        KH["Khách hàng<br/>/home, /booking/*, /account/*"]
        QR["Điện thoại khách<br/>/table-qr, /wait-order, /payments/qr-confirm"]
        NV["Cổng Nhân viên /staff/*"]
        AD["Cổng Quản lý /admin/*"]
    end
    subgraph Tomcat["Tomcat 10.1 – Jakarta Servlet + JSP/JSTL"]
        F["Filter: CharacterEncoding → AuthFilter → AccountStatusGuard"]
        C["Controller (Servlet)<br/>~60 servlet"]
        S["Service<br/>BookingService, PaymentCouponService,<br/>GroupBillService, AnalyticsService…"]
        D["DAO JDBC (HikariCP)<br/>BookingDAO, TableOpsDAO, MenuComboDAO…"]
        H["Module son – Hibernate<br/>repository/* + entity/cakes_gift, reviews_claims"]
        J["ScheduledJobsManager<br/>7 job nền"]
        U["SchemaUpgrader<br/>tự ALTER/CREATE khi khởi động"]
    end
    DB[("SQL Server<br/>RomanticDiningStore<br/>66 bảng nghiệp vụ")]
    SMTP["SMTP (Gmail)"]
    QRS["api.qrserver.com<br/>(sinh ảnh QR)"]
    KH & QR & NV & AD --> F --> C --> S --> D --> DB
    C --> H --> DB
    J --> S
    U --> DB
    S --> SMTP
    C -. "URL xác nhận thanh toán" .-> QRS
```

### 1.2 Vai trò

| Mã vai trò | Cổng | Ghi chú |
|---|---|---|
| `CUSTOMER` | trang khách (`/`, `/booking/*`, `/account/*`) | Đăng ký email + OTP hoặc Google; khách vãng lai đặt tại quầy được tạo hồ sơ tạm `walkin.<sđt>@guest.lamour.local` |
| `STAFF` | `/staff/*` | Đăng nhập chung tại `/admin/login?portal=staff` |
| `ADMIN` | `/admin/*` và cả `/staff/*` | |

### 1.3 Phân hệ và bảng (số dòng hiện có trong DB)

| Phân hệ | Bảng |
|---|---|
| **A. Khách hàng · tài khoản · phân quyền** | `users` (13), `roles` (3), `user_roles` (13), `user_verifications` (13), `partner_preferences` (5), `couple_anniversaries` (5), `user_favorite_restaurants` (6), `user_favorite_menu_items` (16), `user_search_histories` (5), `staff_audit_logs` (740) |
| **B. Nhà hàng · không gian · bàn · khung giờ** | `restaurants` (5), `restaurant_policies` (5), `restaurant_service_fees` (5), `restaurant_media` (6), `restaurant_areas` (8), `tables` (13), `table_photos` (6), `floor_plan_walls` (10), `time_slots` (6), `slot_date_schedules` (0), `table_availability_slots` (40) |
| **C. Đặt bàn (lõi) · vận hành · QR tại bàn** | `bookings` (58), `booking_extra_tables` (2), `booking_service_links` (58), `booking_bill_summaries` (58), `event_prep_checklists` (171), `event_progress_logs` (338), `event_setup_proof_photos` (5), `event_staff_assignments` (14), `staff_notifications` (30), `table_qr_requests` (14) |
| **D. Thực đơn · combo** | `menu_items` (18), `couple_combos` (9), `combo_details` (19), `booking_menu_orders` (45), `booking_menu_item_details` (195), `booking_dietary_requirements` (11) |
| **E. Trang trí · bánh · quà · bất ngờ** | `romantic_themes` (12), `theme_gallery` (5), `decor_styles` (5), `decor_services` (26), `booking_decor_requests` (28), `booking_decor_details` (13), `cake_catalog` (6), `booking_cake_orders` (26), `gift_catalog` (5), `booking_gift_orders` (27), `surprise_scripts` (5), `booking_surprise_executions` (20), `booking_media_requests` (10), `booking_photography_services` (16) |
| **F. Thanh toán · hoàn tiền · voucher** | `booking_payments` (87), `booking_refunds` (15), `coupons` (13), `user_claimed_vouchers` (0) |
| **G. Đánh giá · khiếu nại · bồi hoàn** | `booking_reviews` (8), `review_photos` (5), `customer_complaints` (8), `complaint_compensations` (8) |
| **H. Hàng chờ** | `waitlist_entries` (4), `waitlist_preorder_items` (1) |
| **I. Chat** | `chat_conversations` (2), `chat_messages` (21) |
| **J. Thống kê · cấu hình** | `daily_restaurant_analytics` (14), `theme_combo_trend_analytics` (5), `system_parameters` (35) |
| *(không thuộc nghiệp vụ)* | `sysdiagrams` (0) – bảng của SSMS |

---

## 2. ERD mức khái niệm (ký pháp Chen)

**Quy ước** (Mermaid không có sẵn ký pháp Chen nên dùng hình thay thế):

| Ký hiệu Chen | Cách vẽ trong sơ đồ |
|---|---|
| Thực thể mạnh | hình chữ nhật `[ ]` |
| Thực thể yếu (phụ thuộc thực thể khác để định danh) | chữ nhật viền kép `[[ ]]` |
| Mối quan hệ | hình thoi `{ }` |
| Thuộc tính | hình bầu dục `([ ])`; thuộc tính khóa được <u>gạch chân</u> |
| Thuộc tính dẫn xuất | bầu dục viền nét đứt |
| Tham gia toàn phần (bắt buộc) | đường đậm `===` |
| Tham gia một phần (không bắt buộc) | đường mảnh `---` |
| Bản số | nhãn trên cạnh: `1`, `N`, `M` |

### 2.1 Sơ đồ khái niệm tổng thể

```mermaid
flowchart LR
    classDef ent fill:#fde7ef,stroke:#b03060,stroke-width:2px,color:#000
    classDef weak fill:#fff3e0,stroke:#b26a00,stroke-width:2px,color:#000
    classDef rel fill:#e8f0fe,stroke:#1a56b0,color:#000

    ND["NGƯỜI DÙNG"]:::ent
    VT["VAI TRÒ"]:::ent
    NH["NHÀ HÀNG"]:::ent
    KV["KHU VỰC"]:::ent
    BAN["BÀN"]:::ent
    KG["KHUNG GIỜ"]:::ent
    DON["ĐƠN ĐẶT BÀN"]:::ent
    HD[["HÓA ĐƠN"]]:::weak
    GD[["GIAO DỊCH THANH TOÁN"]]:::weak
    HT[["PHIẾU HOÀN TIỀN"]]:::weak
    VC["VOUCHER"]:::ent
    MON["MÓN ĂN"]:::ent
    CB["COMBO"]:::ent
    TD[["THỰC ĐƠN CỦA ĐƠN"]]:::weak
    CD["CHỦ ĐỀ"]:::ent
    YCTT[["YÊU CẦU TRANG TRÍ"]]:::weak
    BANH["BÁNH"]:::ent
    QUA["QUÀ"]:::ent
    KB["KỊCH BẢN BẤT NGỜ"]:::ent
    DG[["ĐÁNH GIÁ"]]:::weak
    KN[["KHIẾU NẠI"]]:::weak
    PC["PHIẾU CHỜ"]:::ent
    YCQR[["YÊU CẦU QR"]]:::weak
    HTH["HỘI THOẠI"]:::ent

    r1{"có"}:::rel
    r2{"sở hữu"}:::rel
    r3{"chia"}:::rel
    r4{"gồm"}:::rel
    r5{"đặt"}:::rel
    r6{"ngồi bàn chính"}:::rel
    r6b{"ghép thêm"}:::rel
    r7{"thuộc ca"}:::rel
    r8{"tính tiền"}:::rel
    r9{"trả"}:::rel
    r10{"hoàn"}:::rel
    r11{"áp dụng"}:::rel
    r12{"gọi"}:::rel
    r13{"gồm món"}:::rel
    r14{"chọn combo"}:::rel
    r15{"trang trí theo"}:::rel
    r16{"kèm bánh"}:::rel
    r17{"kèm quà"}:::rel
    r18{"thực hiện"}:::rel
    r19{"được đánh giá"}:::rel
    r20{"bị khiếu nại"}:::rel
    r21{"bồi hoàn bằng"}:::rel
    r22{"xếp vào"}:::rel
    r23{"phát sinh"}:::rel
    r24{"trò chuyện"}:::rel
    r25{"gộp / tách"}:::rel

    ND ---|"M"| r1 ---|"N"| VT
    NH ===|"1"| r2 ---|"N"| KG
    NH ===|"1"| r3 ---|"N"| KV
    KV ---|"1"| r4 ===|"N"| BAN
    ND ---|"1"| r5 ===|"N"| DON
    DON ===|"N"| r6 ---|"1"| BAN
    DON ---|"M"| r6b ---|"N"| BAN
    DON ---|"N"| r7 ---|"1"| KG
    DON ---|"1"| r8 ===|"1"| HD
    DON ---|"1"| r9 ===|"N"| GD
    DON ---|"1"| r10 ===|"N"| HT
    VC ---|"1"| r11 ---|"N"| DON
    DON ---|"1"| r12 ===|"0..1"| TD
    TD ---|"M"| r13 ---|"N"| MON
    CB ---|"M"| r13
    TD ---|"N"| r14 ---|"0..1"| CB
    DON ---|"1"| r15 ===|"0..1"| YCTT
    YCTT ---|"N"| r15
    CD ---|"1"| r15
    DON ---|"1"| r16 ---|"N"| BANH
    DON ---|"1"| r17 ---|"N"| QUA
    DON ---|"1"| r18 ---|"N"| KB
    DON ---|"1"| r19 ===|"0..1"| DG
    DON ---|"1"| r20 ===|"N"| KN
    KN ---|"1"| r21 ---|"0..1"| VC
    PC ---|"N"| r22 ---|"0..1"| DON
    DON ---|"1"| r23 ===|"N"| YCQR
    ND ---|"0..1"| r24 ---|"N"| HTH
    DON ---|"1"| r25 ---|"N"| DON
```

> Đọc sơ đồ: *một* ĐƠN ĐẶT BÀN do *một* NGƯỜI DÙNG đặt (bắt buộc), ngồi *một* bàn chính và *có thể* ghép thêm nhiều bàn (quan hệ M:N qua `booking_extra_tables`); mỗi đơn có đúng một HÓA ĐƠN, nhiều GIAO DỊCH, tối đa một thực đơn / một yêu cầu trang trí / một đơn bánh / một đơn quà / một kịch bản (do bảng `booking_service_links` chỉ có 1 dòng/đơn – xem rà soát D4). Quan hệ "gộp / tách" là quan hệ đệ quy của ĐƠN (đơn nguồn → đơn đích, đơn gốc → đơn tách / khách đến thêm).

### 2.2 Phân hệ A – Người dùng · phân quyền

```mermaid
flowchart LR
    classDef ent fill:#fde7ef,stroke:#b03060,stroke-width:2px,color:#000
    classDef weak fill:#fff3e0,stroke:#b26a00,stroke-width:2px,color:#000
    classDef rel fill:#e8f0fe,stroke:#1a56b0,color:#000
    classDef att fill:#fff,stroke:#666,color:#000
    classDef der fill:#fff,stroke:#666,stroke-dasharray:4 3,color:#000

    ND["NGƯỜI DÙNG"]:::ent
    VT["VAI TRÒ"]:::ent
    XM[["MÃ XÁC MINH"]]:::weak
    SO[["SỞ THÍCH NGƯỜI ẤY"]]:::weak
    KNN[["NGÀY KỶ NIỆM"]]:::weak
    NK[["NHẬT KÝ THAO TÁC"]]:::weak
    NH["NHÀ HÀNG"]:::ent
    MON["MÓN / COMBO"]:::ent

    r1{"được gán"}:::rel
    r2{"xác minh"}:::rel
    r3{"ghi nhớ"}:::rel
    r4{"lưu kỷ niệm"}:::rel
    r5{"thực hiện"}:::rel
    r6{"yêu thích"}:::rel
    r7{"yêu thích"}:::rel

    ND ---|"M"| r1 ---|"N"| VT
    ND ---|"1"| r2 ===|"N"| XM
    ND ---|"1"| r3 ===|"N"| SO
    ND ---|"1"| r4 ===|"N"| KNN
    ND ---|"1"| r5 ===|"N"| NK
    ND ---|"M"| r6 ---|"N"| NH
    ND ---|"M"| r7 ---|"N"| MON

    a1(["<u>user_id</u>"]):::att --- ND
    a2(["email (duy nhất)"]):::att --- ND
    a3(["số điện thoại (duy nhất)"]):::att --- ND
    a4(["họ tên"]):::att --- ND
    a5(["mật khẩu băm"]):::att --- ND
    a6(["trạng thái ACTIVE/INACTIVE/LOCKED"]):::att --- ND
    a7(["tuổi"]):::der --- ND
    b1(["<u>role_id</u>"]):::att --- VT
    b2(["role_code"]):::att --- VT
    c1(["<u>verification_id</u>"]):::att --- XM
    c2(["loại EMAIL/PHONE/RECOVERY"]):::att --- XM
    c3(["mã OTP · hạn"]):::att --- XM
    d1(["hành động · bảng · id đích"]):::att --- NK
    r1 --- e1(["ngày gán"]):::att
```

### 2.3 Phân hệ B – Không gian · bàn · khung giờ

```mermaid
flowchart LR
    classDef ent fill:#fde7ef,stroke:#b03060,stroke-width:2px,color:#000
    classDef weak fill:#fff3e0,stroke:#b26a00,stroke-width:2px,color:#000
    classDef rel fill:#e8f0fe,stroke:#1a56b0,color:#000
    classDef att fill:#fff,stroke:#666,color:#000

    NH["NHÀ HÀNG"]:::ent
    CS[["CHÍNH SÁCH"]]:::weak
    PHI[["PHÍ DỊCH VỤ"]]:::weak
    MD[["ẢNH / VIDEO"]]:::weak
    KV["KHU VỰC"]:::ent
    BAN["BÀN"]:::ent
    ANH[["ẢNH BÀN"]]:::weak
    TUONG[["TƯỜNG / VẬT CẢN"]]:::weak
    KG["KHUNG GIỜ"]:::ent
    LICH[["LỊCH MỞ / ĐÓNG THEO NGÀY"]]:::weak
    GIU[["TRẠNG THÁI BÀN THEO CA"]]:::weak

    r1{"áp dụng"}:::rel
    r2{"thu"}:::rel
    r3{"giới thiệu"}:::rel
    r4{"chia thành"}:::rel
    r5{"đặt trong"}:::rel
    r6{"có ảnh"}:::rel
    r7{"vẽ"}:::rel
    r8{"phục vụ theo"}:::rel
    r9{"mở / đóng"}:::rel
    r10{"giữ chỗ"}:::rel

    NH ---|"1"| r1 ===|"N"| CS
    NH ---|"1"| r2 ===|"N"| PHI
    NH ---|"1"| r3 ===|"N"| MD
    NH ===|"1"| r4 ===|"N"| KV
    KV ---|"1"| r5 ===|"N"| BAN
    BAN ---|"1"| r6 ===|"N"| ANH
    NH ---|"1"| r7 ===|"N"| TUONG
    NH ===|"1"| r8 ===|"N"| KG
    KG ---|"1"| r9 ===|"N"| LICH
    BAN ---|"1"| r10 ===|"N"| GIU
    KG ---|"1"| r10

    n1(["<u>restaurant_id</u>"]):::att --- NH
    n2(["tên · địa chỉ · SĐT"]):::att --- NH
    n3(["ranh giới sơ đồ tầng"]):::att --- NH
    p1(["% cọc · % hoàn · giờ hủy tối thiểu"]):::att --- CS
    k1(["<u>area_id</u>"]):::att --- KV
    k2(["mức riêng tư · tầng"]):::att --- KV
    t1(["<u>table_id</u>"]):::att --- BAN
    t2(["số bàn · sức chứa"]):::att --- BAN
    t3(["phụ thu"]):::att --- BAN
    t4(["vị trí x,y · hình dạng · tầng"]):::att --- BAN
    t5(["cạnh cửa sổ · view · rèm · yên tĩnh"]):::att --- BAN
    g1(["<u>slot_id</u>"]):::att --- KG
    g2(["giờ bắt đầu · kết thúc"]):::att --- KG
    h1(["ngày · trạng thái AVAILABLE/HOLD/BOOKED/BLOCKED"]):::att --- GIU
```

### 2.4 Phân hệ C – Đặt bàn và dịch vụ đi kèm

```mermaid
flowchart LR
    classDef ent fill:#fde7ef,stroke:#b03060,stroke-width:2px,color:#000
    classDef weak fill:#fff3e0,stroke:#b26a00,stroke-width:2px,color:#000
    classDef rel fill:#e8f0fe,stroke:#1a56b0,color:#000
    classDef att fill:#fff,stroke:#666,color:#000
    classDef der fill:#fff,stroke:#666,stroke-dasharray:4 3,color:#000

    ND["NGƯỜI DÙNG"]:::ent
    DON["ĐƠN ĐẶT BÀN"]:::ent
    BAN["BÀN"]:::ent
    HD[["HÓA ĐƠN"]]:::weak
    CL[["VIỆC CHUẨN BỊ"]]:::weak
    NK[["NHẬT KÝ TIẾN TRÌNH"]]:::weak
    PC[["PHÂN CÔNG NHÂN SỰ"]]:::weak
    ANH[["ẢNH NGHIỆM THU"]]:::weak
    TT[["YÊU CẦU TRANG TRÍ"]]:::weak
    DB_[["ĐƠN BÁNH"]]:::weak
    DQ[["ĐƠN QUÀ"]]:::weak
    BN[["THỰC HIỆN BẤT NGỜ"]]:::weak
    TD[["THỰC ĐƠN"]]:::weak

    r1{"đặt"}:::rel
    r2{"ngồi"}:::rel
    r3{"ghép bàn"}:::rel
    r4{"có"}:::rel
    r5{"cần làm"}:::rel
    r6{"ghi"}:::rel
    r7{"giao cho"}:::rel
    r8{"nghiệm thu"}:::rel
    r9{"đi kèm"}:::rel
    r10{"gộp vào / tách từ"}:::rel

    ND ---|"1"| r1 ===|"N"| DON
    DON ===|"N"| r2 ---|"1"| BAN
    DON ---|"M"| r3 ---|"N"| BAN
    r3 --- x1(["phụ thu bàn ghép"]):::att
    DON ---|"1"| r4 ===|"1"| HD
    DON ---|"1"| r5 ===|"N"| CL
    DON ---|"1"| r6 ===|"N"| NK
    DON ---|"1"| r7 ===|"N"| PC
    PC ---|"N"| r7b{"là"}:::rel ---|"1"| ND
    DON ---|"1"| r8 ===|"N"| ANH
    DON ---|"1"| r9
    r9 ---|"0..1"| TT
    r9 ---|"0..1"| DB_
    r9 ---|"0..1"| DQ
    r9 ---|"0..1"| BN
    r9 ---|"0..1"| TD
    DON ---|"1"| r10 ---|"N"| DON

    d1(["<u>booking_id</u>"]):::att --- DON
    d2(["mã đơn (duy nhất)"]):::att --- DON
    d3(["ngày · giờ đến · giờ kết thúc"]):::att --- DON
    d4(["số khách · người đặt · SĐT · người ấy"]):::att --- DON
    d5(["trạng thái · loại hủy · kênh đặt"]):::att --- DON
    d6(["hạn chuyển cọc"]):::att --- DON
    d7(["giờ check-in · check-out"]):::att --- DON
    d8(["mã QR tại bàn"]):::att --- DON
    d9(["thời lượng ngồi"]):::der --- DON
    h1(["các khoản: bàn, trang trí, bánh, quà, món, chụp ảnh"]):::att --- HD
    h2(["giảm giá · cọc"]):::att --- HD
    h3(["tổng tiền"]):::der --- HD
    h4(["còn phải thu"]):::der --- HD
```

### 2.5 Phân hệ D, E – Thực đơn · trang trí · bánh · quà · bất ngờ

```mermaid
flowchart LR
    classDef ent fill:#fde7ef,stroke:#b03060,stroke-width:2px,color:#000
    classDef weak fill:#fff3e0,stroke:#b26a00,stroke-width:2px,color:#000
    classDef rel fill:#e8f0fe,stroke:#1a56b0,color:#000
    classDef att fill:#fff,stroke:#666,color:#000

    NH["NHÀ HÀNG"]:::ent
    MON["MÓN ĂN"]:::ent
    CB["COMBO"]:::ent
    TD[["THỰC ĐƠN CỦA ĐƠN"]]:::weak
    AU[["YÊU CẦU ĂN KIÊNG"]]:::weak
    CDE["CHỦ ĐỀ LÃNG MẠN"]:::ent
    KIEU["KIỂU TRANG TRÍ"]:::ent
    DV["DỊCH VỤ TRANG TRÍ"]:::ent
    YC[["YÊU CẦU TRANG TRÍ"]]:::weak
    BANH["BÁNH (danh mục)"]:::ent
    DBANH[["ĐƠN BÁNH"]]:::weak
    QUA["QUÀ (danh mục)"]:::ent
    DQUA[["ĐƠN QUÀ"]]:::weak
    KB["KỊCH BẢN"]:::ent
    TH[["THỰC HIỆN BẤT NGỜ"]]:::weak
    NHAC[["YÊU CẦU NHẠC / VIDEO"]]:::weak
    CHUP[["DỊCH VỤ CHỤP ẢNH"]]:::weak

    r1{"bán"}:::rel
    r2{"gồm"}:::rel
    r3{"theo combo"}:::rel
    r4{"gọi món"}:::rel
    r5{"lưu ý"}:::rel
    r6{"theo chủ đề"}:::rel
    r7{"theo kiểu"}:::rel
    r8{"thuê"}:::rel
    r9{"chọn"}:::rel
    r10{"chọn"}:::rel
    r11{"dùng"}:::rel
    r12{"kèm"}:::rel

    NH ===|"1"| r1 ---|"N"| MON
    CB ---|"M"| r2 ---|"N"| MON
    r2 --- q1(["số lượng · được đổi món"]):::att
    TD ---|"N"| r3 ---|"0..1"| CB
    TD ---|"M"| r4 ---|"N"| MON
    r4 --- q2(["SL · đơn giá · nguồn COMBO_DEFAULT/SWAPPED/EXTRA · phụ thu đổi · trạng thái bếp"]):::att
    TD ---|"1"| r5 ===|"N"| AU
    YC ---|"N"| r6 ---|"0..1"| CDE
    YC ---|"N"| r7 ---|"0..1"| KIEU
    YC ---|"M"| r8 ---|"N"| DV
    r8 --- q3(["SL · đơn giá"]):::att
    DBANH ---|"N"| r9 ---|"1"| BANH
    DQUA ---|"N"| r10 ---|"1"| QUA
    TH ---|"N"| r11 ---|"0..1"| KB
    TH ---|"1"| r12 ---|"0..1"| NHAC
    TH ---|"1"| r12 ---|"0..1"| CHUP

    m1(["<u>item_id</u> · tên · nhóm · giá · chay · dị ứng · trạng thái"]):::att --- MON
    c1(["<u>combo_id</u> · giá · giá KM · hạn KM · tối đa 10 món"]):::att --- CB
    b1(["<u>cake_order_id</u> · chữ viết · nến · màu · vị · cỡ · giờ ra bánh · đã duyệt mẫu"]):::att --- DBANH
    g1(["<u>gift_order_id</u> · lời nhắn · giờ trao · đã xác nhận"]):::att --- DQUA
    y1(["<u>decor_request_id</u> · tông màu · chủ đề tự thiết kế · giữ bí mật · trạng thái"]):::att --- YC
```

### 2.6 Phân hệ F, G – Thanh toán · hoàn tiền · voucher · đánh giá · khiếu nại

```mermaid
flowchart LR
    classDef ent fill:#fde7ef,stroke:#b03060,stroke-width:2px,color:#000
    classDef weak fill:#fff3e0,stroke:#b26a00,stroke-width:2px,color:#000
    classDef rel fill:#e8f0fe,stroke:#1a56b0,color:#000
    classDef att fill:#fff,stroke:#666,color:#000

    ND["NGƯỜI DÙNG"]:::ent
    DON["ĐƠN ĐẶT BÀN"]:::ent
    GD[["GIAO DỊCH"]]:::weak
    HT[["PHIẾU HOÀN TIỀN"]]:::weak
    VC["VOUCHER"]:::ent
    DG[["ĐÁNH GIÁ"]]:::weak
    ANH[["ẢNH ĐÁNH GIÁ"]]:::weak
    KN[["KHIẾU NẠI"]]:::weak
    BH[["BỒI HOÀN"]]:::weak

    r1{"thanh toán"}:::rel
    r2{"thu tiền"}:::rel
    r3{"hoàn cọc"}:::rel
    r4{"áp mã"}:::rel
    r5{"lưu vào ví"}:::rel
    r6{"dành riêng"}:::rel
    r7{"đánh giá"}:::rel
    r8{"kèm ảnh"}:::rel
    r9{"khiếu nại"}:::rel
    r10{"giải quyết"}:::rel
    r11{"phát hành"}:::rel

    DON ---|"1"| r1 ===|"N"| GD
    ND ---|"0..1 nhân viên"| r2 ---|"N"| GD
    DON ---|"1"| r3 ===|"N"| HT
    VC ---|"0..1"| r4 ---|"N"| DON
    ND ---|"M"| r5 ---|"N"| VC
    ND ---|"0..1"| r6 ---|"N"| VC
    ND ---|"1"| r7 ===|"N"| DG
    DON ---|"1"| r7
    DG ---|"1"| r8 ===|"N"| ANH
    ND ---|"1"| r9 ===|"N"| KN
    DON ---|"1"| r9
    KN ---|"1"| r10 ===|"0..1"| BH
    KN ---|"1"| r11 ---|"0..1"| VC

    p1(["<u>payment_id</u> · loại DEPOSIT/FULL_PREPAY/REMAINING_AT_STORE"]):::att --- GD
    p2(["phương thức CASH/QR · mã GD · số tiền · trạng thái · tiền khách đưa · tiền thối"]):::att --- GD
    h1(["<u>refund_id</u> · lý do · phí hủy · số tiền hoàn · trạng thái"]):::att --- HT
    v1(["<u>coupon_id</u> · mã (duy nhất) · PERCENT/FIXED · giá trị · đơn tối thiểu · giảm tối đa"]):::att --- VC
    v2(["hiệu lực từ–đến · lượt còn lại · lượt/khách · bật/tắt"]):::att --- VC
    d1(["<u>review_id</u> · 5 điểm 1–5 · nội dung · phản hồi"]):::att --- DG
    k1(["<u>complaint_id</u> · loại · nội dung · trạng thái"]):::att --- KN
    b1(["loại REFUND/REFUND_PARTIAL/VOUCHER/GIFT/FREE_DECOR · số tiền · mã voucher"]):::att --- BH
```

### 2.7 Phân hệ H, I, J – Hàng chờ · QR tại bàn · chat · thông báo · cấu hình

```mermaid
flowchart LR
    classDef ent fill:#fde7ef,stroke:#b03060,stroke-width:2px,color:#000
    classDef weak fill:#fff3e0,stroke:#b26a00,stroke-width:2px,color:#000
    classDef rel fill:#e8f0fe,stroke:#1a56b0,color:#000
    classDef att fill:#fff,stroke:#666,color:#000

    PC["PHIẾU CHỜ"]:::ent
    MT[["MÓN GỌI TRƯỚC"]]:::weak
    MON["MÓN ĂN"]:::ent
    DON["ĐƠN ĐẶT BÀN"]:::ent
    BAN["BÀN"]:::ent
    YC[["YÊU CẦU QR"]]:::weak
    TB[["THÔNG BÁO CHUÔNG"]]:::weak
    HTH["HỘI THOẠI"]:::ent
    TN[["TIN NHẮN"]]:::weak
    ND["NGƯỜI DÙNG"]:::ent
    TS["THAM SỐ HỆ THỐNG"]:::ent

    r1{"gọi trước"}:::rel
    r2{"ưu tiên cho"}:::rel
    r3{"xếp vào"}:::rel
    r4{"được gán"}:::rel
    r5{"gửi từ bàn"}:::rel
    r6{"xử lý"}:::rel
    r7{"báo"}:::rel
    r8{"gồm"}:::rel
    r9{"mở"}:::rel
    r10{"cập nhật"}:::rel

    PC ---|"1"| r1 ===|"N"| MT
    MT ---|"N"| r1b{"là"}:::rel ---|"1"| MON
    PC ---|"N"| r2 ---|"0..1"| DON
    PC ---|"1"| r3 ---|"0..1"| DON
    PC ---|"N"| r4 ---|"0..1"| BAN
    DON ---|"1"| r5 ===|"N"| YC
    YC ---|"N"| r6 ---|"0..1"| ND
    DON ---|"0..1"| r7 ---|"N"| TB
    HTH ---|"1"| r8 ===|"N"| TN
    ND ---|"0..1"| r9 ---|"N"| HTH
    ND ---|"0..1"| r10 ---|"N"| TS

    w1(["<u>waitlist_id</u> · số phiếu W/P · tên · SĐT · số khách · ưu tiên · số lần gọi · trạng thái · mã QR gọi trước"]):::att --- PC
    q1(["<u>request_id</u> · loại ORDER_ITEM/CALL_STAFF/PAYMENT · món · SL · ghi chú · trạng thái"]):::att --- YC
    c1(["<u>conversation_id</u> · token khách vãng lai · chế độ BOT/LIVE · trạng thái · tin chưa đọc"]):::att --- HTH
    s1(["<u>param_key</u> · giá trị · nhóm · kiểu"]):::att --- TS
```

---

## 3. ERD mức logic / vật lý (Crow's Foot)

Sinh tự động từ metadata thật của SQL Server (`INFORMATION_SCHEMA.COLUMNS`, `sys.foreign_keys`, `sys.indexes`), sau đó bổ sung các quan hệ mà code đang dùng nhưng DB **không có** khóa ngoại.

**Quy ước**

| Ký hiệu | Ý nghĩa |
|---|---|
| `PK` / `FK` / `UK` | khóa chính / khóa ngoại / ràng buộc duy nhất |
| chuỗi sau tên cột | độ dài · NULL / NOT NULL · ghi chú |
| đường liền `──` | khóa ngoại có thật trong DB |
| đường đứt `┄┄` | quan hệ **logic**: code JOIN/ghi theo cột này nhưng DB **thiếu FOREIGN KEY** |
| `││` / `│o` phía bảng cha | cột FK NOT NULL (bắt buộc có cha) / cột FK cho phép NULL |
| `o{` / `o│` phía bảng con | 0..N / 0..1 (cột FK có UNIQUE) |
| nhãn `(xóa lan)` / `(set null)` | `ON DELETE CASCADE` / `ON DELETE SET NULL` |
| "KHÔNG dùng trong code" | cột không được bất kỳ file Java/JSP/JS nào nhắc tới (xem rà soát D2) |

Tổng: **66 bảng nghiệp vụ, 69 khóa ngoại thật + 29 quan hệ thiếu khóa ngoại**.

### 3.0 Bản đồ quan hệ toàn hệ thống (chỉ tên bảng)

```mermaid
erDiagram
    booking_cake_orders |o--o{ booking_service_links : "cake_order_id"
    booking_decor_requests ||--o{ booking_decor_details : "decor_request_id (xóa lan)"
    booking_decor_requests |o--o{ booking_service_links : "decor_request_id"
    booking_gift_orders |o--o{ booking_service_links : "gift_order_id"
    booking_media_requests |o--o{ booking_surprise_executions : "media_req_id"
    booking_menu_orders ||--o{ booking_dietary_requirements : "menu_order_id (xóa lan)"
    booking_menu_orders ||--o{ booking_menu_item_details : "menu_order_id (xóa lan)"
    booking_menu_orders |o--o{ booking_service_links : "menu_order_id"
    booking_photography_services |o--o{ booking_surprise_executions : "photo_service_id"
    booking_reviews ||--o{ review_photos : "review_id (xóa lan)"
    booking_surprise_executions |o--o{ booking_service_links : "surprise_execution_id"
    bookings ||..o{ booking_extra_tables : "booking_id (thiếu FK)"
    bookings ||..o{ table_qr_requests : "booking_id (thiếu FK)"
    bookings ||--o{ booking_payments : "booking_id (xóa lan)"
    bookings ||--o{ booking_refunds : "booking_id"
    bookings ||--o{ customer_complaints : "booking_id"
    bookings ||--o{ event_prep_checklists : "booking_id (xóa lan)"
    bookings ||--o{ event_progress_logs : "booking_id (xóa lan)"
    bookings ||--o{ event_setup_proof_photos : "booking_id (xóa lan)"
    bookings ||--o{ event_staff_assignments : "booking_id"
    bookings ||--o| booking_bill_summaries : "booking_id (xóa lan)"
    bookings ||--o| booking_reviews : "booking_id"
    bookings ||--o| booking_service_links : "booking_id (xóa lan)"
    bookings |o..o{ booking_extra_tables : "source_booking_id (thiếu FK)"
    bookings |o..o{ bookings : "merged_into_booking_id (thiếu FK)"
    bookings |o..o{ bookings : "parent_booking_id (thiếu FK)"
    bookings |o..o{ bookings : "split_from_booking_id (thiếu FK)"
    bookings |o..o{ staff_notifications : "booking_id (thiếu FK)"
    bookings |o..o{ waitlist_entries : "priority_booking_id (thiếu FK)"
    bookings |o..o{ waitlist_entries : "seated_booking_id (thiếu FK)"
    cake_catalog ||--o{ booking_cake_orders : "cake_id"
    chat_conversations ||..o{ chat_messages : "conversation_id (thiếu FK)"
    couple_combos ||--o{ combo_details : "combo_id (xóa lan)"
    couple_combos |o--o{ booking_menu_orders : "combo_id"
    couple_combos |o--o{ theme_combo_trend_analytics : "top_combo_id"
    couple_combos |o--o{ user_favorite_menu_items : "combo_id"
    coupons ||..o{ user_claimed_vouchers : "coupon_id (thiếu FK)"
    customer_complaints ||--o| complaint_compensations : "complaint_id (xóa lan)"
    customer_complaints |o..o{ coupons : "source_complaint_id (thiếu FK)"
    decor_services ||--o{ booking_decor_details : "service_id"
    decor_styles |o..o{ booking_decor_requests : "decor_style_id (thiếu FK)"
    gift_catalog ||--o{ booking_gift_orders : "gift_id"
    menu_items ||..o{ waitlist_preorder_items : "item_id (thiếu FK)"
    menu_items ||--o{ booking_menu_item_details : "item_id"
    menu_items ||--o{ combo_details : "item_id"
    menu_items |o..o{ booking_menu_item_details : "original_item_id (thiếu FK)"
    menu_items |o..o{ table_qr_requests : "item_id (thiếu FK)"
    menu_items |o--o{ user_favorite_menu_items : "item_id"
    restaurant_areas |o--o{ tables : "area_id (xóa lan)"
    restaurants ||..o{ slot_date_schedules : "restaurant_id (thiếu FK)"
    restaurants ||..o{ tables : "restaurant_id (thiếu FK)"
    restaurants ||--o{ bookings : "restaurant_id"
    restaurants ||--o{ couple_combos : "restaurant_id (xóa lan)"
    restaurants ||--o{ daily_restaurant_analytics : "restaurant_id"
    restaurants ||--o{ floor_plan_walls : "restaurant_id (xóa lan)"
    restaurants ||--o{ menu_items : "restaurant_id (xóa lan)"
    restaurants ||--o{ restaurant_areas : "restaurant_id (xóa lan)"
    restaurants ||--o{ restaurant_media : "restaurant_id (xóa lan)"
    restaurants ||--o{ restaurant_policies : "restaurant_id (xóa lan)"
    restaurants ||--o{ restaurant_service_fees : "restaurant_id (xóa lan)"
    restaurants ||--o{ time_slots : "restaurant_id (xóa lan)"
    restaurants ||--o{ user_favorite_restaurants : "restaurant_id (xóa lan)"
    roles ||--o{ user_roles : "role_id (xóa lan)"
    romantic_themes ||--o{ theme_gallery : "theme_id (xóa lan)"
    romantic_themes |o--o{ booking_decor_requests : "theme_id"
    romantic_themes |o--o{ theme_combo_trend_analytics : "top_theme_id"
    surprise_scripts |o--o{ booking_surprise_executions : "script_id"
    tables ||..o{ booking_extra_tables : "table_id (thiếu FK)"
    tables ||--o{ bookings : "table_id"
    tables ||--o{ table_availability_slots : "table_id (xóa lan)"
    tables ||--o{ table_photos : "table_id (xóa lan)"
    tables |o..o{ table_qr_requests : "table_id (thiếu FK)"
    tables |o..o{ waitlist_entries : "assigned_table_id (thiếu FK)"
    time_slots ||..o{ slot_date_schedules : "slot_id (thiếu FK)"
    time_slots ||--o{ table_availability_slots : "slot_id"
    time_slots |o--o{ bookings : "slot_id"
    time_slots |o--o{ couple_combos : "applicable_slot_id"
    users ||..o{ user_claimed_vouchers : "user_id (thiếu FK)"
    users ||--o{ booking_reviews : "user_id"
    users ||--o{ bookings : "user_id"
    users ||--o{ couple_anniversaries : "user_id (xóa lan)"
    users ||--o{ customer_complaints : "user_id"
    users ||--o{ event_staff_assignments : "staff_id"
    users ||--o{ partner_preferences : "user_id (xóa lan)"
    users ||--o{ staff_audit_logs : "staff_id"
    users ||--o{ user_favorite_menu_items : "user_id (xóa lan)"
    users ||--o{ user_favorite_restaurants : "user_id (xóa lan)"
    users ||--o{ user_roles : "user_id (xóa lan)"
    users ||--o{ user_verifications : "user_id (xóa lan)"
    users |o..o{ booking_payments : "collected_by_staff_id (thiếu FK)"
    users |o..o{ chat_conversations : "customer_id (thiếu FK)"
    users |o..o{ system_parameters : "updated_by (thiếu FK)"
    users |o..o{ table_availability_slots : "held_by_user_id (thiếu FK)"
    users |o..o{ table_qr_requests : "handled_by (thiếu FK)"
    users |o--o{ coupons : "assigned_user_id"
    users |o--o{ event_prep_checklists : "completed_by_staff_id"
    users |o--o{ user_search_histories : "user_id (set null)"
    waitlist_entries ||..o{ waitlist_preorder_items : "waitlist_id (thiếu FK)"
```

### 3.1 A. Khách hàng · tài khoản · phân quyền

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `couple_combos` (phân hệ D), `menu_items` (phân hệ D), `restaurants` (phân hệ B).

```mermaid
erDiagram
    users {
        int user_id PK "NOT NULL"
        nvarchar email UK "255 · NOT NULL"
        varchar phone_number UK "20 · NULL"
        nvarchar password_hash "255 · NOT NULL"
        nvarchar full_name "100 · NOT NULL"
        nvarchar avatar_url "500 · NULL"
        date dob "NULL"
        nvarchar status "20 · NOT NULL"
        datetime2 created_at "NOT NULL"
        datetime2 updated_at "NOT NULL"
        bit is_active "NOT NULL"
    }
    roles {
        int role_id PK "NOT NULL"
        varchar role_code UK "50 · NOT NULL"
        nvarchar role_name "100 · NOT NULL"
        nvarchar description "255 · NULL"
    }
    user_roles {
        int user_id PK, FK "NOT NULL"
        int role_id PK, FK "NOT NULL"
        datetime2 assigned_at "NOT NULL"
    }
    user_verifications {
        int verification_id PK "NOT NULL"
        int user_id FK "NOT NULL"
        nvarchar type "20 · NOT NULL"
        varchar code "10 · NOT NULL"
        datetime2 expires_at "NOT NULL"
        bit is_verified "NOT NULL"
    }
    partner_preferences {
        int preference_id PK "NOT NULL"
        int user_id FK "NOT NULL"
        nvarchar favorite_flower "100 · NULL"
        nvarchar favorite_color "50 · NULL"
        nvarchar favorite_music_genre "100 · NULL"
        nvarchar favorite_cuisine "100 · NULL"
        nvarchar allergies "255 · NULL"
        nvarchar partner_name "100 · NULL"
    }
    couple_anniversaries {
        int anniversary_id PK "NOT NULL"
        int user_id FK "NOT NULL"
        nvarchar partner_name "100 · NOT NULL"
        date partner_dob "NULL"
        nvarchar anniversary_type "50 · NOT NULL"
        date anniversary_date "NOT NULL"
        nvarchar notes "255 · NULL"
    }
    user_favorite_restaurants {
        int favorite_id PK "NOT NULL"
        int user_id FK, UK "NOT NULL"
        int restaurant_id FK, UK "NOT NULL"
        datetime2 created_at "NOT NULL"
    }
    user_favorite_menu_items {
        int fav_menu_id PK "NOT NULL"
        int user_id FK "NOT NULL"
        int combo_id FK "NULL"
        int item_id FK "NULL"
        datetime2 created_at "NOT NULL"
    }
    user_search_histories {
        int search_id PK "NOT NULL"
        int user_id FK "NULL"
        nvarchar search_keyword "255 · NULL"
        nvarchar applied_filters_json "max · NULL"
        datetime2 created_at "NOT NULL"
    }
    staff_audit_logs {
        int log_id PK "NOT NULL"
        int staff_id FK "NOT NULL"
        varchar action "50 · NOT NULL"
        varchar target_table "50 · NOT NULL"
        int target_id "NULL"
        nvarchar description "max · NULL"
        datetime2 created_at "NOT NULL"
    }
    couple_combos {
        int combo_id PK "NOT NULL"
    }
    menu_items {
        int item_id PK "NOT NULL"
    }
    restaurants {
        int restaurant_id PK "NOT NULL"
    }
    users ||--o{ couple_anniversaries : "user_id (xóa lan)"
    users ||--o{ partner_preferences : "user_id (xóa lan)"
    users ||--o{ staff_audit_logs : "staff_id"
    couple_combos |o--o{ user_favorite_menu_items : "combo_id"
    menu_items |o--o{ user_favorite_menu_items : "item_id"
    users ||--o{ user_favorite_menu_items : "user_id (xóa lan)"
    restaurants ||--o{ user_favorite_restaurants : "restaurant_id (xóa lan)"
    users ||--o{ user_favorite_restaurants : "user_id (xóa lan)"
    roles ||--o{ user_roles : "role_id (xóa lan)"
    users ||--o{ user_roles : "user_id (xóa lan)"
    users |o--o{ user_search_histories : "user_id (set null)"
    users ||--o{ user_verifications : "user_id (xóa lan)"
```

### 3.2 B. Nhà hàng · không gian · bàn · khung giờ

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `users` (phân hệ A).

```mermaid
erDiagram
    restaurants {
        int restaurant_id PK "NOT NULL"
        nvarchar restaurant_name "150 · NOT NULL"
        varchar phone "20 · NOT NULL"
        nvarchar email "255 · NULL"
        nvarchar address "255 · NOT NULL"
        nvarchar district "100 · NOT NULL"
        nvarchar city "100 · NOT NULL"
        decimal latitude "9,6 · NULL"
        decimal longitude "9,6 · NULL"
        nvarchar cuisine_type "100 · NOT NULL"
        decimal avg_price_per_couple "18,2 · NOT NULL"
        decimal romantic_rating "3,2 · NULL"
        nvarchar status "20 · NOT NULL"
        nvarchar description "max · NULL"
        bit is_setup_completed "NOT NULL · KHÔNG dùng trong code"
        varchar floor_shape_preset "30 · NOT NULL"
        nvarchar floor_boundary_points "max · NULL"
    }
    restaurant_policies {
        int policy_id PK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        int cancellation_lead_hours "NOT NULL"
        decimal refund_percentage "5,2 · NOT NULL"
        decimal deposit_requirement_percent "5,2 · NOT NULL"
        int max_hold_time_minutes "NULL"
        nvarchar policy_terms "max · NULL"
    }
    restaurant_service_fees {
        int fee_id PK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        nvarchar fee_name "100 · NOT NULL"
        decimal amount "18,2 · NOT NULL"
        bit is_percentage "NOT NULL"
    }
    restaurant_media {
        int media_id PK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        varchar media_type "10 · NOT NULL"
        nvarchar media_url "500 · NOT NULL"
        nvarchar caption "255 · NULL"
        bit is_featured "NOT NULL"
    }
    restaurant_areas {
        int area_id PK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        nvarchar area_name "100 · NOT NULL"
        nvarchar privacy_level "30 · NOT NULL"
        nvarchar description "255 · NULL"
        int pos_x "NOT NULL"
        int pos_y "NOT NULL"
        int width "NOT NULL"
        int height "NOT NULL"
        varchar color_theme "20 · NOT NULL"
        int floor_number "NOT NULL"
        nvarchar floor_name "80 · NOT NULL"
        nvarchar cover_image_url "500 · NULL"
    }
    tables {
        int table_id PK "NOT NULL"
        int area_id FK "NULL"
        varchar table_number "20 · NOT NULL"
        int capacity "NOT NULL"
        bit is_window_side "NOT NULL"
        bit has_city_view "NOT NULL"
        bit has_curtain_divider "NOT NULL"
        bit is_quiet_zone "NOT NULL"
        decimal surcharge "18,2 · NULL"
        nvarchar status "20 · NOT NULL"
        int restaurant_id FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        int pos_x "NOT NULL"
        int pos_y "NOT NULL"
        int width "NOT NULL"
        int height "NOT NULL"
        int rotation "NOT NULL"
        varchar shape_type "20 · NOT NULL"
        nvarchar view_description "255 · NULL"
        int floor_number "NOT NULL"
        varchar table_type "30 · NOT NULL · KHÔNG dùng trong code"
        datetime2 cleaning_until "NULL"
    }
    table_photos {
        int photo_id PK "NOT NULL"
        int table_id FK "NOT NULL"
        nvarchar photo_url "max · NOT NULL"
    }
    floor_plan_walls {
        int wall_id PK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        varchar wall_type "30 · NOT NULL"
        nvarchar label "100 · NULL"
        int pos_x "NOT NULL"
        int pos_y "NOT NULL"
        int width "NOT NULL"
        int height "NOT NULL"
        int rotation "NOT NULL"
        varchar color "20 · NOT NULL"
        int floor_number "NOT NULL"
    }
    time_slots {
        int slot_id PK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        nvarchar slot_name "50 · NOT NULL"
        time start_time "NOT NULL"
        time end_time "NOT NULL"
        decimal slot_surcharge "18,2 · NULL"
        bit is_deleted "NOT NULL"
    }
    slot_date_schedules {
        int schedule_id PK "NOT NULL"
        int restaurant_id FK, UK "NOT NULL · FK logic: DB thiếu ràng buộc"
        int slot_id FK, UK "NOT NULL · FK logic: DB thiếu ràng buộc"
        date schedule_date UK "NOT NULL"
        bit is_open "NOT NULL"
    }
    table_availability_slots {
        int availability_id PK "NOT NULL"
        int table_id FK, UK "NOT NULL"
        int slot_id FK, UK "NOT NULL"
        date booking_date UK "NOT NULL"
        nvarchar status "20 · NOT NULL"
        datetime2 hold_expires_at "NULL"
        int held_by_user_id FK "NULL · FK logic: DB thiếu ràng buộc"
    }
    users {
        int user_id PK "NOT NULL"
    }
    restaurants ||--o{ floor_plan_walls : "restaurant_id (xóa lan)"
    restaurants ||--o{ restaurant_areas : "restaurant_id (xóa lan)"
    restaurants ||--o{ restaurant_media : "restaurant_id (xóa lan)"
    restaurants ||--o{ restaurant_policies : "restaurant_id (xóa lan)"
    restaurants ||--o{ restaurant_service_fees : "restaurant_id (xóa lan)"
    time_slots ||--o{ table_availability_slots : "slot_id"
    tables ||--o{ table_availability_slots : "table_id (xóa lan)"
    tables ||--o{ table_photos : "table_id (xóa lan)"
    restaurant_areas |o--o{ tables : "area_id (xóa lan)"
    restaurants ||--o{ time_slots : "restaurant_id (xóa lan)"
    restaurants ||..o{ tables : "restaurant_id (thiếu FK)"
    restaurants ||..o{ slot_date_schedules : "restaurant_id (thiếu FK)"
    time_slots ||..o{ slot_date_schedules : "slot_id (thiếu FK)"
    users |o..o{ table_availability_slots : "held_by_user_id (thiếu FK)"
```

### 3.3 C. Đặt bàn (lõi) · vận hành sự kiện · QR tại bàn

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `booking_cake_orders` (phân hệ E), `booking_decor_requests` (phân hệ E), `booking_gift_orders` (phân hệ E), `booking_menu_orders` (phân hệ D), `booking_surprise_executions` (phân hệ E), `restaurants` (phân hệ B), `time_slots` (phân hệ B), `tables` (phân hệ B), `users` (phân hệ A), `menu_items` (phân hệ D).

```mermaid
erDiagram
    bookings {
        int booking_id PK "NOT NULL"
        varchar booking_code UK "50 · NOT NULL"
        int user_id FK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        int table_id FK "NOT NULL"
        int slot_id FK "NULL"
        date booking_date "NOT NULL"
        int guest_count "NOT NULL"
        decimal duration_hours "3,1 · NULL"
        nvarchar booker_name "100 · NOT NULL"
        varchar booker_phone "20 · NOT NULL"
        nvarchar partner_name "100 · NULL"
        nvarchar special_notes "max · NULL"
        nvarchar booking_status "30 · NOT NULL"
        datetime2 created_at "NOT NULL"
        time start_time "NULL"
        time end_time "NULL"
        int buffer_minutes "NOT NULL"
        int extended_minutes "NOT NULL · KHÔNG dùng trong code"
        varchar overstay_status "20 · NOT NULL · KHÔNG dùng trong code"
        datetime2 checked_in_at "NULL"
        datetime2 checked_out_at "NULL"
        nvarchar occasion_type "100 · NULL · KHÔNG dùng trong code"
        nvarchar receptionist_name "100 · NULL · KHÔNG dùng trong code"
        nvarchar waiter_name "100 · NULL · KHÔNG dùng trong code"
        nvarchar decorator_name "100 · NULL · KHÔNG dùng trong code"
        nvarchar chef_name "100 · NULL · KHÔNG dùng trong code"
        nvarchar photographer_name "100 · NULL · KHÔNG dùng trong code"
        bit step1_table_arranged "NOT NULL · KHÔNG dùng trong code"
        bit step2_decor_completed "NOT NULL · KHÔNG dùng trong code"
        bit step3_cake_gift_ready "NOT NULL · KHÔNG dùng trong code"
        bit step4_audio_light_tested "NOT NULL · KHÔNG dùng trong code"
        nvarchar inspection_photo_url "max · NULL · KHÔNG dùng trong code"
        nvarchar inspection_note "500 · NULL · KHÔNG dùng trong code"
        datetime2 actual_checkin_at "NULL"
        datetime2 deposit_deadline_at "NULL · KHÔNG dùng trong code"
        varchar booking_channel "20 · NOT NULL"
        bit requires_deposit "NOT NULL · KHÔNG dùng trong code"
        int parent_booking_id FK "NULL · FK logic: DB thiếu ràng buộc · KHÔNG dùng trong code"
        varchar group_code "40 · NULL · KHÔNG dùng trong code"
        bit service_completed "NOT NULL · KHÔNG dùng trong code"
        datetime2 service_completed_at "NULL · KHÔNG dùng trong code"
        datetime2 payment_deadline "NULL"
        varchar applied_coupon_code "50 · NULL · tham chiếu coupons.code (theo giá trị)"
        int merged_into_booking_id FK "NULL · FK logic: DB thiếu ràng buộc"
        int split_from_booking_id FK "NULL · FK logic: DB thiếu ràng buộc"
        decimal overtime_extra_fee "18,2 · NOT NULL"
        varchar link_type "20 · NULL"
        varchar table_qr_token "64 · NULL"
        datetime2 reminder_sent_at "NULL"
        varchar cancel_type "30 · NULL"
        datetime2 cancelled_at "NULL"
    }
    booking_extra_tables {
        int id PK "NOT NULL"
        int booking_id FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        int table_id FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        decimal surcharge "18,2 · NOT NULL"
        int source_booking_id FK "NULL · FK logic: DB thiếu ràng buộc"
        datetime2 added_at "NOT NULL · KHÔNG dùng trong code"
    }
    booking_service_links {
        int link_id PK "NOT NULL"
        int booking_id FK, UK "NOT NULL"
        int decor_request_id FK "NULL"
        int cake_order_id FK "NULL"
        int gift_order_id FK "NULL"
        int menu_order_id FK "NULL"
        int surprise_execution_id FK "NULL"
    }
    booking_bill_summaries {
        int bill_id PK "NOT NULL"
        int booking_id FK, UK "NOT NULL"
        decimal table_surcharge "18,2 · NULL"
        decimal decor_cost "18,2 · NULL"
        decimal cake_cost "18,2 · NULL"
        decimal gift_cost "18,2 · NULL"
        decimal menu_cost "18,2 · NULL"
        decimal photography_cost "18,2 · NULL"
        decimal discount_amount "18,2 · NULL"
        decimal total_amount "18,2 · NOT NULL"
        decimal deposit_amount "18,2 · NOT NULL"
        decimal remaining_amount "18,2 · NOT NULL"
        decimal overtime_fee "18,2 · NOT NULL · KHÔNG dùng trong code"
        decimal paid_amount "18,2 · NOT NULL · KHÔNG dùng trong code"
    }
    event_prep_checklists {
        int checklist_id PK "NOT NULL"
        int booking_id FK "NOT NULL"
        nvarchar item_name "150 · NOT NULL"
        bit is_completed "NOT NULL"
        datetime2 completed_at "NULL"
        int completed_by_staff_id FK "NULL"
        varchar service_type "20 · NULL"
    }
    event_progress_logs {
        int log_id PK "NOT NULL"
        int booking_id FK "NOT NULL"
        nvarchar status_step "100 · NOT NULL"
        nvarchar note "255 · NULL"
        datetime2 logged_at "NOT NULL"
    }
    event_setup_proof_photos {
        int proof_id PK "NOT NULL"
        int booking_id FK "NOT NULL"
        nvarchar photo_url "500 · NOT NULL"
        datetime2 uploaded_at "NOT NULL"
        bit sent_to_customer "NOT NULL"
    }
    event_staff_assignments {
        int assignment_id PK "NOT NULL"
        int booking_id FK "NOT NULL"
        int staff_id FK "NOT NULL"
        nvarchar assigned_role "50 · NOT NULL"
        datetime2 assigned_at "NOT NULL"
        datetime2 completed_at "NULL"
    }
    staff_notifications {
        int notification_id PK "NOT NULL"
        int booking_id FK "NULL · FK logic: DB thiếu ràng buộc"
        varchar table_number "20 · NULL"
        nvarchar title "200 · NOT NULL"
        nvarchar message "500 · NULL"
        varchar type "30 · NOT NULL"
        bit is_read "NOT NULL"
        datetime2 created_at "NOT NULL"
        nvarchar link_path "300 · NULL"
    }
    table_qr_requests {
        int request_id PK "NOT NULL"
        int booking_id FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        int table_id FK "NULL · FK logic: DB thiếu ràng buộc"
        varchar request_type "20 · NOT NULL"
        int item_id FK "NULL · FK logic: DB thiếu ràng buộc"
        int quantity "NULL"
        nvarchar note "500 · NULL"
        varchar status "20 · NOT NULL"
        datetime2 created_at "NOT NULL"
        int handled_by FK "NULL · FK logic: DB thiếu ràng buộc"
        datetime2 handled_at "NULL"
    }
    booking_cake_orders {
        int cake_order_id PK "NOT NULL"
    }
    booking_decor_requests {
        int decor_request_id PK "NOT NULL"
    }
    booking_gift_orders {
        int gift_order_id PK "NOT NULL"
    }
    booking_menu_orders {
        int menu_order_id PK "NOT NULL"
    }
    booking_surprise_executions {
        int execution_id PK "NOT NULL"
    }
    restaurants {
        int restaurant_id PK "NOT NULL"
    }
    time_slots {
        int slot_id PK "NOT NULL"
    }
    tables {
        int table_id PK "NOT NULL"
    }
    users {
        int user_id PK "NOT NULL"
    }
    menu_items {
        int item_id PK "NOT NULL"
    }
    bookings ||--o| booking_bill_summaries : "booking_id (xóa lan)"
    bookings ||--o| booking_service_links : "booking_id (xóa lan)"
    booking_cake_orders |o--o{ booking_service_links : "cake_order_id"
    booking_decor_requests |o--o{ booking_service_links : "decor_request_id"
    booking_gift_orders |o--o{ booking_service_links : "gift_order_id"
    booking_menu_orders |o--o{ booking_service_links : "menu_order_id"
    booking_surprise_executions |o--o{ booking_service_links : "surprise_execution_id"
    restaurants ||--o{ bookings : "restaurant_id"
    time_slots |o--o{ bookings : "slot_id"
    tables ||--o{ bookings : "table_id"
    users ||--o{ bookings : "user_id"
    bookings ||--o{ event_prep_checklists : "booking_id (xóa lan)"
    users |o--o{ event_prep_checklists : "completed_by_staff_id"
    bookings ||--o{ event_progress_logs : "booking_id (xóa lan)"
    bookings ||--o{ event_setup_proof_photos : "booking_id (xóa lan)"
    bookings ||--o{ event_staff_assignments : "booking_id"
    users ||--o{ event_staff_assignments : "staff_id"
    bookings ||..o{ booking_extra_tables : "booking_id (thiếu FK)"
    tables ||..o{ booking_extra_tables : "table_id (thiếu FK)"
    bookings |o..o{ booking_extra_tables : "source_booking_id (thiếu FK)"
    bookings |o..o{ bookings : "merged_into_booking_id (thiếu FK)"
    bookings |o..o{ bookings : "split_from_booking_id (thiếu FK)"
    bookings |o..o{ bookings : "parent_booking_id (thiếu FK)"
    bookings |o..o{ staff_notifications : "booking_id (thiếu FK)"
    bookings ||..o{ table_qr_requests : "booking_id (thiếu FK)"
    tables |o..o{ table_qr_requests : "table_id (thiếu FK)"
    menu_items |o..o{ table_qr_requests : "item_id (thiếu FK)"
    users |o..o{ table_qr_requests : "handled_by (thiếu FK)"
```

### 3.4 D. Thực đơn · combo

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `time_slots` (phân hệ B), `restaurants` (phân hệ B).

```mermaid
erDiagram
    menu_items {
        int item_id PK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        nvarchar item_name "150 · NOT NULL"
        nvarchar category "50 · NOT NULL"
        decimal unit_price "18,2 · NOT NULL"
        nvarchar image_url "500 · NULL"
        bit is_vegetarian "NOT NULL"
        nvarchar allergen_ingredients "255 · NULL"
        nvarchar status "20 · NOT NULL"
    }
    couple_combos {
        int combo_id PK "NOT NULL"
        int restaurant_id FK "NOT NULL"
        nvarchar combo_name "150 · NOT NULL"
        nvarchar combo_type "50 · NOT NULL"
        int total_items_count "NOT NULL"
        decimal combo_price "18,2 · NOT NULL"
        decimal promotional_price "18,2 · NULL"
        nvarchar occasion_tag "100 · NULL"
        int applicable_slot_id FK "NULL"
        date promo_start_date "NULL"
        date promo_end_date "NULL"
        nvarchar image_url "500 · NULL"
        nvarchar description "max · NULL"
        nvarchar status "20 · NOT NULL"
    }
    combo_details {
        int combo_detail_id PK "NOT NULL"
        int combo_id FK "NOT NULL"
        int item_id FK "NOT NULL"
        int quantity "NOT NULL"
        bit is_optional_swap "NOT NULL"
    }
    booking_menu_orders {
        int menu_order_id PK "NOT NULL"
        int combo_id FK "NULL"
        nvarchar serving_schedule_note "255 · NULL"
        decimal total_menu_price "18,2 · NOT NULL"
    }
    booking_menu_item_details {
        int menu_item_detail_id PK "NOT NULL"
        int menu_order_id FK "NOT NULL"
        int item_id FK "NOT NULL"
        int quantity "NOT NULL"
        decimal unit_price "18,2 · NOT NULL"
        varchar item_source "20 · NOT NULL"
        nvarchar serving_time_note "100 · NULL"
        varchar prep_status "20 · NOT NULL"
        decimal swap_surcharge "12,2 · NOT NULL"
        int original_item_id FK "NULL · FK logic: DB thiếu ràng buộc"
        nvarchar option_note "200 · NULL"
    }
    booking_dietary_requirements {
        int dietary_id PK "NOT NULL"
        int menu_order_id FK "NOT NULL"
        nvarchar food_allergies "255 · NULL"
        bit is_vegetarian "NOT NULL"
        nvarchar excluded_ingredients "255 · NULL"
        nvarchar seasoning_request "255 · NULL"
    }
    time_slots {
        int slot_id PK "NOT NULL"
    }
    restaurants {
        int restaurant_id PK "NOT NULL"
    }
    booking_menu_orders ||--o{ booking_dietary_requirements : "menu_order_id (xóa lan)"
    menu_items ||--o{ booking_menu_item_details : "item_id"
    booking_menu_orders ||--o{ booking_menu_item_details : "menu_order_id (xóa lan)"
    couple_combos |o--o{ booking_menu_orders : "combo_id"
    couple_combos ||--o{ combo_details : "combo_id (xóa lan)"
    menu_items ||--o{ combo_details : "item_id"
    time_slots |o--o{ couple_combos : "applicable_slot_id"
    restaurants ||--o{ couple_combos : "restaurant_id (xóa lan)"
    restaurants ||--o{ menu_items : "restaurant_id (xóa lan)"
    menu_items |o..o{ booking_menu_item_details : "original_item_id (thiếu FK)"
```

### 3.5 E. Trang trí · bánh · quà · kịch bản bất ngờ

```mermaid
erDiagram
    romantic_themes {
        int theme_id PK "NOT NULL"
        varchar theme_code UK "50 · NOT NULL"
        nvarchar theme_name "100 · NOT NULL"
        nvarchar description "max · NULL"
        decimal base_price "18,2 · NOT NULL"
        nvarchar theme_category "50 · NULL"
        nvarchar default_color_tone "100 · NULL"
    }
    theme_gallery {
        int gallery_id PK "NOT NULL"
        int theme_id FK "NOT NULL"
        nvarchar image_url "max · NOT NULL"
        nvarchar color_tone "50 · NULL"
        nvarchar caption "200 · NULL"
        bit is_primary "NOT NULL"
    }
    decor_styles {
        int style_id PK "NOT NULL"
        varchar style_code UK "50 · NOT NULL"
        nvarchar style_name "120 · NOT NULL"
        nvarchar description "500 · NULL"
        nvarchar default_color_tone "100 · NULL"
        decimal surcharge_price "12,2 · NOT NULL"
        nvarchar preview_image_url "500 · NULL"
        bit is_active "NOT NULL"
    }
    decor_services {
        int service_id PK "NOT NULL"
        varchar service_code UK "50 · NOT NULL"
        nvarchar service_name "100 · NOT NULL"
        nvarchar category "50 · NOT NULL"
        decimal unit_price "18,2 · NOT NULL"
    }
    booking_decor_requests {
        int decor_request_id PK "NOT NULL"
        int theme_id FK "NULL"
        nvarchar color_tone "50 · NULL"
        nvarchar table_style "100 · NULL"
        nvarchar custom_text_content "255 · NULL"
        nvarchar custom_uploaded_photo_url "500 · NULL"
        bit keep_secret "NOT NULL"
        time setup_deadline_time "NULL"
        nvarchar custom_design_proof_url "500 · NULL"
        nvarchar status "20 · NOT NULL"
        bit is_custom_theme "NOT NULL"
        nvarchar custom_theme_title "150 · NULL"
        nvarchar custom_theme_idea "1000 · NULL"
        nvarchar selected_sample_image_url "500 · NULL"
        int decor_style_id FK "NULL · FK logic: DB thiếu ràng buộc"
        decimal decor_style_fee "12,2 · NOT NULL"
        bit customer_confirmed "NOT NULL"
    }
    booking_decor_details {
        int detail_id PK "NOT NULL"
        int decor_request_id FK "NOT NULL"
        int service_id FK "NOT NULL"
        int quantity "NOT NULL"
        decimal unit_price "18,2 · NOT NULL"
    }
    cake_catalog {
        int cake_id PK "NOT NULL"
        nvarchar cake_name "100 · NOT NULL"
        nvarchar category "50 · NOT NULL"
        nvarchar flavor "100 · NOT NULL"
        nvarchar size "50 · NOT NULL"
        decimal base_price "18,2 · NOT NULL"
        nvarchar image_url "max · NULL"
    }
    booking_cake_orders {
        int cake_order_id PK "NOT NULL"
        int cake_id FK "NOT NULL"
        nvarchar custom_written_text "100 · NULL"
        nvarchar reference_image_url "500 · NULL"
        nvarchar candle_type "50 · NULL"
        time surprise_serving_time "NULL"
        decimal price "18,2 · NOT NULL"
        nvarchar cake_color "50 · NULL"
        time serving_time "NULL"
        nvarchar custom_flavor "50 · NULL"
        nvarchar custom_size "50 · NULL"
        bit design_confirmed "NOT NULL"
        nvarchar special_request "500 · NULL"
    }
    gift_catalog {
        int gift_id PK "NOT NULL"
        nvarchar gift_name "150 · NOT NULL"
        nvarchar category "50 · NOT NULL"
        nvarchar description "255 · NULL"
        decimal price "18,2 · NOT NULL"
        nvarchar image_url "max · NULL"
    }
    booking_gift_orders {
        int gift_order_id PK "NOT NULL"
        int gift_id FK "NOT NULL"
        nvarchar card_message_content "max · NULL"
        time delivery_time_spot "NULL"
        decimal price "18,2 · NOT NULL"
        bit is_confirmed "NOT NULL"
        datetime2 confirmed_at "NULL"
        nvarchar gift_size "30 · NULL"
        nvarchar color_tone "50 · NULL"
        nvarchar special_request "500 · NULL"
    }
    surprise_scripts {
        int script_id PK "NOT NULL"
        nvarchar script_title "150 · NOT NULL"
        nvarchar script_type "50 · NOT NULL"
        nvarchar step_by_step_instructions "max · NOT NULL"
        nvarchar staff_coordination_note "max · NULL"
    }
    booking_surprise_executions {
        int execution_id PK "NOT NULL"
        int script_id FK "NULL"
        int media_req_id FK "NULL"
        int photo_service_id FK "NULL"
        varchar secret_passcode "20 · NULL"
        bit is_approved_by_restaurant "NOT NULL"
    }
    booking_media_requests {
        int media_req_id PK "NOT NULL"
        nvarchar song_title "150 · NULL"
        nvarchar artist_name "100 · NULL"
        nvarchar custom_video_url "500 · NULL"
        time play_time_spot "NULL"
        bit use_projector "NOT NULL"
    }
    booking_photography_services {
        int photo_service_id PK "NOT NULL"
        nvarchar service_type "50 · NOT NULL"
        int duration_minutes "NULL"
        decimal fee "18,2 · NULL"
    }
    cake_catalog ||--o{ booking_cake_orders : "cake_id"
    booking_decor_requests ||--o{ booking_decor_details : "decor_request_id (xóa lan)"
    decor_services ||--o{ booking_decor_details : "service_id"
    romantic_themes |o--o{ booking_decor_requests : "theme_id"
    gift_catalog ||--o{ booking_gift_orders : "gift_id"
    booking_media_requests |o--o{ booking_surprise_executions : "media_req_id"
    booking_photography_services |o--o{ booking_surprise_executions : "photo_service_id"
    surprise_scripts |o--o{ booking_surprise_executions : "script_id"
    romantic_themes ||--o{ theme_gallery : "theme_id (xóa lan)"
    decor_styles |o..o{ booking_decor_requests : "decor_style_id (thiếu FK)"
```

### 3.6 F. Thanh toán · hoàn tiền · voucher

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `bookings` (phân hệ C), `users` (phân hệ A), `customer_complaints` (phân hệ G).

```mermaid
erDiagram
    booking_payments {
        int payment_id PK "NOT NULL"
        int booking_id FK "NOT NULL"
        varchar payment_type "20 · NOT NULL"
        varchar payment_method "20 · NOT NULL"
        varchar transaction_code "100 · NULL"
        decimal amount "18,2 · NOT NULL"
        varchar payment_status "20 · NOT NULL"
        datetime2 paid_at "NULL"
        decimal cash_received "18,2 · NULL"
        decimal change_amount "18,2 · NULL"
        int collected_by_staff_id FK "NULL · FK logic: DB thiếu ràng buộc"
    }
    booking_refunds {
        int refund_id PK "NOT NULL"
        int booking_id FK "NOT NULL"
        nvarchar cancellation_reason "255 · NULL"
        decimal cancellation_fee "18,2 · NOT NULL"
        decimal refund_amount "18,2 · NOT NULL"
        nvarchar refund_status "20 · NOT NULL"
        datetime2 processed_at "NULL"
    }
    coupons {
        int coupon_id PK "NOT NULL"
        varchar code UK "50 · NOT NULL"
        varchar discount_type "10 · NOT NULL"
        decimal discount_value "18,2 · NOT NULL"
        decimal min_order_value "18,2 · NULL"
        datetime2 start_date "NOT NULL"
        datetime2 end_date "NOT NULL"
        int usage_limit "NULL"
        int assigned_user_id FK "NULL"
        int source_complaint_id FK "NULL · FK logic: DB thiếu ràng buộc"
        bit is_active "NOT NULL"
        decimal max_discount_amount "18,2 · NULL"
        int per_user_limit "NOT NULL"
        varchar applies_to "20 · NULL"
    }
    user_claimed_vouchers {
        int user_id PK, FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        int coupon_id PK, FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        datetime2 claimed_at "NOT NULL"
    }
    bookings {
        int booking_id PK "NOT NULL"
    }
    users {
        int user_id PK "NOT NULL"
    }
    customer_complaints {
        int complaint_id PK "NOT NULL"
    }
    bookings ||--o{ booking_payments : "booking_id (xóa lan)"
    bookings ||--o{ booking_refunds : "booking_id"
    users |o--o{ coupons : "assigned_user_id"
    users |o..o{ booking_payments : "collected_by_staff_id (thiếu FK)"
    customer_complaints |o..o{ coupons : "source_complaint_id (thiếu FK)"
    users ||..o{ user_claimed_vouchers : "user_id (thiếu FK)"
    coupons ||..o{ user_claimed_vouchers : "coupon_id (thiếu FK)"
```

### 3.7 G. Đánh giá · khiếu nại · bồi hoàn

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `bookings` (phân hệ C), `users` (phân hệ A).

```mermaid
erDiagram
    booking_reviews {
        int review_id PK "NOT NULL"
        int booking_id FK, UK "NOT NULL"
        int user_id FK "NOT NULL"
        int overall_rating "NOT NULL"
        int privacy_rating "NOT NULL"
        int food_rating "NOT NULL"
        int decor_rating "NOT NULL"
        int service_rating "NOT NULL"
        nvarchar comment "max · NULL"
        datetime2 created_at "NOT NULL"
        bit is_responded "NOT NULL"
        nvarchar review_response "max · NULL"
        datetime2 responded_at "NULL"
    }
    review_photos {
        int photo_id PK "NOT NULL"
        int review_id FK "NOT NULL"
        nvarchar photo_url "500 · NOT NULL"
    }
    customer_complaints {
        int complaint_id PK "NOT NULL"
        int booking_id FK "NOT NULL"
        int user_id FK "NOT NULL"
        varchar complaint_type "50 · NOT NULL"
        nvarchar content "max · NOT NULL"
        nvarchar status "20 · NOT NULL"
        datetime2 created_at "NOT NULL"
    }
    complaint_compensations {
        int compensation_id PK "NOT NULL"
        int complaint_id FK, UK "NOT NULL"
        varchar compensation_type "30 · NOT NULL"
        decimal amount "18,2 · NULL"
        varchar voucher_code "50 · NULL · tham chiếu coupons.code (theo giá trị)"
        nvarchar resolution_note "max · NOT NULL"
        datetime2 resolved_at "NOT NULL"
    }
    bookings {
        int booking_id PK "NOT NULL"
    }
    users {
        int user_id PK "NOT NULL"
    }
    bookings ||--o| booking_reviews : "booking_id"
    users ||--o{ booking_reviews : "user_id"
    customer_complaints ||--o| complaint_compensations : "complaint_id (xóa lan)"
    bookings ||--o{ customer_complaints : "booking_id"
    users ||--o{ customer_complaints : "user_id"
    booking_reviews ||--o{ review_photos : "review_id (xóa lan)"
```

### 3.8 H. Hàng chờ (waitlist)

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `bookings` (phân hệ C), `tables` (phân hệ B), `menu_items` (phân hệ D).

```mermaid
erDiagram
    waitlist_entries {
        int waitlist_id PK "NOT NULL"
        varchar ticket_code "10 · NOT NULL"
        nvarchar customer_name "150 · NOT NULL"
        varchar phone_number "20 · NULL"
        int guest_count "NOT NULL"
        int priority_booking_id FK "NULL · FK logic: DB thiếu ràng buộc"
        bit is_priority "NOT NULL"
        varchar status "20 · NOT NULL"
        int assigned_table_id FK "NULL · FK logic: DB thiếu ràng buộc"
        int call_count "NOT NULL"
        nvarchar note "500 · NULL"
        datetime2 created_at "NOT NULL"
        datetime2 updated_at "NULL"
        int seated_booking_id FK "NULL · FK logic: DB thiếu ràng buộc"
        varchar order_token "40 · NULL"
    }
    waitlist_preorder_items {
        int preorder_item_id PK "NOT NULL"
        int waitlist_id FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        int item_id FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        int quantity "NOT NULL"
        datetime2 created_at "NOT NULL"
    }
    bookings {
        int booking_id PK "NOT NULL"
    }
    tables {
        int table_id PK "NOT NULL"
    }
    menu_items {
        int item_id PK "NOT NULL"
    }
    bookings |o..o{ waitlist_entries : "priority_booking_id (thiếu FK)"
    bookings |o..o{ waitlist_entries : "seated_booking_id (thiếu FK)"
    tables |o..o{ waitlist_entries : "assigned_table_id (thiếu FK)"
    waitlist_entries ||..o{ waitlist_preorder_items : "waitlist_id (thiếu FK)"
    menu_items ||..o{ waitlist_preorder_items : "item_id (thiếu FK)"
```

### 3.9 I. Chat

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `users` (phân hệ A).

```mermaid
erDiagram
    chat_conversations {
        int conversation_id PK "NOT NULL"
        int customer_id FK "NULL · FK logic: DB thiếu ràng buộc"
        varchar guest_token "64 · NULL"
        nvarchar guest_name "150 · NULL"
        varchar mode "10 · NOT NULL"
        varchar status "10 · NOT NULL"
        datetime2 updated_at "NOT NULL"
        int staff_unread "NOT NULL"
    }
    chat_messages {
        int message_id PK "NOT NULL"
        int conversation_id FK "NOT NULL · FK logic: DB thiếu ràng buộc"
        varchar sender_type "10 · NOT NULL"
        nvarchar sender_name "150 · NULL"
        nvarchar content "2000 · NOT NULL"
        datetime2 created_at "NOT NULL"
    }
    users {
        int user_id PK "NOT NULL"
    }
    users |o..o{ chat_conversations : "customer_id (thiếu FK)"
    chat_conversations ||..o{ chat_messages : "conversation_id (thiếu FK)"
```

### 3.10 J. Thống kê · cấu hình hệ thống

> Bảng chỉ hiện khóa chính (tham chiếu sang phân hệ khác): `restaurants` (phân hệ B), `couple_combos` (phân hệ D), `romantic_themes` (phân hệ E), `users` (phân hệ A).

```mermaid
erDiagram
    daily_restaurant_analytics {
        int stat_id PK "NOT NULL"
        int restaurant_id FK, UK "NOT NULL"
        date stat_date UK "NOT NULL"
        int total_bookings "NULL"
        int completed_bookings "NULL"
        int cancelled_bookings "NULL"
        int no_show_bookings "NULL"
        int private_room_bookings "NULL"
        decimal total_decor_revenue "18,2 · NULL"
        decimal total_cake_gift_revenue "18,2 · NULL"
        decimal total_combo_revenue "18,2 · NULL"
        decimal total_gross_revenue "18,2 · NULL"
        decimal avg_spending_per_couple "18,2 · NULL"
    }
    theme_combo_trend_analytics {
        int trend_id PK "NOT NULL"
        varchar stat_month "7 · NOT NULL"
        int top_theme_id FK "NULL"
        int top_combo_id FK "NULL"
        int total_proposals_organized "NULL"
        int total_anniversaries_organized "NULL"
    }
    system_parameters {
        varchar param_key PK "100 · NOT NULL"
        nvarchar param_value "1000 · NOT NULL"
        nvarchar param_group "80 · NOT NULL"
        nvarchar label "200 · NOT NULL"
        varchar value_type "20 · NOT NULL"
        datetime2 updated_at "NOT NULL"
        int updated_by FK "NULL · FK logic: DB thiếu ràng buộc · KHÔNG dùng trong code"
    }
    restaurants {
        int restaurant_id PK "NOT NULL"
    }
    couple_combos {
        int combo_id PK "NOT NULL"
    }
    romantic_themes {
        int theme_id PK "NOT NULL"
    }
    users {
        int user_id PK "NOT NULL"
    }
    restaurants ||--o{ daily_restaurant_analytics : "restaurant_id"
    couple_combos |o--o{ theme_combo_trend_analytics : "top_combo_id"
    romantic_themes |o--o{ theme_combo_trend_analytics : "top_theme_id"
    users |o..o{ system_parameters : "updated_by (thiếu FK)"
```

---

## 4. Sơ đồ trạng thái

### 4.1 Vòng đời đơn đặt bàn (`bookings.booking_status` + `cancel_type`)

```mermaid
stateDiagram-v2
    direction LR
    [*] --> PENDING: Đặt online / Quản lý đặt hộ, có dịch vụ hoặc bàn phụ thu → cần cọc, hạn = now + deposit_payment_minutes
    [*] --> CONFIRMED: Không cần cọc / cọc tính ra 0đ / Quản lý chọn "không cần cọc"
    [*] --> ARRIVED: Đặt nhanh tại quầy (WALK_IN) / xếp khách từ hàng chờ

    PENDING --> CONFIRMED: Trả đủ cọc (QR hoặc tiền mặt) → tự xác nhận
    PENDING --> ARRIVED: Thu cọc tại quầy rồi check-in
    PENDING --> CANCELLED: Quá hạn chuyển cọc (job 30 giây) · cancel_type = DEPOSIT_EXPIRED
    CONFIRMED --> ARRIVED: Check-in (đúng ngày, sớm ≤ checkin_early_minutes, SĐT khớp, bàn trống)
    PENDING --> CANCELLED: Khách hủy (CUSTOMER) / nhà hàng hủy (RESTAURANT)
    CONFIRMED --> CANCELLED: Khách hủy / nhà hàng hủy / quá giờ hẹn no_show_minutes (job 5 phút) · NO_SHOW
    CONFIRMED --> CANCELLED: Bị gộp vào đơn khác · MERGED
    ARRIVED --> CANCELLED: Bị gộp vào đơn khác · MERGED
    ARRIVED --> COMPLETED: Thu đủ tiền + món/dịch vụ đã phục vụ (thu ngân)
    ARRIVED --> COMPLETED: Hết thời gian ngồi (job 60 giây) – xem rà soát B5
    COMPLETED --> [*]
    CANCELLED --> [*]

    note right of CANCELLED
        Một trạng thái CANCELLED nhưng 5 nghĩa khác nhau
        (cancel_type). CHECK constraint còn cho phép
        CHECKED_IN, code không dùng.
    end note
```

### 4.2 Giao dịch thanh toán và phiếu hoàn tiền

```mermaid
stateDiagram-v2
    direction LR
    state "booking_payments.payment_status" as P {
        [*] --> P_PENDING: Tạo mã QR (cọc / phần còn lại)
        [*] --> P_PAID: Thu tiền mặt tại quầy
        P_PENDING --> P_PAID: Khách bấm "Đã chuyển khoản" trên trang qr-confirm / nhân viên xác nhận
        P_PENDING --> P_FAILED: Đơn bị hủy, quá hạn cọc, hoặc tạo QR mới thay thế
    }
    state "booking_refunds.refund_status" as R {
        [*] --> R_PENDING: Hủy đơn, số tiền hoàn > 0
        [*] --> R_PROCESSED: Hủy đơn, số tiền hoàn = 0
        R_PENDING --> R_PROCESSED: Quản lý xác nhận đã hoàn
        R_PENDING --> R_REJECTED: Quản lý từ chối
    }
```

### 4.3 Phiếu chờ, yêu cầu QR tại bàn, hội thoại chat

```mermaid
stateDiagram-v2
    state "waitlist_entries.status" as W {
        [*] --> WAITING: Lấy số W.. (thường) / P.. (đơn đặt trước đến sớm)
        WAITING --> WAITING: Gọi khách (call_count + 1)
        WAITING --> SKIPPED: Quá lượt
        SKIPPED --> WAITING: Khôi phục
        WAITING --> SEATED: Xếp vào bàn → tạo đơn WALK_IN hoặc check-in đơn ưu tiên
        WAITING --> CANCELLED: Khách bỏ về
        SKIPPED --> CANCELLED: Khách bỏ về
    }
    state "table_qr_requests.status" as Q {
        [*] --> WAIT_CONFIRM: Khách gửi từ QR tại bàn
        WAIT_CONFIRM --> ACCEPTED: Nhận món (ORDER_ITEM) → cộng vào thực đơn đơn
        WAIT_CONFIRM --> REJECTED: Từ chối món
        WAIT_CONFIRM --> DONE: Đã đến bàn (CALL_STAFF / PAYMENT)
    }
    state "chat_conversations" as C {
        [*] --> BOT_OPEN: Khách mở widget
        BOT_OPEN --> LIVE_OPEN: Khách bấm "gặp nhân viên" → thông báo chuông
        LIVE_OPEN --> CLOSED: Nhân viên / khách kết thúc
        BOT_OPEN --> CLOSED
    }
```

---

## 5. Luồng hoạt động chính

Các sơ đồ hoạt động dùng `subgraph` làm làn bơi (swimlane). Tên trong ngoặc vuông là URL/hàm trong code.

### 5.1 Khách đặt bàn online, đặt cọc và thanh toán

**Activity**

```mermaid
flowchart TD
    subgraph KH["Khách hàng"]
        A1(["Bắt đầu"]) --> A2["Chọn ngày, giờ đến, số khách, thời lượng<br/>/booking/create"]
        A2 --> A3["Xem sơ đồ bàn: lưới bàn + dòng thời gian<br/>/api/tables/availability"]
        A3 --> A4["Chọn bàn trên sơ đồ"]
        A4 --> A5{"Thêm dịch vụ?"}
        A5 -- "Có" --> A6["Chọn trang trí / bánh / quà / thực đơn-combo /<br/>kịch bản bất ngờ / chụp ảnh<br/>lưu vào BookingDraft trong session"]
        A6 --> A7
        A5 -- "Không" --> A7["Nhập người đặt, SĐT, tên người ấy, ghi chú → Xác nhận<br/>POST /booking/checkout"]
    end
    subgraph SYS["Hệ thống – BookingService.createOnlineBooking"]
        B1{"Hợp lệ?<br/>• ngày ≤ max_advance_days<br/>• đủ thời gian chuẩn bị: min_lead_minutes,<br/>  decor_lead_hours, cake_custom_lead_hours<br/>• giờ nằm trong khung phục vụ, ≤ max_stay_hours<br/>• bàn đủ chỗ, không trùng giờ (+buffer_minutes)<br/>• ≤ max_open_bookings_per_account đơn mở"}
        B1 -- "Không" --> B2["Báo lỗi, quay lại bước đặt"]
        B1 -- "Có" --> B3["1 transaction createMasterBooking:<br/>khóa bàn UPDLOCK · lưu đơn dịch vụ · tính hóa đơn ·<br/>INSERT bookings, booking_service_links,<br/>booking_bill_summaries, event_prep_checklists,<br/>event_progress_logs"]
        B3 --> B4{"Cần cọc?<br/>có dịch vụ / bàn phụ thu"}
        B4 -- "Không" --> B5["CONFIRMED · gửi email xác nhận"]
        B4 -- "Có" --> B6["PENDING · payment_deadline = now + deposit_payment_minutes<br/>cọc = tổng × restaurant_policies.deposit_requirement_percent"]
        B6 --> B7["Tạo booking_payments DEPOSIT / QR / PENDING<br/>→ trang /payments/qr"]
        B3 --> B8["Thông báo chuông NEW_BOOKING cho nhân viên"]
    end
    subgraph PAY["Khách – điện thoại"]
        C1["Quét QR → /payments/qr-confirm?code=…"] --> C2["Bấm 'Đã chuyển khoản'<br/>POST /payments/qr-confirm"]
    end
    subgraph SYS2["Hệ thống – PaymentRefundDAO"]
        D1{"Đơn còn PENDING<br/>và chưa quá hạn?"}
        D1 -- "Có" --> D2["payment → PAID · đồng bộ hóa đơn<br/>đủ cọc → CONFIRMED + log DEPOSIT_PAID_CONFIRMED"]
        D1 -- "Không" --> D3["Báo giao dịch hết hạn / đơn đã hủy"]
    end
    subgraph JOB["Job nền mỗi 30 giây"]
        E1["PENDING quá payment_deadline → CANCELLED (DEPOSIT_EXPIRED)<br/>payment PENDING → FAILED · trả bàn · hoàn lượt voucher"]
    end
    A7 --> B1
    B2 --> A2
    B7 --> C1
    C2 --> D1
    B7 -. "không trả trong hạn" .-> E1
    B5 --> Z(["Kết thúc: chi tiết đơn /booking/detail"])
    D2 --> Z
```

**Sequence**

```mermaid
sequenceDiagram
    autonumber
    actor K as Khách
    participant W as BookingCheckoutServlet
    participant BS as BookingService
    participant BD as BookingDAO
    participant PS as PaymentCouponService
    participant Q as QrPaymentServlet
    participant PR as PaymentRefundDAO
    participant DB as SQL Server
    participant M as SMTP

    K->>W: POST /booking/checkout (draft trong session)
    W->>BS: createOnlineBooking(userId, draft, …)
    BS->>BS: validateDraftBasics, draftArrivalError, bindSlotAndValidateTable
    BS->>BD: createMasterBooking(… CreateOptions ONLINE)
    BD->>DB: BEGIN TRAN · SELECT bàn/khung giờ/% cọc · UPDLOCK table_availability_slots
    BD->>DB: INSERT dịch vụ, bookings, booking_service_links, booking_bill_summaries, checklists, logs · COMMIT
    BD-->>BS: bookingId
    alt cần cọc
        W->>PS: processPayment(bookingId, DEPOSIT, QR)
        PS->>DB: INSERT booking_payments (PENDING, transaction_code)
        W-->>K: redirect /payments/qr?id=…  (ảnh QR + polling trạng thái)
        K->>Q: điện thoại mở /payments/qr-confirm?code=… rồi POST
        Q->>PS: confirmQrPayment(code)
        PS->>PR: confirmQrPaymentByCode(code)
        PR->>DB: UPDATE booking_payments PAID · cập nhật hóa đơn · PENDING→CONFIRMED
        K->>Q: trang máy tính polling /api/payments/qr-status → PAID
    else không cần cọc
        W->>BS: sendConfirmationEmailQuietly(bookingId)
        BS->>M: email xác nhận
    end
```

### 5.2 Nhân viên / Quản lý đặt bàn cho khách và đặt nhanh tại quầy

```mermaid
flowchart TD
    subgraph NV["Nhân viên / Quản lý – /admin|staff/bookings/new"]
        A1(["Bắt đầu"]) --> A2["Tra cứu khách theo SĐT / email<br/>/bookings/customer-lookup"]
        A2 --> A3{"Kênh?"}
        A3 -- "Đặt hộ (ADMIN)" --> A4["Chọn ngày giờ tương lai, bàn trên sơ đồ,<br/>có thể ghép bàn cùng tầng, dịch vụ"]
        A3 -- "Đặt nhanh tại quầy (WALK_IN)" --> A5["Giờ đến = bây giờ, chọn bàn đang trống"]
        A4 --> A6{"Khách đang ở quán<br/>và muốn bỏ cọc?"}
        A6 -- "Có" --> A7["Đánh dấu 'Không cần cọc' (skipDeposit)"]
        A6 -- "Không" --> A8
        A7 --> A8["Gửi form counterBooking"]
        A5 --> A8
    end
    subgraph SYS["Hệ thống – BookingService.createCounterBooking"]
        B1{"Có tài khoản theo email/SĐT?"}
        B1 -- "Là tài khoản nhân viên" --> B0["Từ chối"]
        B1 -- "Có" --> B3
        B1 -- "Không" --> B2["Tạo hồ sơ khách nhanh<br/>(walk-in không email → walkin.SĐT@guest.lamour.local)"]
        B2 --> B3["createMasterBooking, channel = ADMIN / WALK_IN"]
        B3 --> B4{"Trạng thái ban đầu"}
        B4 -- "WALK_IN" --> B5["ARRIVED ngay (khách ngồi luôn)<br/>sinh table_qr_token"]
        B4 -- "ADMIN + cần cọc" --> B6["PENDING + tạo QR cọc,<br/>email kèm link chuyển khoản cọc"]
        B4 -- "ADMIN không cọc" --> B7["CONFIRMED + email xác nhận"]
    end
    A8 --> B1
    B5 --> Z(["Kết thúc"])
    B6 --> Z
    B7 --> Z
```

### 5.3 Check-in, đổi bàn, gộp / tách bàn, khách đến thêm

**Check-in (trang `/admin/checkin`, chỉ hiện đơn của hôm nay, sơ đồ chỉ tô bàn có đơn)**

```mermaid
flowchart TD
    subgraph NV["Lễ tân"]
        A1(["Khách đến"]) --> A2["Tìm đơn hôm nay theo mã / SĐT"]
        A2 --> A3{"Trạng thái đơn"}
        A3 -- "PENDING, chưa đủ cọc" --> A4["Thu cọc tiền mặt hoặc tạo QR cọc"]
        A4 --> A5
        A3 -- "CONFIRMED" --> A5["Nhập SĐT khách để xác nhận · chọn bàn<br/>(giữ bàn đã đặt hoặc chuyển bàn khác)"]
    end
    subgraph SYS["BookingService.updateBookingStatusByStaff(ARRIVED)"]
        B1{"• Đúng ngày hẹn<br/>• Không sớm hơn checkin_early_minutes<br/>• SĐT khớp đơn<br/>• Bàn chính và bàn ghép không có khách ngồi"}
        B1 -- "Sai" --> B2["Báo lỗi cụ thể"]
        B1 -- "Đúng" --> B3{"Đổi sang bàn khác?"}
        B3 -- "Có" --> B4["checkInToNewTable: khóa bàn mới, trả bàn cũ,<br/>tính lại phụ thu"]
        B3 -- "Không" --> B5["ARRIVED · checked_in_at · actual_checkin_at"]
        B4 --> B5
        B5 --> B6["Sinh table_qr_token → in / hiện QR tại bàn<br/>/admin/table-qr/print"]
        B6 --> B7{"Có phiếu chờ ưu tiên P.. của đơn?"}
        B7 -- "Có" --> B8["Phiếu → SEATED"]
    end
    A5 --> B1
    B6 --> Z(["Khách ngồi bàn, phục vụ"])
```

**Thao tác bàn khi đang phục vụ (`TableOpsDAO`, mỗi thao tác 1 transaction)**

```mermaid
flowchart TD
    S(["Đơn CONFIRMED / ARRIVED"]) --> Q{"Thao tác"}
    Q -- "Đổi bàn (moveTable / kéo thả sơ đồ)" --> M1["Bàn mới AVAILABLE, đủ chỗ (kể cả ghế kê thêm ≤ max_extra_chairs),<br/>không trùng giờ + buffer · bàn cũ → 'Đang dọn' (cleaning_until)<br/>· tính lại phụ thu bàn"]
    Q -- "Ghép thêm bàn (addExtraTable)" --> M2["INSERT booking_extra_tables + cộng phụ thu bàn vào hóa đơn"]
    Q -- "Trả bàn ghép (removeExtraTable)" --> M3["DELETE booking_extra_tables − phụ thu"]
    Q -- "Gộp đơn (mergeBooking)" --> M4{"Cùng nhà hàng, cùng ngày, cùng ca?"}
    M4 -- "Không" --> E1["Từ chối"]
    M4 -- "Có" --> M5["Món của đơn nguồn chuyển sang thực đơn đơn đích ·<br/>cộng chi phí, giảm giá, thanh toán đã có vào đơn đích ·<br/>bàn đơn nguồn thành bàn ghép (hoặc trả nếu khác tầng)<br/>· đơn nguồn → CANCELLED, cancel_type = MERGED, merged_into_booking_id"]
    Q -- "Tách bàn (splitBooking)" --> T1{"Số khách > split_min_guests?"}
    T1 -- "Không" --> E2["Từ chối"]
    T1 -- "Có" --> T2["Tạo đơn mới ở bàn đích (link_type = SPLIT, split_from_booking_id)<br/>chuyển số khách, số lượng từng món, bánh / quà nếu chọn<br/>· hóa đơn đơn gốc giảm tương ứng · đơn mới không cọc"]
    Q -- "Khách đến thêm (companionGuests)" --> C1{"Chế độ"}
    C1 -- "JOIN – ngồi chung" --> C2["Tăng guest_count nếu còn chỗ"]
    C1 -- "NEW_TABLE – mở bàn mới" --> C3["Tạo đơn mới link_type = COMPANION, cùng trạng thái, hóa đơn riêng"]
    Q -- "Chuyển khách / món trong nhóm (groupMove)" --> G1["moveWithinGroup giữa các đơn cùng cụm"]
    M1 & M2 & M3 & M5 & T2 & C2 & C3 & G1 --> L["Ghi event_progress_logs + staff_audit_logs"]
```

### 5.4 Gọi món bằng QR tại bàn

```mermaid
sequenceDiagram
    autonumber
    actor K as Khách tại bàn
    participant T as TableQrServlet (/table-qr)
    participant QD as TableQrDAO
    participant N as StaffNotificationDAO
    actor S as Nhân viên
    participant A as TableQrAdminServlet
    participant MD as MenuComboDAO
    participant DB as SQL Server

    K->>T: Quét QR → GET /table-qr?t=token
    T->>QD: findArrivedBookingByToken(token)
    QD-->>T: đơn đang ARRIVED (token hết hiệu lực khi đơn hoàn tất)
    T-->>K: Thực đơn, tiến độ món, nút gọi nhân viên / thanh toán
    K->>T: POST gọi nhiều món (qty_itemId…, ghi chú)
    T->>QD: countWaiting ≤ 15 · mỗi món 1 dòng createRequest(ORDER_ITEM, WAIT_CONFIRM)
    T->>N: notifyQuietly(QR_ORDER)
    N-->>S: chuông thông báo (polling /api/live/notifications)
    S->>A: POST /admin/table-qr/handle (nhận tất cả hoặc từng món)
    A->>QD: resolveRequest(ACCEPTED) – transaction 1
    A->>MD: addExtraItemByStaff(bookingId, item, qty, note) – transaction 2
    MD->>DB: INSERT booking_menu_item_details (EXTRA_ITEM) · cập nhật menu_cost, total, remaining
    alt Từ chối
        S->>A: decision = reject → REJECTED
    end
    K->>T: Gọi nhân viên / yêu cầu thanh toán → CALL_STAFF / PAYMENT (chống gửi trùng 45 giây)
    S->>A: Đã đến bàn → DONE
```

### 5.5 Thanh toán một hóa đơn tổng và hoàn tất

```mermaid
flowchart TD
    subgraph TN["Thu ngân – /admin|staff/bookings/checkout"]
        A1(["Khách yêu cầu thanh toán"]) --> A2{"Đơn thuộc cụm bàn liên kết?<br/>(gốc + SPLIT + COMPANION)"}
        A2 -- "Không" --> A3["Hóa đơn 1 đơn"]
        A2 -- "Có" --> A4["GroupBillService.load: mỗi bàn 1 mục,<br/>cộng dồn tổng cả nhóm, đồng bộ phụ thu quá giờ"]
        A3 & A4 --> A5{"Áp voucher?"}
        A5 -- "Có" --> A6["applyCoupon (voucher nhóm: áp 1 mã cho hóa đơn tổng)"]
        A5 -- "Không" --> A7
        A6 --> A7["Chọn phương thức: CASH / QR / MIXED"]
    end
    subgraph SYS["PaymentCouponService"]
        B1{"Mọi món và dịch vụ đã phục vụ?<br/>ensureAllServedBeforePayment"}
        B1 -- "Chưa" --> B2["Báo còn món / dịch vụ chưa lên"]
        B1 -- "Rồi" --> B3{"Phương thức"}
        B3 -- "CASH" --> B4["INSERT booking_payments REMAINING_AT_STORE / CASH / PAID<br/>lưu tiền khách đưa, tiền thối, nhân viên thu"]
        B3 -- "QR" --> B5["Tạo payment PENDING → màn hình QR cho khách quét"]
        B3 -- "MIXED" --> B6["Ghi phần tiền mặt PAID + QR phần còn lại"]
        B5 --> B7["Khách xác nhận → PAID"]
        B6 --> B7
        B4 --> B8
        B7 --> B8{"remaining = 0 và đã phục vụ đủ?"}
        B8 -- "Có" --> B9["completeIfFullyPaidAndServed: COMPLETED · checked_out_at<br/>· bàn + bàn ghép → 'Đang dọn' trong buffer_minutes<br/>· kết thúc phân công nhân sự · hủy token QR"]
        B9 --> B10["Email cảm ơn + hóa đơn"]
        B8 -- "Không" --> B11["Còn nợ: thu tiếp"]
    end
    A7 --> B1
    B10 --> Z(["/bookings/checkout/done – in hóa đơn"])
```

### 5.6 Hủy đơn và hoàn tiền

```mermaid
flowchart TD
    subgraph WHO["Người hủy"]
        A1["Khách: /booking/cancel"]
        A2["Nhân viên / Quản lý: cancelWithRefund<br/>(chọn lỗi do nhà hàng hay không)"]
        A3["Job: quá hạn cọc / no-show"]
    end
    subgraph SYS["BookingDAO.cancelBookingWithRefund (1 transaction)"]
        B1{"Trạng thái hiện tại"}
        B1 -- "CANCELLED / ARRIVED / COMPLETED" --> B2["Từ chối hủy"]
        B1 -- "PENDING / CONFIRMED" --> B3{"Lỗi do nhà hàng?"}
        B3 -- "Có" --> B4["Hoàn 100% số đã trả"]
        B3 -- "Không" --> B5{"Còn ≥ cancellation_lead_hours<br/>trước giờ hẹn?"}
        B5 -- "Có" --> B6["Hoàn = đã trả × refund_percentage<br/>phí hủy = phần còn lại"]
        B5 -- "Không" --> B7["Hoàn 0đ (mất cọc)"]
        B4 & B6 & B7 --> B8["bookings → CANCELLED, cancel_type, cancelled_at<br/>· trả bàn chính + bàn ghép · hoàn lượt voucher<br/>· payment PENDING → FAILED"]
        B8 --> B9["INSERT booking_refunds: PENDING nếu hoàn > 0, PROCESSED nếu 0<br/>· event_progress_logs · staff_audit_logs"]
    end
    subgraph QL["Quản lý – /admin/refunds"]
        C1{"Duyệt phiếu PENDING"}
        C1 -- "Đã chuyển tiền cho khách" --> C2["PROCESSED + email hoàn tiền"]
        C1 -- "Từ chối" --> C3["REJECTED"]
    end
    A1 & A2 --> B1
    A3 --> B8
    B9 --> C1
```

> Job no-show (5 phút): đơn `PENDING/CONFIRMED` quá giờ hẹn + `no_show_minutes`, không có phiếu chờ ưu tiên đang chờ → `CANCELLED / NO_SHOW`, **giữ cọc**, trả bàn.

### 5.7 Hàng chờ (waitlist)

```mermaid
flowchart TD
    subgraph KH["Khách"]
        A1(["Đến khi hết bàn"]) --> A2["Đưa tên, SĐT, số khách"]
        P1["Quét QR trên phiếu → /wait-order?t=…<br/>gọi món trước (ghi đè danh sách cũ)"]
    end
    subgraph NV["Nhân viên – /staff/waitlist"]
        B1{"SĐT đã có phiếu WAITING hôm nay?"}
        B1 -- "Có" --> B2["Báo số phiếu đang có (mỗi SĐT 1 phiếu)"]
        B1 -- "Không" --> B3{"Là đơn đặt trước đến sớm?"}
        B3 -- "Có" --> B4["Phiếu ưu tiên P.. gắn priority_booking_id"]
        B3 -- "Không" --> B5["Phiếu thường W.."]
        B4 & B5 --> B6["In phiếu + QR gọi món trước"]
        B6 --> B7["Danh sách: ưu tiên trước, đến trước"]
        B7 --> B8{"Có bàn trống phù hợp?<br/>findFreeTablesNow"}
        B8 -- "Có" --> B9["Gọi khách (call_count+1), gán bàn"]
        B8 -- "Chưa" --> B7
        B9 --> B10{"Khách có mặt?"}
        B10 -- "Không" --> B11["SKIPPED (quá lượt) → có thể khôi phục / CANCELLED"]
        B10 -- "Có" --> B12{"Phiếu ưu tiên?"}
        B12 -- "Có" --> B13["Thu cọc nếu thiếu (tiền mặt / QR) → CONFIRMED → check-in ARRIVED"]
        B12 -- "Không" --> B14["createCounterBooking(WALK_IN) → đơn ARRIVED"]
        B13 & B14 --> B15["markSeated (SEATED, seated_booking_id)<br/>+ chuyển món gọi trước vào thực đơn đơn"]
    end
    A2 --> B1
    B6 -.-> P1
    P1 -. "waitlist_preorder_items" .-> B15
    B15 --> Z(["Khách vào bàn"])
```

### 5.8 Voucher

```mermaid
flowchart TD
    subgraph QL["Quản lý – /admin/coupons"]
        A1["Tạo mã: PERCENT / FIXED, giá trị, đơn tối thiểu,<br/>giảm tối đa, thời hạn, usage_limit (lượt còn lại), per_user_limit"]
        A2["Bật / tắt (is_active) thay cho xóa"]
    end
    subgraph KN["Khiếu nại → bồi hoàn"]
        K1["Giải quyết khiếu nại bằng VOUCHER"] --> K2["Sinh mã riêng: assigned_user_id = khách,<br/>source_complaint_id · ghi complaint_compensations.voucher_code"]
    end
    subgraph KH["Khách"]
        C1["Nhập mã lưu vào ví /account/vouchers<br/>→ user_claimed_vouchers"]
        C2["Áp mã vào đơn đã tạo (trang chi tiết đơn)<br/>/payments/process · applyCouponToBookingByCustomer"]
    end
    subgraph NV["Thu ngân"]
        D1["Áp mã khi thanh toán · voucher nhóm cho hóa đơn tổng"]
    end
    subgraph SYS["CouponDAO (trong transaction đơn)"]
        E1{"Còn hiệu lực, is_active, usage_limit > 0,<br/>đúng chủ (nếu là voucher riêng),<br/>chưa vượt per_user_limit, đạt đơn tối thiểu?"}
        E1 -- "Không" --> E2["Báo lỗi cụ thể"]
        E1 -- "Có" --> E3["Tính giảm (≤ max_discount_amount) ·<br/>usage_limit − 1 · bookings.applied_coupon_code = mã<br/>· tính lại tổng, cọc, còn lại"]
        E3 --> E4{"Đơn PENDING và cọc mới = 0?"}
        E4 -- "Có" --> E5["Tự xác nhận đơn"]
        F1["Hủy đơn / quá hạn cọc / gỡ mã"] --> F2["usage_limit + 1 · xóa applied_coupon_code"]
    end
    C2 --> E1
    D1 --> E1
    A1 --> E1
```

### 5.9 Thống kê và xuất báo cáo

```mermaid
sequenceDiagram
    autonumber
    actor Q as Quản lý
    participant S as AdminAnalyticsServlet
    participant AS as AnalyticsService
    participant AD as AnalyticsDAO
    participant J as ScheduledJobsManager
    participant DB as SQL Server
    participant M as SMTP

    Note over J: Job nền: đồng bộ thống kê 6 giờ, bảo trì combo 1 giờ, email báo cáo 24 giờ
    J->>AS: syncAnalytics()
    AS->>AD: MERGE daily_restaurant_analytics · INSERT/UPDATE theme_combo_trend_analytics
    Q->>S: GET /admin/analytics (lọc nhà hàng, khoảng ngày, kênh, trạng thái)
    S->>AS: KPI live, tổng quan theo kỳ, tăng trưởng, biểu đồ đặt theo giờ, top combo / chủ đề, mức hài lòng
    AS->>AD: truy vấn trực tiếp bookings, booking_bill_summaries, booking_payments, booking_refunds…
    AD->>DB: SELECT …
    S-->>Q: Trang thống kê (tab tổng quan)
    Q->>S: GET /admin/reports?format=xlsx|csv|pdf|print
    alt xlsx hoặc csv
        S->>AS: exportExcelReport → file .xlsx nhiều sheet
    else pdf
        S->>AS: exportPdfReport (SimplePdfExporter)
    else print
        S-->>Q: analytics-print.jsp
    end
    Q->>S: POST action=sendEmailReport / saveSmtpConfig / runAllJobs / sync
    S->>J: chạy job ngay
    J->>M: email báo cáo doanh thu tới các ADMIN (hoặc mail.override.recipient)
```

### 5.10 Quản trị cấu hình

```mermaid
flowchart LR
    AD(["Quản lý /admin"]) --> P["Tham số hệ thống /admin/parameters<br/>system_parameters: thời gian cọc, số ngày đặt trước,<br/>thời lượng ngồi, buffer, no-show, ảnh đăng nhập,<br/>tài khoản ngân hàng, public_base_url…"]
    AD --> R["Nhà hàng /admin/restaurants<br/>thông tin, chính sách cọc–hoàn, phí dịch vụ, media"]
    AD --> K["Khu vực, bàn, sơ đồ tầng /admin/areas, /admin/tables, /admin/floor-map"]
    AD --> T["Khung giờ /admin/slots + lịch mở/đóng theo ngày"]
    AD --> MN["Thực đơn & combo /admin/menu, /admin/combos (combo ≤ 10 món)"]
    AD --> DC["Chủ đề, kiểu & dịch vụ trang trí, bánh, quà, kịch bản"]
    AD --> V["Voucher /admin/coupons"]
    AD --> U["Nhân viên, khách hàng, vai trò /admin/staff, /admin/customers, /admin/roles<br/>khóa / mở khóa tài khoản → đá phiên ≤ 5 giây"]
    AD --> L["Nhật ký thao tác /admin/audit-logs"]
    P & R & K & T & MN & DC & V & U --> LOG["BaseDAO.logStaffAudit → staff_audit_logs"]
    P --> C["SystemParameterDAO: cache, ensureDefaults khi khởi động"]
```

### 5.11 Module son: bánh / quà, đánh giá, khiếu nại

```mermaid
flowchart TD
    subgraph KH["Khách"]
        A1["/booking_cake_order, /booking_gift_orders<br/>chọn đơn đặt bàn còn hiệu lực, chọn bánh/quà, tùy chỉnh"]
        A2["/booking_reviews_client, /review (khách vãng lai theo mã đơn)<br/>chấm 5 tiêu chí + ảnh"]
        A3["/complaints/create"]
    end
    subgraph SON["Hibernate – SonBookingLinkRepository"]
        B1["Khóa đơn, kiểm tra chủ đơn và trạng thái PENDING/CONFIRMED/ARRIVED"]
        B2{"Đơn đã có bánh / quà?<br/>(1 đơn tối đa 1 bánh, 1 quà)"}
        B2 -- "Rồi" --> B3["Từ chối"]
        B2 -- "Chưa" --> B4["persist đơn bánh/quà · gắn booking_service_links<br/>· cộng cake_cost/gift_cost · checklist · log"]
    end
    subgraph QL["Quản lý"]
        C1["/admin/custom_cake_management: duyệt mẫu bánh (design_confirmed)"]
        C2["/admin/reviews: phản hồi đánh giá → cập nhật restaurants.romantic_rating"]
        C3["/admin/complaints: xử lý → complaint_compensations<br/>(hoàn tiền / voucher / quà / miễn phí trang trí)"]
    end
    A1 --> B1 --> B2
    B4 --> C1
    A2 --> C2
    A3 --> C3
```

### 5.12 Chat hỗ trợ

```mermaid
sequenceDiagram
    autonumber
    actor K as Khách / khách vãng lai
    participant W as Widget (_chat-widget.jspf)
    participant A as ChatApiServlet /api/chat/*
    participant B as ChatBotService
    participant D as ChatDAO
    actor S as Nhân viên /staff/chat
    K->>W: mở widget (định danh: user_id hoặc guest_token trong session)
    W->>A: POST /api/chat/send (≤ 20 tin/phút)
    A->>D: INSERT chat_messages (CUSTOMER)
    A->>B: trả lời tự động: giờ mở cửa, bàn trống hôm nay, ưu đãi, gợi ý gói theo ngân sách
    B-->>A: câu trả lời → INSERT chat_messages (BOT)
    K->>A: POST /api/chat/live → mode = LIVE, thông báo chuông CHAT
    loop polling 2,5 giây
        S->>D: /staff/chat/poll
        W->>A: /api/chat/messages
    end
    S->>D: /staff/chat/send → chat_messages (STAFF)
    S->>D: /staff/chat/close → status = CLOSED
```

---

## 6. Danh sách rà soát cần sửa

Mức độ: 🔴 nên sửa ngay (lỗi đang chạy sai / mất tiền / bảo mật) · 🟠 sai lệch nghiệp vụ hoặc toàn vẹn dữ liệu · 🟡 dọn dẹp, chuẩn hóa.
Số liệu "hiện có" lấy từ DB thật lúc lập tài liệu.

### 6.1 Lỗi đang chạy sai (đã kiểm chứng)

| # | Mức | Vấn đề | Bằng chứng | Đề xuất |
|---|---|---|---|---|
| B1 | ✅ | **[Đã sửa 14/12, chưa commit]** **Job tự giải phóng bàn khi hết giờ ngồi luôn lỗi.** `autoReleaseExpiredStays` cập nhật `bookings.[updated_at]` (bảng `bookings` không có cột này) và ghi `event_progress_logs.[logged_by_staff_id]` (cũng không có). Lỗi SQL bị nuốt trong `catch (SQLException ignored)`. | [BookingDAO.java:2391](../src/main/java/com/romanticdining/dao/BookingDAO.java#L2391), [BookingDAO.java:2399](../src/main/java/com/romanticdining/dao/BookingDAO.java#L2399). Hiện có 2 đơn `ARRIVED` check-in lúc 15:15 và 16:18 hôm nay, thời lượng 2 giờ, vẫn chưa được giải phóng. | Bỏ `[updated_at]`, bỏ `[logged_by_staff_id]`; ghi log khi lỗi thay vì bỏ qua. Xem thêm B5 về việc hoàn tất đơn khi còn nợ. |
| B2 | ✅ | **[Đã sửa 14/12, chưa commit]** **Áp voucher làm tiền cọc về 0 cho đơn PENDING sẽ lỗi**: câu lệnh cập nhật `bookings.[deposit_required]` – cột không tồn tại (DB có `requires_deposit`, cũng không ai dùng). Cả transaction áp mã bị rollback. | [BookingDAO.java:1948](../src/main/java/com/romanticdining/dao/BookingDAO.java#L1948) | Bỏ `[deposit_required] = 0` (giống `clearDepositRequirement` ở dòng 1854). |
| B3 | 🔴 | **Xác nhận chuyển khoản QR do chính khách tự bấm**: `POST /payments/qr-confirm` là đường dẫn công khai, chỉ cần `code` là giao dịch thành `PAID` và đơn tự `CONFIRMED`, không đối soát ngân hàng. Mã QR còn được gửi tới `api.qrserver.com` để vẽ ảnh, nên URL xác nhận đi ra dịch vụ ngoài. | [AuthFilter.java:204](../src/main/java/com/romanticdining/filter/AuthFilter.java#L204), [QrPaymentServlet.java:130](../src/main/java/com/romanticdining/controller/QrPaymentServlet.java#L130), [QrPaymentServlet.java:104](../src/main/java/com/romanticdining/controller/QrPaymentServlet.java#L104) | Nếu chỉ là demo: ghi rõ "giả lập". Nếu dùng thật: chỉ nhân viên xác nhận hoặc nhận webhook đối soát (VietQR + Casso/SePay…); sinh ảnh QR cục bộ (ZXing). |
| B4 | 🔴 | **Phân quyền chỉ theo cổng, không theo thao tác.** `/staff/bookings` dùng chung `AdminBookingServlet`, nên STAFF gọi được mọi action: `cancelWithRefund`, `applyCoupon`, `removeCoupon`, `mergeBooking`, `recordStorePayment`… Các tập quyền `BOOKING_OPERATIONS_ROLES`, `FINANCE_MANAGE_ROLES`… trong `RoleConstants` không được dùng ở đâu. `/admin/roles` cho tạo vai trò mới nhưng code chỉ hiểu 3 mã cứng. | [RoleConstants.java:18](../src/main/java/com/romanticdining/constant/RoleConstants.java#L18), [AuthFilter.java:116](../src/main/java/com/romanticdining/filter/AuthFilter.java#L116) | Kiểm tra quyền theo action (VD hủy kèm hoàn tiền, xử lý voucher chỉ ADMIN), hoặc bỏ màn hình tạo vai trò. |
| B5 | 🟠 | Job hết giờ (khi đã sửa B1) chuyển đơn thành `COMPLETED` dù `remaining_amount > 0`, chỉ gửi thông báo "còn … chưa thu" → đơn hoàn tất nhưng chưa thu tiền. | [BookingDAO.java:2343](../src/main/java/com/romanticdining/dao/BookingDAO.java#L2343) | Chỉ giải phóng bàn (dọn bàn), giữ đơn `ARRIVED` / thêm trạng thái "chờ thanh toán" tới khi thu đủ. |
| B6 | 🟠 | `users.phone_number` có `UNIQUE` nhưng cho phép NULL: SQL Server chỉ chấp nhận **một** dòng NULL. Hiện đã có 1 user không có SĐT → người thứ hai đăng ký Google không có SĐT sẽ lỗi trùng khóa. | `UQ__users__A1936A6BA0457F8C` | Thay bằng chỉ mục duy nhất có lọc `WHERE phone_number IS NOT NULL`. |

### 6.2 Luồng nghiệp vụ không khớp code / số liệu

| # | Mức | Vấn đề | Đề xuất |
|---|---|---|---|
| N1 | 🟠 | **Thống kê đếm sai khi có gộp / tách bàn.** Đơn bị gộp thành `CANCELLED` (cancel_type `MERGED`) nên vẫn bị đếm là đơn hủy; đơn `SPLIT` / `COMPANION` bị đếm thành đơn (cặp đôi) mới. Hiện có 2 MERGED, 7 SPLIT/COMPANION trên 58 đơn. [AnalyticsDAO.java:90](../src/main/java/com/romanticdining/dao/AnalyticsDAO.java#L90) | Loại `cancel_type = 'MERGED'` khỏi số đơn hủy; đếm "lượt khách" theo cụm (đơn gốc). |
| N2 | 🟠 | **Có nhiều định nghĩa doanh thu**: `daily_restaurant_analytics.total_gross_revenue` = tổng `total_amount` của đơn không hủy (giá trị đặt, chưa chắc đã thu), trong khi chỗ khác tính tiền thực thu trừ hoàn. Đơn NO_SHOW / hủy muộn giữ cọc có thu tiền nhưng doanh thu = 0. | Thống nhất: doanh thu = Σ `booking_payments` PAID − Σ `booking_refunds` PROCESSED, theo ngày thu. |
| N3 | 🟠 | **Phí dịch vụ của nhà hàng không được tính vào hóa đơn**: Admin thêm / xóa được `restaurant_service_fees` nhưng không chỗ nào cộng vào bill. Tham số `service_fee_percent`, `vat_percent` có trong DB nhưng code không đọc. | Bỏ chức năng, hoặc thêm dòng phí / VAT vào `booking_bill_summaries`. |
| N4 | 🟠 | **% cọc lấy từ 2 nơi**: code dùng `restaurant_policies.deposit_requirement_percent` (mặc định 30); tham số `system_parameters.deposit_percent` hiện trên trang tham số nhưng không có tác dụng. [BookingDAO.java:304](../src/main/java/com/romanticdining/dao/BookingDAO.java#L304) | Giữ một nguồn duy nhất. |
| N5 | 🟠 | **Hoàn tiền không có bút toán**: duyệt phiếu `booking_refunds` → `PROCESSED` chỉ đổi trạng thái; sổ `booking_payments` không có dòng hoàn (CHECK `payment_type` không có `REFUND`). Đối soát tiền mặt / chuyển khoản theo ngày sẽ lệch. | Thêm `payment_type = 'REFUND'` (số âm) hoặc bảng sổ quỹ. |
| N6 | 🟠 | **Nhận món QR không nguyên tử**: đổi yêu cầu sang `ACCEPTED` rồi mới cộng món ở transaction khác. Lỗi giữa chừng → yêu cầu "đã nhận" nhưng món không vào hóa đơn. [TableQrAdminServlet.java:81](../src/main/java/com/romanticdining/controller/TableQrAdminServlet.java#L81) | Gộp vào một transaction. |
| N7 | 🟠 | **Xếp khách từ hàng chờ gồm nhiều bước, mỗi bước một transaction** (thu cọc → đổi trạng thái → tạo đơn WALK_IN → `markSeated` → chuyển món gọi trước). Quy tắc "mỗi SĐT 1 phiếu" chỉ kiểm tra bằng SELECT, không có ràng buộc → bấm hai lần cùng lúc vẫn ra 2 phiếu. [WaitlistServlet.java:288](../src/main/java/com/romanticdining/controller/WaitlistServlet.java#L288), [WaitlistServlet.java:187](../src/main/java/com/romanticdining/controller/WaitlistServlet.java#L187) | Một transaction cho `seat`; chỉ mục duy nhất có lọc `(phone_number) WHERE status = 'WAITING'` (kèm ngày). |
| N8 | 🟠 | **Đơn chỉ có tối đa 1 bánh, 1 quà, 1 yêu cầu trang trí, 1 thực đơn, 1 kịch bản** vì `booking_service_links` có `UNIQUE(booking_id)` và 5 cột FK đơn lẻ. Các bảng dịch vụ không có `booking_id`, phải JOIN qua bảng link. Hiện có 2 `booking_menu_orders` (id 6, 8) không còn link nào trỏ tới (mồ côi, có thể sau gộp / tách). | Nếu đúng ý nghiệp vụ: thêm `booking_id` FK + UNIQUE trực tiếp vào từng bảng dịch vụ, bỏ bảng link. Nếu muốn nhiều bánh/quà: bảng con `booking_id` 1–N. Dọn 2 thực đơn mồ côi. |
| N9 | 🟡 | `bookings.slot_id` vẫn bắt buộc theo ca trong khi giờ đến là tự do (`start_time`/`end_time`). Gộp đơn yêu cầu "cùng ca" → hai đơn lệch ca (VD 17:50 và 18:10) không gộp được dù ngồi cạnh nhau. | Kiểm tra chồng giờ thay vì cùng `slot_id`. |
| N10 | 🟡 | Khách tại quầy không có email được tạo tài khoản giả `walkin.<sđt>@guest.lamour.local`. Có 6 đơn trong DB gắn với tài khoản ADMIN/STAFF → lẫn với khách thật trong thống kê khách hàng. | Lọc tài khoản giả và tài khoản nhân viên khỏi báo cáo khách hàng; dọn dữ liệu thử. |
| N11 | 🟡 | Hai module cùng ghi một bảng: JDBC (`CakeGiftDAO`, `ReviewComplaintDAO`, `CustomerReviewServlet`, `CustomerComplaintServlet`) và Hibernate "son" (`Cake_catalogRepository`, `Customer_complaintsRepository`, `Booking_reviewsResponsitory`…) trên `cake_catalog`, `gift_catalog`, `booking_cake_orders`, `booking_gift_orders`, `booking_reviews`, `customer_complaints`, `complaint_compensations`. Có 3 cách gửi đánh giá (`/reviews/create`, `/booking_reviews_client`, `/review`). | Chọn một đường ghi cho mỗi bảng; giữ module kia chỉ đọc hoặc gỡ bỏ. |
| N12 | 🟡 | `/actuator/*` (health, info, metrics, prometheus, threads, env) công khai không cần đăng nhập. | Chỉ cho ADMIN hoặc chỉ `localhost`. |
| N13 | 🔴 | `src/main/resources/db.properties` (mật khẩu `sa`, tài khoản SMTP) đã nằm trên GitHub. | Đổi mật khẩu `sa` và mật khẩu ứng dụng Gmail; đọc từ biến môi trường; thêm vào `.gitignore` và xóa khỏi lịch sử. |

### 6.3 Thiết kế CSDL

#### D1 🟠 Thiếu khóa ngoại (29 quan hệ)

Code JOIN / ghi theo các cột dưới đây nhưng DB không có `FOREIGN KEY`. Kiểm tra dữ liệu hiện tại: **không có dòng mồ côi** ở `booking_extra_tables`, `table_qr_requests`, `staff_notifications`, nên có thể thêm FK ngay.

| Bảng.cột | → Tham chiếu | Ghi chú |
|---|---|---|
| `tables.restaurant_id` | `restaurants` | Trùng với `restaurant_areas.restaurant_id` (dữ liệu hiện khớp) |
| `booking_extra_tables.booking_id`, `.source_booking_id` | `bookings` | Bảng do SchemaUpgrader tạo, **không FK nào** |
| `booking_extra_tables.table_id` | `tables` | |
| `bookings.merged_into_booking_id`, `.split_from_booking_id`, `.parent_booking_id` | `bookings` | Tự tham chiếu |
| `booking_payments.collected_by_staff_id` | `users` | |
| `booking_decor_requests.decor_style_id` | `decor_styles` | |
| `booking_menu_item_details.original_item_id` | `menu_items` | |
| `coupons.source_complaint_id` | `customer_complaints` | |
| `user_claimed_vouchers.user_id`, `.coupon_id` | `users`, `coupons` | |
| `slot_date_schedules.restaurant_id`, `.slot_id` | `restaurants`, `time_slots` | |
| `table_availability_slots.held_by_user_id` | `users` | |
| `system_parameters.updated_by` | `users` | Cột không bao giờ được ghi |
| `staff_notifications.booking_id` | `bookings` | |
| `table_qr_requests.booking_id`, `.table_id`, `.item_id`, `.handled_by` | `bookings`, `tables`, `menu_items`, `users` | |
| `waitlist_entries.priority_booking_id`, `.seated_booking_id`, `.assigned_table_id` | `bookings`, `tables` | |
| `waitlist_preorder_items.waitlist_id`, `.item_id` | `waitlist_entries`, `menu_items` | |
| `chat_conversations.customer_id` | `users` | |
| `chat_messages.conversation_id` | `chat_conversations` | |

Tham chiếu **theo giá trị** thay vì khóa: `bookings.applied_coupon_code` và `complaint_compensations.voucher_code` → `coupons.code`. Đổi mã hoặc xóa voucher làm hỏng việc hoàn lượt và thống kê; nên lưu `coupon_id`.

Mẫu script (chạy trên bản sao DB trước):

```sql
ALTER TABLE dbo.booking_extra_tables WITH CHECK
  ADD CONSTRAINT FK_bet_booking FOREIGN KEY (booking_id) REFERENCES dbo.bookings(booking_id) ON DELETE CASCADE,
      CONSTRAINT FK_bet_table   FOREIGN KEY (table_id)   REFERENCES dbo.tables(table_id),
      CONSTRAINT FK_bet_source  FOREIGN KEY (source_booking_id) REFERENCES dbo.bookings(booking_id);
ALTER TABLE dbo.chat_messages WITH CHECK
  ADD CONSTRAINT FK_chatmsg_conv FOREIGN KEY (conversation_id) REFERENCES dbo.chat_conversations(conversation_id) ON DELETE CASCADE;
-- … tương tự cho các dòng trong bảng trên
```

#### D2 🟡 Cột thừa: 26 cột không file Java / JSP / JS nào dùng

| Bảng | Cột | Đã được thay bởi |
|---|---|---|
| `bookings` | `parent_booking_id`, `group_code` | `split_from_booking_id`, `merged_into_booking_id`, `link_type` |
| `bookings` | `step1_table_arranged`, `step2_decor_completed`, `step3_cake_gift_ready`, `step4_audio_light_tested`, `inspection_photo_url`, `inspection_note` | `event_prep_checklists`, `event_setup_proof_photos` |
| `bookings` | `receptionist_name`, `waiter_name`, `decorator_name`, `chef_name`, `photographer_name` | `event_staff_assignments` |
| `bookings` | `requires_deposit`, `deposit_deadline_at` | `payment_deadline` |
| `bookings` | `service_completed`, `service_completed_at`, `overstay_status`, `extended_minutes`, `occasion_type` | không dùng |
| `booking_bill_summaries` | `paid_amount` (luôn 0, lệch với tổng thanh toán ở 49/58 hóa đơn), `overtime_fee` (luôn 0, NOT NULL) | tính lại từ `booking_payments`; `bookings.overtime_extra_fee` |
| `tables` | `table_type` | |
| `restaurants` | `is_setup_completed` | |
| `system_parameters` | `updated_by` | |
| `booking_extra_tables` | `added_at` | (chỉ để tham khảo, có thể giữ) |

Ngoài ra `bookings.checked_in_at` và `bookings.actual_checkin_at` trùng nghĩa (luôn được ghi cùng nhau).

    #### D3 🟡 Bảng ít giá trị hoặc lỗi thời

| Bảng | Tình trạng |
|---|---|
| `user_search_histories` | Chỉ ghi ([RestaurantDAO.java:592](../src/main/java/com/romanticdining/dao/RestaurantDAO.java#L592)), không chỗ nào đọc |
| `table_availability_slots` | Mô hình giữ bàn **theo ca** cũ; trùng lịch hiện kiểm tra theo giờ tự do (`activeOverlapSql`). 22/24 dòng `BOOKED` không còn đơn đang hoạt động (đơn đã xong / hủy nhưng không trả về AVAILABLE). Chỉ còn tác dụng làm khóa `UPDLOCK` |
| `slot_date_schedules` | 0 dòng; tạo bởi SchemaUpgrader, không có FK |
| `restaurant_service_fees` | Có màn hình quản lý nhưng không áp vào hóa đơn (N3) |
| `daily_restaurant_analytics`, `theme_combo_trend_analytics` | Bảng tổng hợp (dẫn xuất) do job 6 giờ ghi đè – chấp nhận được, nhưng số liệu lệch với trang thống kê live (N1, N2) |
| `sysdiagrams` | Bảng của SSMS, không phải nghiệp vụ |

#### D4 🟡 9 tham số hệ thống mồ côi

Có trong `system_parameters` nhưng code không đọc: `deposit_percent`, `service_fee_percent`, `vat_percent`, `allow_same_day_no_deposit`, `open_time`, `close_time` (giờ phục vụ thực tế lấy từ `time_slots`), `page_size` (code cứng 10 dòng/trang), `toast_max_duration_ms`, `restaurant_hotline`. Thông tin ngân hàng có ở cả `db.properties` (`app.bank.*`) lẫn `system_parameters` (ưu tiên bảng).

#### D5 🟡 CHECK constraint lệch với code

* `bookings.booking_status` cho phép `CHECKED_IN` – code không dùng (dùng `ARRIVED`).
* `booking_payments.payment_method` cho phép `MOMO`, `VNPAY`, `ZALOPAY`, `CREDIT_CARD`, nhưng `PaymentCouponService` chỉ nhận `CASH` / `QR` (DB còn 9 giao dịch cũ kiểu này).
* Các cột trạng thái mới **không có CHECK**: `bookings.cancel_type`, `booking_channel`, `link_type`; `table_qr_requests.request_type`, `status`; `waitlist_entries.status`; `chat_conversations.mode`, `status`; `chat_messages.sender_type`; `staff_notifications.type`; `coupons.applies_to`; `tables.status`.
* `coupons.usage_limit` thực chất là **số lượt còn lại** (bị trừ / cộng), tên dễ hiểu nhầm; cột cho NULL nhưng NULL lại bị coi là hết lượt (`usage_limit > 0`).
* `booking_bill_summaries`: `total_amount`, `remaining_amount` là giá trị dẫn xuất được lưu cứng; 1 hóa đơn đang lệch công thức tổng các khoản − giảm giá.

#### D6 🟡 Lệch giữa script và DB thật (schema drift)

* `SchemaUpgrader` tạo `system_parameters.param_key VARCHAR(80)`, `param_value NVARCHAR(500) NULL`; DB thật là `VARCHAR(100)`, `NVARCHAR(1000) NOT NULL`. `restaurant_areas.floor_name` trong upgrader là `NVARCHAR(50) NULL`, DB thật `NVARCHAR(80) NOT NULL`.
* `database/RomanticDiningStore_FULL.sql` thiếu bảng `user_claimed_vouchers`; file `database/full` (443 KB, không đuôi) trùng lặp.
* `SchemaUpgrader` nuốt lỗi từng câu (`catch → warn`) nên một bước nâng cấp hỏng không ai biết.
* Đề xuất: dùng migration có đánh số phiên bản (Flyway hoặc thư mục `database/migrations/V__*.sql`), thêm ràng buộc trong chính migration.

### 6.4 Thứ tự sửa gợi ý

1. B1, B2 (sửa 3 dòng SQL) → kiểm tra lại 2 đơn ARRIVED đang treo.
2. N13 (đổi mật khẩu), B3, B4 (bảo mật / tiền).
3. D1 (thêm FK cho các bảng không có dòng mồ côi), B6, D5 (CHECK cho cột trạng thái).
4. N1, N2, N5 (số liệu thống kê / đối soát), N6, N7 (transaction).
5. D2, D3, D4, D6 (dọn cột, bảng, tham số; chuyển sang migration).

---

*Phạm vi kiểm tra tĩnh: mọi câu `INSERT INTO [bảng] (...)` và `UPDATE [bảng] SET ... WHERE` trong `src/main/java` được đối chiếu tên cột với DB thật; các câu `SELECT` và SQL ghép chuỗi động chưa được kiểm tra tự động.*
