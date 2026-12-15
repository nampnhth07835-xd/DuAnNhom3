package com.romanticdining.service;

import com.romanticdining.constant.BookingStatus;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.PaymentRefundDAO;
import com.romanticdining.dao.UserDAO;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.entity.User;
import com.romanticdining.util.PasswordUtil;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingBillSummary;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.BookingPayment;
import com.romanticdining.entity.BookingRefund;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.UUID;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Core Master Booking Service enforcing validation, ownership/IDOR security,
 * lifecycle transitions, atomic rescheduling, and policy-based cancellation/refunds.
 */
public class BookingService {

    private static final Set<String> VALID_LIFECYCLE = Set.of(
            BookingStatus.PENDING,
            BookingStatus.CONFIRMED,
            BookingStatus.ARRIVED,
            BookingStatus.COMPLETED,
            BookingStatus.CANCELLED
    );

    private final BookingDAO bookingDAO = new BookingDAO();
    private final PaymentRefundDAO paymentRefundDAO = new PaymentRefundDAO();
    private final UserDAO userDAO = new UserDAO();

    /** Thoi gian cho chuyen khoan tien coc truoc khi he thong tu huy don (phut). */
    /** Thoi han chuyen khoan coc (phut) - Admin chinh tai Quan ly tham so. */
    public static int depositPaymentMinutes() { return com.romanticdining.dao.SystemParameterDAO.getInt("deposit_payment_minutes", 10); }
    /** So ngay toi da duoc dat truoc - Admin chinh tai Quan ly tham so. */
    public static int maxAdvanceDays() { return com.romanticdining.dao.SystemParameterDAO.getInt("max_advance_days", 10); }
    /** Thoi luong ngoi mac dinh khi dat tai quay (gio). */
    public static int defaultStayHours() { return com.romanticdining.dao.SystemParameterDAO.getInt("default_stay_hours", 2); }
    /** Thoi luong dung bua toi da (gio) - Admin chinh tai Quan ly tham so. */
    /** Qua gio hen bao nhieu phut ma khach chua den thi tinh khong den (no-show). */
    public static int noShowMinutes() {
        return Math.max(15, Math.min(720, com.romanticdining.dao.SystemParameterDAO.getInt("no_show_minutes", 60)));
    }

    /** Khach duoc check-in som toi da bao nhieu phut truoc gio hen (Admin > Tham so). */
    public static int checkinEarlyMinutes() {
        return Math.max(0, Math.min(240, com.romanticdining.dao.SystemParameterDAO.getInt("checkin_early_minutes", 15)));
    }

    /** Bo phu phi ngoi them gio: toan bo thoi luong hop le deu khong thu phu phi gio. */
    public static int freeStayHours() { return maxStayHours(); }

    /** Bo phu phi ngoi them gio -> luon 0. */
    public static int extraHourFee() { return 0; }

    /** Khong con tinh phu phi ngoi qua gio. */
    public static boolean isOvertime(BigDecimal hours) { return false; }

    /** Bo phu phi ngoi qua gio -> luon 0. */
    public static BigDecimal overtimeFee(BigDecimal hours) { return BigDecimal.ZERO; }

    /** Khong tinh phi ngoi qua gio. */
    public static int overtimeGraceMinutes() { return 0; }

    /** Bo phu phi ngoi qua gio -> luon 0. */
    public static BigDecimal stayOvertimeExtra(BigDecimal bookedHours, long stayedMinutes) { return BigDecimal.ZERO; }

    public static int maxStayHours() { return Math.max(1, com.romanticdining.dao.SystemParameterDAO.getInt("max_stay_hours", 4)); }
    /** Khach dat online phai dat truoc gio den it nhat bao nhieu phut - Admin chinh tai Tham so he thong. */
    public static int minLeadMinutes() {
        return Math.max(0, Math.min(1440, com.romanticdining.dao.SystemParameterDAO.getInt("min_lead_minutes", 30)));
    }

    /** Gio den som nhat khach dat online duoc (lam tron len moc 5 phut). */
    public static LocalDateTime earliestOnlineArrival() {
        return earliestArrival(minLeadMinutes());
    }

    /** Gio den som nhat = bay gio + leadMinutes (lam tron len moc 5 phut). */
    public static LocalDateTime earliestArrival(int leadMinutes) {
        LocalDateTime t = LocalDateTime.now().withSecond(0).withNano(0).plusMinutes(Math.max(1, leadMinutes));
        int mod = t.getMinute() % 5;
        return mod == 0 ? t : t.plusMinutes(5 - mod);
    }

    // ---- Thoi gian dat truoc theo dich vu (Tham so he thong) ----
    public static int decorLeadHours() { return Math.max(0, Math.min(72, com.romanticdining.dao.SystemParameterDAO.getInt("decor_lead_hours", 3))); }
    public static int cakeCustomLeadHours() { return Math.max(0, Math.min(168, com.romanticdining.dao.SystemParameterDAO.getInt("cake_custom_lead_hours", 24))); }
    public static int cakeModifyLeadHours() { return Math.max(0, Math.min(72, com.romanticdining.dao.SystemParameterDAO.getInt("cake_modify_lead_hours", 6))); }
    public static int giftModifyLeadHours() { return Math.max(0, Math.min(72, com.romanticdining.dao.SystemParameterDAO.getInt("gift_modify_lead_hours", 3))); }

    /**
     * Thoi gian dat truoc toi thieu cua 1 don (phut) = lau nhat trong: quy dinh chung (min_lead_minutes),
     * trang tri (decor_lead_hours), banh thiet ke rieng / banh co chinh sua, hoa qua co chinh sua.
     * @param reason dich vu quyet dinh muc nay (null = chi theo quy dinh chung)
     */
    public record LeadRequirement(int minutes, String reason) {
        public String label() { return leadLabel(minutes); }
    }

    public static LeadRequirement leadRequirement(BookingDraft d) {
        return leadRequirement(d, minLeadMinutes());
    }

    /** @param baseMinutes moc chung (0 = Quan ly dat ho cho khach dang tren duong toi, chi tinh thoi gian chuan bi dich vu) */
    public static LeadRequirement leadRequirement(BookingDraft d, int baseMinutes) {
        int best = Math.max(0, baseMinutes);
        String reason = null;
        if (d != null) {
            if (d.hasDecorSelection() && decorLeadHours() * 60 > best) {
                best = decorLeadHours() * 60;
                reason = "Đơn có trang trí";
            }
            int cake = d.isCustomDesignCake() ? cakeCustomLeadHours() * 60 : (d.isModifiedCake() ? cakeModifyLeadHours() * 60 : 0);
            if (cake > best) {
                best = cake;
                reason = d.isCustomDesignCake() ? "Bánh thiết kế riêng" : "Bánh có chỉnh sửa (cỡ / vị / màu kem / yêu cầu riêng)";
            }
            if (d.isModifiedGift() && giftModifyLeadHours() * 60 > best) {
                best = giftModifyLeadHours() * 60;
                reason = "Hoa / quà có chỉnh sửa (cỡ / tông màu / yêu cầu riêng)";
            }
        }
        return new LeadRequirement(best, reason);
    }

    /** 30 -> "30 phút", 180 -> "3 giờ", 90 -> "1 giờ 30 phút". */
    public static String leadLabel(int minutes) {
        if (minutes < 60) return minutes + " phút";
        return (minutes / 60) + " giờ" + (minutes % 60 > 0 ? " " + (minutes % 60) + " phút" : "");
    }

