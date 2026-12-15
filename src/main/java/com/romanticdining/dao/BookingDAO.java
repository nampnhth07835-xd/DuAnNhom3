package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.constant.BookingStatus;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingBillSummary;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.BookingServiceLink;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Master Booking DAO orchestrating atomic multi-table SQL transactions across:
 *   [table_availability_slots], [bookings], [booking_service_links], [booking_bill_summaries],
 *   [booking_decor_requests/details], [booking_cake_orders], [booking_gift_orders],
 *   [booking_menu_orders/details/dietary], [booking_surprise_executions/media/photography],
 *   [coupons], [booking_refunds], [event_prep_checklists], and [event_progress_logs].
 */
public class BookingDAO extends BaseDAO {

    private final ThemeDecorDAO themeDecorDAO = new ThemeDecorDAO();
    private final CakeGiftDAO cakeGiftDAO = new CakeGiftDAO();
    private final MenuComboDAO menuComboDAO = new MenuComboDAO();
    private final SurpriseDAO surpriseDAO = new SurpriseDAO();
    private final CouponDAO couponDAO = new CouponDAO();

    /**
     * Atomically creates a Master Booking and all connected services, bill summary, slot lock,
     * initial event preparation checklists, and progress log in ONE SQL Transaction.
     */
    /**
     * Tuy chon tao don theo luong moi.
     * @param channel         ONLINE | WALK_IN | ADMIN
     * @param depositRequired co bat buoc dat coc hay khong (khong coc -> deposit_amount = 0)
     * @param paymentDeadline han chuyen khoan coc (null neu khong can coc)
     * @param initialStatus   PENDING (cho coc) | CONFIRMED | ARRIVED (khach vao an luon)
     */
    public record CreateOptions(String channel, boolean depositRequired,
                                LocalDateTime paymentDeadline, String initialStatus,
                                boolean proxyBooking) {
        public CreateOptions(String channel, boolean depositRequired,
                             LocalDateTime paymentDeadline, String initialStatus) {
            this(channel, depositRequired, paymentDeadline, initialStatus, false);
        }

        public static CreateOptions legacy() {
            return new CreateOptions("ONLINE", true, null, BookingStatus.PENDING, false);
        }
    }

