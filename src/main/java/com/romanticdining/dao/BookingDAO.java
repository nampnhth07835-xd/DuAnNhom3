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
    public int createMasterBooking(int userId,
                                   BookingDraft draft,
                                   String bookerName,
                                   String bookerPhone,
                                   String partnerName,
                                   String specialNotes,
                                   String couponCode) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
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
                            .add(getBigDecimalOrZero(rs, "slot_surcharge"));
                    depositPercent = getBigDecimalOrZero(rs, "deposit_percent");
                }
            }

            // 2. Lock & mark [table_availability_slots] as BOOKED (UPDLOCK + HOLDLOCK prevents double booking)
            lockAndBookSlot(conn, draft.getTableId(), draft.getSlotId(), draft.getBookingDate());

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
            BigDecimal discountAmount = couponDAO.consumeCouponInTransaction(conn, couponCode, subtotal);
            BigDecimal totalAmount = subtotal.subtract(discountAmount).max(BigDecimal.ZERO);
            BigDecimal depositAmount = totalAmount.multiply(depositPercent)
                    .divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP);
            BigDecimal remainingAmount = totalAmount.subtract(depositAmount).max(BigDecimal.ZERO);

            // 5. Insert master [bookings] record
            String bookingCode = generateBookingCode(draft.getBookingDate());
            int bookingId;
            String insBookingSql = """
                    INSERT INTO [bookings]
                        ([booking_code], [user_id], [restaurant_id], [table_id], [slot_id],
                         [booking_date], [guest_count], [duration_hours],
                         [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status])
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'PENDING')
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
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed creating master booking.");
                    bookingId = keys.getInt(1);
                }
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

            // 8. Auto-seed [event_prep_checklists] & initial [event_progress_logs] for Phase 6 operations
            List<String> checklistItems = new ArrayList<>();
            checklistItems.add("Xác nhận vị trí bàn & chuẩn bị ánh nến");
            if (decorRequestId != null) checklistItems.add("Hoàn tất trang trí chủ đề theo yêu cầu");
            if (cakeOrderId != null) checklistItems.add("Chuẩn bị bánh sự kiện & nến");
            if (giftOrderId != null) checklistItems.add("Chuẩn bị hoa tươi, quà tặng & thiệp");
            if (menuOrderId != null) checklistItems.add("Bếp xác nhận thực đơn / Combo & lưu ý dị ứng");
            if (surpriseExecutionId != null) checklistItems.add("Kiểm tra âm thanh, máy chiếu & kịch bản bất ngờ");

            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed]) VALUES (?, ?, 0)")) {
                for (String item : checklistItems) {
                    ps.setInt(1, bookingId);
                    ps.setNString(2, item);
                    ps.addBatch();
                }
                ps.executeBatch();
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'BOOKING_CREATED', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, "Khách hàng " + bookerName + " đã khởi tạo đơn đặt bàn " + bookingCode + ".");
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
        DBContext.executeInTransactionVoid(conn -> {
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

            boolean slotChanged = (oldTableId != newTableId) || (oldSlotId != newSlotId) || !oldDate.equals(newDate);
            if (slotChanged) {
                // Release old slot first
                releaseBookedSlot(conn, oldTableId, oldSlotId, oldDate);
                // Lock and book new slot
                lockAndBookSlot(conn, newTableId, newSlotId, newDate);
            }

            // Recompute table + slot surcharge
            BigDecimal newTableSurcharge;
            BigDecimal depositPercent;
            String feeSql = """
                    SELECT t.[surcharge], ts.[slot_surcharge], ISNULL(rp.[deposit_requirement_percent], 30.00) AS deposit_percent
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
                    newTableSurcharge = getBigDecimalOrZero(rs, "surcharge")
                            .add(getBigDecimalOrZero(rs, "slot_surcharge"));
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

            BigDecimal newTotal = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [total_amount] FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) newTotal = getBigDecimalOrZero(rs, "total_amount");
                }
            }
            BigDecimal newDeposit = newTotal.multiply(depositPercent).divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP);
            BigDecimal newRemaining = newTotal.subtract(paidTotal).max(BigDecimal.ZERO);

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
        });
    }

    /**
     * Atomically cancels a booking, releases table_availability_slots, calculates policy-based refund,
     * and creates a [booking_refunds] record.
     */
    public record CancellationResult(BigDecimal paidAmount, BigDecimal cancellationFee, BigDecimal refundAmount) {}

    public CancellationResult cancelBookingWithRefund(int bookingId, String reason, Integer actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String loadSql = """
                    SELECT b.[booking_status], b.[table_id], b.[slot_id], b.[booking_date], ts.[start_time],
                           ISNULL(rp.[cancellation_lead_hours], 24) AS lead_hours,
                           ISNULL(rp.[refund_percentage], 100.00) AS refund_pct
                    FROM [bookings] b
                    INNER JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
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
            if (paidAmount.compareTo(BigDecimal.ZERO) > 0) {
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
                    "UPDATE [bookings] SET [booking_status] = 'CANCELLED' WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                ps.executeUpdate();
            }

            // 2. Release booked table slot back to AVAILABLE
            releaseBookedSlot(conn, tableId, slotId, bookingDate);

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
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [bookings] SET [booking_status] = ? WHERE [booking_id] = ?")) {
                ps.setNString(1, newStatus);
                ps.setInt(2, bookingId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, ?, ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, "STATUS_" + newStatus);
                ps.setNString(3, "Nhân sự #" + actorStaffId + " cập nhật trạng thái đơn sang " + newStatus);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE_STATUS", "bookings", bookingId,
                    "Cập nhật trạng thái booking #" + bookingId + " -> " + newStatus);
        });
    }

    // ---------- Read Queries ----------

    public List<Booking> findBookings(Integer userId, String keyword, String status, LocalDate bookingDate)
            throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT b.*, u.[email] AS customer_email,
                       r.[restaurant_name], r.[address] AS restaurant_address,
                       ra.[area_name], t.[table_number],
                       ts.[slot_name], ts.[start_time], ts.[end_time],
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
                INNER JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                LEFT JOIN [booking_bill_summaries] bs ON b.[booking_id] = bs.[booking_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (userId != null) {
            sql.append(" AND b.[user_id] = ? ");
            params.add(userId);
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (b.[booking_code] LIKE ? OR b.[booker_name] LIKE ? OR b.[booker_phone] LIKE ? OR r.[restaurant_name] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw); params.add(kw);
        }
        if (status != null && !status.isBlank()) {
            sql.append(" AND b.[booking_status] = ? ");
            params.add(status.trim());
        }
        if (bookingDate != null) {
            sql.append(" AND b.[booking_date] = ? ");
            params.add(Date.valueOf(bookingDate));
        }
        sql.append(" ORDER BY b.[created_at] DESC, b.[booking_id] DESC");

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

    public Booking findBookingById(int bookingId) throws SQLException {
        String sql = """
                SELECT b.*, u.[email] AS customer_email,
                       r.[restaurant_name], r.[address] AS restaurant_address,
                       ra.[area_name], t.[table_number],
                       ts.[slot_name], ts.[start_time], ts.[end_time],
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
                INNER JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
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
    public Map<String, Object> findLinkedServicesSummary(int bookingId) throws SQLException {
        Map<String, Object> summary = new LinkedHashMap<>();
        BookingServiceLink link = findServiceLinkByBookingId(bookingId);
        if (link == null) return summary;

        try (Connection conn = DBContext.getConnection()) {
            if (link.getDecorRequestId() != null) {
                String sql = """
                        SELECT r.*, ISNULL(t.[theme_name], N'Thiết kế riêng') AS theme_name
                        FROM [booking_decor_requests] r
                        LEFT JOIN [romantic_themes] t ON r.[theme_id] = t.[theme_id]
                        WHERE r.[decor_request_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, link.getDecorRequestId());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            Map<String, Object> m = new LinkedHashMap<>();
                            m.put("themeName", rs.getNString("theme_name"));
                            m.put("colorTone", rs.getNString("color_tone"));
                            m.put("tableStyle", rs.getNString("table_style"));
                            m.put("customText", rs.getNString("custom_text_content"));
                            m.put("keepSecret", rs.getBoolean("keep_secret"));
                            m.put("setupDeadline", getLocalTime(rs, "setup_deadline_time"));
                            m.put("proofUrl", rs.getNString("custom_design_proof_url"));
                            m.put("status", rs.getNString("status"));
                            summary.put("decor", m);
                        }
                    }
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
                            m.put("size", rs.getNString("size"));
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

    // ---------- Internal Transaction Helpers ----------

    private void lockAndBookSlot(Connection conn, int tableId, int slotId, LocalDate bookingDate) throws SQLException {
        String lockSql = """
                SELECT [availability_id], [status]
                FROM [table_availability_slots] WITH (UPDLOCK, HOLDLOCK)
                WHERE [table_id] = ? AND [slot_id] = ? AND [booking_date] = ?
                """;
        Integer availId = null;
        String currentStatus = null;
        try (PreparedStatement ps = conn.prepareStatement(lockSql)) {
            ps.setInt(1, tableId);
            ps.setInt(2, slotId);
            ps.setDate(3, Date.valueOf(bookingDate));
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    availId = rs.getInt("availability_id");
                    currentStatus = rs.getNString("status");
                }
            }
        }
        if (availId != null) {
            if (BookingStatus.SLOT_BOOKED.equalsIgnoreCase(currentStatus)
                    || BookingStatus.SLOT_BLOCKED.equalsIgnoreCase(currentStatus)) {
                throw new IllegalArgumentException("Rất tiếc, bàn này vừa được đặt hoặc tạm khóa ở khung giờ đã chọn.");
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [table_availability_slots] SET [status] = 'BOOKED', [hold_expires_at] = NULL WHERE [availability_id] = ?")) {
                ps.setInt(1, availId);
                ps.executeUpdate();
            }
        } else {
            String insSql = """
                    INSERT INTO [table_availability_slots] ([table_id], [slot_id], [booking_date], [status], [hold_expires_at])
                    VALUES (?, ?, ?, 'BOOKED', NULL)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(insSql)) {
                ps.setInt(1, tableId);
                ps.setInt(2, slotId);
                ps.setDate(3, Date.valueOf(bookingDate));
                ps.executeUpdate();
            }
        }
    }

    private void releaseBookedSlot(Connection conn, int tableId, int slotId, LocalDate bookingDate) throws SQLException {
        String sql = """
                UPDATE [table_availability_slots]
                SET [status] = 'AVAILABLE', [hold_expires_at] = NULL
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

    private String generateBookingCode(LocalDate date) {
        String datePart = date.format(DateTimeFormatter.ofPattern("yyyyMMdd"));
        int rand = ThreadLocalRandom.current().nextInt(1000, 9999);
        return "BK" + datePart + "-" + rand;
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
        b.setSlotStartTime(getLocalTime(rs, "start_time"));
        b.setSlotEndTime(getLocalTime(rs, "end_time"));
        b.setTotalAmount(getBigDecimalOrZero(rs, "total_amount"));
        b.setDepositAmount(getBigDecimalOrZero(rs, "deposit_amount"));
        b.setRemainingAmount(getBigDecimalOrZero(rs, "remaining_amount"));
        b.setTotalPaid(getBigDecimalOrZero(rs, "total_paid"));
        return b;
    }
}