    /** Loi neu gio den qua som so voi thoi gian dat truoc toi thieu; null neu hop le. */
    public static String onlineArrivalError(LocalDate date, LocalTime arrival) {
        return onlineArrivalError(date, arrival, 0);
    }

    public static String onlineArrivalError(LocalDate date, LocalTime arrival, int graceMinutes) {
        return arrivalLeadError(date, arrival, graceMinutes, new LeadRequirement(minLeadMinutes(), null));
    }

    /** Nhu onlineArrivalError nhung tinh ca thoi gian chuan bi cac dich vu trong don (trang tri, banh, qua). */
    public static String draftArrivalError(BookingDraft draft, int graceMinutes) {
        if (draft == null) return null;
        return arrivalLeadError(draft.getBookingDate(), draft.getArrivalTime(), graceMinutes, leadRequirement(draft));
    }

    public static String arrivalLeadError(LocalDate date, LocalTime arrival, int graceMinutes, LeadRequirement req) {
        if (date == null || arrival == null) return null;
        LocalDateTime at = LocalDateTime.of(date, arrival);
        LocalDateTime now = LocalDateTime.now();
        int lead = Math.max(0, req.minutes() - Math.max(0, graceMinutes));
        if (lead > 0 ? at.isBefore(now.withSecond(0).withNano(0).plusMinutes(lead)) : !at.isAfter(now)) {
            LocalDateTime e = earliestArrival(req.minutes());
            String when = e.toLocalTime().toString() + (e.toLocalDate().equals(LocalDate.now()) ? " hôm nay"
                    : " ngày " + e.toLocalDate().format(java.time.format.DateTimeFormatter.ofPattern("dd/MM")));
            if (lead <= 0) return "Giờ đến phải sau thời điểm hiện tại (sớm nhất " + when + ").";
            // Bao dung so phut cai dat (phan cho du graceMinutes chi de khong chan oan luc dang dien form)
            return req.reason() != null
                    ? req.reason() + " cần đặt trước giờ đến ít nhất " + req.label() + " để nhà hàng kịp chuẩn bị. "
                      + "Giờ đến sớm nhất có thể chọn là " + when + " (hoặc bỏ / giữ nguyên mẫu dịch vụ đó)."
                    : "Vui lòng đặt trước ít nhất " + req.label() + ". Giờ đến sớm nhất có thể chọn là " + when + ".";
        }
        return null;
    }

    private static void validateDuration(BigDecimal hours) {
        if (hours != null && hours.compareTo(BigDecimal.valueOf(maxStayHours())) > 0) {
            throw new BusinessException("Thời gian dùng bữa tối đa " + maxStayHours() + " giờ. Vui lòng chọn thời lượng ngắn hơn.");
        }
    }

    public record OnlineBookingResult(int bookingId, boolean depositRequired) {}

    public record BookingDetailBundle(
            Booking booking,
            BookingBillSummary bill,
            Map<String, Object> linkedServices,
            List<BookingPayment> payments,
            List<BookingRefund> refunds
    ) {}

