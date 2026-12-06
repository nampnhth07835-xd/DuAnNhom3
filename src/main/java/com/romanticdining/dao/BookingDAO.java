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
                                LocalDateTime paymentDeadline, String initialStatus) {
        public static CreateOptions legacy() {
            return new CreateOptions("ONLINE", true, null, BookingStatus.PENDING);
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
            if (draft.getArrivalTime() != null) {
                BigDecimal hrs = draft.getDurationHours() != null ? draft.getDurationHours() : new BigDecimal("2");
                lockAndBookSlot(conn, draft.getTableId(), draft.getSlotId(), draft.getBookingDate(), draft.getArrivalTime(),
                        draft.getArrivalTime().plusMinutes(hrs.multiply(new BigDecimal("60")).longValue()), 0);
            } else {
                lockAndBookSlot(conn, draft.getTableId(), draft.getSlotId(), draft.getBookingDate());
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
            BigDecimal discountAmount = couponDAO.consumeCouponInTransaction(conn, couponCode, subtotal, userId);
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
            BigDecimal depositPercent;
            String feeSql = """
                    SELECT t.[surcharge], t.[capacity], t.[table_number], ts.[slot_surcharge], ISNULL(rp.[deposit_requirement_percent], 30.00) AS deposit_percent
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
                    int capacity = rs.getInt("capacity");
                    if (capacity > 0 && newGuestCount > capacity) {
                        throw new IllegalArgumentException("Bàn " + rs.getString("table_number") + " chỉ ngồi được tối đa "
                                + capacity + " người. Vui lòng chọn bàn lớn hơn.");
                    }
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
            // Doi ca: gio den cu khong con nam trong ca moi -> dat gio den = dau ca moi
            if (oldSlotId != newSlotId) {
                try (PreparedStatement ps = conn.prepareStatement("""
                        UPDATE b SET b.[start_time] = ts.[start_time],
                                     b.[end_time] = DATEADD(MINUTE, CAST(ISNULL(b.[duration_hours], 2) * 60 AS INT), ts.[start_time])
                        FROM [bookings] b INNER JOIN [time_slots] ts ON ts.[slot_id] = b.[slot_id]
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
            BigDecimal newDeposit = oldDeposit.signum() > 0
                    ? newTotal.multiply(depositPercent).divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP)
                    : BigDecimal.ZERO;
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
                            m.put("decorRequestId", rs.getInt("decor_request_id"));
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
                        "UPDATE [bookings] SET [booking_status] = 'CANCELLED' WHERE [booking_id] = ? AND [booking_status] = 'PENDING'")) {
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
            if (Boolean.TRUE.equals(done)) count++;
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
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [user_id], [booking_status] FROM [bookings] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn.");
                    userId = rs.getInt("user_id");
                    status = rs.getNString("booking_status");
                }
            }
            if (BookingStatus.CANCELLED.equalsIgnoreCase(status) || BookingStatus.COMPLETED.equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("Đơn đã kết thúc, không thể áp mã giảm giá.");
            }
            BigDecimal subtotal;
            BigDecimal currentDiscount;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT ([table_surcharge] + [decor_cost] + [cake_cost] + [gift_cost] + [menu_cost] + [photography_cost]) AS subtotal,
                           [discount_amount]
                    FROM [booking_bill_summaries] WHERE [booking_id] = ?
                    """)) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Đơn chưa có hóa đơn.");
                    subtotal = getBigDecimalOrZero(rs, "subtotal");
                    currentDiscount = getBigDecimalOrZero(rs, "discount_amount");
                }
            }
            if (currentDiscount.signum() > 0) {
                throw new IllegalArgumentException("Đơn này đã được áp mã giảm giá trước đó.");
            }
            BigDecimal discount = couponDAO.consumeCouponInTransaction(conn, code, subtotal, userId);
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
            if (actorStaffId != null) {
                logStaffAudit(conn, actorStaffId, "APPLY_COUPON", "bookings", bookingId,
                        "Áp mã " + code.trim().toUpperCase() + " giảm " + discount + "đ cho đơn #" + bookingId);
            }
            return discount;
        });
    }

    /**
     * "Len het dich vu" cho khach: danh dau hoan thanh moi hang muc chuan bi (trang tri, banh, qua, bat ngo...)
     * va chuyen tat ca mon trong thuc don cua don sang SERVED (da len mon).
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
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE d SET d.[prep_status] = 'SERVED'
                    FROM [booking_menu_item_details] d
                    INNER JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                    WHERE l.[booking_id] = ? AND d.[prep_status] <> 'SERVED'
                    """)) {
                ps.setInt(1, bookingId);
                ps.executeUpdate();
            }
            EventOperationsDAO.approvePendingDecor(conn, bookingId);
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

    /** So hang muc chuan bi (checklist) chua hoan thanh; onlyDecor = chi tinh hang muc trang tri. */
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
     * Sau khi khach thanh toan du: neu moi hang muc dich vu da xong -> chuyen don sang COMPLETED.
     * @return true neu da hoan tat; false neu con dich vu dang lam (can uu tien xu ly)
     */
    public boolean completeIfFullyPaidAndServed(int bookingId, int actorStaffId) throws SQLException {
        Booking b = findBookingById(bookingId);
        if (b == null || b.getRemainingAmount().signum() > 0) return false;
        if (countIncompleteChecklist(bookingId, false) > 0) return false;
        if (BookingStatus.ARRIVED.equalsIgnoreCase(b.getBookingStatus())) {
            updateBookingStatus(bookingId, BookingStatus.COMPLETED, actorStaffId);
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
    // Phut trong ngay cua gio bat dau / ket thuc cua don b (tsb = ca cua don). Don qua nua dem -> ket thuc 24:00.
    // Don cu chua co gio ket thuc -> mac dinh ngoi 2 tieng.
    public static final String B_START_MIN =
            "(DATEPART(HOUR, COALESCE(b.[start_time], tsb.[start_time])) * 60 + DATEPART(MINUTE, COALESCE(b.[start_time], tsb.[start_time])))";
    public static final String B_END_MIN =
            "(CASE WHEN b.[end_time] IS NULL THEN " + B_START_MIN + " + 120"
            + " WHEN b.[end_time] <= COALESCE(b.[start_time], tsb.[start_time]) THEN 1440"
            + " ELSE DATEPART(HOUR, b.[end_time]) * 60 + DATEPART(MINUTE, b.[end_time]) END)";

    /**
     * Dieu kien SQL: co don CON HIEU LUC (cho / da xac nhan / dang ngoi) dung ban {@code tableExpr}
     * (ban chinh hoac ban gop) trong ngay va chong lan khoang gio [batDau, ketThuc).
     * Tham so theo thu tu: ngay, phutKetThucMoi, phutBatDauMoi. Don da hoan tat / da huy KHONG giu ban.
     */
    public static String activeOverlapSql(String tableExpr) {
        return "EXISTS (SELECT 1 FROM [bookings] b LEFT JOIN [time_slots] tsb ON tsb.[slot_id] = b.[slot_id]"
                + " WHERE b.[booking_date] = ? AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')"
                + " AND (b.[table_id] = " + tableExpr
                + " OR EXISTS (SELECT 1 FROM [booking_extra_tables] x WHERE x.[booking_id] = b.[booking_id] AND x.[table_id] = " + tableExpr + "))"
                + " AND " + B_START_MIN + " < ? AND " + B_END_MIN + " > ?)";
    }

    /** Phut trong ngay; gio ket thuc qua nua dem / truoc gio bat dau -> 1440 (het ngay). */
    public static int[] windowMinutes(LocalTime start, LocalTime end) {
        int s = start.getHour() * 60 + start.getMinute();
        int e = end == null ? s + 120 : end.getHour() * 60 + end.getMinute();
        if (end != null && !end.isAfter(start)) e = 1440;
        return new int[]{s, Math.min(e, 1440)};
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
        if (BookingStatus.SLOT_BLOCKED.equalsIgnoreCase(currentStatus)) {
            throw new IllegalArgumentException("Bàn này đang tạm khóa ở khung giờ đã chọn.");
        }
        if (start != null) {
            int[] win = windowMinutes(start, end);
            String sql = """
                    SELECT TOP 1 b.[booking_code], COALESCE(b.[start_time], tsb.[start_time]) AS s, b.[end_time] AS e
                    FROM [bookings] b
                    LEFT JOIN [time_slots] tsb ON tsb.[slot_id] = b.[slot_id]
                    WHERE b.[booking_date] = ? AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                      AND b.[booking_id] <> ?
                      AND (b.[table_id] = ? OR EXISTS (SELECT 1 FROM [booking_extra_tables] x
                                                        WHERE x.[booking_id] = b.[booking_id] AND x.[table_id] = ?))
                      AND """ + " " + B_START_MIN + " < ? AND " + B_END_MIN + " > ?";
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
                                + ", trùng giờ đã chọn. Vui lòng chọn giờ hoặc bàn khác.");
                    }
                }
            }
        } else if (BookingStatus.SLOT_BOOKED.equalsIgnoreCase(currentStatus)) {
            throw new IllegalArgumentException("Rất tiếc, bàn này vừa được đặt ở khung giờ đã chọn.");
        }
        if (availId != null) {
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

    void releaseBookedSlot(Connection conn, int tableId, int slotId, LocalDate bookingDate) throws SQLException {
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
        b.setTotalAmount(getBigDecimalOrZero(rs, "total_amount"));
        b.setDepositAmount(getBigDecimalOrZero(rs, "deposit_amount"));
        b.setRemainingAmount(getBigDecimalOrZero(rs, "remaining_amount"));
        b.setTotalPaid(getBigDecimalOrZero(rs, "total_paid"));
        return b;
    }
}