    /** Tong phu thu cua ban chinh + cac ban ghep trong don nhap (de quyet dinh co bat buoc coc hay khong). */
    public BigDecimal draftTableSurcharge(BookingDraft draft) throws SQLException {
        if (draft == null || draft.getTableId() == null) return BigDecimal.ZERO;
        List<Integer> ids = new ArrayList<>();
        ids.add(draft.getTableId());
        if (draft.hasExtraTables()) ids.addAll(draft.getExtraTableIds());
        StringBuilder in = new StringBuilder();
        for (int i = 0; i < ids.size(); i++) in.append(i == 0 ? "?" : ",?");
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT ISNULL(SUM(ISNULL([surcharge], 0)), 0) FROM [tables] WHERE [table_id] IN (" + in + ")")) {
            for (int i = 0; i < ids.size(); i++) ps.setInt(i + 1, ids.get(i));
            try (ResultSet rs = ps.executeQuery()) {
                BigDecimal v = rs.next() ? rs.getBigDecimal(1) : null;
                return v != null ? v : BigDecimal.ZERO;
            }
        }
    }

    public int createMasterBooking(int userId,
                                   BookingDraft draft,
                                   String bookerName,
                                   String bookerPhone,
                                   String partnerName,
                                   String specialNotes,
                                   String couponCode) throws SQLException {
        return createMasterBooking(userId, draft, bookerName, bookerPhone, partnerName, specialNotes, couponCode,
                CreateOptions.legacy());
    }

    /** Don dang hoat dong cua tai khoan (de bao truoc tren form dat tai quay), null neu khong co. */
    public Map<String, Object> findOpenBookingSummary(int userId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT TOP 1 b.[booking_id], b.[booking_code], b.[booking_status], b.[booking_date]
                     FROM [bookings] b
                     WHERE b.[user_id] = ? AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                       AND b.[merged_into_booking_id] IS NULL
                     ORDER BY b.[booking_id] DESC
                     """)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                String st = rs.getString("booking_status");
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("bookingId", rs.getInt("booking_id"));
                m.put("bookingCode", rs.getString("booking_code"));
                m.put("status", st);
                m.put("statusLabel", "ARRIVED".equalsIgnoreCase(st) ? "đang ngồi tại quán"
                        : "CONFIRMED".equalsIgnoreCase(st) ? "đã xác nhận" : "đang chờ cọc / xác nhận");
                Date d = rs.getDate("booking_date");
                m.put("bookingDate", d != null ? d.toLocalDate().format(DateTimeFormatter.ofPattern("dd/MM/yyyy")) : null);
                return m;
            }
        }
    }

    /** Don hom nay cua dung so dien thoai (chuan hoa 0/+84) cho kiem tra trung khi lay so hang cho. */
    public Map<String, Object> findOpenBookingSummaryByPhoneToday(String phone) throws SQLException {
        String target = digitsOnly(phone);
        if (target.isEmpty()) return null;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT b.[booking_id], b.[booking_code], b.[booking_status], b.[booking_date], b.[booker_phone]
                     FROM [bookings] b
                     WHERE b.[booking_date] = CAST(SYSDATETIME() AS DATE)
                       AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                       AND b.[merged_into_booking_id] IS NULL
                     ORDER BY b.[booking_id] DESC
                     """)) {
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    if (target.equals(digitsOnly(rs.getString("booker_phone")))) {
                        String st = rs.getString("booking_status");
                        Map<String, Object> m = new LinkedHashMap<>();
                        m.put("bookingId", rs.getInt("booking_id"));
                        m.put("bookingCode", rs.getString("booking_code"));
                        m.put("status", st);
                        m.put("statusLabel", "ARRIVED".equalsIgnoreCase(st) ? "đang ngồi tại quán"
                                : "CONFIRMED".equalsIgnoreCase(st) ? "đã xác nhận" : "đang chờ cọc / xác nhận");
                        Date d = rs.getDate("booking_date");
                        m.put("bookingDate", d != null ? d.toLocalDate().format(DateTimeFormatter.ofPattern("dd/MM/yyyy")) : null);
                        return m;
                    }
                }
            }
        }
        return null;
    }

    /**
     * Kiem tra quy tac dat nhieu don / dat ho trong transaction (khoa dong [users] chong race condition):
     *  1. Khong gioi han so don chua hoan tat moi tai khoan (chi chan trung khung gio theo SDT ben duoi).
     *  2. Dat ho (proxyBooking = true): bat buoc nhap SDT nguoi dung bua khac SDT tai khoan (duoc phep trung gio voi chu tai khoan).
     *  3. Dat cho chinh minh (proxyBooking = false): cho phep dat nhieu don neu khac ngay hoac khong trung khung gio.
     *  4. Cung 1 SDT nguoi dung bua khong duoc giu 2 don trung khung gio cung ngay (xuyen moi tai khoan).
     */
    private void ensureNoOpenBooking(Connection conn, int userId, BookingDraft draft,
                                     String bookerPhone, boolean proxyBooking) throws SQLException {
        String accountPhone = null;
        try (PreparedStatement lock = conn.prepareStatement(
                "SELECT [user_id], [phone_number] FROM [users] WITH (UPDLOCK, ROWLOCK) WHERE [user_id] = ?")) {
            lock.setInt(1, userId);
            try (ResultSet rs = lock.executeQuery()) {
                if (rs.next()) accountPhone = rs.getString("phone_number");
            }
        }
        String newPhone = digitsOnly(bookerPhone);
        String ownPhone = digitsOnly(accountPhone);
        if (proxyBooking && !ownPhone.isEmpty() && ownPhone.equals(newPhone)) {
            throw new IllegalArgumentException("Bạn đang chọn \"Đặt hộ người khác\" — vui lòng nhập số điện thoại của người trực tiếp đến dùng bữa (khác SĐT tài khoản của bạn).");
        }

        // Kiem tra trung khung gio theo chinh SDT nguoi dung bua tren toan he thong (khong phan biet tai khoan)
        if (draft == null || draft.getBookingDate() == null || draft.getArrivalTime() == null || newPhone.isEmpty()) {
            return;
        }
        LocalDateTime newStart = LocalDateTime.of(draft.getBookingDate(), draft.getArrivalTime());
        double hours = draft.getDurationHours() != null ? draft.getDurationHours().doubleValue() : 2.0;
        LocalDateTime newEnd = newStart.plusMinutes(Math.round(hours * 60));
        DateTimeFormatter hmFmt = DateTimeFormatter.ofPattern("HH:mm");
        DateTimeFormatter hmDateFmt = DateTimeFormatter.ofPattern("HH:mm dd/MM");

        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT b.[user_id], b.[booking_code], b.[booker_phone], b.[start_time], b.[duration_hours]
                FROM [bookings] b
                WHERE b.[booking_date] = ?
                  AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                  AND b.[merged_into_booking_id] IS NULL
                """)) {
            ps.setDate(1, Date.valueOf(draft.getBookingDate()));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    if (!newPhone.equals(digitsOnly(rs.getString("booker_phone")))) continue;
                    java.sql.Time t = rs.getTime("start_time");
                    if (t == null) continue;
                    LocalDateTime bStart = LocalDateTime.of(draft.getBookingDate(), t.toLocalTime());
                    BigDecimal bDur = rs.getBigDecimal("duration_hours");
                    LocalDateTime bEnd = bStart.plusMinutes(Math.round((bDur != null ? bDur.doubleValue() : 2.0) * 60));
                    if (newStart.isBefore(bEnd) && bStart.isBefore(newEnd)) {
                        String code = rs.getString("booking_code");
                        if (rs.getInt("user_id") == userId && !proxyBooking) {
                            throw new IllegalArgumentException("Bạn đã có đơn " + code + " trùng khung giờ ("
                                    + bStart.format(hmFmt) + " – " + bEnd.format(hmDateFmt)
                                    + "). Nếu đặt hộ người khác đi cùng giờ, hãy chọn chế độ \"Đặt hộ người khác\" và nhập SĐT người dùng bữa; nếu đi đoàn đông nhiều bàn, hãy liên hệ quán ghép bàn.");
                        }
                        throw new IllegalArgumentException("Số điện thoại " + bookerPhone.trim() + " đã có đơn " + code
                                + " trùng khung giờ (" + bStart.format(hmFmt) + " – " + bEnd.format(hmDateFmt)
                                + "). Không thể giữ hai bàn cùng lúc cho cùng một số điện thoại.");
                    }
                }
            }
        }
    }

    private static String digitsOnly(String s) {
        String digits = s == null ? "" : s.replaceAll("\\D", "");
        if (digits.startsWith("84") && digits.length() == 11) digits = "0" + digits.substring(2);
        return digits;
    }

    public int createMasterBooking(int userId,
                                   BookingDraft draft,
                                   String bookerName,
                                   String bookerPhone,
                                   String partnerName,
                                   String specialNotes,
                                   String couponCode,
                                   CreateOptions options) throws SQLException {
        final CreateOptions opt = options != null ? options : CreateOptions.legacy();
        return DBContext.executeInTransaction(conn -> {
            // 0. Chan trung khung gio theo SDT nguoi dung bua (ap moi kenh dat); khoa dong tai khoan de 2 lan dat cung luc khong lot qua
            ensureNoOpenBooking(conn, userId, draft, bookerPhone, opt.proxyBooking());

            // 1. Validate table + slot + restaurant match & read live surcharges + deposit %
            String metaSql = """
                    SELECT t.[table_id], t.[surcharge] AS table_surcharge, t.[status] AS table_status,
                           ra.[restaurant_id],
                           ts.[slot_surcharge],
                           ISNULL(rp.[deposit_requirement_percent], 30.00) AS deposit_percent
                    FROM [tables] t
                    INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                    INNER JOIN [time_slots] ts ON ts.[slot_id] = ? AND ts.[restaurant_id] = ra.[restaurant_id]
                    LEFT JOIN [restaurant_policies] rp ON ra.[restaurant_id] = rp.[restaurant_id]
                    WHERE t.[table_id] = ? AND ra.[restaurant_id] = ?
                    """;
            BigDecimal tableSurcharge;
            BigDecimal depositPercent;
            try (PreparedStatement ps = conn.prepareStatement(metaSql)) {
                ps.setInt(1, draft.getSlotId());
                ps.setInt(2, draft.getTableId());
                ps.setInt(3, draft.getRestaurantId());
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        throw new IllegalArgumentException("Bàn ăn hoặc khung giờ không thuộc nhà hàng đã chọn.");
                    }
                    if (!"AVAILABLE".equalsIgnoreCase(rs.getNString("table_status"))) {
                        throw new IllegalArgumentException("Bàn đã chọn hiện đang tạm bảo trì.");
                    }
                    tableSurcharge = getBigDecimalOrZero(rs, "table_surcharge")
                            // Khung gio phuc vu khong con phu phi (chi tinh phu phi ban + gio ngoi them)
                            // Ngoi qua so gio mien phi -> cong phu phi gio vao phi ban
                            .add(com.romanticdining.service.BookingService.overtimeFee(draft.getDurationHours()));
                    depositPercent = getBigDecimalOrZero(rs, "deposit_percent");
                }
            }

            // 2. Lock & mark [table_availability_slots] as BOOKED (UPDLOCK + HOLDLOCK prevents double booking)
            if (draft.getArrivalTime() != null) {
                BigDecimal hrs = draft.getDurationHours() != null ? draft.getDurationHours() : new BigDecimal("2");
                lockAndBookSlot(conn, draft.getTableId(), draft.getSlotId(), draft.getBookingDate(), draft.getArrivalTime(),
                        draft.getArrivalTime().plusMinutes(hrs.multiply(new BigDecimal("60")).longValue()), 0, userId);
            } else {
                LocalTime[] w = slotWindow(conn, draft.getSlotId());
                lockAndBookSlot(conn, draft.getTableId(), draft.getSlotId(), draft.getBookingDate(),
                        w != null ? w[0] : null, w != null ? w[1] : null, 0, userId);
            }

            // 2b. Doan dong: ghep them ban cung tang (khoa cung khung gio, cong phu phi tung ban vao phi ban)
            List<Integer> extraIds = new ArrayList<>();
            List<BigDecimal> extraFees = new ArrayList<>();
            List<String> extraNumbers = new ArrayList<>();
            if (draft.hasExtraTables()) {
                int mainFloor = -1;
                try (PreparedStatement ps = conn.prepareStatement("""
                        SELECT ra.[floor_number] FROM [tables] t INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                        WHERE t.[table_id] = ?""")) {
                    ps.setInt(1, draft.getTableId());
                    try (ResultSet rs = ps.executeQuery()) { if (rs.next()) mainFloor = rs.getInt(1); }
                }
                for (Integer xid : draft.getExtraTableIds()) {
                    if (xid == null || xid.equals(draft.getTableId()) || extraIds.contains(xid)) continue;
                    try (PreparedStatement ps = conn.prepareStatement("""
                            SELECT t.[table_number], t.[surcharge], t.[status], ra.[restaurant_id], ra.[floor_number]
                            FROM [tables] t INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                            WHERE t.[table_id] = ?""")) {
                        ps.setInt(1, xid);
                        try (ResultSet rs = ps.executeQuery()) {
                            if (!rs.next() || rs.getInt("restaurant_id") != draft.getRestaurantId()) {
                                throw new IllegalArgumentException("Bàn ghép không thuộc nhà hàng đã chọn.");
                            }
                            String no = rs.getString("table_number");
                            if (!"AVAILABLE".equalsIgnoreCase(rs.getNString("status"))) {
                                throw new IllegalArgumentException("Bàn ghép " + no + " đang tạm ngưng / bảo trì.");
                            }
                            if (rs.getInt("floor_number") != mainFloor) {
                                throw new IllegalArgumentException("Bàn ghép " + no + " khác tầng với bàn chính. Chỉ ghép được bàn cùng tầng.");
                            }
                            extraNumbers.add(no);
                            extraFees.add(getBigDecimalOrZero(rs, "surcharge"));
                        }
                    }
                    try {
                        if (draft.getArrivalTime() != null) {
                            BigDecimal hrs = draft.getDurationHours() != null ? draft.getDurationHours() : new BigDecimal("2");
                            lockAndBookSlot(conn, xid, draft.getSlotId(), draft.getBookingDate(), draft.getArrivalTime(),
                                    draft.getArrivalTime().plusMinutes(hrs.multiply(new BigDecimal("60")).longValue()), 0, userId);
                        } else {
                            LocalTime[] w = slotWindow(conn, draft.getSlotId());
                            lockAndBookSlot(conn, xid, draft.getSlotId(), draft.getBookingDate(),
                                    w != null ? w[0] : null, w != null ? w[1] : null, 0, userId);
                        }
                    } catch (IllegalArgumentException ex) {
                        throw new IllegalArgumentException("Bàn ghép " + extraNumbers.get(extraNumbers.size() - 1) + ": " + ex.getMessage(), ex);
                    }
                    extraIds.add(xid);
                    tableSurcharge = tableSurcharge.add(extraFees.get(extraFees.size() - 1));
                }
            }

            // 3. Persist all selected auxiliary service bundles within the SAME transaction
            Integer decorRequestId = null;
            BigDecimal decorCost = BigDecimal.ZERO;
            if (draft.hasDecorSelection()) {
                ThemeDecorDAO.PersistedDecor d = themeDecorDAO.insertDecorForBooking(conn, draft);
                decorRequestId = d.decorRequestId();
                decorCost = d.totalDecorCost();
            }

            Integer cakeOrderId = null;
            BigDecimal cakeCost = BigDecimal.ZERO;
            if (draft.hasCakeSelection()) {
                CakeGiftDAO.PersistedOrder c = cakeGiftDAO.insertCakeForBooking(conn, draft);
                cakeOrderId = c.orderId();
                cakeCost = c.price();
            }

            Integer giftOrderId = null;
            BigDecimal giftCost = BigDecimal.ZERO;
            if (draft.hasGiftSelection()) {
                CakeGiftDAO.PersistedOrder g = cakeGiftDAO.insertGiftForBooking(conn, draft);
                giftOrderId = g.orderId();
                giftCost = g.price();
            }

            Integer menuOrderId = null;
            BigDecimal menuCost = BigDecimal.ZERO;
            if (draft.hasMenuSelection()) {
                MenuComboDAO.PersistedMenu m = menuComboDAO.insertMenuOrderForBooking(conn, draft);
                menuOrderId = m.menuOrderId();
                menuCost = m.totalMenuPrice();
            }

            Integer surpriseExecutionId = null;
            BigDecimal photographyCost = BigDecimal.ZERO;
            if (draft.hasSurpriseSelection()) {
                SurpriseDAO.PersistedSurprise s = surpriseDAO.insertSurpriseForBooking(conn, draft);
                surpriseExecutionId = s.executionId();
                photographyCost = s.photographyFee();
            }

            // 4. Calculate totals & atomically validate/consume Coupon if entered
            BigDecimal subtotal = tableSurcharge.add(decorCost).add(cakeCost).add(giftCost)
                    .add(menuCost).add(photographyCost);
            BigDecimal discountAmount = couponDAO.consumeCouponInTransaction(conn, couponCode, subtotal, userId, decorCost);
            BigDecimal totalAmount = subtotal.subtract(discountAmount).max(BigDecimal.ZERO);
            BigDecimal depositAmount = opt.depositRequired()
                    ? totalAmount.multiply(depositPercent).divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP)
                    : BigDecimal.ZERO;
            BigDecimal remainingAmount = totalAmount.subtract(depositAmount).max(BigDecimal.ZERO);

            // 5. Insert master [bookings] record
            String bookingCode = generateBookingCode(draft.getBookingDate());
            int bookingId;
            String insBookingSql = """
                    INSERT INTO [bookings]
                        ([booking_code], [user_id], [restaurant_id], [table_id], [slot_id],
                         [booking_date], [guest_count], [duration_hours],
                         [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status])
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(insBookingSql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setString(1, bookingCode);
                ps.setInt(2, userId);
                ps.setInt(3, draft.getRestaurantId());
                ps.setInt(4, draft.getTableId());
                ps.setInt(5, draft.getSlotId());
                ps.setDate(6, Date.valueOf(draft.getBookingDate()));
                ps.setInt(7, draft.getGuestCount());
                ps.setBigDecimal(8, draft.getDurationHours());
                ps.setNString(9, bookerName);
                ps.setString(10, bookerPhone);
                setNullableNString(ps, 11, partnerName);
                setNullableNString(ps, 12, specialNotes);
                ps.setNString(13, opt.initialStatus() != null ? opt.initialStatus() : BookingStatus.PENDING);
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed creating master booking.");
                    bookingId = keys.getInt(1);
                }
            }

            // 5b. Gio den tu chon, gio ket thuc du kien, han chuyen khoan coc, kenh dat ban
            LocalTime arrival = draft.getArrivalTime();
            LocalTime endTime = arrival != null
                    ? arrival.plusMinutes(draft.getDurationHours().multiply(new BigDecimal("60")).longValue())
                    : null;
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [bookings]
                    SET [start_time] = ?, [end_time] = ?, [payment_deadline] = ?, [booking_channel] = ?
                    WHERE [booking_id] = ?
                    """)) {
                setNullableTime(ps, 1, arrival);
                setNullableTime(ps, 2, endTime);
                setNullableTimestamp(ps, 3, opt.paymentDeadline());
                ps.setString(4, opt.channel() != null ? opt.channel() : "ONLINE");
                ps.setInt(5, bookingId);
                ps.executeUpdate();
            }
            // Luu ma giam gia da dung -> hoan luot neu don bi huy
            if (couponCode != null && !couponCode.isBlank()) {
                couponDAO.markCouponAppliedInTransaction(conn, bookingId, couponCode);
            }

            // 6. Insert bridge table [booking_service_links]
            String linkSql = """
                    INSERT INTO [booking_service_links]
                        ([booking_id], [decor_request_id], [cake_order_id], [gift_order_id], [menu_order_id], [surprise_execution_id])
                    VALUES (?, ?, ?, ?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(linkSql)) {
                ps.setInt(1, bookingId);
                setNullableInt(ps, 2, decorRequestId);
                setNullableInt(ps, 3, cakeOrderId);
                setNullableInt(ps, 4, giftOrderId);
                setNullableInt(ps, 5, menuOrderId);
                setNullableInt(ps, 6, surpriseExecutionId);
                ps.executeUpdate();
            }

            // 7. Insert financial ledger [booking_bill_summaries]
            String billSql = """
                    INSERT INTO [booking_bill_summaries]
                        ([booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost],
                         [menu_cost], [photography_cost], [discount_amount],
                         [total_amount], [deposit_amount], [remaining_amount])
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(billSql)) {
                ps.setInt(1, bookingId);
                ps.setBigDecimal(2, tableSurcharge);
                ps.setBigDecimal(3, decorCost);
                ps.setBigDecimal(4, cakeCost);
                ps.setBigDecimal(5, giftCost);
                ps.setBigDecimal(6, menuCost);
                ps.setBigDecimal(7, photographyCost);
                ps.setBigDecimal(8, discountAmount);
                ps.setBigDecimal(9, totalAmount);
                ps.setBigDecimal(10, depositAmount);
                ps.setBigDecimal(11, remainingAmount);
                ps.executeUpdate();
            }

            // 7b. Luu cac ban ghep (tra lai tu dong khi don bi huy / qua han coc)
            if (!extraIds.isEmpty()) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [booking_extra_tables] ([booking_id], [table_id], [surcharge], [source_booking_id]) VALUES (?, ?, ?, NULL)")) {
                    for (int i = 0; i < extraIds.size(); i++) {
                        ps.setInt(1, bookingId);
                        ps.setInt(2, extraIds.get(i));
                        ps.setBigDecimal(3, extraFees.get(i));
                        ps.addBatch();
                    }
                    ps.executeBatch();
                }
            }

            // 8. Auto-seed [event_prep_checklists] & initial [event_progress_logs] for Phase 6 operations
            List<String> checklistItems = new ArrayList<>();
            checklistItems.add("Xác nhận vị trí bàn & chuẩn bị ánh nến");
            if (!extraNumbers.isEmpty()) {
                checklistItems.add("Kê ghép bàn " + String.join(", ", extraNumbers) + " sát bàn chính cho đoàn " + draft.getGuestCount() + " khách");
            }
            if (decorRequestId != null) checklistItems.add("Hoàn tất trang trí chủ đề theo yêu cầu");
            if (cakeOrderId != null) checklistItems.add("Chuẩn bị bánh sự kiện & nến");
            if (giftOrderId != null) checklistItems.add("Chuẩn bị hoa tươi, quà tặng & thiệp");
            if (menuOrderId != null) checklistItems.add("Bếp xác nhận thực đơn / Combo & lưu ý dị ứng");
            if (surpriseExecutionId != null) checklistItems.add("Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ");

            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed], [service_type]) VALUES (?, ?, 0, ?)")) {
                for (String item : checklistItems) {
                    ps.setInt(1, bookingId);
                    ps.setNString(2, item);
                    ps.setString(3, EventOperationsDAO.serviceTypeOfGenerated(item));
                    ps.addBatch();
                }
                ps.executeBatch();
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'BOOKING_CREATED', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, "Khách hàng " + bookerName + " đã khởi tạo đơn đặt bàn " + bookingCode + "."
                        + (extraNumbers.isEmpty() ? "" : " Đoàn " + draft.getGuestCount() + " khách, ghép thêm bàn "
                        + String.join(", ", extraNumbers) + "."));
                ps.executeUpdate();
            }

            return bookingId;
        });
    }

    /**
     * Atomically reschedules date/slot/table/guest_count, updating table_availability_slots and recalculating bill.
     */
    public void rescheduleBooking(int bookingId, LocalDate newDate, int newSlotId, int newTableId,
                                  int newGuestCount, Integer actorStaffId) throws SQLException {
        rescheduleBooking(bookingId, newDate, newSlotId, newTableId, newGuestCount, actorStaffId, false);
    }

    /**
     * @param byCustomer khach tu doi lich: chan khi da vao khoang huy muon (tranh lach phi huy), chan doi sang gio da qua,
     *                   va bat buoc coc theo lua chon moi (ban co phu thu) - thieu coc thi don ve PENDING cho khach chuyen khoan.
     * @return so tien coc khach con phai chuyen them (0 neu du)
     */
    public BigDecimal rescheduleBooking(int bookingId, LocalDate newDate, int newSlotId, int newTableId,
                                        int newGuestCount, Integer actorStaffId, boolean byCustomer) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            // Load existing booking
            int oldTableId;
            int oldSlotId;
            LocalDate oldDate;
            int restaurantId;
            String status;
            try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [bookings] WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn #" + bookingId);
                    oldTableId = rs.getInt("table_id");
                    oldSlotId = rs.getInt("slot_id");
                    oldDate = getLocalDate(rs, "booking_date");
                    restaurantId = rs.getInt("restaurant_id");
                    status = rs.getNString("booking_status");
                }
            }

            if (!BookingStatus.PENDING.equalsIgnoreCase(status) && !BookingStatus.CONFIRMED.equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("Chỉ có thể thay đổi lịch cho đơn ở trạng thái PENDING hoặc CONFIRMED.");
            }
            if (byCustomer) {
                // Khach tu doi lich: khong cho khi da vao khoang huy muon (doi xa roi huy de duoc hoan coc = lach phi huy)
                try (PreparedStatement ps = conn.prepareStatement("""
                        SELECT b.[booking_date], COALESCE(b.[start_time], ts.[start_time]) AS st,
                               ISNULL(rp.[cancellation_lead_hours], 24) AS lead_hours
                        FROM [bookings] b
                        LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                        LEFT JOIN [restaurant_policies] rp ON b.[restaurant_id] = rp.[restaurant_id]
                        WHERE b.[booking_id] = ?
                        """)) {
                    ps.setInt(1, bookingId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            LocalTime st = getLocalTime(rs, "st");
                            int lead = rs.getInt("lead_hours");
                            LocalDateTime eventAt = LocalDateTime.of(oldDate, st != null ? st : LocalTime.of(18, 0));
                            if (Duration.between(LocalDateTime.now(), eventAt).toMinutes() < lead * 60L) {
                                throw new IllegalArgumentException("Chỉ được tự đổi lịch trước giờ hẹn ít nhất " + lead
                                        + " giờ. Đơn đã vào khoảng hủy muộn, vui lòng liên hệ nhà hàng để được hỗ trợ đổi lịch.");
                            }
                        }
                    }
                }
            }

            boolean slotChanged = (oldTableId != newTableId) || (oldSlotId != newSlotId) || !oldDate.equals(newDate);
            if (slotChanged) {
                // Don dang co ban gop: phai tra ban gop truoc, tranh giu ban o ca cu va mat phu phi ban gop
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT COUNT(*) FROM [booking_extra_tables] WHERE [booking_id] = ?")) {
                    ps.setInt(1, bookingId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next() && rs.getInt(1) > 0) {
                            throw new IllegalArgumentException("Đơn đang có bàn gộp. Hãy trả bàn gộp trước khi đổi ngày, ca hoặc bàn.");
                        }
                    }
                } catch (SQLException ex) {
                    if (!String.valueOf(ex.getMessage()).contains("booking_extra_tables")) throw ex;
                }
                // Release old slot first
                releaseBookedSlot(conn, oldTableId, oldSlotId, oldDate);
                // Lock and book new slot
                lockTableForBooking(conn, newTableId, newSlotId, newDate, bookingId);
            }

            // Recompute table + slot surcharge
            BigDecimal newTableSurcharge;
            BigDecimal baseTableSurcharge;
            BigDecimal depositPercent;
            String feeSql = """
                    SELECT t.[surcharge], t.[capacity], t.[table_number], t.[status] AS table_status, ts.[slot_surcharge], ISNULL(rp.[deposit_requirement_percent], 30.00) AS deposit_percent
                    FROM [tables] t
                    INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                    INNER JOIN [time_slots] ts ON ts.[slot_id] = ? AND ts.[restaurant_id] = ra.[restaurant_id]
                    LEFT JOIN [restaurant_policies] rp ON ra.[restaurant_id] = rp.[restaurant_id]
                    WHERE t.[table_id] = ? AND ra.[restaurant_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(feeSql)) {
                ps.setInt(1, newSlotId);
                ps.setInt(2, newTableId);
                ps.setInt(3, restaurantId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Bàn hoặc khung giờ mới không thuộc nhà hàng này.");
                    if (slotChanged && !"AVAILABLE".equalsIgnoreCase(rs.getString("table_status"))) {
                        throw new IllegalArgumentException("Bàn " + rs.getString("table_number") + " đang tạm ngưng / bảo trì, vui lòng chọn bàn khác.");
                    }
                    int capacity = rs.getInt("capacity");
                    if (capacity > 0 && newGuestCount > capacity) {
                        throw new IllegalArgumentException("Bàn " + rs.getString("table_number") + " chỉ ngồi được tối đa "
                                + capacity + " người. Vui lòng chọn bàn lớn hơn.");
                    }
                    baseTableSurcharge = getBigDecimalOrZero(rs, "surcharge");
                    newTableSurcharge = getBigDecimalOrZero(rs, "surcharge")
                            .add(BigDecimal.ZERO); // khung gio khong con phu phi
                    newTableSurcharge = newTableSurcharge.add(overtimeFeeInTx(conn, bookingId));
                    depositPercent = getBigDecimalOrZero(rs, "deposit_percent");
                }
            }

            // Update [bookings]
            String updBooking = """
                    UPDATE [bookings]
                    SET [booking_date] = ?, [slot_id] = ?, [table_id] = ?, [guest_count] = ?
                    WHERE [booking_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(updBooking)) {
                ps.setDate(1, Date.valueOf(newDate));
                ps.setInt(2, newSlotId);
                ps.setInt(3, newTableId);
                ps.setInt(4, newGuestCount);
                ps.setInt(5, bookingId);
                ps.executeUpdate();
            }
            // Doi ca: gio den cu khong con nam trong ca moi -> dat gio den = dau ca moi
            if (oldSlotId != newSlotId) {
                try (PreparedStatement ps = conn.prepareStatement("""
                        UPDATE b SET b.[start_time] = ts.[start_time],
                                     b.[end_time] = DATEADD(MINUTE, CAST(ISNULL(b.[duration_hours], 2) * 60 AS INT), ts.[start_time])
                        FROM [bookings] b LEFT JOIN [time_slots] ts ON ts.[slot_id] = b.[slot_id]
                        WHERE b.[booking_id] = ? AND b.[start_time] IS NOT NULL
                          AND (b.[start_time] < ts.[start_time] OR b.[start_time] >= ts.[end_time])
                        """)) {
                    ps.setInt(1, bookingId);
                    ps.executeUpdate();
                }
            }

            // Recalculate [booking_bill_summaries] keeping paid payments into account
            BigDecimal paidTotal = getPaidTotalInTx(conn, bookingId);
            String recalcSql = """
                    UPDATE [booking_bill_summaries]
                    SET [table_surcharge] = ?,
                        [total_amount] = CASE WHEN (? + [decor_cost] + [cake_cost] + [gift_cost] + [menu_cost] + [photography_cost] - [discount_amount]) > 0
                                              THEN (? + [decor_cost] + [cake_cost] + [gift_cost] + [menu_cost] + [photography_cost] - [discount_amount])
                                              ELSE 0 END
                    WHERE [booking_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(recalcSql)) {
                ps.setBigDecimal(1, newTableSurcharge);
                ps.setBigDecimal(2, newTableSurcharge);
                ps.setBigDecimal(3, newTableSurcharge);
                ps.setInt(4, bookingId);
                ps.executeUpdate();
            }
            // Ma giam gia da ap tinh lai theo gia tri don moi (doi ban co phu thu khac)
            couponDAO.resyncDiscountInTransaction(conn, bookingId);

            BigDecimal newTotal = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [total_amount] FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) newTotal = getBigDecimalOrZero(rs, "total_amount");
                }
            }
            // Don khong can coc (chi dat ban) giu nguyen khong coc; don co coc tinh lai theo tong moi
            BigDecimal oldDeposit = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [deposit_amount] FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) oldDeposit = getBigDecimalOrZero(rs, "deposit_amount");
                }
            }
            // Khach tu doi sang ban co phu thu: bat buoc coc nhu khi dat moi (truoc day don khong coc giu nguyen coc = 0)
            boolean depositNeeded = oldDeposit.signum() > 0 || (byCustomer && baseTableSurcharge.signum() > 0);
            BigDecimal newDeposit = depositNeeded
                    ? newTotal.multiply(depositPercent).divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP)
                    : BigDecimal.ZERO;
            BigDecimal newRemaining = newTotal.subtract(paidTotal).max(BigDecimal.ZERO);
            BigDecimal depositDue = BigDecimal.ZERO;

            if (byCustomer) {
                // Gio hen moi phai con o tuong lai (khong doi sang ca / gio da qua trong hom nay)
                try (PreparedStatement ps = conn.prepareStatement("""
                        SELECT COALESCE(b.[start_time], ts.[start_time]) AS st
                        FROM [bookings] b LEFT JOIN [time_slots] ts ON ts.[slot_id] = b.[slot_id]
                        WHERE b.[booking_id] = ?
                        """)) {
                    ps.setInt(1, bookingId);
                    try (ResultSet rs = ps.executeQuery()) {
                        LocalTime st = rs.next() ? getLocalTime(rs, "st") : null;
                        if (st != null && !LocalDateTime.of(newDate, st).isAfter(LocalDateTime.now()
                                .plusMinutes(com.romanticdining.service.BookingService.minLeadMinutes()))) {
                            throw new IllegalArgumentException("Giờ hẹn mới (" + st + " ngày " + newDate
                                    + ") đã qua hoặc quá sát giờ. Vui lòng chọn ca / ngày khác.");
                        }
                    }
                }
                // Coc tang (ban dat hon / ban co phu thu) ma khach chua tra du -> don ve PENDING de khach chuyen khoan them.
                // Chua tra dong nao: co han chuyen khoan nhu dat moi (qua han he thong tu huy);
                // da coc mot phan: khong tu huy, thu ngan thu phan thieu khi khach den (check-in bao "Chua coc").
                depositDue = newDeposit.subtract(paidTotal).max(BigDecimal.ZERO);
                if (depositDue.signum() > 0) {
                    LocalDateTime deadline = paidTotal.signum() > 0 ? null
                            : LocalDateTime.now().plusMinutes(com.romanticdining.service.BookingService.depositPaymentMinutes());
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE [bookings] SET [booking_status] = 'PENDING', [payment_deadline] = ? WHERE [booking_id] = ?")) {
                        setNullableTimestamp(ps, 1, deadline);
                        ps.setInt(2, bookingId);
                        ps.executeUpdate();
                    }
                }
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_bill_summaries] SET [deposit_amount] = ?, [remaining_amount] = ? WHERE [booking_id] = ?")) {
                ps.setBigDecimal(1, newDeposit);
                ps.setBigDecimal(2, newRemaining);
                ps.setInt(3, bookingId);
                ps.executeUpdate();
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'RESCHEDULED', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, "Đổi lịch sang ngày " + newDate + ", bàn #" + newTableId + ", ca #" + newSlotId + " (" + newGuestCount + " khách).");
                ps.executeUpdate();
            }

            if (actorStaffId != null) {
                logStaffAudit(conn, actorStaffId, "RESCHEDULE", "bookings", bookingId,
                        "Thay đổi lịch đặt bàn #" + bookingId + " -> ngày " + newDate);
            }
            return depositDue;
        });
    }

    /**
     * Atomically cancels a booking, releases table_availability_slots, calculates policy-based refund,
     * and creates a [booking_refunds] record.
     */
    public record CancellationResult(BigDecimal paidAmount, BigDecimal cancellationFee, BigDecimal refundAmount) {}

    public CancellationResult cancelBookingWithRefund(int bookingId, String reason, Integer actorStaffId) throws SQLException {
        return cancelBookingWithRefund(bookingId, reason, actorStaffId, false);
    }

    /** @param restaurantFault nha hang huy (het nguyen lieu, su co, sai sot...): hoan 100% so khach da tra, khong phat huy muon. */
    public CancellationResult cancelBookingWithRefund(int bookingId, String reason, Integer actorStaffId,
                                                      boolean restaurantFault) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String loadSql = """
                    SELECT b.[booking_status], b.[table_id], b.[slot_id], b.[booking_date],
                           COALESCE(b.[start_time], ts.[start_time]) AS [start_time],
                           ISNULL(rp.[cancellation_lead_hours], 24) AS lead_hours,
                           ISNULL(rp.[refund_percentage], 100.00) AS refund_pct
                    FROM [bookings] b WITH (UPDLOCK, ROWLOCK)
                    LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                    LEFT JOIN [restaurant_policies] rp ON b.[restaurant_id] = rp.[restaurant_id]
                    WHERE b.[booking_id] = ?
                    """;
            String status;
            int tableId;
            int slotId;
            LocalDate bookingDate;
            LocalTime startTime;
            int leadHours;
            BigDecimal refundPct;
            try (PreparedStatement ps = conn.prepareStatement(loadSql)) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn #" + bookingId);
                    status = rs.getNString("booking_status");
                    tableId = rs.getInt("table_id");
                    slotId = rs.getInt("slot_id");
                    bookingDate = getLocalDate(rs, "booking_date");
                    startTime = getLocalTime(rs, "start_time");
                    leadHours = rs.getInt("lead_hours");
                    refundPct = getBigDecimalOrZero(rs, "refund_pct");
                }
            }

            if (BookingStatus.CANCELLED.equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("Đơn đặt bàn này đã được hủy trước đó.");
            }
            if (BookingStatus.COMPLETED.equalsIgnoreCase(status) || BookingStatus.ARRIVED.equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("Không thể hủy đơn khi khách đã check-in hoặc hoàn tất buổi hẹn.");
            }

            BigDecimal paidAmount = getPaidTotalInTx(conn, bookingId);
            LocalDateTime eventDateTime = LocalDateTime.of(bookingDate, startTime != null ? startTime : LocalTime.of(18, 0));
            long hoursUntil = Duration.between(LocalDateTime.now(), eventDateTime).toHours();

            BigDecimal refundAmount = BigDecimal.ZERO;
            BigDecimal cancellationFee = BigDecimal.ZERO;
            if (paidAmount.compareTo(BigDecimal.ZERO) > 0 && restaurantFault) {
                refundAmount = paidAmount;
                cancellationFee = BigDecimal.ZERO;
            } else if (paidAmount.compareTo(BigDecimal.ZERO) > 0) {
                if (hoursUntil >= leadHours) {
                    refundAmount = paidAmount.multiply(refundPct)
                            .divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP);
                    cancellationFee = paidAmount.subtract(refundAmount).max(BigDecimal.ZERO);
                } else {
                    // Late cancellation beyond restaurant policy lead window
                    cancellationFee = paidAmount;
                    refundAmount = BigDecimal.ZERO;
                }
            }

            // 1. Mark booking CANCELLED
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [bookings] SET [booking_status] = 'CANCELLED', [cancel_type] = ?, [cancelled_at] = SYSDATETIME(), [payment_deadline] = NULL WHERE [booking_id] = ?")) {
                ps.setString(1, restaurantFault ? "RESTAURANT" : "CUSTOMER");
                ps.setInt(2, bookingId);
                ps.executeUpdate();
            }

            // 2. Release booked table slot back to AVAILABLE
            releaseBookedSlot(conn, tableId, slotId, bookingDate);
            // 2b. Hoan lai luot dung ma giam gia cho khach
            couponDAO.restoreCouponForBookingInTransaction(conn, bookingId);
            TableOpsDAO.releaseExtraTablesInTransaction(conn, bookingId);
            // 2c. Vo hieu ma QR dang cho de khach khong chuyen tien vao don da huy
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_payments] SET [payment_status] = 'FAILED' WHERE [booking_id] = ? AND [payment_status] = 'PENDING'")) {
                ps.setInt(1, bookingId);
                ps.executeUpdate();
            }

            // 3. Record [booking_refunds]
            String refundStatus = (refundAmount.compareTo(BigDecimal.ZERO) > 0) ? "PENDING" : "PROCESSED";
            String insRefund = """
                    INSERT INTO [booking_refunds]
                        ([booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at])
                    VALUES (?, ?, ?, ?, ?, CASE WHEN ? = 'PROCESSED' THEN GETDATE() ELSE NULL END)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(insRefund)) {
                ps.setInt(1, bookingId);
                setNullableNString(ps, 2, reason);
                ps.setBigDecimal(3, cancellationFee);
                ps.setBigDecimal(4, refundAmount);
                ps.setNString(5, refundStatus);
                ps.setNString(6, refundStatus);
                ps.executeUpdate();
            }

            // 4. Event log & Audit log
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'CANCELLED', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, "Đơn đã hủy. Lý do: " + (reason != null ? reason : "Khách yêu cầu") + ". Hoàn dự kiến: " + refundAmount + "đ.");
                ps.executeUpdate();
            }
            if (actorStaffId != null) {
                logStaffAudit(conn, actorStaffId, "CANCEL_BOOKING", "bookings", bookingId,
                        "Hủy đơn đặt bàn #" + bookingId + " · Phí hủy: " + cancellationFee + " · Hoàn cọc: " + refundAmount);
            }

            return new CancellationResult(paidAmount, cancellationFee, refundAmount);
        });
    }

    /**
     * Staff booking lifecycle transition: PENDING -> CONFIRMED -> ARRIVED -> COMPLETED.
     */
    public void updateBookingStatus(int bookingId, String newStatus, int actorStaffId) throws SQLException {
        updateBookingStatus(bookingId, newStatus, actorStaffId, null);
    }

    /** @param checkedOutAt gio khach roi ban do nhan vien nhap khi hoan tat muon (null = bay gio). */
    public void updateBookingStatus(int bookingId, String newStatus, int actorStaffId, LocalDateTime checkedOutAt) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            // Don het gio da duoc giai phong ban (con no) -> luc hoan tat khong chuyen ban sang dang don lan nua
            boolean tableLeft = false;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT 1 FROM [bookings] WHERE [booking_id] = ? AND [booking_status] = 'ARRIVED' AND [checked_out_at] IS NOT NULL")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) { tableLeft = rs.next(); }
            }
            // Ghi gio khach ngoi vao ban (ARRIVED) va gio roi ban (COMPLETED) de tinh thoi gian dung bua thuc te
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [bookings] SET [booking_status] = ?,
                        [checked_in_at] = CASE WHEN ? = 'ARRIVED' THEN COALESCE([checked_in_at], SYSDATETIME()) ELSE [checked_in_at] END,
                        [actual_checkin_at] = CASE WHEN ? = 'ARRIVED' THEN COALESCE([actual_checkin_at], SYSDATETIME()) ELSE [actual_checkin_at] END,
                        [checked_out_at] = CASE WHEN ? = 'COMPLETED' THEN COALESCE(CAST(? AS DATETIME2), [checked_out_at], SYSDATETIME()) ELSE [checked_out_at] END,
                        [end_time] = CASE WHEN ? = 'COMPLETED' THEN CAST(COALESCE(CAST(? AS DATETIME2), [checked_out_at], SYSDATETIME()) AS TIME) ELSE [end_time] END
                    WHERE [booking_id] = ?
                    """)) {
                ps.setNString(1, newStatus);
                ps.setNString(2, newStatus);
                ps.setNString(3, newStatus);
                ps.setNString(4, newStatus);
                setNullableTimestamp(ps, 5, checkedOutAt);
                ps.setNString(6, newStatus);
                setNullableTimestamp(ps, 7, checkedOutAt);
                ps.setInt(8, bookingId);
                ps.executeUpdate();
            }
            if (BookingStatus.COMPLETED.equalsIgnoreCase(newStatus)) {
                // Khach roi ban -> ban (va cac ban gop) chuyen sang "Dang don" trong buffer_minutes phut
                if (!tableLeft) markBookingTablesCleaning(conn, bookingId);
                // Ket thuc luong phuc vu: moi phan cong nhan su cua don chuyen sang "Da hoan tat"
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [event_staff_assignments] SET [completed_at] = SYSDATETIME() WHERE [booking_id] = ? AND [completed_at] IS NULL")) {
                    ps.setInt(1, bookingId);
                    ps.executeUpdate();
                }
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, ?, ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, "STATUS_" + newStatus);
                ps.setNString(3, actorStaffId > 0
                        ? "Nhân sự #" + actorStaffId + " cập nhật trạng thái đơn sang " + newStatus
                        : "Hệ thống cập nhật trạng thái đơn sang " + newStatus);
                ps.executeUpdate();
            }
            if (actorStaffId > 0) {
                logStaffAudit(conn, actorStaffId, "UPDATE_STATUS", "bookings", bookingId,
                        "Cập nhật trạng thái booking #" + bookingId + " -> " + newStatus);
            }
        });
        afterStatusChanged(bookingId, newStatus);
    }

    /**
     * Ma don dang ngoi (ARRIVED) tren ban nay - ban chinh hoac ban gop - tru don {@code excludeBookingId}; null neu ban trong.
     * Chan check-in chong 2 don len cung 1 ban (vd: khach truoc ngoi qua gio, khung gio dat da het nhung van con ngoi).
     */
    public String findSeatedBookingOnTable(int tableId, int excludeBookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            return findSeatedBookingOnTable(conn, tableId, excludeBookingId);
        }
    }

    /** Kiem tra cac ban ghep (booking_extra_tables) co ban nao dang co khach ngoi ARRIVED hay khong. */
    public String findSeatedExtraTableConflict(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT TOP 1 t.[table_number], b.[booking_code]
                     FROM [booking_extra_tables] e
                     INNER JOIN [tables] t ON t.[table_id] = e.[table_id]
                     INNER JOIN [bookings] b ON b.[booking_status] = 'ARRIVED' AND b.[booking_id] <> e.[booking_id]
                         AND (b.[table_id] = e.[table_id] OR EXISTS (
                              SELECT 1 FROM [booking_extra_tables] e2 WHERE e2.[booking_id] = b.[booking_id] AND e2.[table_id] = e.[table_id]))
                     WHERE e.[booking_id] = ?
                     ORDER BY b.[booking_id]
                     """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? ("Bàn " + rs.getNString("table_number") + " (" + rs.getString("booking_code") + ")") : null;
            }
        }
    }

    public static String findSeatedBookingOnTable(Connection conn, int tableId, int excludeBookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT TOP 1 b.[booking_code] FROM [bookings] b
                WHERE b.[booking_status] = 'ARRIVED' AND b.[booking_id] <> ?
                  AND (b.[table_id] = ? OR EXISTS (SELECT 1 FROM [booking_extra_tables] e
                                                   WHERE e.[booking_id] = b.[booking_id] AND e.[table_id] = ?))
                ORDER BY b.[booking_id]
                """)) {
            ps.setInt(1, excludeBookingId);
            ps.setInt(2, tableId);
            ps.setInt(3, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getString(1) : null;
            }
        }
    }

    /** Viec phu sau khi don doi trang thai (da commit): sinh ma QR tai ban khi khach vao ban. */
    private static void afterStatusChanged(int bookingId, String newStatus) {
        if (BookingStatus.ARRIVED.equalsIgnoreCase(newStatus)) {
            TableQrDAO.ensureTokensQuietly();
        } else if (BookingStatus.COMPLETED.equalsIgnoreCase(newStatus)) {
            // Email cam on + tom tat hoa don (gui nen, bo qua khach tam khong co email that)
            com.romanticdining.service.CustomerEmailService.thankYou(bookingId);
        }
    }

    /**
     * Check-in va DOI SANG BAN KHAC luc khach den - tat ca trong 1 transaction:
     *  1. Ban moi phai AVAILABLE, cung nha hang, du cho; khong trung gio (ke ca buffer_minutes don ban) - lockTableForBooking.
     *  2. Tra ban cu (releaseBookedSlot), giu ban moi, cap nhat bookings.table_id.
     *  3. Hoa don: thay phu phi ban cu bang phu phi ban moi, tinh lai total / remaining (tru tien da tra).
     *  4. Chuyen don sang ARRIVED, ghi event_progress_logs + staff_audit_logs ro "doi tu ban cu sang ban moi".
     * @return {soBanCu, soBanMoi}
     */
    public String[] checkInToNewTable(int bookingId, int targetTableId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            int oldTableId, slotId, guestCount, restaurantId;
            LocalDate date;
            String status, code;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [table_id], [slot_id], [guest_count], [restaurant_id], [booking_date], [booking_status], [booking_code]"
                            + " FROM [bookings] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn #" + bookingId);
                    oldTableId = rs.getInt("table_id");
                    slotId = rs.getInt("slot_id");
                    guestCount = rs.getInt("guest_count");
                    restaurantId = rs.getInt("restaurant_id");
                    date = getLocalDate(rs, "booking_date");
                    status = rs.getNString("booking_status");
                    code = rs.getString("booking_code");
                }
            }
            if (!BookingStatus.PENDING.equalsIgnoreCase(status) && !BookingStatus.CONFIRMED.equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("Chỉ check-in được đơn đang chờ hoặc đã xác nhận.");
            }
            if (oldTableId == targetTableId) throw new IllegalArgumentException("Bàn mới trùng bàn khách đã đặt.");
            try (PreparedStatement ps = conn.prepareStatement("SELECT COUNT(*) FROM [booking_extra_tables] WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getInt(1) > 0) {
                        throw new IllegalArgumentException("Đơn " + code + " đang có bàn gộp. Hãy trả bàn gộp trước khi đổi bàn lúc check-in.");
                    }
                }
            }
            String oldNumber = null, newNumber = null;
            BigDecimal oldSurcharge = BigDecimal.ZERO, newSurcharge = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT t.[table_id], t.[table_number], t.[surcharge], t.[status], t.[capacity], ra.[restaurant_id]
                    FROM [tables] t INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                    WHERE t.[table_id] IN (?, ?)
                    """)) {
                ps.setInt(1, oldTableId);
                ps.setInt(2, targetTableId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        if (rs.getInt("table_id") == oldTableId) {
                            oldNumber = rs.getString("table_number");
                            oldSurcharge = getBigDecimalOrZero(rs, "surcharge");
                        } else {
                            newNumber = rs.getString("table_number");
                            newSurcharge = getBigDecimalOrZero(rs, "surcharge");
                            if (rs.getInt("restaurant_id") != restaurantId) {
                                throw new IllegalArgumentException("Bàn " + newNumber + " không thuộc nhà hàng của đơn.");
                            }
                            if (!"AVAILABLE".equalsIgnoreCase(rs.getString("status"))) {
                                throw new IllegalArgumentException("Bàn " + newNumber + " đang tạm ngưng / bảo trì, không thể xếp khách.");
                            }
                            int cap = rs.getInt("capacity");
                            if (cap > 0 && guestCount > cap) {
                                throw new IllegalArgumentException("Bàn " + newNumber + " chỉ ngồi tối đa " + cap + " người, đơn có " + guestCount + " khách.");
                            }
                        }
                    }
                }
            }
            if (newNumber == null) throw new IllegalArgumentException("Không tìm thấy bàn muốn chuyển sang.");

            // Ban moi dang co khach ngoi (khach truoc ngoi qua gio) -> khong xep chong
            String seated = findSeatedBookingOnTable(conn, targetTableId, bookingId);
            if (seated != null) {
                throw new IllegalArgumentException("Bàn " + newNumber + " đang có khách (đơn " + seated + "). Hãy chọn bàn khác hoặc cấp số chờ ưu tiên cho khách.");
            }
            // 2. Tra ban cu, giu ban moi theo dung khung gio cua don (chan trung gio + thoi gian don ban)
            releaseBookedSlot(conn, oldTableId, slotId, date);
            lockTableForBooking(conn, targetTableId, slotId, date, bookingId);
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [bookings] SET [table_id] = ?, [booking_status] = 'ARRIVED', [checked_in_at] = SYSDATETIME(), [actual_checkin_at] = SYSDATETIME() WHERE [booking_id] = ?")) {
                ps.setInt(1, targetTableId);
                ps.setInt(2, bookingId);
                ps.executeUpdate();
            }

            // 3. Hoa don: doi phu phi ban (giu nguyen phan phu phi gio ngoi them), tinh lai tong & con lai
            BigDecimal paid = getPaidTotalInTx(conn, bookingId);
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [booking_bill_summaries]
                    SET [table_surcharge] = CASE WHEN [table_surcharge] - ? + ? > 0 THEN [table_surcharge] - ? + ? ELSE 0 END
                    WHERE [booking_id] = ?
                    """)) {
                ps.setBigDecimal(1, oldSurcharge);
                ps.setBigDecimal(2, newSurcharge);
                ps.setBigDecimal(3, oldSurcharge);
                ps.setBigDecimal(4, newSurcharge);
                ps.setInt(5, bookingId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE s
                    SET [total_amount] = x.total,
                        [remaining_amount] = CASE WHEN x.total - ? > 0 THEN x.total - ? ELSE 0 END
                    FROM [booking_bill_summaries] s
                    CROSS APPLY (SELECT CASE WHEN s.[table_surcharge] + s.[decor_cost] + s.[cake_cost] + s.[gift_cost] + s.[menu_cost]
                                                  + s.[photography_cost] - s.[discount_amount] > 0
                                             THEN s.[table_surcharge] + s.[decor_cost] + s.[cake_cost] + s.[gift_cost] + s.[menu_cost]
                                                  + s.[photography_cost] - s.[discount_amount] ELSE 0 END AS total) x
                    WHERE s.[booking_id] = ?
                    """)) {
                ps.setBigDecimal(1, paid);
                ps.setBigDecimal(2, paid);
                ps.setInt(3, bookingId);
                ps.executeUpdate();
            }

            // 4. Nhat ky
            String note = "Check-in khách và đổi từ Bàn " + oldNumber + " sang Bàn " + newNumber
                    + " (phụ phí bàn " + oldSurcharge.longValue() + "đ → " + newSurcharge.longValue() + "đ).";
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'STATUS_ARRIVED', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, note);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CHECKIN_CHANGE_TABLE", "bookings", bookingId,
                    "Đơn " + code + ": " + note);
            return new String[]{oldNumber, newNumber};
        });
    }

    // ---------- Read Queries ----------

    public List<Booking> findBookings(Integer userId, String keyword, String status, LocalDate bookingDate)
            throws SQLException {
        return findBookings(userId, keyword, status, bookingDate, null);
    }

    /** Nhu tren + loc kenh dat (ONLINE / WALK_IN / ADMIN); tu khoa tim tren moi truong cua don. */
    public List<Booking> findBookings(Integer userId, String keyword, String status, LocalDate bookingDate, String channel)
            throws SQLException {
        return findBookings(userId, keyword, status, bookingDate, channel, null, null);
    }

    /** Nhu tren + loc theo khoang ngay hen [rangeFrom, rangeTo] (dung cho bang "don trong ky" o trang Thong ke). */
    public List<Booking> findBookings(Integer userId, String keyword, String status, LocalDate bookingDate, String channel,
                                      LocalDate rangeFrom, LocalDate rangeTo) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT b.*, u.[email] AS customer_email, u.[status] AS customer_account_status,
                       u.[full_name] AS account_full_name, u.[phone_number] AS account_phone,
                       r.[restaurant_name], r.[address] AS restaurant_address,
                       ra.[area_name], t.[table_number],
                       ts.[slot_name], ts.[start_time] AS slot_start_time, ts.[end_time] AS slot_end_time,
                       ISNULL(bs.[total_amount], 0) AS total_amount,
                       ISNULL(bs.[deposit_amount], 0) AS deposit_amount,
                       ISNULL(bs.[remaining_amount], 0) AS remaining_amount,
                       ISNULL((SELECT SUM(bp.[amount]) FROM [booking_payments] bp
                               WHERE bp.[booking_id] = b.[booking_id] AND bp.[payment_status] = 'PAID'), 0) AS total_paid
                FROM [bookings] b
                INNER JOIN [users] u ON b.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                LEFT JOIN [booking_bill_summaries] bs ON b.[booking_id] = bs.[booking_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (userId != null) {
            sql.append(" AND b.[user_id] = ? ");
            params.add(userId);
        }
        if (keyword != null && !keyword.isBlank()) {
            // Tim tren moi truong: ma don, ten khach / nguoi di cung (khong phan biet dau), SDT, email, ban, khu vuc,
            // nha hang, ma giam gia, ghi chu, ngay hen (dd/MM/yyyy) va kenh dat
            String raw = keyword.trim();
            String kw = "%" + raw + "%";
            String digits = raw.replaceAll("[\\s.\\-+]", "");
            sql.append(" AND (b.[booking_code] LIKE ? OR b.[booker_name] COLLATE Latin1_General_CI_AI LIKE ?"
                    + " OR b.[partner_name] COLLATE Latin1_General_CI_AI LIKE ? OR b.[booker_phone] LIKE ? OR REPLACE(b.[booker_phone], ' ', '') LIKE ?"
                    + " OR u.[email] LIKE ? OR u.[full_name] COLLATE Latin1_General_CI_AI LIKE ?"
                    + " OR t.[table_number] LIKE ? OR (N'Bàn ' + t.[table_number]) COLLATE Latin1_General_CI_AI LIKE ?"
                    + " OR ra.[area_name] COLLATE Latin1_General_CI_AI LIKE ? OR r.[restaurant_name] COLLATE Latin1_General_CI_AI LIKE ?"
                    + " OR ISNULL(b.[applied_coupon_code], '') LIKE ? OR ISNULL(b.[special_notes], '') COLLATE Latin1_General_CI_AI LIKE ?"
                    + " OR CONVERT(VARCHAR(10), b.[booking_date], 103) LIKE ? OR CONVERT(VARCHAR(10), b.[booking_date], 23) LIKE ?"
                    + " OR CAST(b.[booking_id] AS VARCHAR(20)) = ?) ");
            for (int i = 0; i < 4; i++) params.add(kw);
            params.add("%" + (digits.isEmpty() ? raw : digits) + "%");
            for (int i = 0; i < 10; i++) params.add(kw);
            params.add(raw);
        }
        if (channel != null && !channel.isBlank()) {
            sql.append(" AND ISNULL(b.[booking_channel], 'ONLINE') = ? ");
            params.add(channel.trim().toUpperCase());
        }
        if (status != null && !status.isBlank()) {
            sql.append(" AND b.[booking_status] = ? ");
            params.add(status.trim());
        }
        if (bookingDate != null) {
            sql.append(" AND b.[booking_date] = ? ");
            params.add(Date.valueOf(bookingDate));
        }
        if (rangeFrom != null) {
            sql.append(" AND b.[booking_date] >= ? ");
            params.add(Date.valueOf(rangeFrom));
        }
        if (rangeTo != null) {
            sql.append(" AND b.[booking_date] <= ? ");
            params.add(Date.valueOf(rangeTo));
        }
        sql.append(rangeFrom != null || rangeTo != null
                ? " ORDER BY b.[booking_date] DESC, b.[booking_id] DESC"
                : " ORDER BY b.[created_at] DESC, b.[booking_id] DESC");

        List<Booking> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof Integer iv) ps.setInt(i + 1, iv);
                else if (p instanceof Date d) ps.setDate(i + 1, d);
                else ps.setNString(i + 1, String.valueOf(p));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapBooking(rs));
            }
        }
        return list;
    }

    /**
     * Thoi gian dung bua thuc te + phu phi ngoi qua gio da dat.
     *  - Gio vao ban = checked_in_at (hoac lan check-in dau tien trong nhat ky / gio tao don dat nhanh tai quay).
     *  - Gio ket thuc du kien = gio vao ban + so gio da dat (duration_hours).
     *  - Don dang phuc vu (ARRIVED): ngoi qua gio du kien hon muc an han (overtime_grace_minutes) thi cong phu phi
     *    theo tung 30 phut (BookingService.stayOvertimeExtra) vao phu thu ban, tinh lai tong / con lai cua hoa don.
     *    Phi chi tang theo thoi gian; don da hoan tat thi chot so, khong tinh them.
     * @return thong tin de hien thi (rong neu khach chua vao ban)
     */
    public Map<String, Object> syncStayOvertime(int bookingId) throws SQLException {
        return syncStayOvertime(bookingId, null);
    }

    /**
     * @param leftAt gio khach thuc su roi ban (nhan vien nhap khi bam Hoan tat muon); null = tinh den bay gio.
     *               Co leftAt thi phi qua gio tinh lai dung theo gio do (co the GIAM neu truoc do da ghi phi cao hon).
     */
    public Map<String, Object> syncStayOvertime(int bookingId, LocalDateTime leftAt) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            Map<String, Object> info = new LinkedHashMap<>();
            String status;
            BigDecimal bookedHours, oldExtra;
            LocalDateTime checkIn, checkOut;
            boolean storedCheckIn;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT b.[booking_status], b.[duration_hours], b.[overtime_extra_fee], b.[checked_out_at],
                           b.[checked_in_at] AS stored_in,
                           COALESCE(b.[checked_in_at],
                                    (SELECT MIN(l.[logged_at]) FROM [event_progress_logs] l
                                     WHERE l.[booking_id] = b.[booking_id] AND l.[status_step] = N'STATUS_ARRIVED'),
                                    -- Don tach ban (tao truoc ban sua) chua co gio vao ban: lay gio vao ban cua don goc
                                    CASE WHEN b.[split_from_booking_id] IS NOT NULL AND ISNULL(b.[link_type], 'SPLIT') = 'SPLIT'
                                         THEN (SELECT p.[checked_in_at] FROM [bookings] p WHERE p.[booking_id] = b.[split_from_booking_id]) END,
                                    CASE WHEN b.[booking_channel] = 'WALK_IN' THEN b.[created_at] END) AS check_in
                    FROM [bookings] b WITH (UPDLOCK) WHERE b.[booking_id] = ?
                    """)) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) return info;
                    status = rs.getNString("booking_status");
                    bookedHours = rs.getBigDecimal("duration_hours");
                    oldExtra = getBigDecimalOrZero(rs, "overtime_extra_fee");
                    java.sql.Timestamp out = rs.getTimestamp("checked_out_at");
                    java.sql.Timestamp in = rs.getTimestamp("check_in");
                    checkOut = out != null ? out.toLocalDateTime() : null;
                    checkIn = in != null ? in.toLocalDateTime() : null;
                    storedCheckIn = rs.getTimestamp("stored_in") != null;
                }
            }
            boolean arrived = BookingStatus.ARRIVED.equalsIgnoreCase(status);
            boolean completed = BookingStatus.COMPLETED.equalsIgnoreCase(status);
            if (checkIn == null || !(arrived || completed)) return info;
            if (bookedHours == null || bookedHours.signum() <= 0) {
                bookedHours = BigDecimal.valueOf(com.romanticdining.service.BookingService.defaultStayHours());
            }
            if (!storedCheckIn) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [bookings] SET [checked_in_at] = ? WHERE [booking_id] = ? AND [checked_in_at] IS NULL")) {
                    ps.setTimestamp(1, java.sql.Timestamp.valueOf(checkIn));
                    ps.setInt(2, bookingId);
                    ps.executeUpdate();
                }
            }
            // Gio roi ban: tinh den gio nhap (leftAt) trong bo nho; chi ghi [checked_out_at] khi thuc su hoan tat don
            LocalDateTime endAt = checkOut != null ? checkOut : LocalDateTime.now();
            if (arrived && leftAt != null) {
                LocalDateTime now = LocalDateTime.now();
                endAt = leftAt.isAfter(now) ? now : (leftAt.isBefore(checkIn) ? checkIn : leftAt);
            }
            long stayedMin = Math.max(0, Duration.between(checkIn, endAt).toMinutes());
            long bookedMin = bookedHours.multiply(BigDecimal.valueOf(60)).longValue();
            // Da bo hoan toan phu phi ngoi them gio -> khong cong them overtime_extra_fee
            BigDecimal extra = BigDecimal.ZERO;
            LocalDateTime plannedEnd = checkIn.plusMinutes(bookedMin);
            DateTimeFormatter hm = DateTimeFormatter.ofPattern("HH:mm");
            info.put("checkInText", checkIn.format(hm) + (checkIn.toLocalDate().equals(LocalDate.now()) ? "" : " " + checkIn.format(DateTimeFormatter.ofPattern("dd/MM"))));
            info.put("plannedEndText", plannedEnd.format(hm));
            LocalDateTime shownEnd = checkOut != null ? checkOut : (arrived && leftAt != null ? endAt : null);
            info.put("endText", shownEnd != null ? shownEnd.format(hm) : null);
            info.put("checkInIso", checkIn.withNano(0).toString());
            info.put("plannedEndIso", plannedEnd.withNano(0).toString());
            info.put("bookedMinutes", bookedMin);
            info.put("bookedLabel", minutesLabel(bookedMin));
            info.put("stayedMinutes", stayedMin);
            info.put("stayedLabel", minutesLabel(stayedMin));
            long overMin = Math.max(0, stayedMin - bookedMin);
            info.put("overMinutes", overMin);
            info.put("overLabel", minutesLabel(overMin));
            info.put("remainingMinutes", Math.max(0, bookedMin - stayedMin));
            info.put("remainingLabel", minutesLabel(Math.max(0, bookedMin - stayedMin)));
            info.put("graceMinutes", com.romanticdining.service.BookingService.overtimeGraceMinutes());
            info.put("extraHourFee", com.romanticdining.service.BookingService.extraHourFee());
            info.put("freeStayHours", com.romanticdining.service.BookingService.freeStayHours());
            info.put("extraFee", extra);
            info.put("live", arrived && shownEnd == null); // da nhap gio roi ban -> dung dong ho
            return info;
        });
    }

    private static String minutesLabel(long minutes) {
        long h = minutes / 60, m = minutes % 60;
        if (h == 0) return m + " phút";
        return h + " giờ" + (m > 0 ? " " + m + " phút" : "");
    }

    /** Phu phi ngoi qua gio mien phi cua don (theo duration_hours da luu). */
    private BigDecimal overtimeFeeInTx(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [duration_hours] FROM [bookings] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? com.romanticdining.service.BookingService.overtimeFee(rs.getBigDecimal("duration_hours")) : BigDecimal.ZERO;
            }
        }
    }

    public Booking findBookingById(int bookingId) throws SQLException {
        String sql = """
                SELECT b.*, u.[email] AS customer_email, u.[status] AS customer_account_status,
                       u.[full_name] AS account_full_name, u.[phone_number] AS account_phone,
                       r.[restaurant_name], r.[address] AS restaurant_address,
                       ra.[area_name], t.[table_number],
                       ts.[slot_name], ts.[start_time] AS slot_start_time, ts.[end_time] AS slot_end_time,
                       ISNULL(bs.[total_amount], 0) AS total_amount,
                       ISNULL(bs.[deposit_amount], 0) AS deposit_amount,
                       ISNULL(bs.[remaining_amount], 0) AS remaining_amount,
                       ISNULL((SELECT SUM(bp.[amount]) FROM [booking_payments] bp
                               WHERE bp.[booking_id] = b.[booking_id] AND bp.[payment_status] = 'PAID'), 0) AS total_paid
                FROM [bookings] b
                INNER JOIN [users] u ON b.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                LEFT JOIN [booking_bill_summaries] bs ON b.[booking_id] = bs.[booking_id]
                WHERE b.[booking_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapBooking(rs) : null;
            }
        }
    }

    public BookingBillSummary findBillByBookingId(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT * FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                BookingBillSummary b = new BookingBillSummary();
                b.setBillId(rs.getInt("bill_id"));
                b.setBookingId(rs.getInt("booking_id"));
                b.setTableSurcharge(getBigDecimalOrZero(rs, "table_surcharge"));
                b.setDecorCost(getBigDecimalOrZero(rs, "decor_cost"));
                b.setCakeCost(getBigDecimalOrZero(rs, "cake_cost"));
                b.setGiftCost(getBigDecimalOrZero(rs, "gift_cost"));
                b.setMenuCost(getBigDecimalOrZero(rs, "menu_cost"));
                b.setPhotographyCost(getBigDecimalOrZero(rs, "photography_cost"));
                b.setDiscountAmount(getBigDecimalOrZero(rs, "discount_amount"));
                b.setTotalAmount(getBigDecimalOrZero(rs, "total_amount"));
                b.setDepositAmount(getBigDecimalOrZero(rs, "deposit_amount"));
                b.setRemainingAmount(getBigDecimalOrZero(rs, "remaining_amount"));
                return b;
            }
        }
    }

    public BookingServiceLink findServiceLinkByBookingId(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT * FROM [booking_service_links] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                BookingServiceLink l = new BookingServiceLink();
                l.setLinkId(rs.getInt("link_id"));
                l.setBookingId(rs.getInt("booking_id"));
                l.setDecorRequestId(getNullableInt(rs, "decor_request_id"));
                l.setCakeOrderId(getNullableInt(rs, "cake_order_id"));
                l.setGiftOrderId(getNullableInt(rs, "gift_order_id"));
                l.setMenuOrderId(getNullableInt(rs, "menu_order_id"));
                l.setSurpriseExecutionId(getNullableInt(rs, "surprise_execution_id"));
                return l;
            }
        }
    }

    /**
     * Loads human-readable details of all 5 linked service modules for Booking Detail & Invoice pages.
     */
    @SuppressWarnings("unchecked")
    public Map<String, Object> findLinkedServicesSummary(int bookingId) throws SQLException {
        Map<String, Object> summary = new LinkedHashMap<>();
        BookingServiceLink link = findServiceLinkByBookingId(bookingId);
        if (link == null) return summary;

        try (Connection conn = DBContext.getConnection()) {
            if (link.getDecorRequestId() != null) {
                String sql = """
                        SELECT r.*, ISNULL(t.[theme_name], N'Thiết kế riêng') AS theme_name,
                               ISNULL(t.[base_price], 0) AS theme_price, s.[style_name]
                        FROM [booking_decor_requests] r
                        LEFT JOIN [romantic_themes] t ON r.[theme_id] = t.[theme_id]
                        LEFT JOIN [decor_styles] s ON s.[style_id] = r.[decor_style_id]
                        WHERE r.[decor_request_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, link.getDecorRequestId());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            Map<String, Object> m = new LinkedHashMap<>();
                            m.put("decorRequestId", rs.getInt("decor_request_id"));
                            m.put("themeName", rs.getNString("theme_name"));
                            m.put("colorTone", rs.getNString("color_tone"));
                            m.put("tableStyle", rs.getNString("table_style"));
                            m.put("customText", rs.getNString("custom_text_content"));
                            m.put("keepSecret", rs.getBoolean("keep_secret"));
                            m.put("setupDeadline", getLocalTime(rs, "setup_deadline_time"));
                            m.put("proofUrl", rs.getNString("custom_design_proof_url"));
                            m.put("status", rs.getNString("status"));
                            // Bang ke tien trang tri (truoc day trang chi hien ten chu de, khach khong biet vi sao tong cao)
                            BigDecimal themePrice = getBigDecimalOrZero(rs, "theme_price");
                            BigDecimal styleFee = getBigDecimalOrZero(rs, "decor_style_fee");
                            m.put("themePrice", themePrice);
                            m.put("styleName", rs.getNString("style_name"));
                            m.put("styleFee", styleFee);
                            summary.put("decor", m);
                        }
                    }
                }
                Map<String, Object> dm = (Map<String, Object>) summary.get("decor");
                if (dm != null) {
                    List<Map<String, Object>> items = new ArrayList<>();
                    BigDecimal total = ((BigDecimal) dm.get("themePrice")).add((BigDecimal) dm.get("styleFee"));
                    try (PreparedStatement ps = conn.prepareStatement("""
                            SELECT d.[quantity], d.[unit_price], ISNULL(s.[service_name], N'Dịch vụ trang trí') AS service_name
                            FROM [booking_decor_details] d
                            LEFT JOIN [decor_services] s ON s.[service_id] = d.[service_id]
                            WHERE d.[decor_request_id] = ?
                            ORDER BY d.[detail_id]
                            """)) {
                        ps.setInt(1, link.getDecorRequestId());
                        try (ResultSet rs = ps.executeQuery()) {
                            while (rs.next()) {
                                Map<String, Object> it = new LinkedHashMap<>();
                                int qty = rs.getInt("quantity");
                                BigDecimal unit = getBigDecimalOrZero(rs, "unit_price");
                                BigDecimal line = unit.multiply(BigDecimal.valueOf(qty));
                                it.put("name", rs.getNString("service_name"));
                                it.put("quantity", qty);
                                it.put("unitPrice", unit);
                                it.put("lineTotal", line);
                                items.add(it);
                                total = total.add(line);
                            }
                        }
                    }
                    dm.put("items", items);
                    dm.put("decorTotal", total);
                }
            }

            if (link.getCakeOrderId() != null) {
                String sql = """
                        SELECT co.*, c.[cake_name], c.[flavor], c.[size]
                        FROM [booking_cake_orders] co
                        INNER JOIN [cake_catalog] c ON co.[cake_id] = c.[cake_id]
                        WHERE co.[cake_order_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, link.getCakeOrderId());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            Map<String, Object> m = new LinkedHashMap<>();
                            m.put("cakeName", rs.getNString("cake_name"));
                            m.put("flavor", rs.getNString("flavor"));
                            m.put("size", com.romanticdining.service.CakeGiftOptions.effectiveSize(rs.getNString("custom_size"), rs.getNString("size")));
                            m.put("writtenText", rs.getNString("custom_written_text"));
                            m.put("candleType", rs.getNString("candle_type"));
                            m.put("servingTime", getLocalTime(rs, "surprise_serving_time"));
                            m.put("price", getBigDecimalOrZero(rs, "price"));
                            summary.put("cake", m);
                        }
                    }
                }
            }

            if (link.getGiftOrderId() != null) {
                String sql = """
                        SELECT go.*, g.[gift_name], g.[category]
                        FROM [booking_gift_orders] go
                        INNER JOIN [gift_catalog] g ON go.[gift_id] = g.[gift_id]
                        WHERE go.[gift_order_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, link.getGiftOrderId());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            Map<String, Object> m = new LinkedHashMap<>();
                            m.put("giftName", rs.getNString("gift_name"));
                            m.put("category", rs.getNString("category"));
                            m.put("cardMessage", rs.getNString("card_message_content"));
                            m.put("deliveryTime", getLocalTime(rs, "delivery_time_spot"));
                            m.put("price", getBigDecimalOrZero(rs, "price"));
                            summary.put("gift", m);
                        }
                    }
                }
            }

            if (link.getMenuOrderId() != null) {
                String sql = """
                        SELECT o.*, c.[combo_name], dr.[food_allergies], dr.[is_vegetarian],
                               dr.[excluded_ingredients], dr.[seasoning_request]
                        FROM [booking_menu_orders] o
                        LEFT JOIN [couple_combos] c ON o.[combo_id] = c.[combo_id]
                        LEFT JOIN [booking_dietary_requirements] dr ON o.[menu_order_id] = dr.[menu_order_id]
                        WHERE o.[menu_order_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, link.getMenuOrderId());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            Map<String, Object> m = new LinkedHashMap<>();
                            m.put("comboName", rs.getNString("combo_name"));
                            m.put("servingNote", rs.getNString("serving_schedule_note"));
                            m.put("totalMenuPrice", getBigDecimalOrZero(rs, "total_menu_price"));
                            m.put("foodAllergies", rs.getNString("food_allergies"));
                            m.put("vegetarian", rs.getBoolean("is_vegetarian"));
                            m.put("excludedIngredients", rs.getNString("excluded_ingredients"));
                            m.put("seasoningRequest", rs.getNString("seasoning_request"));
                            summary.put("menu", m);
                        }
                    }
                }
            }

            if (link.getSurpriseExecutionId() != null) {
                String sql = """
                        SELECT e.*, sc.[script_title], mr.[song_title], mr.[artist_name], mr.[use_projector],
                               mr.[play_time_spot], ph.[service_type], ph.[duration_minutes], ph.[fee]
                        FROM [booking_surprise_executions] e
                        LEFT JOIN [surprise_scripts] sc ON e.[script_id] = sc.[script_id]
                        LEFT JOIN [booking_media_requests] mr ON e.[media_req_id] = mr.[media_req_id]
                        LEFT JOIN [booking_photography_services] ph ON e.[photo_service_id] = ph.[photo_service_id]
                        WHERE e.[execution_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, link.getSurpriseExecutionId());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            Map<String, Object> m = new LinkedHashMap<>();
                            m.put("scriptTitle", rs.getNString("script_title"));
                            m.put("songTitle", rs.getNString("song_title"));
                            m.put("artistName", rs.getNString("artist_name"));
                            m.put("useProjector", rs.getBoolean("use_projector"));
                            m.put("playTimeSpot", getLocalTime(rs, "play_time_spot"));
                            m.put("photoServiceType", rs.getNString("service_type"));
                            m.put("photoDuration", getNullableInt(rs, "duration_minutes"));
                            m.put("photoFee", getBigDecimalOrZero(rs, "fee"));
                            m.put("secretPasscode", rs.getString("secret_passcode"));
                            m.put("approved", rs.getBoolean("is_approved_by_restaurant"));
                            summary.put("surprise", m);
                        }
                    }
                }
            }

            // Setup proof photos sent to customer
            List<String> proofPhotos = new ArrayList<>();
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [photo_url] FROM [event_setup_proof_photos] WHERE [booking_id] = ? ORDER BY [uploaded_at] DESC")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) proofPhotos.add(rs.getNString("photo_url"));
                }
            }
            summary.put("proofPhotos", proofPhotos);

            // Live event progress timeline
            List<Map<String, Object>> timeline = new ArrayList<>();
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [status_step], [note], [logged_at] FROM [event_progress_logs] WHERE [booking_id] = ? ORDER BY [logged_at] DESC")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Map<String, Object> row = new LinkedHashMap<>();
                        row.put("statusStep", rs.getNString("status_step"));
                        row.put("note", rs.getNString("note"));
                        row.put("loggedAt", getLocalDateTime(rs, "logged_at"));
                        timeline.add(row);
                    }
                }
            }
            summary.put("timeline", timeline);
        }
        return summary;
    }

    /**
     * Huy tu dong cac don dang cho coc da qua han chuyen khoan (payment_deadline) ma chua co khoan PAID nao.
     * Ban duoc tra ve trang thai trong, cac giao dich QR dang cho chuyen sang FAILED.
     * @return so don da huy
     */
    public int expireUnpaidBookings() throws SQLException {
        List<int[]> expired = new ArrayList<>();
        List<LocalDate> dates = new ArrayList<>();
        String findSql = """
                SELECT b.[booking_id], b.[table_id], b.[slot_id], b.[booking_date]
                FROM [bookings] b
                WHERE b.[booking_status] = 'PENDING'
                  AND b.[payment_deadline] IS NOT NULL
                  AND b.[payment_deadline] < SYSDATETIME()
                  AND NOT EXISTS (SELECT 1 FROM [booking_payments] bp
                                  WHERE bp.[booking_id] = b.[booking_id] AND bp.[payment_status] = 'PAID')
                  -- Khach da den quan va dang cam so cho uu tien (ban chua san sang): khong tu huy, thu coc khi xep ban
                  AND NOT EXISTS (SELECT 1 FROM [waitlist_entries] w
                                  WHERE w.[priority_booking_id] = b.[booking_id] AND w.[status] = 'WAITING')
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(findSql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                expired.add(new int[]{rs.getInt("booking_id"), rs.getInt("table_id"), rs.getInt("slot_id")});
                dates.add(getLocalDate(rs, "booking_date"));
            }
        }
        int count = 0;
        for (int i = 0; i < expired.size(); i++) {
            int[] row = expired.get(i);
            LocalDate date = dates.get(i);
            Boolean done = DBContext.executeInTransaction(conn -> {
                int updated;
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [bookings] SET [booking_status] = 'CANCELLED', [cancel_type] = 'DEPOSIT_EXPIRED', [cancelled_at] = SYSDATETIME()"
                                + " WHERE [booking_id] = ? AND [booking_status] = 'PENDING'")) {
                    ps.setInt(1, row[0]);
                    updated = ps.executeUpdate();
                }
                if (updated == 0) return false;
                releaseBookedSlot(conn, row[1], row[2], date);
                couponDAO.restoreCouponForBookingInTransaction(conn, row[0]);
                TableOpsDAO.releaseExtraTablesInTransaction(conn, row[0]);
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [booking_payments] SET [payment_status] = 'FAILED' WHERE [booking_id] = ? AND [payment_status] = 'PENDING'")) {
                    ps.setInt(1, row[0]);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'CANCELLED', ?)")) {
                    ps.setInt(1, row[0]);
                    ps.setNString(2, "Hệ thống tự hủy đơn do quá hạn chuyển khoản tiền cọc. Bàn đã được trả lại.");
                    ps.executeUpdate();
                }
                return true;
            });
            if (Boolean.TRUE.equals(done)) {
                count++;
                // Bao khach (sau commit): don chua duoc giu vi chua nhan coc
                com.romanticdining.service.CustomerEmailService.autoCancelled(row[0],
                        "Quá hạn chuyển khoản tiền cọc nên hệ thống đã tự hủy đơn và trả bàn. Bạn chưa bị trừ khoản tiền nào,"
                                + " vui lòng đặt bàn lại nếu vẫn muốn đến.", BigDecimal.ZERO);
            }
        }
        return count;
    }

    /**
     * Khach khong den (no-show): don PENDING / CONFIRMED da qua gio hen {@code graceMinutes} phut ma chua check-in,
     * khong cam so cho uu tien -> huy, GIU tien coc (ghi booking_refunds: phi = so da tra, hoan 0), tra ban + ban gop,
     * vo hieu QR dang cho. Truoc day don treo mai: giu ban, chan tai khoan dat don moi.
     */
    public int markNoShowBookings(int graceMinutes) throws SQLException {
        List<int[]> rows = new ArrayList<>();
        List<LocalDate> dates = new ArrayList<>();
        String findSql = """
                SELECT b.[booking_id], b.[table_id], b.[slot_id], b.[booking_date]
                FROM [bookings] b
                LEFT JOIN [time_slots] ts ON ts.[slot_id] = b.[slot_id]
                WHERE b.[booking_status] IN ('PENDING', 'CONFIRMED')
                  AND b.[merged_into_booking_id] IS NULL
                  AND DATEADD(MINUTE, ? + DATEDIFF(MINUTE, CAST('00:00' AS TIME),
                                COALESCE(b.[start_time], ts.[start_time], CAST('18:00' AS TIME))),
                        CAST(b.[booking_date] AS DATETIME2)) < SYSDATETIME()
                  AND NOT EXISTS (SELECT 1 FROM [waitlist_entries] w
                                  WHERE w.[priority_booking_id] = b.[booking_id] AND w.[status] = 'WAITING')
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(findSql)) {
            ps.setInt(1, graceMinutes);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    rows.add(new int[]{rs.getInt("booking_id"), rs.getInt("table_id"), rs.getInt("slot_id")});
                    dates.add(getLocalDate(rs, "booking_date"));
                }
            }
        }
        int count = 0;
        for (int i = 0; i < rows.size(); i++) {
            int[] row = rows.get(i);
            LocalDate date = dates.get(i);
            BigDecimal[] paidHolder = {BigDecimal.ZERO};
            Boolean done = DBContext.executeInTransaction(conn -> {
                int updated;
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [bookings] SET [booking_status] = 'CANCELLED', [payment_deadline] = NULL, [cancel_type] = 'NO_SHOW', [cancelled_at] = SYSDATETIME()"
                                + " WHERE [booking_id] = ? AND [booking_status] IN ('PENDING', 'CONFIRMED')")) {
                    ps.setInt(1, row[0]);
                    updated = ps.executeUpdate();
                }
                if (updated == 0) return false;
                releaseBookedSlot(conn, row[1], row[2], date);
                couponDAO.restoreCouponForBookingInTransaction(conn, row[0]);
                TableOpsDAO.releaseExtraTablesInTransaction(conn, row[0]);
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [booking_payments] SET [payment_status] = 'FAILED' WHERE [booking_id] = ? AND [payment_status] = 'PENDING'")) {
                    ps.setInt(1, row[0]);
                    ps.executeUpdate();
                }
                BigDecimal paid = getPaidTotalInTx(conn, row[0]);
                paidHolder[0] = paid != null ? paid : BigDecimal.ZERO;
                String reason = "Khách không đến (no-show): quá giờ hẹn " + graceMinutes + " phút chưa check-in. Nhà hàng giữ tiền cọc.";
                try (PreparedStatement ps = conn.prepareStatement("""
                        INSERT INTO [booking_refunds]
                            ([booking_id], [cancellation_reason], [cancellation_fee], [refund_amount], [refund_status], [processed_at])
                        VALUES (?, ?, ?, 0, 'PROCESSED', GETDATE())
                        """)) {
                    ps.setInt(1, row[0]);
                    ps.setNString(2, reason);
                    ps.setBigDecimal(3, paid);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'NO_SHOW', ?)")) {
                    ps.setInt(1, row[0]);
                    ps.setNString(2, reason + " Bàn đã được trả lại.");
                    ps.executeUpdate();
                }
                return true;
            });
            if (Boolean.TRUE.equals(done)) {
                count++;
                com.romanticdining.service.CustomerEmailService.autoCancelled(row[0],
                        "Quá " + graceMinutes + " phút sau giờ hẹn nhưng bạn chưa đến nhận bàn nên đơn được tự hủy (không đến)."
                                + (paidHolder[0].signum() > 0
                                    ? " Theo chính sách, nhà hàng giữ lại tiền cọc đã thanh toán."
                                    : " Bàn đã được trả lại cho khách khác."), paidHolder[0]);
            }
        }
        return count;
    }

    /** Don online tinh ra tien coc = 0: bo han chuyen khoan va xac nhan don ngay. */
    public void clearDepositRequirement(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     UPDATE [bookings] SET [payment_deadline] = NULL,
                         [booking_status] = CASE WHEN [booking_status] = 'PENDING' THEN 'CONFIRMED' ELSE [booking_status] END
                     WHERE [booking_id] = ?
                     """)) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        }
    }

    // ===================== THANH TOAN TAI QUAY & HOAN TAT DICH VU =====================

    /**
     * Ap ma giam gia / voucher cua khach vao don da tao (luc thanh toan tai quay).
     * Moi don chi ap 1 ma; tinh lai tong tien, tien con lai.
     * @return so tien duoc giam
     */
    public BigDecimal applyCouponToBooking(int bookingId, String code, Integer actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            int userId;
            String status;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT b.[user_id], b.[booking_status], u.[email]
                    FROM [bookings] b WITH (UPDLOCK) LEFT JOIN [users] u ON u.[user_id] = b.[user_id]
                    WHERE b.[booking_id] = ?""")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn.");
                    userId = rs.getInt("user_id");
                    status = rs.getNString("booking_status");
                    // Khach vang lai (ho so tao tu dong, khong co tai khoan web) khong duoc dung ma giam gia
                    String email = rs.getNString("email");
                    if (rs.wasNull() || email == null || email.endsWith("@guest.lamour.local")) {
                        throw new IllegalArgumentException("Khách không có tài khoản web nên không dùng được mã giảm giá.");
                    }
                }
            }
            if (BookingStatus.CANCELLED.equalsIgnoreCase(status) || BookingStatus.COMPLETED.equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("Đơn đã kết thúc, không thể áp mã giảm giá.");
            }
            BigDecimal subtotal;
            BigDecimal currentDiscount;
            BigDecimal decorCost;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT ([table_surcharge] + [decor_cost] + [cake_cost] + [gift_cost] + [menu_cost] + [photography_cost]) AS subtotal,
                           [discount_amount], [decor_cost]
                    FROM [booking_bill_summaries] WHERE [booking_id] = ?
                    """)) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Đơn chưa có hóa đơn.");
                    subtotal = getBigDecimalOrZero(rs, "subtotal");
                    currentDiscount = getBigDecimalOrZero(rs, "discount_amount");
                    decorCost = getBigDecimalOrZero(rs, "decor_cost");
                }
            }
            String currentCode = null;
            try (PreparedStatement ps = conn.prepareStatement("SELECT [applied_coupon_code] FROM [bookings] WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) currentCode = rs.getString(1);
                }
            }
            if (code == null || code.isBlank()) throw new IllegalArgumentException("Vui lòng chọn hoặc nhập mã giảm giá.");
            if (currentCode != null && currentDiscount.signum() > 0 && currentCode.equalsIgnoreCase(code.trim())) {
                throw new IllegalArgumentException("Đơn đang dùng mã " + currentCode + " rồi.");
            }
            // Doi ma (vd khach goi them mon nen co ma tot hon): tra luot ma cu roi ap ma moi, cung 1 giao dich.
            // Ma moi loi -> rollback, don giu nguyen ma cu.
            couponDAO.restoreCouponForBookingInTransaction(conn, bookingId);
            BigDecimal discount = couponDAO.consumeCouponInTransaction(conn, code, subtotal, userId, decorCost);
            couponDAO.markCouponAppliedInTransaction(conn, bookingId, code);
            BigDecimal total = subtotal.subtract(discount).max(BigDecimal.ZERO);
            BigDecimal paid = getPaidTotalInTx(conn, bookingId);
            if (paid.compareTo(total) > 0) {
                // Rollback ca luot dung ma: khach da tra nhieu hon tong sau giam -> khong ap duoc
                throw new IllegalArgumentException("Khách đã thanh toán " + paid.longValue() + "đ, nhiều hơn tổng sau giảm ("
                        + total.longValue() + "đ). Hãy áp mã trước khi thu tiền.");
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [booking_bill_summaries]
                    SET [discount_amount] = ?, [total_amount] = ?, [remaining_amount] = ?
                    WHERE [booking_id] = ?
                    """)) {
                ps.setBigDecimal(1, discount);
                ps.setBigDecimal(2, total);
                ps.setBigDecimal(3, total.subtract(paid).max(BigDecimal.ZERO));
                ps.setInt(4, bookingId);
                ps.executeUpdate();
            }
            couponDAO.refreshDepositInTransaction(conn, bookingId);
            if (BookingStatus.PENDING.equalsIgnoreCase(status)) {
                BigDecimal newDep = BigDecimal.ZERO;
                try (PreparedStatement ps = conn.prepareStatement("SELECT ISNULL([deposit_amount], 0) AS dep FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
                    ps.setInt(1, bookingId);
                    try (ResultSet rs = ps.executeQuery()) { if (rs.next()) newDep = getBigDecimalOrZero(rs, "dep"); }
                }
                if (newDep.signum() <= 0) {
                    try (PreparedStatement ps = conn.prepareStatement("""
                            UPDATE [bookings] SET [booking_status] = 'CONFIRMED', [payment_deadline] = NULL
                            WHERE [booking_id] = ? AND [booking_status] = 'PENDING'""")) {
                        ps.setInt(1, bookingId);
                        ps.executeUpdate();
                    }
                }
            }
            if (actorStaffId != null) {
                logStaffAudit(conn, actorStaffId, "APPLY_COUPON", "bookings", bookingId,
                        (currentCode != null ? "Đổi mã " + currentCode + " sang " : "Áp mã ") + code.trim().toUpperCase()
                                + " giảm " + discount + "đ cho đơn #" + bookingId);
            }
            return discount;
        });
    }

    /** Bo ma giam gia khoi don chua ket thuc: tra luot cho ma, tinh lai tong / con lai. */
    public void removeCouponFromBooking(int bookingId, Integer actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String status;
            String currentCode;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [booking_status], [applied_coupon_code] FROM [bookings] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn.");
                    status = rs.getNString("booking_status");
                    currentCode = rs.getString("applied_coupon_code");
                }
            }
            if (BookingStatus.CANCELLED.equalsIgnoreCase(status) || BookingStatus.COMPLETED.equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("Đơn đã kết thúc, không thể bỏ mã giảm giá.");
            }
            if (currentCode == null || currentCode.isBlank()) throw new IllegalArgumentException("Đơn chưa áp mã giảm giá nào.");
            couponDAO.restoreCouponForBookingInTransaction(conn, bookingId);
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [booking_bill_summaries]
                    SET [discount_amount] = 0,
                        [total_amount] = [table_surcharge] + [decor_cost] + [cake_cost] + [gift_cost] + [menu_cost] + [photography_cost]
                    WHERE [booking_id] = ?
                    """)) {
                ps.setInt(1, bookingId);
                ps.executeUpdate();
            }
            BigDecimal paid = getPaidTotalInTx(conn, bookingId);
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [booking_bill_summaries]
                    SET [remaining_amount] = CASE WHEN [total_amount] - ? > 0 THEN [total_amount] - ? ELSE 0 END
                    WHERE [booking_id] = ?
                    """)) {
                ps.setBigDecimal(1, paid);
                ps.setBigDecimal(2, paid);
                ps.setInt(3, bookingId);
                ps.executeUpdate();
            }
            couponDAO.refreshDepositInTransaction(conn, bookingId);
            if (actorStaffId != null) {
                logStaffAudit(conn, actorStaffId, "REMOVE_COUPON", "bookings", bookingId,
                        "Bỏ mã " + currentCode + " khỏi đơn #" + bookingId);
            }
        });
    }

    /**
     * "Len het dich vu" cho khach: danh dau hoan thanh moi hang muc chuan bi (trang tri, banh, qua, bat ngo...)
     * va chuyen tat ca mon trong thuc don cua don sang COMPLETED (da len mon).
     * @return so hang muc vua duoc hoan thanh
     */
    public int completeAllServices(int bookingId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            int done;
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [event_prep_checklists]
                    SET [is_completed] = 1, [completed_at] = GETDATE(), [completed_by_staff_id] = ?
                    WHERE [booking_id] = ? AND [is_completed] = 0
                    """)) {
                ps.setInt(1, actorStaffId);
                ps.setInt(2, bookingId);
                done = ps.executeUpdate();
            }
            // Xac nhan luon moi dich vu cua don o cac trang quan ly: trang tri da duyet, banh & qua da xac nhan,
            // kich ban bat ngo da duyet, mon an trong hang doi Bep chuyen "Da xong".
            EventOperationsDAO.confirmAllLinkedServices(conn, bookingId);
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'ALL_SERVICES_DONE', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, "Đã lên đầy đủ món ăn và dịch vụ cho khách.");
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "COMPLETE_SERVICES", "bookings", bookingId,
                    "Hoàn thành toàn bộ dịch vụ cho đơn #" + bookingId);
            return done;
        });
    }

    /**
     * Them banh / hoa &amp; qua / trang tri cho don DA XAC NHAN hoac KHACH DANG NGOI (goi them tai ban).
     * Tat ca trong 1 transaction:
     *  1. Khoa don, chi cho CONFIRMED / ARRIVED.
     *  2. Moi don co 1 banh, 1 qua, 1 goi trang tri (1 dong booking_service_links) -> loai da co thi bao loi.
     *  3. Tao don banh / qua / trang tri theo gia danh muc, gan vao booking_service_links.
     *  4. Cong tien vao hoa don (cake_cost / gift_cost / decor_cost), tinh lai tong &amp; con phai thu (tru tien da tra).
     *  5. Them hang muc "Tien do len dich vu" + nhat ky.
     * @return mo ta tung dich vu vua them, vd "Bánh Tiramisu (350.000đ)"
     */
    public List<String> addServicesDuringStay(int bookingId, BookingDraft draft, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String status, code;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [booking_status], [booking_code] FROM [bookings] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn #" + bookingId);
                    status = rs.getNString("booking_status");
                    code = rs.getString("booking_code");
                }
            }
            if (!BookingStatus.CONFIRMED.equalsIgnoreCase(status) && !BookingStatus.ARRIVED.equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("Chỉ thêm dịch vụ cho đơn đã xác nhận hoặc khách đang ngồi.");
            }
            boolean wantDecor = draft.hasDecorSelection(), wantCake = draft.hasCakeSelection(), wantGift = draft.hasGiftSelection();
            if (!wantDecor && !wantCake && !wantGift) {
                throw new IllegalArgumentException("Chưa chọn bánh, hoa & quà hay trang trí nào để thêm.");
            }

            boolean hasLink = false;
            Integer curDecor = null, curCake = null, curGift = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [decor_request_id], [cake_order_id], [gift_order_id] FROM [booking_service_links] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        hasLink = true;
                        curDecor = getNullableInt(rs, "decor_request_id");
                        curCake = getNullableInt(rs, "cake_order_id");
                        curGift = getNullableInt(rs, "gift_order_id");
                    }
                }
            }
            if (wantCake && curCake != null) throw new IllegalArgumentException("Đơn " + code + " đã có bánh, mỗi đơn chỉ đặt 1 bánh.");
            if (wantGift && curGift != null) throw new IllegalArgumentException("Đơn " + code + " đã có hoa & quà, mỗi đơn chỉ đặt 1 phần quà.");
            if (wantDecor && curDecor != null) throw new IllegalArgumentException("Đơn " + code + " đã có gói trang trí.");

            List<String> added = new ArrayList<>();
            List<String> checklistItems = new ArrayList<>();
            Integer newDecor = null, newCake = null, newGift = null;
            BigDecimal decorCost = BigDecimal.ZERO, cakeCost = BigDecimal.ZERO, giftCost = BigDecimal.ZERO;
            if (wantDecor) {
                ThemeDecorDAO.PersistedDecor d = themeDecorDAO.insertDecorForBooking(conn, draft);
                newDecor = d.decorRequestId();
                decorCost = d.totalDecorCost();
                String name = draft.getThemeId() != null
                        ? lookupName(conn, "SELECT [theme_name] FROM [romantic_themes] WHERE [theme_id] = ?", draft.getThemeId())
                        : lookupName(conn, "SELECT [style_name] FROM [decor_styles] WHERE [style_id] = ?", draft.getDecorStyleId());
                added.add("Trang trí " + (name != null ? name : "") + " (" + money(decorCost) + ")");
                checklistItems.add("Hoàn tất trang trí chủ đề theo yêu cầu (gọi thêm tại bàn)");
            }
            if (wantCake) {
                CakeGiftDAO.PersistedOrder c = cakeGiftDAO.insertCakeForBooking(conn, draft);
                newCake = c.orderId();
                cakeCost = c.price();
                added.add(lookupName(conn, "SELECT [cake_name] FROM [cake_catalog] WHERE [cake_id] = ?", draft.getCakeId())
                        + " (" + money(cakeCost) + ")");
                checklistItems.add("Chuẩn bị bánh sự kiện & nến (gọi thêm tại bàn)");
            }
            if (wantGift) {
                CakeGiftDAO.PersistedOrder g = cakeGiftDAO.insertGiftForBooking(conn, draft);
                newGift = g.orderId();
                giftCost = g.price();
                added.add(lookupName(conn, "SELECT [gift_name] FROM [gift_catalog] WHERE [gift_id] = ?", draft.getGiftId())
                        + " (" + money(giftCost) + ")");
                checklistItems.add("Chuẩn bị hoa tươi, quà tặng & thiệp (gọi thêm tại bàn)");
            }

            if (hasLink) {
                try (PreparedStatement ps = conn.prepareStatement("""
                        UPDATE [booking_service_links]
                        SET [decor_request_id] = COALESCE(?, [decor_request_id]),
                            [cake_order_id] = COALESCE(?, [cake_order_id]),
                            [gift_order_id] = COALESCE(?, [gift_order_id])
                        WHERE [booking_id] = ?
                        """)) {
                    setNullableInt(ps, 1, newDecor);
                    setNullableInt(ps, 2, newCake);
                    setNullableInt(ps, 3, newGift);
                    ps.setInt(4, bookingId);
                    ps.executeUpdate();
                }
            } else {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [booking_service_links] ([booking_id], [decor_request_id], [cake_order_id], [gift_order_id]) VALUES (?, ?, ?, ?)")) {
                    ps.setInt(1, bookingId);
                    setNullableInt(ps, 2, newDecor);
                    setNullableInt(ps, 3, newCake);
                    setNullableInt(ps, 4, newGift);
                    ps.executeUpdate();
                }
            }

            // Hoa don: cong tien dich vu moi, tinh lai tong & con phai thu
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [booking_bill_summaries]
                    SET [decor_cost] = [decor_cost] + ?, [cake_cost] = [cake_cost] + ?, [gift_cost] = [gift_cost] + ?
                    WHERE [booking_id] = ?
                    """)) {
                ps.setBigDecimal(1, decorCost);
                ps.setBigDecimal(2, cakeCost);
                ps.setBigDecimal(3, giftCost);
                ps.setInt(4, bookingId);
                if (ps.executeUpdate() == 0) throw new IllegalArgumentException("Đơn " + code + " chưa có hóa đơn.");
            }
            BigDecimal paid = getPaidTotalInTx(conn, bookingId);
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE s
                    SET [total_amount] = x.total,
                        [remaining_amount] = CASE WHEN x.total - ? > 0 THEN x.total - ? ELSE 0 END
                    FROM [booking_bill_summaries] s
                    CROSS APPLY (SELECT CASE WHEN s.[table_surcharge] + s.[decor_cost] + s.[cake_cost] + s.[gift_cost] + s.[menu_cost]
                                                  + s.[photography_cost] - s.[discount_amount] > 0
                                             THEN s.[table_surcharge] + s.[decor_cost] + s.[cake_cost] + s.[gift_cost] + s.[menu_cost]
                                                  + s.[photography_cost] - s.[discount_amount] ELSE 0 END AS total) x
                    WHERE s.[booking_id] = ?
                    """)) {
                ps.setBigDecimal(1, paid);
                ps.setBigDecimal(2, paid);
                ps.setInt(3, bookingId);
                ps.executeUpdate();
            }
            couponDAO.resyncDiscountInTransaction(conn, bookingId);

            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed], [service_type]) VALUES (?, ?, 0, ?)")) {
                for (String item : checklistItems) {
                    ps.setInt(1, bookingId);
                    ps.setNString(2, item);
                    ps.setString(3, EventOperationsDAO.serviceTypeOfGenerated(item));
                    ps.addBatch();
                }
                ps.executeBatch();
            }
            String note = "Gọi thêm dịch vụ tại bàn: " + String.join(", ", added) + ".";
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'SERVICE_ADDED', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, note);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "ADD_SERVICE", "bookings", bookingId, note + " Đơn " + code);
            return added;
        });
    }

    private static String lookupName(Connection conn, String sql, Integer id) throws SQLException {
        if (id == null) return null;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getNString(1) : null;
            }
        }
    }

    private static String money(BigDecimal v) {
        return String.format("%,d", (v != null ? v : BigDecimal.ZERO).longValue()).replace(',', '.') + "đ";
    }

    /** So hang muc chuan bi (checklist) chua hoan thanh; onlyDecor = chi tinh hang muc trang tri. */
    /** Don co dat trang tri ban (chu de / phong cach, chua huy). %s = bieu thuc booking_id. */
    public static final String HAS_DECOR_SQL = "EXISTS (SELECT 1 FROM [booking_service_links] dl"
            + " INNER JOIN [booking_decor_requests] dr ON dr.[decor_request_id] = dl.[decor_request_id]"
            + " WHERE dl.[booking_id] = %s AND ISNULL(dr.[status], '') <> 'CANCELLED')";
    public static final String DECOR_LOCK_MSG = "Đơn có trang trí chủ đề làm sẵn tại bàn đã đặt, trang trí không chuyển sang bàn khác được nên không đổi bàn.";

    /** Trang tri gan tai ban da dat -> khong doi / chuyen ban duoc. */
    public boolean hasTableDecor(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT CASE WHEN " + String.format(HAS_DECOR_SQL, "?") + " THEN 1 ELSE 0 END")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) == 1;
            }
        }
    }

    public int countIncompleteChecklist(int bookingId, boolean onlyDecor) throws SQLException {
        String sql = "SELECT COUNT(*) FROM [event_prep_checklists] WHERE [booking_id] = ? AND [is_completed] = 0"
                + (onlyDecor ? " AND [item_name] LIKE N'%trang trí%'" : "");
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    /**
     * So dich vu / mon CHUA len cho khach dang ngoi (hang muc chuan bi chua xong + mon chua "Da xong").
     * Khach da check-in ma con &gt; 0 thi chua duoc thu tien thanh toan cuoi.
     */
    public int countUnservedForPayment(int bookingId) throws SQLException {
        String sql = """
                SELECT (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = ? AND c.[is_completed] = 0)
                     + (SELECT COUNT(*) FROM [booking_menu_item_details] d
                        INNER JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                        WHERE l.[booking_id] = ? AND d.[prep_status] <> 'COMPLETED')
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            ps.setInt(2, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    /** Chan thu tien cuoi khi khach dang ngoi ma con dich vu / mon chua len. */
    public void ensureAllServedBeforePayment(int bookingId) throws SQLException {
        Booking b = findBookingById(bookingId);
        if (b == null || !BookingStatus.ARRIVED.equalsIgnoreCase(b.getBookingStatus())) return;
        int pending = countUnservedForPayment(bookingId);
        if (pending > 0) {
            throw new IllegalArgumentException("Còn " + pending + " dịch vụ / món chưa lên cho khách. Hãy lên đủ (hoặc hủy món khách không dùng)"
                    + " trong chi tiết đơn rồi mới thanh toán.");
        }
    }

    /**
     * Sau khi khach thanh toan du:
     *  1. Tu dong ghi nhan gio ra thuc te (checked_out_at = SYSDATETIME(), end_time) neu don dang ARRIVED va da tra du.
     *  2. Neu moi hang muc dich vu da xong -> chuyen don sang COMPLETED (tra ban ve CLEANING).
     * @return true neu da hoan tat; false neu con dich vu dang lam (can uu tien xu ly)
     */
    public boolean completeIfFullyPaidAndServed(int bookingId, int actorStaffId) throws SQLException {
        return recordAutoCheckoutOnFullPayment(bookingId, actorStaffId);
    }

    public boolean recordAutoCheckoutOnFullPayment(int bookingId, Integer actorStaffId) throws SQLException {
        Booking b = findBookingById(bookingId);
        if (b == null || b.getRemainingAmount().signum() > 0) return false;
        if (countIncompleteChecklist(bookingId, false) > 0) return false;
        if (BookingStatus.ARRIVED.equalsIgnoreCase(b.getBookingStatus())) {
            try (Connection conn = DBContext.getConnection();
                 PreparedStatement ps = conn.prepareStatement("""
                         UPDATE [bookings]
                         SET [checked_out_at] = COALESCE([checked_out_at], SYSDATETIME()),
                             [end_time] = CAST(COALESCE([checked_out_at], SYSDATETIME()) AS TIME)
                         WHERE [booking_id] = ? AND [booking_status] = 'ARRIVED'
                         """)) {
                ps.setInt(1, bookingId);
                ps.executeUpdate();
            }
            updateBookingStatus(bookingId, BookingStatus.COMPLETED, actorStaffId != null ? actorStaffId : 0);
        }
        return true;
    }

    /**
     * Canh bao uu tien: don da thanh toan du nhung van con hang muc dich vu chua hoan tat.
     */
    public List<Map<String, Object>> findPaidBookingsWithUnfinishedServices() throws SQLException {
        String sql = """
                SELECT b.[booking_id], b.[booking_code], b.[booker_name], t.[table_number],
                       (SELECT COUNT(*) FROM [event_prep_checklists] c
                        WHERE c.[booking_id] = b.[booking_id] AND c.[is_completed] = 0) AS pending_items
                FROM [bookings] b
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                INNER JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                WHERE b.[booking_status] IN ('ARRIVED', 'COMPLETED')
                  AND b.[booking_date] >= DATEADD(DAY, -1, CAST(GETDATE() AS DATE))
                  AND b.[booking_date] <= CAST(GETDATE() AS DATE)
                  AND bs.[total_amount] > 0 AND bs.[remaining_amount] <= 0
                  AND EXISTS (SELECT 1 FROM [event_prep_checklists] c
                              WHERE c.[booking_id] = b.[booking_id] AND c.[is_completed] = 0)
                ORDER BY b.[booking_date] ASC, b.[booking_id] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("bookingId", rs.getInt("booking_id"));
                m.put("bookingCode", rs.getString("booking_code"));
                m.put("bookerName", rs.getNString("booker_name"));
                m.put("tableNumber", rs.getString("table_number"));
                m.put("pendingItems", rs.getInt("pending_items"));
                list.add(m);
            }
        }
        return list;
    }

    // ---------- Internal Transaction Helpers ----------

    // ---------- Ban trong theo GIO THAT (khong theo ca) ----------
    // Phut tu 00:00 cua b.booking_date; don qua nua dem -> 1440 + gio ket thuc sang hom sau.
    // Don cu chua co gio ket thuc -> mac dinh ngoi 2 tieng.
    public static final String B_START_MIN =
            "(DATEPART(HOUR, COALESCE(b.[start_time], tsb.[start_time])) * 60 + DATEPART(MINUTE, COALESCE(b.[start_time], tsb.[start_time])))";
    public static final String B_END_MIN =
            "(CASE WHEN b.[end_time] IS NULL THEN " + B_START_MIN + " + 120"
            + " WHEN b.[end_time] <= COALESCE(b.[start_time], tsb.[start_time]) THEN 1440 + DATEPART(HOUR, b.[end_time]) * 60 + DATEPART(MINUTE, b.[end_time])"
            + " ELSE DATEPART(HOUR, b.[end_time]) * 60 + DATEPART(MINUTE, b.[end_time]) END)";

    /**
     * Tu dong giai phong ban va chuyen don dep khi khach ngoi het dung thoi luong da chon quy dinh.
     * Chay dinh ky tu ScheduledJobsManager.
     */
    public int autoReleaseExpiredStays() throws SQLException {
        String findSql = """
                SELECT b.[booking_id], b.[booking_code], t.[table_number],
                       ISNULL(s.[remaining_amount], 0) AS remaining_amount,
                       CASE WHEN b.[checked_out_at] IS NULL THEN 0 ELSE 1 END AS table_left
                FROM [bookings] b
                JOIN [tables] t ON b.[table_id] = t.[table_id]
                LEFT JOIN [booking_bill_summaries] s ON s.[booking_id] = b.[booking_id]
                WHERE b.[booking_status] = 'ARRIVED'
                  AND DATEADD(
                        MINUTE,
                        CAST(ROUND(ISNULL(b.[duration_hours], ?) * 60, 0) AS INT),
                        COALESCE(
                            b.[checked_in_at],
                            DATEADD(SECOND,
                                    DATEDIFF(SECOND, 0, COALESCE(b.[start_time], CAST('00:00:00' AS TIME))),
                                    CAST(b.[booking_date] AS DATETIME2))
                        )
                      ) <= SYSDATETIME()
                """;
        List<Object[]> expired = new ArrayList<>();
        int defHours = com.romanticdining.service.BookingService.defaultStayHours();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(findSql)) {
            ps.setInt(1, defHours);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    expired.add(new Object[]{
                            rs.getInt("booking_id"),
                            rs.getString("booking_code"),
                            rs.getString("table_number"),
                            getBigDecimalOrZero(rs, "remaining_amount"),
                            rs.getInt("table_left") == 1
                    });
                }
            }
        }
        int released = 0;
        for (Object[] row : expired) {
            int bid = (Integer) row[0];
            String code = (String) row[1];
            String tableNo = (String) row[2];
            BigDecimal rem = (BigDecimal) row[3];
            boolean tableLeft = (Boolean) row[4];
            try {
                if (rem.signum() > 0) {
                    if (tableLeft) continue; // da giai phong ban truoc do, don giu lai cho thu tien
                    // Het gio con no: giu don ARRIVED de thu tien, nhung giai phong ban (ghi gio roi ban, ban chuyen dang don)
                    boolean alertNeeded = DBContext.executeInTransaction(conn -> {
                        try (PreparedStatement up = conn.prepareStatement("""
                                UPDATE [bookings] SET [checked_out_at] = SYSDATETIME(), [end_time] = CAST(SYSDATETIME() AS TIME)
                                WHERE [booking_id] = ? AND [booking_status] = 'ARRIVED' AND [checked_out_at] IS NULL
                                """)) {
                            up.setInt(1, bid);
                            if (up.executeUpdate() == 0) return false;
                        }
                        markBookingTablesCleaning(conn, bid);
                        try (PreparedStatement chk = conn.prepareStatement(
                                "SELECT 1 FROM [event_progress_logs] WHERE [booking_id] = ? AND [status_step] = N'OVERSTAY_UNPAID_ALERT'")) {
                            chk.setInt(1, bid);
                            try (ResultSet rs = chk.executeQuery()) {
                                if (rs.next()) return false;
                            }
                        }
                        try (PreparedStatement ins = conn.prepareStatement(
                                "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note], [logged_at]) VALUES (?, N'OVERSTAY_UNPAID_ALERT', ?, SYSDATETIME())")) {
                            ins.setInt(1, bid);
                            ins.setNString(2, "Hết giờ quy định: đã giải phóng bàn, còn "
                                    + String.format("%,d", rem.longValue()).replace(',', '.') + " đ chưa thu — chờ thu tiền để hoàn tất.");
                            ins.executeUpdate();
                        }
                        return true;
                    });
                    if (alertNeeded) {
                        StaffNotificationDAO.notifyQuietly(bid, tableNo, "AUTO_RELEASE",
                                "Bàn " + tableNo + " hết giờ · đã giải phóng · CHƯA THANH TOÁN",
                                "Đơn " + code + " đã hết giờ ngồi, bàn đã được giải phóng nhưng vẫn còn "
                                        + String.format("%,d", rem.longValue()).replace(',', '.')
                                        + " đ chưa thu. Vui lòng thu tiền trước khi hoàn tất.",
                                "/bookings/detail?id=" + bid);
                    }
                    continue;
                }
                boolean ok = DBContext.executeInTransaction(conn -> {
                    try (PreparedStatement ps = conn.prepareStatement("""
                            UPDATE b
                            SET b.[booking_status] = 'COMPLETED',
                                b.[checked_out_at] = COALESCE(b.[checked_out_at], SYSDATETIME()),
                                b.[end_time] = CAST(COALESCE(b.[checked_out_at], SYSDATETIME()) AS TIME)
                            FROM [bookings] b
                            WHERE b.[booking_id] = ? AND b.[booking_status] = 'ARRIVED'
                              AND NOT EXISTS (
                                    SELECT 1 FROM [booking_bill_summaries] s
                                    WHERE s.[booking_id] = b.[booking_id] AND s.[remaining_amount] > 0
                              )
                            """)) {
                        ps.setInt(1, bid);
                        if (ps.executeUpdate() == 0) return false;
                    }
                    if (!tableLeft) markBookingTablesCleaning(conn, bid); // ban da giai phong luc het gio thi khong don lai
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE [event_staff_assignments] SET [completed_at] = SYSDATETIME() WHERE [booking_id] = ? AND [completed_at] IS NULL")) {
                        ps.setInt(1, bid);
                        ps.executeUpdate();
                    }
                    try (PreparedStatement ps = conn.prepareStatement(
                            "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note], [logged_at]) "
                                    + "VALUES (?, N'STATUS_COMPLETED', N'Tự động giải phóng bàn và chuyển dọn dẹp khi hết giờ quy định', SYSDATETIME())")) {
                        ps.setInt(1, bid);
                        ps.executeUpdate();
                    }
                    return true;
                });
                if (ok) {
                    released++;
                    afterStatusChanged(bid, BookingStatus.COMPLETED);
                }
            } catch (SQLException ex) {
                // bo qua tung don loi de khong chan cac don khac, nhung ghi log de con biet
                org.slf4j.LoggerFactory.getLogger(BookingDAO.class)
                        .warn("Khong tu giai phong duoc don {} (ban {}): {}", code, tableNo, ex.getMessage());
            }
        }
        return released;
    }

    /** Ban chinh + cac ban gop cua don chuyen sang "Dang don" (cleaning_until = bay gio + buffer_minutes). */
    static void markBookingTablesCleaning(Connection conn, int bookingId) throws SQLException {
        int buffer = bufferMinutes();
        if (buffer <= 0) return;
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE t SET t.[cleaning_until] = DATEADD(MINUTE, ?, SYSDATETIME())
                FROM [tables] t
                WHERE t.[table_id] IN (SELECT b.[table_id] FROM [bookings] b WHERE b.[booking_id] = ?
                                       UNION SELECT e.[table_id] FROM [booking_extra_tables] e WHERE e.[booking_id] = ?)
                """)) {
            ps.setInt(1, buffer);
            ps.setInt(2, bookingId);
            ps.setInt(3, bookingId);
            ps.executeUpdate();
        }
    }

    /** 1 ban chuyen sang "Dang don" (sau khi khach doi sang ban khac). */
    static void markTableCleaning(Connection conn, int tableId) throws SQLException {
        int buffer = bufferMinutes();
        if (buffer <= 0) return;
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [tables] SET [cleaning_until] = DATEADD(MINUTE, ?, SYSDATETIME()) WHERE [table_id] = ?")) {
            ps.setInt(1, buffer);
            ps.setInt(2, tableId);
            ps.executeUpdate();
        }
    }

    /** Phut don ban dem giua 2 luot khach (tham so buffer_minutes, mac dinh 15). */
    public static int bufferMinutes() {
        return Math.max(0, Math.min(240, SystemParameterDAO.getInt("buffer_minutes", 15)));
    }

    /**
     * Dieu kien SQL: co don CON HIEU LUC (cho / da xac nhan / dang ngoi) dung ban {@code tableExpr}
     * (ban chinh hoac ban gop) trong ngay va chong lan khoang gio [batDau, ketThuc).
     * Tham so theo thu tu: ngay, phutKetThucMoi, phutBatDauMoi. Don da hoan tat / da huy KHONG giu ban.
     * Moi don duoc cong them {@link #bufferMinutes()} phut sau gio ket thuc de don ban (ca don cu lan don moi).
     */
    /** Don het gio da giai phong ban (con no, cho thu tien) khong giu ban nua - giong don da hoan tat. */
    static final String NOT_LEFT_TABLE = " AND NOT (b.[booking_status] = 'ARRIVED' AND b.[checked_out_at] IS NOT NULL)";

    /** Ban dang don (vua thanh toan / giai phong) -> khach vao an ngay tai quay phai cho; null = khong co ban nao dang don. */
    public static String cleaningTablesNote(java.util.Collection<Integer> tableIds) throws SQLException {
        List<Integer> ids = tableIds == null ? List.of() : tableIds.stream().filter(java.util.Objects::nonNull).distinct().toList();
        if (ids.isEmpty()) return null;
        String in = String.join(",", java.util.Collections.nCopies(ids.size(), "?"));
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT [table_number], DATEDIFF(SECOND, SYSDATETIME(), [cleaning_until]) AS secs"
                     + " FROM [tables] WHERE [cleaning_until] > SYSDATETIME() AND [table_id] IN (" + in + ")")) {
            for (int i = 0; i < ids.size(); i++) ps.setInt(i + 1, ids.get(i));
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                return "Bàn " + rs.getString(1) + " đang dọn (còn khoảng " + Math.max(1, (rs.getInt(2) + 59) / 60)
                        + " phút). Chọn bàn khác, hoặc bấm \"Dọn xong\" trên sơ đồ nếu bàn đã dọn.";
            }
        }
    }

    public static String activeOverlapSql(String tableExpr) {
        int buf = bufferMinutes();
        return "EXISTS (SELECT 1 FROM [bookings] b"
                + " CROSS APPLY (SELECT CONVERT(DATE, ?) AS td) p"
                + " LEFT JOIN [time_slots] tsb ON tsb.[slot_id] = b.[slot_id]"
                + " WHERE b.[booking_date] BETWEEN DATEADD(DAY, -1, p.td) AND DATEADD(DAY, 1, p.td)"
                + " AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')" + NOT_LEFT_TABLE
                + " AND (b.[table_id] = " + tableExpr
                + " OR EXISTS (SELECT 1 FROM [booking_extra_tables] x WHERE x.[booking_id] = b.[booking_id] AND x.[table_id] = " + tableExpr + "))"
                + " AND (" + B_START_MIN + " + DATEDIFF(DAY, p.td, b.[booking_date]) * 1440) < ? + " + buf
                + " AND (" + B_END_MIN + " + DATEDIFF(DAY, p.td, b.[booking_date]) * 1440) + " + buf + " > ?)";
    }

    /** Phut tu 00:00 ngay bat dau; gio ket thuc qua nua dem -> cong them 1440 phut sang hom sau. */
    public static int[] windowMinutes(LocalTime start, LocalTime end) {
        int s = start.getHour() * 60 + start.getMinute();
        int e = end == null ? s + 120 : end.getHour() * 60 + end.getMinute();
        if (end != null && !end.isAfter(start)) e += 1440;
        return new int[]{s, e};
    }

    /** Khoang gio cua ca (dung khi chua biet gio den cu the). */
    static LocalTime[] slotWindow(Connection conn, int slotId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [start_time], [end_time] FROM [time_slots] WHERE [slot_id] = ?")) {
            ps.setInt(1, slotId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) return new LocalTime[]{getLocalTime(rs, "start_time"), getLocalTime(rs, "end_time")};
            }
        }
        return null;
    }

    /** Don cu (khong co gio den) -> coi nhu chiem ca khung gio. */
    void lockAndBookSlot(Connection conn, int tableId, int slotId, LocalDate bookingDate) throws SQLException {
        LocalTime[] w = slotWindow(conn, slotId);
        lockAndBookSlot(conn, tableId, slotId, bookingDate, w != null ? w[0] : null, w != null ? w[1] : null, 0);
    }

    /**
     * Giu ban cho mot don dang co (gop ban / tach ban / doi lich): lay gio den & gio ket thuc cua chinh don do,
     * bo qua chinh no khi kiem tra trung gio. Neu gio den nam ngoai ca moi -> dung gio bat dau ca.
     */
    void lockTableForBooking(Connection conn, int tableId, int slotId, LocalDate date, int bookingId) throws SQLException {
        LocalTime start = null, end = null;
        BigDecimal hours = new BigDecimal("2");
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [start_time], [end_time], [duration_hours] FROM [bookings] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    start = getLocalTime(rs, "start_time");
                    end = getLocalTime(rs, "end_time");
                    if (rs.getBigDecimal("duration_hours") != null) hours = rs.getBigDecimal("duration_hours");
                }
            }
        }
        LocalTime[] w = slotWindow(conn, slotId);
        if (w != null && w[0] != null && w[1] != null && start != null) {
            boolean inside = w[1].isAfter(w[0])
                    ? (!start.isBefore(w[0]) && start.isBefore(w[1]))
                    : (!start.isBefore(w[0]) || start.isBefore(w[1]));
            if (!inside) start = null;
        }
        if (start == null && w != null) {
            start = w[0];
            end = start != null ? start.plusMinutes(hours.multiply(new BigDecimal("60")).longValue()) : null;
        }
        lockAndBookSlot(conn, tableId, slotId, date, start, end, bookingId);
    }

    /**
     * Khoa ban cho khoang gio [start, end) trong ngay:
     *  - Ban bi Admin tam khoa (BLOCKED) trong ca -> tu choi.
     *  - Co don con hieu luc tren ban chong lan gio -> tu choi (bao ro don & gio).
     *  - Mot ban nhan nhieu don trong cung ca (vd. ca 24/7) mien la KHONG trung gio.
     * Dong [table_availability_slots] duoc khoa UPDLOCK/HOLDLOCK de 2 nguoi dat cung luc khong lot.
     */
    void lockAndBookSlot(Connection conn, int tableId, int slotId, LocalDate bookingDate,
                         LocalTime start, LocalTime end, int excludeBookingId) throws SQLException {
        lockAndBookSlot(conn, tableId, slotId, bookingDate, start, end, excludeBookingId, null);
    }

    void lockAndBookSlot(Connection conn, int tableId, int slotId, LocalDate bookingDate,
                         LocalTime start, LocalTime end, int excludeBookingId, Integer bookingUserId) throws SQLException {
        String lockSql = """
                SELECT [availability_id], [status], [hold_expires_at], [held_by_user_id]
                FROM [table_availability_slots] WITH (UPDLOCK, HOLDLOCK)
                WHERE [table_id] = ? AND [slot_id] = ? AND [booking_date] = ?
                """;
        Integer availId = null;
        String currentStatus = null;
        LocalDateTime holdExpires = null;
        Integer heldBy = null;
        try (PreparedStatement ps = conn.prepareStatement(lockSql)) {
            ps.setInt(1, tableId);
            ps.setInt(2, slotId);
            ps.setDate(3, Date.valueOf(bookingDate));
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    availId = rs.getInt("availability_id");
                    currentStatus = rs.getNString("status");
                    java.sql.Timestamp ts = rs.getTimestamp("hold_expires_at");
                    holdExpires = ts != null ? ts.toLocalDateTime() : null;
                    int hb = rs.getInt("held_by_user_id");
                    heldBy = rs.wasNull() ? null : hb;
                }
            }
        }
        if (BookingStatus.SLOT_BLOCKED.equalsIgnoreCase(currentStatus)) {
            throw new IllegalArgumentException("Bàn này đang tạm khóa ở khung giờ đã chọn.");
        }
        if (BookingStatus.SLOT_HOLD_TEMPORARY.equalsIgnoreCase(currentStatus)
                && holdExpires != null && holdExpires.isAfter(LocalDateTime.now())
                && (bookingUserId == null || heldBy == null || !heldBy.equals(bookingUserId))) {
            throw new IllegalArgumentException("Bàn này đang được khách khác giữ chỗ tạm thời, vui lòng chọn bàn khác hoặc thử lại sau.");
        }
        if (start != null) {
            int[] win = windowMinutes(start, end);
            int buf = bufferMinutes();
            String sql = """
                    SELECT TOP 1 b.[booking_code], COALESCE(b.[start_time], tsb.[start_time]) AS s, b.[end_time] AS e
                    FROM [bookings] b
                    CROSS APPLY (SELECT CONVERT(DATE, ?) AS td) p
                    LEFT JOIN [time_slots] tsb ON tsb.[slot_id] = b.[slot_id]
                    WHERE b.[booking_date] BETWEEN DATEADD(DAY, -1, p.td) AND DATEADD(DAY, 1, p.td)
                      AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')""" + NOT_LEFT_TABLE + """

                      AND b.[booking_id] <> ?
                      AND (b.[table_id] = ? OR EXISTS (SELECT 1 FROM [booking_extra_tables] x
                                                        WHERE x.[booking_id] = b.[booking_id] AND x.[table_id] = ?))
                      AND (""" + B_START_MIN + " + DATEDIFF(DAY, p.td, b.[booking_date]) * 1440) < ? + " + buf
                    + " AND (" + B_END_MIN + " + DATEDIFF(DAY, p.td, b.[booking_date]) * 1440) + " + buf + " > ?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setDate(1, Date.valueOf(bookingDate));
                ps.setInt(2, excludeBookingId);
                ps.setInt(3, tableId);
                ps.setInt(4, tableId);
                ps.setInt(5, win[1]);
                ps.setInt(6, win[0]);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        LocalTime s = getLocalTime(rs, "s");
                        LocalTime e = getLocalTime(rs, "e");
                        throw new IllegalArgumentException("Bàn này đã có đơn " + rs.getString("booking_code")
                                + (s != null ? " từ " + s.toString().substring(0, 5) + (e != null ? " đến " + e.toString().substring(0, 5) : "") : "")
                                + ", trùng giờ đã chọn"
                                + (buf > 0 ? " (cần " + buf + " phút dọn bàn giữa 2 lượt khách)" : "") + ". Vui lòng chọn giờ hoặc bàn khác.");
                    }
                }
            }
        } else if (BookingStatus.SLOT_BOOKED.equalsIgnoreCase(currentStatus)) {
            throw new IllegalArgumentException("Rất tiếc, bàn này vừa được đặt ở khung giờ đã chọn.");
        }
        if (availId != null) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [table_availability_slots] SET [status] = 'BOOKED', [hold_expires_at] = NULL, [held_by_user_id] = NULL WHERE [availability_id] = ?")) {
                ps.setInt(1, availId);
                ps.executeUpdate();
            }
        } else {
            String insSql = """
                    INSERT INTO [table_availability_slots] ([table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id])
                    VALUES (?, ?, ?, 'BOOKED', NULL, NULL)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(insSql)) {
                ps.setInt(1, tableId);
                ps.setInt(2, slotId);
                ps.setDate(3, Date.valueOf(bookingDate));
                ps.executeUpdate();
            }
        }
    }

    void releaseBookedSlot(Connection conn, int tableId, int slotId, LocalDate bookingDate) throws SQLException {
        String sql = """
                UPDATE [table_availability_slots]
                SET [status] = 'AVAILABLE', [hold_expires_at] = NULL, [held_by_user_id] = NULL
                WHERE [table_id] = ? AND [slot_id] = ? AND [booking_date] = ?
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, tableId);
            ps.setInt(2, slotId);
            ps.setDate(3, Date.valueOf(bookingDate));
            ps.executeUpdate();
        }
    }

    private BigDecimal getPaidTotalInTx(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT ISNULL(SUM([amount]), 0) FROM [booking_payments] WHERE [booking_id] = ? AND [payment_status] = 'PAID'")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getBigDecimal(1) : BigDecimal.ZERO;
            }
        }
    }

    String generateBookingCode(LocalDate date) {
        String datePart = date.format(DateTimeFormatter.ofPattern("yyyyMMdd"));
        int rand = ThreadLocalRandom.current().nextInt(1000, 9999);
        return "BK" + datePart + "-" + rand;
    }

    private static LocalTime optTime(ResultSet rs, String col) {
        try { return getLocalTime(rs, col); } catch (SQLException ex) { return null; }
    }

    private static LocalDateTime optDateTime(ResultSet rs, String col) {
        try { return getLocalDateTime(rs, col); } catch (SQLException ex) { return null; }
    }

    private static String optString(ResultSet rs, String col) {
        try { return rs.getString(col); } catch (SQLException ex) { return null; }
    }

    /**
     * Don chua xong cua 1 tai khoan (cho coc / da xac nhan / dang ngoi) - dung khi khoa tai khoan de admin chon giu hay huy.
     */
    public List<Integer> findOpenBookingIdsOfUser(int userId) throws SQLException {
        List<Integer> ids = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT [booking_id] FROM [bookings] WHERE [user_id] = ? AND [booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')"
                             + " ORDER BY [booking_date], [booking_id]")) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) ids.add(rs.getInt(1));
            }
        }
        return ids;
    }

    private static Booking mapBooking(ResultSet rs) throws SQLException {
        Booking b = new Booking();
        b.setBookingId(rs.getInt("booking_id"));
        b.setBookingCode(rs.getString("booking_code"));
        b.setUserId(rs.getInt("user_id"));
        b.setRestaurantId(rs.getInt("restaurant_id"));
        b.setTableId(rs.getInt("table_id"));
        b.setSlotId(rs.getInt("slot_id"));
        b.setBookingDate(getLocalDate(rs, "booking_date"));
        b.setGuestCount(rs.getInt("guest_count"));
        b.setDurationHours(getBigDecimalOrZero(rs, "duration_hours"));
        b.setBookerName(rs.getNString("booker_name"));
        b.setBookerPhone(rs.getString("booker_phone"));
        b.setPartnerName(rs.getNString("partner_name"));
        b.setSpecialNotes(rs.getNString("special_notes"));
        b.setBookingStatus(rs.getNString("booking_status"));
        b.setCreatedAt(getLocalDateTime(rs, "created_at"));
        b.setCustomerEmail(rs.getNString("customer_email"));
        b.setRestaurantName(rs.getNString("restaurant_name"));
        b.setRestaurantAddress(rs.getNString("restaurant_address"));
        b.setAreaName(rs.getNString("area_name"));
        b.setTableNumber(rs.getString("table_number"));
        b.setSlotName(rs.getNString("slot_name"));
        b.setSlotStartTime(getLocalTime(rs, "slot_start_time"));
        b.setSlotEndTime(getLocalTime(rs, "slot_end_time"));
        // Cac cot moi (co the chua ton tai neu CSDL chua nang cap) -> doc an toan
        b.setArrivalTime(optTime(rs, "start_time"));
        b.setPaymentDeadline(optDateTime(rs, "payment_deadline"));
        b.setBookingChannel(optString(rs, "booking_channel"));
        b.setCancelType(optString(rs, "cancel_type"));
        b.setCustomerAccountStatus(optString(rs, "customer_account_status"));
        b.setAccountFullName(optString(rs, "account_full_name"));
        b.setAccountPhone(optString(rs, "account_phone"));
        b.setCancelledAt(optDateTime(rs, "cancelled_at"));
        b.setCheckedInAt(optDateTime(rs, "checked_in_at"));
        b.setCheckedOutAt(optDateTime(rs, "checked_out_at"));
        b.setTotalAmount(getBigDecimalOrZero(rs, "total_amount"));
        b.setDepositAmount(getBigDecimalOrZero(rs, "deposit_amount"));
        b.setRemainingAmount(getBigDecimalOrZero(rs, "remaining_amount"));
        b.setTotalPaid(getBigDecimalOrZero(rs, "total_paid"));
        return b;
    }
}
