# BẢNG TRA CỨU CODE TOÀN BỘ 32 CHỨC NĂNG — TRỊNH NGUYÊN VŨ (NHÓM 3)

Tài liệu này giúp bạn tra cứu nhanh toàn bộ **32 chức năng** do **Trịnh Nguyên Vũ** phụ trách trong dự án **`DuAnNhom3` (L'Amour Dining)**, hiểu rõ từng file code nằm ở đâu, luồng chạy từ giao diện xuống CSDL như thế nào và phân biệt rạch ròi với phần code dùng chung của các thành viên khác.

---

## 1. Cách tìm code siêu nhanh trong IntelliJ IDEA

Mọi tệp Java và JSP của bạn đều đã được gắn thẻ chú thích chuẩn dạng **`[VŨ - Rxxx]`**.

- Nhấn **`Ctrl + Shift + F`** (Find in Files) trong IntelliJ IDEA:
  - Gõ **`[VŨ - R214]`** → Ra ngay tất cả các tầng (**Servlet, Service, DAO, JSP**) xử lý chức năng `R214` (Cảnh báo Combo có món tạm ngưng).
  - Gõ **`[VŨ - R280]`** → Ra ngay toàn bộ luồng cấu hình SMTP và gửi Email báo cáo doanh thu định kỳ.
  - Gõ **`[VŨ -`** → Xem toàn bộ danh sách điểm đánh dấu chức năng của bạn trong toàn dự án.

---

## 2. Kiến trúc tổng quan (Mô hình 3 lớp MVC + Background Jobs)

Mỗi yêu cầu người dùng đi qua đúng 4 lớp rõ ràng:

1. **Giao diện (`src/main/webapp/WEB-INF/views/.../*.jsp`)**: Hiển thị dữ liệu bằng JSTL/EL, Chart.js, form POST và AJAX.
2. **Controller (`com.romanticdining.controller.*Servlet`)**: Tiếp nhận URL (`/admin/menu`, `/menu`, `/admin/analytics`, `/admin/reports`, `/api/favorites/menu`), đọc tham số request, gọi Service và điều hướng sang JSP / file tải về (Excel, PDF, CSV).
3. **Service (`com.romanticdining.service.*Service` & `SimplePdfExporter`)**: Kiểm tra tính hợp lệ (validate nghiệp vụ), tính toán (gợi ý Combo, quét dị ứng, sinh Excel Apache POI / PDF / CSV, gửi Email SMTP).
4. **DAO (`com.romanticdining.dao.*DAO`)**: Chạy câu lệnh SQL / `MERGE` / Transaction JDBC trực tiếp xuống SQL Server (`RomanticDiningStore`).
5. **Job ngầm tự động (`com.romanticdining.config.ScheduledJobsManager`)**: Khởi chạy tự động khi Tomcat bật (`@WebListener`) với 3 tác vụ định kỳ:
   - `COMBO_MAINTENANCE` (**R208**): Mỗi 30 phút tự gỡ ưu đãi Combo quá hạn & kiểm tra món tạm ngưng.
   - `ANALYTICS_SYNC` (**R279**): Mỗi 60 phút tự tổng hợp `bookings` sang bảng thống kê.
   - `EMAIL_REVENUE_REPORT` (**R280**): Mỗi 24 giờ tự gửi báo cáo doanh thu HTML qua SMTP cho tài khoản `ADMIN`.

> **Lưu ý về cấu hình nhà hàng đơn**: Hệ thống mặc định khóa phạm vi về nhà hàng duy nhất **`La Vie en Rose`** (`app.primaryRestaurantId=1` trong `AppConfig.java`). Phần Thực đơn & Combo đã giản lược hoàn toàn tồn kho thành **Trạng thái phục vụ** (`Đang phục vụ` / `Tạm ngưng`).

---

## 3. Danh mục chi tiết 32 chức năng

### A. Quản trị Thực đơn, Combo & Bếp — Admin (9 chức năng: `R207`–`R215`)

- **URL chính**: `/admin/menu`
- **Controller**: `src/main/java/com/romanticdining/controller/AdminMenuComboServlet.java`
- **Service**: `src/main/java/com/romanticdining/service/MenuComboService.java`, `SimplePdfExporter.java`
- **DAO**: `src/main/java/com/romanticdining/dao/MenuComboDAO.java`, `TimeSlotDAO.java`
- **JSP**: `src/main/webapp/WEB-INF/views/admin/menu-combos.jsp`, `menu-print.jsp`

| Mã | Tên chức năng | Hành động / Method chính | Bảng CSDL | Cách hoạt động ngắn gọn |
|---|---|---|---|---|
| **R207** | Quản lý danh mục món ăn lẻ | `saveMenuItem`, `deleteMenuItem`, `findAdminMenuItems` | `menu_items`, `staff_audit_logs` | Admin thêm/sửa/xóa/lọc món ăn lẻ (nhóm món, giá, ăn chay, thành phần dị ứng). Có kiểm tra khóa ngoại chặn xóa món đang thuộc Combo hoặc đơn khách đặt. |
| **R208** | Quản lý Combo cặp đôi & Job bảo trì | `saveCombo`, `deleteCombo`, `toggleComboStatus`, `addComboDetail`, `deleteComboDetail`, `toggleComboDetailSwap`, `runComboMaintenanceJob` | `couple_combos`, `combo_details` | Tạo/sửa/ẩn Combo, thêm/gỡ món thành phần, bật/tắt cờ `is_optional_swap` (cho phép khách đổi món), tự đồng bộ `total_items_count` và chạy Job ngầm gỡ khuyến mãi hết hạn. |
| **R209** | Hàng đợi tiếp nhận & chế biến Bếp | `getKitchenQueue`, `updateKitchenPrepStatus` | `booking_menu_item_details`, `booking_dietary_requirements`, `bookings` | Hiển thị danh sách món cần làm sắp theo ưu tiên `PENDING` → `PREPARING` → `COMPLETED`, kèm cảnh báo dị ứng/ăn chay/nêm nếm và nút đổi trạng thái bếp. |
| **R210** | Quản lý Khung giờ phục vụ | `saveTimeSlot`, `deleteTimeSlot` (`TimeSlotDAO`) | `time_slots` | Thêm/sửa/xóa các ca phục vụ (giờ bắt đầu, giờ kết thúc, phụ thu khung giờ) để gắn trực tiếp cho Combo và đặt bàn. |
| **R211** | Bật/tắt phục vụ món theo ngày | `toggleMenuItemStock`, `restoreAllMenuItemsToAvailable` | `menu_items` | Click 1 lần vào nhãn **Đang phục vụ / Tạm ngưng** để bật/tắt món trong ngày mà không cần tồn kho; nút **Bật phục vụ lại đầu ngày** reset toàn bộ món về `AVAILABLE`. |
| **R212** | Xuất bảng giá Thực đơn & Combo | `action=exportExcel` / `exportPdf` / `printMenu`, `exportMenuAndCombosExcel`, `exportMenuAndCombosPdf` | `menu_items`, `couple_combos` | Xuất file `.xlsx` 2 Sheet (Apache POI), file `.pdf` nhị phân (`SimplePdfExporter`) hoặc trang in HTML tối ưu `@media print` (`menu-print.jsp`). |
| **R213** | Cấu hình khuyến mãi Combo | `saveCombo` (promo fields), `clearComboPromotion`, `expireOverdueComboPromotions` | `couple_combos`, `time_slots` | Thiết lập giá ưu đãi (`promotional_price < combo_price`), dịp (`occasion_tag`), ca áp dụng (`applicable_slot_id`), ngày bắt đầu/kết thúc; có nút **Gỡ KM** nhanh. |
| **R214** | Cảnh báo Combo có món tạm ngưng | `getAffectedCombosAlert`, `findCombosAffectedByOutOfStock`, `replaceComboDetailItem` | `couple_combos`, `combo_details`, `menu_items` | Tự quét các Combo đang `ACTIVE` nhưng chứa món `OUT_OF_STOCK`, hiện bảng cảnh báo đỏ cho phép 1-click: **Thay bằng món khác**, **Mở bán lại** hoặc **Ẩn Combo**. |
| **R215** | Nhập hàng loạt từ Excel + File mẫu | `action=downloadTemplate`, `action=importExcel`, `exportExcelImportTemplate`, `importMenuAndCombosFromExcel`, `batchUpsertMenuItemsAndCombos` | `menu_items`, `couple_combos` | Tải file `.xlsx` mẫu 2 Sheet; khi tải lên, Apache POI đọc cả Món ăn lẻ (Sheet 1) và Combo (Sheet 2), Upsert (thêm mới hoặc cập nhật giá) nguyên tử trong 1 Transaction. |

---

### B. Thực đơn, Combo & Khẩu vị — Khách hàng (13 chức năng: `R217`–`R229`)

- **URL chính**: `/menu` và `/api/favorites/menu`
- **Controller**: `src/main/java/com/romanticdining/controller/MenuComboServlet.java`, `FavoriteServlet.java`
- **Service**: `src/main/java/com/romanticdining/service/MenuComboService.java`
- **DAO**: `src/main/java/com/romanticdining/dao/MenuComboDAO.java`
- **JSP**: `src/main/webapp/WEB-INF/views/menu/catalog.jsp`

| Mã | Tên chức năng | Hành động / Method chính | Bảng CSDL | Cách hoạt động ngắn gọn |
|---|---|---|---|---|
| **R217** | Xem danh sách Combo cặp đôi | `getActiveCombos`, `findCombos` | `couple_combos`, `combo_details`, `time_slots` | Hiển thị thẻ Combo đang `ACTIVE`, tự tính giá hiệu lực (ưu tiên `promotional_price` nếu còn hạn), dịp ưu đãi, khung giờ và số tiền tiết kiệm. |
| **R218** | Xem danh mục Thực đơn món lẻ | `getAvailableMenuItems`, `findMenuItems` | `menu_items` | Hiển thị bảng các món lẻ đang phục vụ (`AVAILABLE`), phân nhóm món, thẻ món chay và thành phần gây dị ứng. |
| **R219** | Xem chi tiết Combo & Đổi món | `openComboDetailModal`, `action=swapBookingItem`, `swapItemInBookingMenu` | `combo_details`, `booking_menu_item_details` | Modal đối chiếu tổng giá gọi lẻ vs giá Combo; cho phép đổi các món có `is_optional_swap = 1` trong giỏ hoặc trực tiếp trên đơn đang mở (`COMBO_SWAPPED`). |
| **R220** | Gọi thêm / Xóa món lẻ ngoài Combo | `extraQty_*`, `action=addBookingExtraItem`, `action=removeBookingExtraItem` | `booking_menu_item_details` | Thêm món lẻ (`item_source = 'EXTRA_ITEM'`) vào giỏ hoặc trực tiếp vào đơn đang `PENDING`/`CONFIRMED`; cho xóa món gọi thêm khi bếp chưa nấu và tự tính lại tiền. |
| **R221** | Yêu cầu ăn chay, dị ứng & nêm nếm | `action=updateBookingDietary`, `updateDietaryAndScheduleOnBooking` | `booking_dietary_requirements` | Khách ghi dị ứng, nguyên liệu loại trừ, ăn chay, gia vị/độ chín; dữ liệu truyền thẳng sang hàng đợi Bếp (`R209`). |
| **R222** | Giỏ thực đơn tự tính giá & Lịch lên món | `recalcLiveCart()`, `action=attachMenuToBooking`, `attachDraftMenuToBooking` | Session `BookingDraft`, `booking_menu_orders` | Cột phải Sticky tự tính tổng dự kiến realtime bằng JS khi chọn Combo/nhập số lượng món lẻ; lưu lịch lên món (`serving_schedule_note`) và cho phép gắn vào đơn đặt bàn. |
| **R223** | Xác nhận thực đơn & Đồng bộ Hóa đơn | `action=confirmBookingMenu`, `confirmBookingMenuAndSyncBill`, `syncBookingBillMenuCost` | `booking_menu_orders`, `booking_service_links`, `booking_bill_summaries`, `event_progress_logs` | Trong 1 SQL Transaction: tính lại `total_menu_price`, cập nhật `menu_cost`, `total_amount`, `deposit_amount` và `remaining_amount` trên bảng hóa đơn của đơn đặt bàn. |
| **R224** | Lưu Món ăn / Combo yêu thích | `POST /api/favorites/menu` (`FavoriteServlet`), `toggleFavoriteMenu` | `user_favorite_menu_items` | Bấm biểu tượng trái tim ♥ gửi AJAX bật/tắt yêu thích không cần tải lại trang và hiển thị khung danh sách đã lưu. |
| **R225** | Cảnh báo dị ứng tự động 2 lớp | `getUserAllergyTokens`, `findCombos/Items` allergen matcher + JS `scanRealtimeAllergies()` | `partner_preferences`, `menu_items` | Lớp 1 (Server): đối chiếu dị ứng trong Hồ sơ người thương. Lớp 2 (JS): quét realtime ngay khi khách gõ vào ô dị ứng để tô đỏ món/Combo trùng khớp và hiện banner cảnh báo. |
| **R226** | Lịch sử Combo & Món ăn đã đặt | `getPastMenuOrders`, `findPastMenuOrdersByUser` | `bookings`, `booking_service_links`, `booking_menu_orders`, `booking_menu_item_details` | Hiển thị danh sách thực đơn các đơn cũ của khách kèm chi tiết từng món, giá, ghi chú dị ứng và ô tìm kiếm lịch sử. |
| **R227** | Đặt lại nhanh thực đơn cũ (Re-order) | `action=reorderOrder`, `reorderPastMenuIntoDraft`, `findMenuOrderSnapshotForReorder` | `booking_menu_orders`, `booking_menu_item_details`, `couple_combos`, `menu_items` | Nạp 1-click toàn bộ Combo, món gọi thêm và ghi chú khẩu vị từ đơn cũ vào giỏ hiện tại; tự động bỏ qua món đang tạm ngưng (`OUT_OF_STOCK`) và thông báo rõ cho khách. |
| **R228** | Tìm kiếm, lọc đa tiêu chí & sắp xếp | `doGet` filter params → `findCombos`, `findMenuItems` | `couple_combos`, `menu_items`, `restaurants` | Lọc đồng thời theo từ khóa, loại Combo, dịp đặc biệt, ẩm thực, số món tối thiểu, nhóm món lẻ, món chay, khoảng giá (`minPrice`–`maxPrice`) và sắp xếp giá tăng/giảm. |
| **R229** | Gợi ý Combo thông minh theo gu & ngân sách | `getSmartRecommendedCombos` | `couple_combos`, `partner_preferences`, `menu_items` | Lọc theo ngân sách tối đa (`budget`), tự động loại bỏ Combo có món trùng dị ứng, ưu tiên khớp gu ẩm thực & chấm điểm khuyến mãi, trả về Top 3 kèm lý do gợi ý. |

---

### C. Thống kê Kinh doanh, Báo cáo BI & Tự động hóa — Admin (10 chức năng: `R274`–`R283`)

- **URL chính**: `/admin/analytics` và `/admin/reports`
- **Controller**: `src/main/java/com/romanticdining/controller/AdminAnalyticsServlet.java`
- **Service**: `AnalyticsService.java`, `ScheduledReportEmailService.java`, `SimplePdfExporter.java`, `ScheduledJobsManager.java`
- **DAO**: `src/main/java/com/romanticdining/dao/AnalyticsDAO.java`
- **JSP**: `src/main/webapp/WEB-INF/views/admin/analytics.jsp`, `analytics-print.jsp`

| Mã | Tên chức năng | Hành động / Method chính | Bảng CSDL | Cách hoạt động ngắn gọn |
|---|---|---|---|---|
| **R274** | Thống kê tỷ lệ trạng thái đơn đặt bàn | `getBookingStatusByRestaurant`, `findBookingStatusByRestaurant` | `bookings`, `restaurants` | Đếm số đơn theo từng trạng thái (`PENDING`, `CONFIRMED`, `ARRIVED`, `COMPLETED`, `CANCELLED`) và tính `% Hoàn tất`, `% Hủy`. |
| **R275** | Báo cáo doanh thu ngày & KPI tổng quan | `getDailyAnalytics`, `getLiveExecutiveKpis` | `daily_restaurant_analytics`, `bookings`, `booking_bill_summaries`, `booking_payments` | Hiển thị 4 thẻ KPI thực tế (Tổng doanh thu đặt bàn, Thực thu, Chi tiêu TB/cặp, Tỷ lệ hủy), biểu đồ cột xếp chồng Chart.js (Trang trí / Bánh & Quà / Combo) và bảng chi tiết theo ngày. |
| **R276** | Xu hướng tháng & Hiệu quả Khuyến mãi | `getMonthlyTrends`, `getPromotionEffectiveness`, `getTopThemesLive`, `getTopCombosLive` | `theme_combo_trend_analytics`, `coupons`, `booking_bill_summaries`, `couple_combos` | Vẽ biểu đồ đường số buổi Cầu hôn / Kỷ niệm theo tháng, liệt kê Chủ đề Hot / Combo Hot và thống kê tổng tiền giảm giá, số lượt còn lại của từng mã Coupon. |
| **R277** | Đánh giá mức độ hài lòng khách hàng | `getSatisfactionByRestaurant`, `findSatisfactionByRestaurant` | `booking_reviews`, `bookings` | Tính điểm trung bình 5 tiêu chí: Tổng thể, Món ăn, Phục vụ, Trang trí và Riêng tư. |
| **R278** | Xuất báo cáo đa định dạng | `/admin/reports?format=xlsx\|pdf\|print\|csv`, `exportExcelReport`, `exportPdfReport`, `exportCsvReport` | Toàn bộ các bảng BI ở trên | Xuất Excel 5-Sheet chuẩn định dạng tiền tệ (Apache POI), PDF nhị phân nhiều trang (`SimplePdfExporter`), Bản in PDF (`analytics-print.jsp`) và CSV UTF-8 BOM. |
| **R279** | Đồng bộ dữ liệu thống kê & Job ngầm | `action=sync`, `syncAnalyticsFromLiveBookings`, `ScheduledJobsManager` | `bookings`, `booking_bill_summaries` → `daily_restaurant_analytics`, `theme_combo_trend_analytics` | Chạy câu lệnh SQL `MERGE` gom toàn bộ đơn thực tế vào 2 bảng thống kê trong 1 Transaction; chạy thủ công hoặc tự động mỗi 60 phút. |
| **R280** | Cấu hình SMTP thật & Gửi Email báo cáo định kỳ | `action=saveSmtpConfig`, `action=sendEmailReport`, `ScheduledReportEmailService.sendRevenueReport`, `findAdminEmailRecipients` | `users`, `user_roles`, `roles` (lọc `role_code='ADMIN'`, `status='ACTIVE'`) + `app.properties` | Lưu cấu hình SMTP (Gmail/Outlook/Mailtrap STARTTLS/SSL), gửi thử hoặc gửi định kỳ Email HTML báo cáo KPI & doanh thu tới quản trị viên, ghi lịch sử gửi trên giao diện. |
| **R281** | Top 10 Combo & Món ăn bán chạy | `getTopCombosAndItemsByRestaurant`, `findTopCombosAndItemsByRestaurant` | `booking_menu_orders`, `booking_menu_item_details`, `couple_combos`, `menu_items` | Gom nhóm theo Combo + Món ăn, xếp hạng Top 10 theo tổng số lượt đặt (`so_luot_dat`) và tổng doanh thu. |
| **R282** | Top 10 Món lẻ gọi thêm phổ biến | `getTopExtraItems`, `findTopExtraItems` | `booking_menu_item_details` (`item_source = 'EXTRA_ITEM'`), `menu_items` | Lọc riêng các món khách gọi thêm ngoài Combo, xếp hạng Top 10 theo tổng số lượng phần gọi thêm và doanh thu cộng thêm. |
| **R283** | So sánh tăng trưởng theo kỳ (MoM) | `getPeriodGrowthComparison`, `findPeriodGrowthComparison` | `daily_restaurant_analytics` | Gom nhóm doanh thu & lượt đặt theo từng kỳ `YYYY-MM`, vẽ biểu đồ kết hợp Cột + Đường và tính `% tăng trưởng doanh thu` / `% tăng trưởng đơn` so với tháng trước. |

---

## 4. Lưu ý các tệp dùng chung với thành viên khác trong nhóm

Để tránh ghi đè nhầm khi `git pull` / `git merge` với nhóm, chú ý 3 tệp sau có code chung với thành viên **`huynam`**:

1. `ScheduledReportEmailService.java`:
   - Phần của **Vũ**: `sendRevenueReport`, `sendPeriodicRevenueReport`, `getCurrentMailConfig`, `getRecentHistory` (**R280**).
   - Phần của **nhóm**: `sendOtpEmail(...)` (gửi mã OTP quên mật khẩu).
2. `TimeSlotDAO.java`:
   - Phần của **Vũ**: `findAll`, `findByRestaurantId`, `createTimeSlot`, `updateTimeSlot`, `deleteTimeSlot` (**R210**).
   - Phần của **nhóm**: các hàm `slot_date_schedules` (đóng/mở khung giờ theo ngày).
3. `WEB-INF/views/menu/catalog.jsp`:
   - Toàn bộ nội dung nghiệp vụ (`R217`–`R229`) là của **Vũ**; hàm JS `switchMenuTab(tab)` chuyển tab Combo / Món lẻ là phần bổ sung giao diện của thành viên nhóm.
