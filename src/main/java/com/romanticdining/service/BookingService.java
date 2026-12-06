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
    public static int maxStayHours() { return Math.max(1, com.romanticdining.dao.SystemParameterDAO.getInt("max_stay_hours", 4)); }
    /** Khach dat online phai dat truoc gio den it nhat bao nhieu phut - Admin chinh tai Tham so he thong. */
    public static int minLeadMinutes() {
        return Math.max(0, Math.min(1440, com.romanticdining.dao.SystemParameterDAO.getInt("min_lead_minutes", 30)));
    }

    /** Gio den som nhat khach dat online duoc (lam tron len moc 5 phut). */
    public static LocalDateTime earliestOnlineArrival() {
        LocalDateTime t = LocalDateTime.now().withSecond(0).withNano(0).plusMinutes(Math.max(1, minLeadMinutes()));
        int mod = t.getMinute() % 5;
        return mod == 0 ? t : t.plusMinutes(5 - mod);
    }

    /** Loi neu gio den qua som so voi thoi gian dat truoc toi thieu; null neu hop le. */
    public static String onlineArrivalError(LocalDate date, LocalTime arrival) {
        if (date == null || arrival == null) return null;
        LocalDateTime at = LocalDateTime.of(date, arrival);
        LocalDateTime now = LocalDateTime.now();
        int lead = minLeadMinutes();
        if (lead > 0 ? at.isBefore(now.withSecond(0).withNano(0).plusMinutes(lead)) : !at.isAfter(now)) {
            LocalDateTime e = earliestOnlineArrival();
            String when = e.toLocalTime().toString() + (e.toLocalDate().equals(LocalDate.now()) ? " hôm nay"
                    : " ngày " + e.toLocalDate().format(java.time.format.DateTimeFormatter.ofPattern("dd/MM")));
            return lead > 0
                    ? "Vui lòng đặt trước ít nhất " + lead + " phút. Giờ đến sớm nhất có thể chọn là " + when + "."
                    : "Giờ đến phải sau thời điểm hiện tại (sớm nhất " + when + ").";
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
        if (draft.getGuestCount() < 1 || draft.getGuestCount() > 20) {
            throw new BusinessException("Số lượng khách tham dự phải từ 1 đến 20 người.");
        }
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

        List<Booking> existing = bookingDAO.findBookings(userId, null, null, null);
        for (Booking b : existing) {
            String st = b.getBookingStatus();
            if (BookingStatus.PENDING.equalsIgnoreCase(st)
                    || BookingStatus.CONFIRMED.equalsIgnoreCase(st)
                    || BookingStatus.ARRIVED.equalsIgnoreCase(st)) {
                throw new BusinessException("Mỗi tài khoản khách hàng chỉ được đặt 1 bàn đang hoạt động tại một thời điểm (đơn hiện tại: " + b.getBookingCode() + ").");
            }
        }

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

    public void rescheduleBooking(int bookingId, Integer requestingCustomerId,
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
        if (newGuestCount < 1 || newGuestCount > 20) {
            throw new BusinessException("Số khách không hợp lệ.");
        }
        try {
            bookingDAO.rescheduleBooking(bookingId, newDate, newSlotId, newTableId, newGuestCount, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    public BookingDAO.CancellationResult cancelBooking(int bookingId, Integer requestingCustomerId,
                                                       String reason, Integer actorStaffId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        if (requestingCustomerId != null && booking.getUserId() != requestingCustomerId) {
            throw new BusinessException("Bạn không có quyền hủy đơn đặt bàn này.");
        }
        try {
            return bookingDAO.cancelBookingWithRefund(
                    bookingId,
                    ValidationUtil.isBlank(reason) ? "Khách hàng yêu cầu hủy đặt bàn" : reason.trim(),
                    actorStaffId
            );
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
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
                    throw new BusinessException("Chỉ xác nhận được đơn đang chờ (PENDING).");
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
                    throw new BusinessException("Chỉ check-in được đơn đã xác nhận (CONFIRMED).");
                }
                if (b.getBookingDate() == null || !b.getBookingDate().isEqual(LocalDate.now())) {
                    throw new BusinessException("Đơn " + b.getBookingCode() + " hẹn ngày " + b.getBookingDate()
                            + ", chỉ check-in được trong ngày hẹn.");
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
                    throw new BusinessException("Chỉ hoàn tất được đơn khách đã check-in (ARRIVED).");
                }
                if (b.getRemainingAmount().signum() > 0) {
                    throw new BusinessException("Đơn còn " + formatVnd(b.getRemainingAmount())
                            + " chưa thanh toán. Vui lòng thu tiền trước khi hoàn tất.");
                }
            }
            default -> { }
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
     * Quy tac tien coc: chi dat ban (khong chon dich vu) -> khong can coc;
     * co chon dich vu (mon an, trang tri, banh, qua, bat ngo) -> bat buoc coc.
     * Truong hop khach da o quan nho Quan ly dat ho thi Quan ly bam "Khong can coc" (xem createCounterBooking).
     */
    public static boolean isDepositRequired(LocalDate bookingDate, BookingDraft draft) {
        return draft != null && draft.hasAnyServiceSelection();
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
        if (table.getCapacity() > 0 && draft.getGuestCount() > table.getCapacity()) {
            throw new BusinessException("Bàn " + table.getTableNumber() + " chỉ ngồi được tối đa " + table.getCapacity()
                    + " người. Vui lòng chọn bàn lớn hơn.");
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
        validateDraftBasics(draft);
        String leadError = onlineArrivalError(draft.getBookingDate(), draft.getArrivalTime());
        if (leadError != null) {
            throw new BusinessException(leadError);
        }
        bindSlotAndValidateTable(draft);

        boolean deposit = isDepositRequired(draft.getBookingDate(), draft);
        BookingDAO.CreateOptions opt = new BookingDAO.CreateOptions(
                "ONLINE",
                deposit,
                deposit ? LocalDateTime.now().plusMinutes(depositPaymentMinutes()) : null,
                deposit ? BookingStatus.PENDING : BookingStatus.CONFIRMED);
        int bookingId = createMasterBookingWithOptions(userId, draft, bookerName, bookerPhone,
                partnerName, specialNotes, couponCode, opt, true);
        if (deposit) {
            // Tien coc tinh ra = 0 (ma giam 100%, chinh sach coc 0%) -> khong bat chuyen khoan, xac nhan don ngay
            BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
            if (bill == null || bill.getDepositAmount() == null || bill.getDepositAmount().signum() <= 0) {
                bookingDAO.clearDepositRequirement(bookingId);
                deposit = false;
            }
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
     *  - ADMIN (Quan ly dat ban cho khach): khach BAT BUOC da dang ky tai khoan tren web (tim theo email / SDT).
     *      + Khong chon dich vu -> xac nhan ngay (CONFIRMED), khong coc.
     *      + Co chon dich vu    -> bat buoc coc: don PENDING, khach co 10 phut chuyen khoan QR (khach goi dien dat ho).
     *      + skipDeposit = true -> "Khong can coc": khach dang o quan nho dat ho, xac nhan ngay, thanh toan khi ket thuc.
     */
    public CounterBookingResult createCounterBooking(String channel, String fullName, String phone, String email,
                                                     BookingDraft draft, String partnerName, String specialNotes,
                                                     boolean skipDeposit) throws SQLException {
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
            if (customer == null) {
                throw new BusinessException("Không tìm thấy tài khoản khách hàng với email / số điện thoại này. "
                        + "Khách cần đăng ký tài khoản trên web trước khi Quản lý đặt bàn hộ.");
            }
            if (ValidationUtil.isBlank(fullName)) fullName = customer.getFullName();
            if (cleanPhone == null) cleanPhone = customer.getPhoneNumber();
            if (!ValidationUtil.isValidPhone(cleanPhone)) {
                throw new BusinessException("Tài khoản khách chưa có số điện thoại hợp lệ, vui lòng nhập số điện thoại.");
            }
            if (cleanEmail == null) cleanEmail = customer.getEmail();
        }

        validateDraftBasics(draft);
        if (!walkIn && draft.getBookingDate().isEqual(LocalDate.now())
                && draft.getArrivalTime() != null && !draft.getArrivalTime().isAfter(LocalTime.now())) {
            // Quan ly dat ho = dat truoc nhu khach online: gio den phai sau hien tai (chi quay vang lai moi vao ban ngay)
            throw new BusinessException("Giờ đến " + draft.getArrivalTime() + " đã qua. Vui lòng chọn giờ sau "
                    + LocalTime.now().withSecond(0).withNano(0) + ".");
        }
        bindSlotAndValidateTable(draft);

        if (walkIn) {
            customer = findOrCreateCustomer(fullName.trim(), cleanPhone, cleanEmail);
        } else {
            customer = findRegisteredCustomer(cleanEmail, cleanPhone);
        }

        boolean deposit = !walkIn && !skipDeposit && draft.hasAnyServiceSelection();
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
        String emailTo = (cleanEmail != null && !cleanEmail.endsWith("@guest.lamour.local")) ? cleanEmail : null;
        return new CounterBookingResult(bookingId, walkIn, deposit, emailTo);
    }

    /** Tim tai khoan khach hang DA DANG KY (khong tinh tai khoan tam cua khach vang lai). */
    public User findRegisteredCustomer(String email, String phone) throws SQLException {
        User found = null;
        if (email != null && !email.isBlank()) found = userDAO.findByEmail(email.trim());
        if (found == null && phone != null && !phone.isBlank()) found = userDAO.findByPhone(phone.trim());
        if (found == null || !found.isCustomer() || !found.isActive()) return null;
        if (found.getEmail() != null && found.getEmail().endsWith("@guest.lamour.local")) return null;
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
            // Kem danh sach tung mon da goi de email liet ke day du dich vu khach chon
            Map<String, Object> services = new java.util.LinkedHashMap<>();
            if (bundle.linkedServices() != null) services.putAll(bundle.linkedServices());
            try {
                services.put("menuLines", new com.romanticdining.dao.MenuComboDAO().findBookingMenuLines(bookingId));
            } catch (Exception ignored) {
                // khong co chi tiet mon van gui email
            }
            return new ScheduledReportEmailService().sendBookingConfirmationEmail(
                    booking, bundle.bill(), services, depositPaymentLink);
        } catch (Exception ex) {
            return false;
        }
    }

    private User findOrCreateCustomer(String fullName, String phone, String email) throws SQLException {
        User found = email != null ? userDAO.findByEmail(email) : null;
        if (found == null) found = userDAO.findByPhone(phone);
        if (found != null) {
            if (found.isStaff() && !found.isCustomer()) {
                throw new BusinessException("Email / số điện thoại này thuộc tài khoản nhân viên, vui lòng dùng thông tin khác.");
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
        if (draft.getGuestCount() < 1 || draft.getGuestCount() > 20) {
            throw new BusinessException("Số người phải từ 1 đến 20.");
        }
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
}