    public int createMasterBooking(int userId,
                                   BookingDraft draft,
                                   String bookerName,
                                   String bookerPhone,
                                   String partnerName,
                                   String specialNotes,
                                   String couponCode) throws SQLException {
        if (draft == null || draft.getRestaurantId() == null || draft.getTableId() == null
                || draft.getSlotId() == null || draft.getBookingDate() == null) {
            throw new BusinessException("Vui lòng chọn đầy đủ Nhà hàng, Ngày hẹn, Khung giờ và Bàn ăn.");
        }
        if (draft.getBookingDate().isBefore(LocalDate.now())) {
            throw new BusinessException("Ngày đặt bàn phải từ hôm nay trở đi.");
        }
        if (draft.getBookingDate().isAfter(LocalDate.now().plusDays(maxAdvanceDays()))) {
            throw new BusinessException("Chỉ được đặt bàn trước tối đa " + maxAdvanceDays() + " ngày kể từ hôm nay.");
        }
        RestaurantSpaceService.requireGuestRange(draft.getGuestCount());
        if (ValidationUtil.isBlank(bookerName) || bookerName.trim().length() < 2) {
            throw new BusinessException("Vui lòng nhập họ tên người đặt bàn.");
        }
        if (!ValidationUtil.isValidPhone(bookerPhone)) {
            throw new BusinessException("Số điện thoại liên hệ không hợp lệ (VD: 0901234567).");
        }
        if (draft.getDurationHours() == null || draft.getDurationHours().compareTo(new BigDecimal("0.5")) < 0) {
            draft.setDurationHours(new BigDecimal("2.0"));
        }
        validateDuration(draft.getDurationHours());

        try {
            return bookingDAO.createMasterBooking(
                    userId,
                    draft,
                    bookerName.trim(),
                    bookerPhone.trim(),
                    ValidationUtil.trimOrNull(partnerName),
                    ValidationUtil.trimOrNull(specialNotes),
                    ValidationUtil.trimOrNull(couponCode)
            );
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    public List<Booking> findCustomerBookings(int userId, String keyword, String status) throws SQLException {
        return bookingDAO.findBookings(userId, keyword, status, null);
    }

    public List<Booking> findAllAdminBookings(String keyword, String status, LocalDate bookingDate) throws SQLException {
        return bookingDAO.findBookings(null, keyword, status, bookingDate);
    }

    public List<Booking> findAllAdminBookings(String keyword, String status, LocalDate bookingDate, String channel)
            throws SQLException {
        return bookingDAO.findBookings(null, keyword, status, bookingDate, channel);
    }

    /** Don theo khoang ngay hen + kenh + trang thai (bang "don trong ky" o trang Thong ke). */
    public List<Booking> findAdminBookingsInRange(LocalDate from, LocalDate to, String channel, String status)
            throws SQLException {
        return bookingDAO.findBookings(null, null, status, null, channel, from, to);
    }

    /**
     * Loads full booking details with strict ownership check (prevents IDOR across customers).
     */
    public BookingDetailBundle getBookingDetail(int bookingId, Integer requestingCustomerId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) {
            throw new BusinessException("Không tìm thấy đơn đặt bàn #" + bookingId);
        }
        if (requestingCustomerId != null && booking.getUserId() != requestingCustomerId) {
            throw new BusinessException("Bạn không có quyền xem đơn đặt bàn này.");
        }
        return new BookingDetailBundle(
                booking,
                bookingDAO.findBillByBookingId(bookingId),
                bookingDAO.findLinkedServicesSummary(bookingId),
                paymentRefundDAO.findPaymentsByBookingId(bookingId),
                paymentRefundDAO.findRefundsByBookingId(bookingId)
        );
    }

    /** @return tien coc khach con phai chuyen them sau khi doi (0 neu du) */
    public BigDecimal rescheduleBooking(int bookingId, Integer requestingCustomerId,
                                  LocalDate newDate, int newSlotId, int newTableId, int newGuestCount,
                                  Integer actorStaffId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        if (requestingCustomerId != null && booking.getUserId() != requestingCustomerId) {
            throw new BusinessException("Bạn không có quyền thay đổi đơn đặt bàn này.");
        }
        if (newDate == null || newDate.isBefore(LocalDate.now())) {
            throw new BusinessException("Ngày hẹn mới phải từ hôm nay trở đi.");
        }
        if (newDate.isAfter(LocalDate.now().plusDays(maxAdvanceDays()))) {
            throw new BusinessException("Chỉ được dời lịch trong vòng " + maxAdvanceDays() + " ngày kể từ hôm nay.");
        }
        RestaurantSpaceService.requireGuestRange(newGuestCount);
        BigDecimal depositDue;
        try {
            // (khach) doi sang lua chon can coc nhieu hon so da tra -> tra ve so con thieu
            depositDue = bookingDAO.rescheduleBooking(bookingId, newDate, newSlotId, newTableId, newGuestCount, actorStaffId,
                    requestingCustomerId != null);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        // Email bao lich moi (gio / ban) cho khach - gui nen
        CustomerEmailService.bookingRescheduled(booking, bookingId,
                requestingCustomerId != null ? "Bạn (khách hàng)" : "Nhà hàng L'Amour Dining");
        return depositDue;
    }

    public BookingDAO.CancellationResult cancelBooking(int bookingId, Integer requestingCustomerId,
                                                       String reason, Integer actorStaffId) throws SQLException {
        return cancelBooking(bookingId, requestingCustomerId, reason, actorStaffId, false);
    }

    /** @param restaurantFault quan ly chon "Nha hang huy": hoan 100% cho khach, khong ap phi huy muon. */
    public BookingDAO.CancellationResult cancelBooking(int bookingId, Integer requestingCustomerId, String reason,
                                                       Integer actorStaffId, boolean restaurantFault) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        if (requestingCustomerId != null && booking.getUserId() != requestingCustomerId) {
            throw new BusinessException("Bạn không có quyền hủy đơn đặt bàn này.");
        }
        String why = ValidationUtil.isBlank(reason) ? "Khách hàng yêu cầu hủy đặt bàn" : reason.trim();
        if (restaurantFault && requestingCustomerId == null) why = "[Nhà hàng hủy - hoàn 100%] " + why;
        BookingDAO.CancellationResult res;
        try {
            res = bookingDAO.cancelBookingWithRefund(bookingId, why, actorStaffId, restaurantFault && requestingCustomerId == null);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        // Bao huy qua email cho khach (ca khi khach tu huy lan nha hang huy); loi SMTP khong lam hong viec huy
        try {
            new ScheduledReportEmailService().sendBookingCancellationEmail(booking, why,
                    requestingCustomerId != null ? "Bạn (khách hàng)" : "Nhà hàng L'Amour Dining",
                    res.paidAmount(), res.refundAmount(), res.cancellationFee());
        } catch (Exception ignored) {
            // khong gui duoc email van giu ket qua huy
        }
        return res;
    }

    public void updateBookingStatusByStaff(int bookingId, String newStatus, int actorStaffId) throws SQLException {
        updateBookingStatusByStaff(bookingId, newStatus, actorStaffId, null);
    }

    /**
     * Chuyen trang thai don theo dung vong doi: PENDING -> CONFIRMED -> ARRIVED -> COMPLETED.
     *  - Khong duoc xac nhan tay don dang cho chuyen khoan coc (phai thanh toan coc).
     *  - Check-in (ARRIVED) chi trong ngay hen; don dat online phai nhap dung SDT khach de xac nhan.
     *  - Hoan tat (COMPLETED) chi khi khach da check-in va da thanh toan du.
     */
    public void updateBookingStatusByStaff(int bookingId, String newStatus, int actorStaffId, String confirmPhone)
            throws SQLException {
        updateBookingStatusByStaff(bookingId, newStatus, actorStaffId, confirmPhone, null);
    }

    /**
     * Nhu tren; khi check-in (ARRIVED) co the doi sang ban trong khac: targetTableId khac ban da dat
     * -> tra ban cu, giu ban moi, tinh lai phu phi ban trong cung 1 transaction (BookingDAO.checkInToNewTable).
     */
    public void updateBookingStatusByStaff(int bookingId, String newStatus, int actorStaffId, String confirmPhone,
                                           Integer targetTableId) throws SQLException {
        updateBookingStatusByStaff(bookingId, newStatus, actorStaffId, confirmPhone, targetTableId, false);
    }

    /**
     * @param allowEarly xep ban tu hang cho uu tien: khach da co mat va ban trong -> cho vao ban som hon gio hen
     *                   (khong ap gioi han check-in som). Ban van phai trong (khong co khach dang ngoi).
     */
    public void updateBookingStatusByStaff(int bookingId, String newStatus, int actorStaffId, String confirmPhone,
                                           Integer targetTableId, boolean allowEarly) throws SQLException {
        updateBookingStatusByStaff(bookingId, newStatus, actorStaffId, confirmPhone, targetTableId, allowEarly, null);
    }

    /** @param leftAt (Hoan tat) gio khach thuc su roi ban - nhan vien hoan tat muon; null = bay gio. */
    public void updateBookingStatusByStaff(int bookingId, String newStatus, int actorStaffId, String confirmPhone,
                                           Integer targetTableId, boolean allowEarly, LocalDateTime leftAt) throws SQLException {
        if (newStatus == null || !VALID_LIFECYCLE.contains(newStatus.toUpperCase())) {
            throw new BusinessException("Trạng thái đơn đặt bàn không hợp lệ.");
        }
        String target = newStatus.toUpperCase();
        if (BookingStatus.CANCELLED.equals(target)) {
            cancelBooking(bookingId, null, "Nhân viên hủy đơn trên hệ thống quản trị", actorStaffId);
            return;
        }
        Booking b = bookingDAO.findBookingById(bookingId);
        if (b == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        String current = b.getBookingStatus() != null ? b.getBookingStatus().toUpperCase() : "";
        if (current.equals(target)) {
            throw new BusinessException("Đơn " + b.getBookingCode() + " đã ở trạng thái " + target + ".");
        }
        if (BookingStatus.CANCELLED.equals(current) || BookingStatus.COMPLETED.equals(current)) {
            throw new BusinessException("Đơn " + b.getBookingCode() + " đã kết thúc, không thể đổi trạng thái.");
        }

        switch (target) {
            case BookingStatus.PENDING ->
                    throw new BusinessException("Không thể chuyển đơn về trạng thái chờ.");
            case BookingStatus.CONFIRMED -> {
                if (!BookingStatus.PENDING.equals(current)) {
                    throw new BusinessException("Chỉ xác nhận được đơn đang chờ xác nhận.");
                }
                BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
                BigDecimal deposit = bill != null && bill.getDepositAmount() != null ? bill.getDepositAmount() : BigDecimal.ZERO;
                if (deposit.signum() > 0 && b.getTotalPaid().compareTo(deposit) < 0) {
                    throw new BusinessException("Đơn " + b.getBookingCode() + " chưa chuyển khoản tiền cọc "
                            + formatVnd(deposit) + ". Đơn sẽ tự xác nhận khi khách thanh toán cọc.");
                }
            }
            case BookingStatus.ARRIVED -> {
                if (BookingStatus.PENDING.equals(current)) {
                    // Don cho xu ly nhung KHONG can coc (hoac da coc du) -> check-in = xac nhan + nhan ban luon
                    BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
                    BigDecimal deposit = bill != null && bill.getDepositAmount() != null ? bill.getDepositAmount() : BigDecimal.ZERO;
                    if (deposit.signum() > 0 && b.getTotalPaid().compareTo(deposit) < 0) {
                        throw new BusinessException("Đơn " + b.getBookingCode() + " chưa thanh toán tiền cọc "
                                + formatVnd(deposit) + ", chưa thể check-in. Hãy thu cọc trước.");
                    }
                } else if (!BookingStatus.CONFIRMED.equals(current)) {
                    throw new BusinessException("Chỉ check-in được đơn đã xác nhận.");
                }
                if (b.getBookingDate() == null || !b.getBookingDate().isEqual(LocalDate.now())) {
                    throw new BusinessException("Đơn " + b.getBookingCode() + " hẹn ngày " + b.getBookingDate()
                            + ", chỉ check-in được trong ngày hẹn.");
                }
                // Trang tri ban phai xong truoc khi khach vao ban
                int decorLeft = bookingDAO.countIncompleteChecklist(bookingId, true);
                if (decorLeft > 0) {
                    throw new BusinessException("Đơn " + b.getBookingCode() + " còn " + decorLeft + " mục trang trí bàn chưa xong, chưa check-in được. "
                            + "Hoàn tất trang trí trong chi tiết đơn trước, trong lúc đó cấp số chờ ưu tiên cho khách.");
                }
                LocalTime appt = b.getDisplayTime();
                if (appt != null && !allowEarly && !"WALK_IN".equalsIgnoreCase(b.getBookingChannel())) {
                    int early = checkinEarlyMinutes();
                    LocalTime openAt = appt.minusMinutes(early);
                    if (openAt.isAfter(appt)) openAt = LocalTime.MIN; // gio hen sat nua dem
                    if (LocalTime.now().isBefore(openAt)) {
                        throw new BusinessException("Đơn " + b.getBookingCode() + " hẹn lúc " + appt.toString().substring(0, 5)
                                + ", chỉ được check-in sớm tối đa " + early + " phút (từ " + openAt.toString().substring(0, 5) + ").");
                    }
                }
                if (!"WALK_IN".equalsIgnoreCase(b.getBookingChannel())) {
                    String expected = normalizePhone(b.getBookerPhone());
                    String given = normalizePhone(confirmPhone);
                    if (given.isEmpty()) {
                        throw new BusinessException("Vui lòng nhập số điện thoại của khách để xác nhận check-in.");
                    }
                    if (!given.equals(expected)) {
                        throw new BusinessException("Số điện thoại không khớp với đơn " + b.getBookingCode()
                                + ". Vui lòng kiểm tra lại với khách.");
                    }
                }
            }
            case BookingStatus.COMPLETED -> {
                if (!BookingStatus.ARRIVED.equals(current)) {
                    throw new BusinessException("Chỉ hoàn tất được đơn khách đã check-in.");
                }
                // Tinh lai phu phi ngoi qua gio den dung luc hoan tat
                java.util.Map<String, Object> stay;
                try {
                    stay = bookingDAO.syncStayOvertime(bookingId, leftAt);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
                b = bookingDAO.findBookingById(bookingId);
                BigDecimal stayFee = stay.get("extraFee") instanceof BigDecimal v ? v : BigDecimal.ZERO;
                if (b.getRemainingAmount().signum() > 0 && stayFee.signum() > 0) {
                    throw new BusinessException("Khách ngồi " + stay.get("stayedLabel") + " (đặt " + stay.get("bookedLabel")
                            + "), phát sinh phụ phí quá giờ " + formatVnd(stayFee) + ". Đơn còn " + formatVnd(b.getRemainingAmount())
                            + " chưa thanh toán, vui lòng thu thêm trước khi hoàn tất.");
                }
                if (b.getRemainingAmount().signum() > 0) {
                    throw new BusinessException("Đơn còn " + formatVnd(b.getRemainingAmount())
                            + " chưa thanh toán. Vui lòng thu tiền trước khi hoàn tất.");
                }
            }
            default -> { }
        }
        if (BookingStatus.ARRIVED.equals(target) && targetTableId != null && targetTableId != b.getTableId()) {
            if (bookingDAO.hasTableDecor(bookingId)) throw new BusinessException(com.romanticdining.dao.BookingDAO.DECOR_LOCK_MSG);
            try {
                bookingDAO.checkInToNewTable(bookingId, targetTableId, actorStaffId);
            } catch (IllegalArgumentException ex) {
                throw new BusinessException(ex.getMessage(), ex);
            }
            return;
        }
        if (BookingStatus.ARRIVED.equals(target)) {
            // Check-in vao dung ban da dat: ban chinh va cac ban gop phai dang trong
            String seated = bookingDAO.findSeatedBookingOnTable(b.getTableId(), bookingId);
            if (seated != null) {
                throw new BusinessException("Bàn " + b.getTableNumber() + " đang có khách (đơn " + seated
                        + "). Hãy chọn bàn trống khác trong ô chọn bàn, hoặc bấm \"Cấp số chờ\" để khách chờ ưu tiên.");
            }
            String extraSeated = bookingDAO.findSeatedExtraTableConflict(bookingId);
            if (extraSeated != null) {
                throw new BusinessException("Bàn ghép đi kèm đang có khách ngồi: " + extraSeated
                        + ". Vui lòng đợi bàn đó thanh toán/trả bàn hoặc bỏ bàn ghép trước khi check-in.");
            }
        }
        if (BookingStatus.COMPLETED.equals(target) && leftAt != null) {
            bookingDAO.updateBookingStatus(bookingId, target, actorStaffId, leftAt);
            return;
        }
        bookingDAO.updateBookingStatus(bookingId, target, actorStaffId);
    }

    private static String normalizePhone(String phone) {
        if (phone == null) return "";
        String digits = phone.replaceAll("\\D", "");
        if (digits.startsWith("84") && digits.length() == 11) digits = "0" + digits.substring(2);
        return digits;
    }

    private static String formatVnd(BigDecimal amount) {
        return String.format("%,d", amount.longValue()).replace(',', '.') + "đ";
    }

    // =====================================================================
    //  LUONG DAT BAN MOI (online gio tu do, dat tai quay, quan ly dat ho)
    // =====================================================================

    /**
     * Quy tac tien coc: dat ban khong phu thu, khong chon dich vu, ngoi trong gio mien phi -> khong can coc;
     * co chon dich vu (mon an, trang tri, banh, qua, bat ngo), ban co phu thu hoac ngoi qua gio mien phi -> bat buoc coc.
     * Truong hop khach da o quan nho Quan ly dat ho thi Quan ly bam "Khong can coc" (xem createCounterBooking).
     */
    public static boolean isDepositRequired(LocalDate bookingDate, BookingDraft draft) throws SQLException {
        // Bat buoc coc khi co dich vu kem theo, ngoi qua so gio mien phi (co phu phi gio) HOAC ban co phu thu
        return draft != null && (draft.hasAnyServiceSelection() || isOvertime(draft.getDurationHours())
                || new BookingDAO().draftTableSurcharge(draft).signum() > 0);
    }

    /** Tim ca phuc vu (time slot) chua gio khach chon; null neu ngoai gio phuc vu. */
    public static TimeSlot resolveSlotForTime(List<TimeSlot> slots, LocalTime time) {
        if (slots == null || time == null) return null;
        for (TimeSlot ts : slots) {
            LocalTime start = ts.getStartTime();
            LocalTime end = ts.getEndTime();
            if (start == null || end == null) continue;
            boolean inside = end.isAfter(start)
                    ? (!time.isBefore(start) && time.isBefore(end))
                    : (!time.isBefore(start) || time.isBefore(end)); // ca qua nua dem
            if (inside) return ts;
        }
        return null;
    }

    /**
     * Khach vao an ngay tai quay: gio ket thuc ngoi khong duoc qua gio dong cua (cuoi ca chua gio den,
     * noi tiep cac ca lien nhau). Tra ve loi de hien cho nhan vien, null = hop le / ngoai gio phuc vu (bao o cho khac).
     */
    public static String stayPastCloseError(List<TimeSlot> slots, LocalTime arrival, double hours) {
        TimeSlot ts = resolveSlotForTime(slots, arrival);
        if (ts == null) return null;
        if (hours <= 0) hours = defaultStayHours();
        LocalTime close = ts.getEndTime();
        for (int i = 0; i < slots.size(); i++) {
            LocalTime c = close;
            TimeSlot next = slots.stream().filter(s -> c.equals(s.getStartTime())).findFirst().orElse(null);
            if (next == null || next == ts) break;
            close = next.getEndTime();
        }
        int a = arrival.toSecondOfDay() / 60, c = close.toSecondOfDay() / 60;
        if (c <= a) c += 1440; // ca qua nua dem
        if (a + Math.round(hours * 60) <= c) return null;
        int left = c - a;
        String hhmm = String.format("%02d:%02d", close.getHour(), close.getMinute());
        return "Nhà hàng đóng cửa lúc " + hhmm + ": khách vào lúc " + String.format("%02d:%02d", arrival.getHour(), arrival.getMinute())
                + " chỉ ngồi được " + (left >= 60 ? left / 60 + " giờ" + (left % 60 > 0 ? " " + left % 60 + " phút" : "") : left + " phút")
                + ". Chọn thời gian dùng bữa ngắn hơn.";
    }

    /** Da bo tinh nang ke them ghe: suc chua chi tinh theo ban chinh + ban ghep. */
    public static int maxExtraChairs() {
        return 0;
    }

    /** Gan ca phuc vu theo gio khach chon va kiem tra ban con trong + du cho ngoi. */
    private void bindSlotAndValidateTable(BookingDraft draft) throws SQLException {
        RestaurantSpaceService space = new RestaurantSpaceService();
        if (draft.getArrivalTime() == null) {
            throw new BusinessException("Vui lòng chọn giờ đến.");
        }
        List<TimeSlot> slots = space.getOpenTimeSlotsByRestaurantAndDate(draft.getRestaurantId(), draft.getBookingDate());
        TimeSlot slot = resolveSlotForTime(slots, draft.getArrivalTime());
        if (slot == null) {
            throw new BusinessException("Giờ " + draft.getArrivalTime() + " nằm ngoài giờ phục vụ của nhà hàng trong ngày đã chọn.");
        }
        draft.setSlotId(slot.getSlotId());
        if (draft.getTableId() == null) {
            throw new BusinessException("Vui lòng chọn bàn.");
        }
        java.time.LocalTime[] win = RestaurantSpaceService.stayWindow(draft.getArrivalTime(),
                draft.getDurationHours() == null ? 0 : draft.getDurationHours().doubleValue());
        List<DiningTable> tables = space.getLiveTableMap(draft.getRestaurantId(), draft.getBookingDate(), slot.getSlotId(),
                null, null, null, null, null, win[0], win[1]);
        DiningTable table = tables.stream().filter(t -> t.getTableId() == draft.getTableId()).findFirst().orElse(null);
        if (table == null) {
            throw new BusinessException("Bàn đã chọn không tồn tại.");
        }
        String st = table.getCurrentSlotStatus();
        if ("BOOKED".equalsIgnoreCase(st) || "BLOCKED".equalsIgnoreCase(st) || !"AVAILABLE".equalsIgnoreCase(table.getStatus())) {
            throw new BusinessException("Bàn " + table.getTableNumber() + " đã có khách trong khung giờ này, vui lòng chọn bàn khác.");
        }
        // Doan dong hon 1 ban: ghep them ban trong CUNG TANG (keo sat ban chinh), cong suc chua cac ban
        int seats = table.getCapacity();
        List<String> extraNos = new ArrayList<>();
        if (draft.hasExtraTables()) {
            List<Integer> clean = new ArrayList<>();
            for (Integer xid : draft.getExtraTableIds()) {
                if (xid == null || xid.equals(draft.getTableId()) || clean.contains(xid)) continue;
                DiningTable x = tables.stream().filter(t -> t.getTableId() == xid).findFirst().orElse(null);
                if (x == null) throw new BusinessException("Bàn ghép đã chọn không tồn tại.");
                String xs = x.getCurrentSlotStatus();
                if ("BOOKED".equalsIgnoreCase(xs) || "BLOCKED".equalsIgnoreCase(xs) || !"AVAILABLE".equalsIgnoreCase(x.getStatus())) {
                    throw new BusinessException("Bàn ghép " + x.getTableNumber() + " đã có khách trong khung giờ này, vui lòng bỏ chọn bàn đó.");
                }
                if (x.getFloorNumber() != table.getFloorNumber()) {
                    throw new BusinessException("Bàn ghép " + x.getTableNumber() + " ở " + x.getFloorName() + ", khác tầng với bàn chính "
                            + table.getTableNumber() + " (" + table.getFloorName() + "). Chỉ ghép được bàn cùng tầng.");
                }
                clean.add(xid);
                extraNos.add(x.getTableNumber());
                seats += Math.max(0, x.getCapacity());
            }
            draft.setExtraTableIds(clean);
        }
        if (table.getCapacity() > 0 && draft.getGuestCount() > seats) {
            if (extraNos.isEmpty()) {
                throw new BusinessException("Bàn " + table.getTableNumber() + " chỉ ngồi được tối đa " + table.getCapacity()
                        + " người. Vui lòng chọn bàn lớn hơn hoặc ghép thêm bàn.");
            }
            throw new BusinessException("Bàn " + table.getTableNumber() + " + bàn ghép " + String.join(", ", extraNos)
                    + " mới đủ " + seats + " chỗ, đoàn có " + draft.getGuestCount() + " khách. Vui lòng ghép thêm bàn.");
        }
    }

    /**
     * Khach dat ban online.
     *  - Ngay khong duoc o qua khu; neu dat hom nay thi gio den phai sau thoi diem hien tai.
     *  - Co coc: don o trang thai PENDING, co 10 phut de chuyen khoan, qua han tu huy.
     *  - Khong coc: don duoc xac nhan (CONFIRMED) ngay.
     */
    public OnlineBookingResult createOnlineBooking(int userId, BookingDraft draft, String bookerName, String bookerPhone,
                                                   String partnerName, String specialNotes, String couponCode)
            throws SQLException {
        return createOnlineBooking(userId, draft, bookerName, bookerPhone, partnerName, specialNotes, couponCode, false);
    }

    public OnlineBookingResult createOnlineBooking(int userId, BookingDraft draft, String bookerName, String bookerPhone,
                                                   String partnerName, String specialNotes, String couponCode,
                                                   boolean proxyBooking)
            throws SQLException {
        validateDraftBasics(draft);
        com.romanticdining.entity.Restaurant rest = new RestaurantSpaceService()
                .getRestaurantById(draft.getRestaurantId(), null);
        if (rest == null || !"ACTIVE".equalsIgnoreCase(rest.getStatus())) {
            throw new BusinessException("Nhà hàng hiện đang tạm ngừng nhận đặt bàn trực tuyến. Vui lòng quay lại sau.");
        }
        // Khach dat online khong tu ghep ban; doan dong hon ban lon nhat lien he nha hang de Quan ly dat ghep ban
        draft.setExtraTableIds(null);
        String leadError = draftArrivalError(draft, 5);
        if (leadError != null) {
            throw new BusinessException(leadError);
        }
        bindSlotAndValidateTable(draft);
        com.romanticdining.util.StayWindow.requireAll(draft);

        String resolvedNotes = ValidationUtil.trimOrNull(specialNotes);
        if (proxyBooking) {
            User accountUser = userDAO.findById(userId);
            if (accountUser != null && !ValidationUtil.isBlank(accountUser.getPhoneNumber())
                    && normalizePhone(accountUser.getPhoneNumber()).equals(normalizePhone(bookerPhone))) {
                throw new BusinessException("Bạn đang chọn \"Đặt hộ người khác\" — vui lòng nhập số điện thoại của người trực tiếp đến dùng bữa (khác SĐT tài khoản của bạn).");
            }
            String byLabel = accountUser != null && !ValidationUtil.isBlank(accountUser.getFullName())
                    ? accountUser.getFullName().trim()
                    : "Khách hàng";
            String byPhone = accountUser != null && !ValidationUtil.isBlank(accountUser.getPhoneNumber())
                    ? (" - " + accountUser.getPhoneNumber().trim()) : "";
            String tag = "[Đặt hộ bởi: " + byLabel + byPhone + "]";
            if (resolvedNotes == null || !resolvedNotes.contains("[Đặt hộ")) {
                resolvedNotes = resolvedNotes == null ? tag : (tag + " " + resolvedNotes);
                if (resolvedNotes.length() > 500) resolvedNotes = resolvedNotes.substring(0, 500);
            }
        }

        boolean deposit = isDepositRequired(draft.getBookingDate(), draft);
        BookingDAO.CreateOptions opt = new BookingDAO.CreateOptions(
                "ONLINE",
                deposit,
                deposit ? LocalDateTime.now().plusMinutes(depositPaymentMinutes()) : null,
                deposit ? BookingStatus.PENDING : BookingStatus.CONFIRMED,
                proxyBooking);
        int bookingId = createMasterBookingWithOptions(userId, draft, bookerName, bookerPhone,
                partnerName, resolvedNotes, couponCode, opt, false);
        if (deposit) {
            // Tien coc tinh ra = 0 (ma giam 100%, chinh sach coc 0%) -> khong bat chuyen khoan, xac nhan don ngay
            BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
            if (bill == null || bill.getDepositAmount() == null || bill.getDepositAmount().signum() <= 0) {
                bookingDAO.clearDepositRequirement(bookingId);
                deposit = false;
            }
        }
        // Chuong thong bao cua Admin / Nhan vien: don moi dat online
        try {
            Booking nb = bookingDAO.findBookingById(bookingId);
            if (nb != null) {
                String slotInfo = nb.getBookerName() + " · " + nb.getGuestCount() + " khách · Bàn " + nb.getTableNumber() + " · "
                        + (nb.getBookingDate() != null ? nb.getBookingDate().format(java.time.format.DateTimeFormatter.ofPattern("dd/MM")) : "")
                        + (nb.getDisplayTime() != null ? " " + nb.getDisplayTime().toString().substring(0, 5) : "");
                if (deposit) {
                    com.romanticdining.dao.StaffNotificationDAO.notifyQuietly(bookingId, nb.getTableNumber(),
                            com.romanticdining.dao.StaffNotificationDAO.TYPE_NEW_BOOKING,
                            "Đơn mới đặt online " + nb.getBookingCode(),
                            slotInfo + " · chờ cọc",
                            "/bookings/detail?id=" + bookingId);
                } else {
                    com.romanticdining.dao.StaffNotificationDAO.notifyQuietly(bookingId, nb.getTableNumber(),
                            com.romanticdining.dao.StaffNotificationDAO.TYPE_ASSIGN_STAFF,
                            "Đơn mới " + nb.getBookingCode() + " — Cần phân công nhân viên",
                            slotInfo + " · Đã xác nhận, bấm để phân công nhân sự phụ trách",
                            "/bookings/detail?id=" + bookingId + "#staff-assign");
                }
            }
        } catch (SQLException ignored) {
            // thong bao khong chan dat ban
        }
        return new OnlineBookingResult(bookingId, deposit);
    }

    /**
     * Ket qua dat ban tai quay / Quan ly dat ho.
     * @param depositRequired don dang cho chuyen khoan coc (PENDING, 10 phut) -> can tao ma QR coc
     * @param emailTo email khach de gui xac nhan (null voi khach vang lai khong co email)
     */
    public record CounterBookingResult(int bookingId, boolean walkIn, boolean depositRequired, String emailTo) {}

    /**
     * 2 luong dat ban do nhan su thuc hien:
     *  - WALK_IN (Dat ban nhanh tai quay): khach dang o quan, chon ban + dich vu, vao an ngay (ARRIVED),
     *    khong coc, thanh toan luon khi xong. Khach vang lai chua co tai khoan se duoc tao tai khoan tam.
     *  - ADMIN (Quan ly dat ban cho khach): tim tai khoan theo email / SDT; khach chua dang ky web thi nhap ho ten,
     *    SDT, email -> he thong tao ho so khach va gui email xac nhan.
     *      + Khong chon dich vu -> xac nhan ngay (CONFIRMED), khong coc.
     *      + Co chon dich vu    -> bat buoc coc: don PENDING, khach co 10 phut chuyen khoan QR (khach goi dien dat ho).
     *      + skipDeposit = true -> "Khong can coc": khach dang o quan nho dat ho, xac nhan ngay, thanh toan khi ket thuc.
     */
    public CounterBookingResult createCounterBooking(String channel, String fullName, String phone, String email,
                                                     BookingDraft draft, String partnerName, String specialNotes,
                                                     boolean skipDeposit) throws SQLException {
        return createCounterBooking(channel, fullName, phone, email, draft, partnerName, specialNotes, skipDeposit, false);
    }

    /**
     * @param guestMode Quan ly tich "Khach chua co tai khoan web": neu email / SDT nhap vao DA thuoc 1 tai khoan khach
     *                  -> bao loi, bat tim dung tai khoan do (khong gan nham don vao tai khoan nguoi khac mot cach am tham).
     */
    public CounterBookingResult createCounterBooking(String channel, String fullName, String phone, String email,
                                                     BookingDraft draft, String partnerName, String specialNotes,
                                                     boolean skipDeposit, boolean guestMode) throws SQLException {
        return createCounterBooking(channel, fullName, phone, email, draft, partnerName, specialNotes, skipDeposit, guestMode, false);
    }

    /**
     * @param arriveSoon Quan ly tich "Khach dang tren duong toi": khach goi dien va se den ngay (VD 10 phut nua)
     *                   -> bo moc dat truoc chung (min_lead_minutes), chi can gio den sau hien tai.
     *                   Thoi gian chuan bi trang tri / banh / qua van ap dung (den ngay thi khong kip lam).
     */
    public CounterBookingResult createCounterBooking(String channel, String fullName, String phone, String email,
                                                     BookingDraft draft, String partnerName, String specialNotes,
                                                     boolean skipDeposit, boolean guestMode, boolean arriveSoon) throws SQLException {
        boolean walkIn = "WALK_IN".equalsIgnoreCase(channel);
        String cleanEmail = ValidationUtil.trimOrNull(email);
        String cleanPhone = ValidationUtil.trimOrNull(phone);
        User customer;

        if (walkIn) {
            if (ValidationUtil.isBlank(fullName) || fullName.trim().length() < 2) {
                throw new BusinessException("Vui lòng nhập họ tên khách.");
            }
            if (!ValidationUtil.isValidPhone(cleanPhone)) {
                throw new BusinessException("Số điện thoại khách không hợp lệ (VD: 0901234567).");
            }
            if (cleanEmail != null && !ValidationUtil.isValidEmail(cleanEmail)) {
                throw new BusinessException("Email khách không hợp lệ.");
            }
            draft.setBookingDate(LocalDate.now());
            if (draft.getArrivalTime() == null) draft.setArrivalTime(LocalTime.now().withSecond(0).withNano(0));
        } else {
            customer = findRegisteredCustomer(cleanEmail, cleanPhone);
            if (guestMode) {
                User byEmail = cleanEmail != null ? findRegisteredCustomer(cleanEmail, null) : null;
                User byPhone = cleanPhone != null ? findRegisteredCustomer(null, cleanPhone) : null;
                User existing = byEmail != null ? byEmail : byPhone;
                if (existing != null) {
                    String what = byEmail != null && byPhone != null ? "Email và số điện thoại"
                            : (byEmail != null ? "Email " + cleanEmail : "Số điện thoại " + cleanPhone);
                    throw new BusinessException(what + " đã có tài khoản web của khách " + existing.getFullName()
                            + ". Bỏ tích \"Khách chưa có tài khoản web\" rồi tìm và chọn tài khoản đó để đơn vào đúng lịch sử của khách.");
                }
            }
            if (customer == null) {
                // Khach chua dang ky web: van dat duoc, chi can nhap du thong tin; email de gui xac nhan
                if (ValidationUtil.isBlank(fullName) || fullName.trim().length() < 2) {
                    throw new BusinessException("Khách chưa có tài khoản: vui lòng nhập họ tên khách.");
                }
                if (!ValidationUtil.isValidPhone(cleanPhone)) {
                    throw new BusinessException("Khách chưa có tài khoản: vui lòng nhập số điện thoại hợp lệ (VD: 0901234567).");
                }
                if (cleanEmail == null || !ValidationUtil.isValidEmail(cleanEmail)) {
                    throw new BusinessException("Khách chưa có tài khoản: vui lòng nhập email hợp lệ để gửi xác nhận đặt bàn.");
                }
            }
            if (customer != null && ValidationUtil.isBlank(fullName)) fullName = customer.getFullName();
            if (customer != null && cleanPhone == null) cleanPhone = customer.getPhoneNumber();
            if (!ValidationUtil.isValidPhone(cleanPhone)) {
                throw new BusinessException("Tài khoản khách chưa có số điện thoại hợp lệ, vui lòng nhập số điện thoại.");
            }
            if (customer != null && cleanEmail == null) cleanEmail = customer.getEmail();
        }

        validateDraftBasics(draft);
        if (!walkIn) {
            // Quan ly dat ho = dat truoc nhu khach online: min_lead_minutes + thoi gian chuan bi trang tri / banh / qua,
            // cho du 5 phut nhu luong online (luc dien form). Chi quay vang lai moi vao ban ngay.
            String leadError = arrivalLeadError(draft.getBookingDate(), draft.getArrivalTime(), 5,
                    leadRequirement(draft, arriveSoon ? 0 : minLeadMinutes()));
            if (leadError != null) throw new BusinessException(leadError);
            if (arriveSoon) {
                String note = "Khách gọi điện, đang trên đường tới (hẹn " + draft.getArrivalTime() + ").";
                specialNotes = ValidationUtil.isBlank(specialNotes) ? note : note + " " + specialNotes.trim();
            }
        }
        bindSlotAndValidateTable(draft);
        com.romanticdining.util.StayWindow.requireAll(draft);
        if (walkIn) {
            String closeErr = stayPastCloseError(new RestaurantSpaceService().getOpenTimeSlotsByRestaurantAndDate(
                            draft.getRestaurantId(), draft.getBookingDate()), draft.getArrivalTime(),
                    draft.getDurationHours() != null ? draft.getDurationHours().doubleValue() : 0);
            if (closeErr != null) throw new BusinessException(closeErr);
            // Ban vua thanh toan con 15 phut don: chi khach vao an ngay tai quay phai cho (dat truoc thi khong)
            List<Integer> seatIds = new java.util.ArrayList<>();
            seatIds.add(draft.getTableId());
            if (draft.getExtraTableIds() != null) seatIds.addAll(draft.getExtraTableIds());
            String cleaning = BookingDAO.cleaningTablesNote(seatIds);
            if (cleaning != null) throw new BusinessException(cleaning);
        }

        customer = walkIn ? findOrCreateCustomer(fullName.trim(), cleanPhone, cleanEmail)
                : findRegisteredCustomer(cleanEmail, cleanPhone);
        if (customer == null) {
            // Quan ly dat ho cho khach chua dang ky: tao ho so khach (dung email that de khach nhan xac nhan,
            // sau nay khach co the dung "Quen mat khau" de kich hoat tai khoan)
            customer = findOrCreateCustomer(fullName.trim(), cleanPhone, cleanEmail);
        }

        boolean deposit = !walkIn && !skipDeposit && isDepositRequired(draft.getBookingDate(), draft);
        String status = walkIn ? BookingStatus.ARRIVED : (deposit ? BookingStatus.PENDING : BookingStatus.CONFIRMED);
        BookingDAO.CreateOptions opt = new BookingDAO.CreateOptions(
                walkIn ? "WALK_IN" : "ADMIN", deposit,
                deposit ? LocalDateTime.now().plusMinutes(depositPaymentMinutes()) : null, status);
        int bookingId = createMasterBookingWithOptions(customer.getUserId(), draft, fullName.trim(), cleanPhone,
                partnerName, specialNotes, null, opt, false);
        if (deposit) {
            BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
            if (bill == null || bill.getDepositAmount() == null || bill.getDepositAmount().signum() <= 0) {
                bookingDAO.clearDepositRequirement(bookingId);
                deposit = false;
            }
        }
        if (!deposit) {
            try {
                Booking nb = bookingDAO.findBookingById(bookingId);
                if (nb != null) {
                    String slotInfo = nb.getBookerName() + " · " + nb.getGuestCount() + " khách · Bàn " + nb.getTableNumber();
                    com.romanticdining.dao.StaffNotificationDAO.notifyQuietly(bookingId, nb.getTableNumber(),
                            com.romanticdining.dao.StaffNotificationDAO.TYPE_ASSIGN_STAFF,
                            "Đơn " + nb.getBookingCode() + " — Phân công nhân viên",
                            slotInfo + (walkIn ? " · Khách vừa vào bàn" : " · Đã xác nhận, bấm để phân công nhân sự"),
                            "/bookings/detail?id=" + bookingId + "#staff-assign");
                }
            } catch (SQLException ignored) {
                // thong bao khong chan dat ban
            }
        }
        String emailTo = (cleanEmail != null && !cleanEmail.endsWith("@guest.lamour.local")) ? cleanEmail : null;
        return new CounterBookingResult(bookingId, walkIn, deposit, emailTo);
    }

    /** Tim tai khoan khach hang DA DANG KY (khong tinh tai khoan tam cua khach vang lai). */
    public User findRegisteredCustomer(String email, String phone) throws SQLException {
        User found = null;
        if (email != null && !email.isBlank()) found = userDAO.findByEmail(email.trim());
        if (found == null && phone != null && !phone.isBlank()) found = userDAO.findByPhone(phone.trim());
        if (found == null || !found.isCustomer() || !found.isActive()) return null;
        if (found.isGuestPlaceholder()) return null;
        return found;
    }

    /** Gui email xac nhan dat ban, loi SMTP khong lam hong giao dich. */
    public boolean sendConfirmationEmailQuietly(int bookingId) {
        return sendConfirmationEmailQuietly(bookingId, null);
    }

    /** @param overrideEmail gui toi email nay thay cho email tai khoan (null = dung email tai khoan). */
    public boolean sendConfirmationEmailQuietly(int bookingId, String overrideEmail) {
        return sendConfirmationEmailQuietly(bookingId, overrideEmail, null);
    }

    /** @param depositPaymentLink link xac nhan chuyen khoan coc (khach o nha nho Quan ly dat ho), null neu khong can coc. */
    public boolean sendConfirmationEmailQuietly(int bookingId, String overrideEmail, String depositPaymentLink) {
        try {
            BookingDetailBundle bundle = getBookingDetail(bookingId, null);
            Booking booking = bundle.booking();
            if (overrideEmail != null && !overrideEmail.isBlank()) {
                booking.setCustomerEmail(overrideEmail.trim());
            }
            return new ScheduledReportEmailService().sendBookingConfirmationEmail(
                    booking, bundle.bill(), buildEmailServices(bookingId, bundle), depositPaymentLink);
        } catch (Exception ex) {
            return false;
        }
    }

    /**
     * Du lieu cho khoi "Chi tiet hoa don" trong email (EmailLayout.invoice): dich vu lien ket, tung mon da goi,
     * cac lan thanh toan va ma giam gia dang ap. Phan nao loi thi bo qua, email van gui.
     */
    public Map<String, Object> buildEmailServices(int bookingId, BookingDetailBundle bundle) {
        Map<String, Object> services = new java.util.LinkedHashMap<>();
        if (bundle != null && bundle.linkedServices() != null) services.putAll(bundle.linkedServices());
        try {
            services.put("menuLines", new com.romanticdining.dao.MenuComboDAO().findBookingMenuLines(bookingId));
        } catch (Exception ignored) {
            // khong co chi tiet mon van gui email
        }
        if (bundle != null && bundle.payments() != null) services.put("payments", bundle.payments());
        try {
            String code = new com.romanticdining.dao.CouponDAO().findAppliedCode(bookingId);
            if (code != null && !code.isBlank()) services.put("couponCode", code);
        } catch (Exception ignored) {
            // khong doc duoc ma giam gia van gui email
        }
        return services;
    }

    private User findOrCreateCustomer(String fullName, String phone, String email) throws SQLException {
        User found = email != null ? userDAO.findByEmail(email) : null;
        if (found == null) found = userDAO.findByPhone(phone);
        if (found != null) {
            if (found.isStaff() && !found.isCustomer()) {
                throw new BusinessException("Email / số điện thoại này thuộc tài khoản nhân viên, vui lòng dùng thông tin khác.");
            }
            // Khach vang lai quay lai, lan nay cho email that -> cap nhat ho so de khach nhan duoc email
            if (email != null && found.getEmail() != null && found.getEmail().endsWith("@guest.lamour.local")
                    && userDAO.replaceGuestPlaceholderEmail(found.getUserId(), email)) {
                found = userDAO.findById(found.getUserId());
            }
            return found;
        }
        String finalEmail = email != null ? email : ("walkin." + phone + "@guest.lamour.local");
        int newId = userDAO.createQuickCustomer(fullName, finalEmail, phone,
                PasswordUtil.hash(UUID.randomUUID().toString()));
        return userDAO.findById(newId);
    }

    private void validateDraftBasics(BookingDraft draft) {
        if (draft == null || draft.getRestaurantId() == null || draft.getBookingDate() == null) {
            throw new BusinessException("Vui lòng chọn đầy đủ ngày, giờ và bàn.");
        }
        if (draft.getBookingDate().isBefore(LocalDate.now())) {
            throw new BusinessException("Ngày đặt bàn không được là ngày trong quá khứ.");
        }
        if (draft.getBookingDate().isAfter(LocalDate.now().plusDays(maxAdvanceDays()))) {
            throw new BusinessException("Chỉ được đặt bàn trước tối đa " + maxAdvanceDays() + " ngày.");
        }
        RestaurantSpaceService.requireGuestRange(draft.getGuestCount());
        if (draft.getDurationHours() == null || draft.getDurationHours().compareTo(new BigDecimal("0.5")) < 0) {
            draft.setDurationHours(new BigDecimal("2.0"));
        }
        validateDuration(draft.getDurationHours());
    }

    private int createMasterBookingWithOptions(int userId, BookingDraft draft, String bookerName, String bookerPhone,
                                               String partnerName, String specialNotes, String couponCode,
                                               BookingDAO.CreateOptions opt, boolean onePerAccount) throws SQLException {
        if (ValidationUtil.isBlank(bookerName) || bookerName.trim().length() < 2) {
            throw new BusinessException("Vui lòng nhập họ tên người đặt bàn.");
        }
        if (!ValidationUtil.isValidPhone(bookerPhone)) {
            throw new BusinessException("Số điện thoại liên hệ không hợp lệ (VD: 0901234567).");
        }
        if (onePerAccount) {
            for (Booking b : bookingDAO.findBookings(userId, null, null, null)) {
                String st = b.getBookingStatus();
                if (BookingStatus.PENDING.equalsIgnoreCase(st) || BookingStatus.CONFIRMED.equalsIgnoreCase(st)
                        || BookingStatus.ARRIVED.equalsIgnoreCase(st)) {
                    throw new BusinessException("Bạn đang có đơn " + b.getBookingCode()
                            + " chưa hoàn tất. Mỗi tài khoản chỉ giữ 1 đơn đặt bàn tại một thời điểm.");
                }
            }
        }
        try {
            return bookingDAO.createMasterBooking(userId, draft, bookerName.trim(), bookerPhone.trim(),
                    ValidationUtil.trimOrNull(partnerName), ValidationUtil.trimOrNull(specialNotes),
                    ValidationUtil.trimOrNull(couponCode), opt);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    /** Huy tu dong don qua han chuyen khoan coc (goi tu ScheduledJobsManager). */
    public int expireUnpaidBookings() throws SQLException {
        return bookingDAO.expireUnpaidBookings();
    }

    /** Tu huy don khach khong den (qua gio hen no_show_minutes phut), giu coc, tra ban. */
    public int markNoShowBookings() throws SQLException {
        return bookingDAO.markNoShowBookings(noShowMinutes());
    }
}
