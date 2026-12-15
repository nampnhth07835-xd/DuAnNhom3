package com.romanticdining.service;

import com.romanticdining.constant.BookingStatus;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.CouponDAO;
import com.romanticdining.dao.PaymentRefundDAO;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingBillSummary;
import com.romanticdining.entity.BookingPayment;
import com.romanticdining.entity.BookingRefund;
import com.romanticdining.entity.Coupon;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Business service for Coupons, Booking Payments (VNPAY, MoMo, ZaloPay, Credit Card, Cash),
 * and Deposit Refunds.
 */
public class PaymentCouponService {

    /** Nha hang chi nhan Tien mat va Chuyen khoan quet QR cua quan. */
    private static final Set<String> VALID_METHODS = Set.of("QR", "CASH");
    private static final Set<String> VALID_TYPES = Set.of("DEPOSIT", "FULL_PREPAY", "REMAINING_AT_STORE");
    private static final Set<String> VALID_PAYMENT_STATUS = Set.of("PENDING", "PAID", "FAILED");
    private static final Set<String> VALID_REFUND_STATUS = Set.of("PENDING", "PROCESSED", "REJECTED");

    private final CouponDAO couponDAO = new CouponDAO();
    private final BookingDAO bookingDAO = new BookingDAO();
    private final PaymentRefundDAO paymentRefundDAO = new PaymentRefundDAO();

    // ---------- Coupons ----------

    public List<Coupon> getAllCoupons() throws SQLException {
        return couponDAO.findAll();
    }

    public List<Coupon> getActiveCoupons() throws SQLException {
        return couponDAO.findActiveCoupons();
    }

    /**
     * Xem truoc muc giam cua ma. currentUserId = khach dang dang nhap (null neu chua dang nhap):
     * voucher rieng (assigned_user_id) chi khach duoc gan moi xem/ap duoc - giong CouponDAO.consumeCouponInTransaction.
     */
    public Map<String, Object> previewCouponDiscount(String code, BigDecimal subtotal, Integer currentUserId) throws SQLException {
        if (ValidationUtil.isBlank(code)) {
            throw new BusinessException("Vui lòng nhập mã giảm giá.");
        }
        Coupon coupon = couponDAO.findValidByCode(code);
        if (coupon == null) {
            throw new BusinessException("Mã giảm giá '" + code.trim().toUpperCase() + "' không hợp lệ, đã hết hạn hoặc đã hết lượt.");
        }
        if (coupon.getAssignedUserId() != null && (currentUserId == null || !coupon.getAssignedUserId().equals(currentUserId))) {
            throw new BusinessException("Mã " + coupon.getCode() + " là voucher riêng của khách hàng khác.");
        }
        if (currentUserId != null && couponDAO.hasUserUsedCoupon(coupon.getCode(), currentUserId, null)) {
            throw new BusinessException(CouponDAO.perUserLimitMessage(coupon));
        }
        BigDecimal safeSub = subtotal != null ? subtotal : BigDecimal.ZERO;
        if (safeSub.compareTo(coupon.getMinOrderValue()) < 0) {
            throw new BusinessException("Mã " + coupon.getCode() + " yêu cầu đơn tối thiểu "
                    + String.format("%,d", coupon.getMinOrderValue().longValue()).replace(',', '.') + "đ.");
        }

        BigDecimal discount = CouponDAO.calculateDiscountAmount(coupon, safeSub);
        BigDecimal finalTotal = safeSub.subtract(discount).max(BigDecimal.ZERO);

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("code", coupon.getCode());
        result.put("discountType", coupon.getDiscountType());
        result.put("discountValue", coupon.getDiscountValue());
        result.put("discountAmount", discount);
        result.put("finalTotal", finalTotal);
        return result;
    }

    public void saveCoupon(Coupon c, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(c.getCode())) {
            throw new BusinessException("Mã coupon không được để trống.");
        }
        if (!"PERCENT".equalsIgnoreCase(c.getDiscountType()) && !"FIXED".equalsIgnoreCase(c.getDiscountType())) {
            throw new BusinessException("Loại giảm giá phải là PERCENT hoặc FIXED.");
        }
        if (!ValidationUtil.isPositive(c.getDiscountValue())) {
            throw new BusinessException("Giá trị giảm phải lớn hơn 0.");
        }
        if ("PERCENT".equalsIgnoreCase(c.getDiscountType())
                && c.getDiscountValue().compareTo(new BigDecimal("100")) > 0) {
            throw new BusinessException("Mức giảm phần trăm không được vượt quá 100%.");
        }
        if ("FIXED".equalsIgnoreCase(c.getDiscountType())
                && c.getDiscountValue().compareTo(new BigDecimal("1000")) < 0) {
            throw new BusinessException("Số tiền giảm cố định phải tối thiểu 1.000đ.");
        }
        BigDecimal moneyCap = new BigDecimal("100000000");
        if ("FIXED".equalsIgnoreCase(c.getDiscountType()) && c.getDiscountValue().compareTo(moneyCap) > 0) {
            throw new BusinessException("Số tiền giảm cố định tối đa 100.000.000đ.");
        }
        if (c.getMinOrderValue() != null && c.getMinOrderValue().compareTo(moneyCap) > 0) {
            throw new BusinessException("Đơn hàng tối thiểu không được vượt quá 100.000.000đ.");
        }
        if (c.getMaxDiscountAmount() != null && c.getMaxDiscountAmount().signum() > 0
                && (c.getMaxDiscountAmount().compareTo(new BigDecimal("1000")) < 0 || c.getMaxDiscountAmount().compareTo(moneyCap) > 0)) {
            throw new BusinessException("Mức giảm tối đa phải từ 1.000đ đến 100.000.000đ (để trống nếu không giới hạn).");
        }
        // usage_limit = so luot CON LAI (moi lan dung tru 1): sua ma da het luot thi duoc de 0
        if (c.getUsageLimit() < (c.getCouponId() > 0 ? 0 : 1) || c.getUsageLimit() > 100000) {
            throw new BusinessException("Số lượt sử dụng tối đa phải từ 1 đến 100.000.");
        }
        if (c.getPerUserLimit() < 1 || c.getPerUserLimit() > 100) {
            throw new BusinessException("Số lần mỗi khách được dùng phải từ 1 đến 100.");
        }
        if (c.getStartDate() == null || c.getEndDate() == null || !c.getEndDate().isAfter(c.getStartDate())) {
            throw new BusinessException("Thời gian kết thúc phải sau thời gian bắt đầu.");
        }
        if (c.getCouponId() <= 0) {
            LocalDate today = LocalDate.now();
            if (c.getStartDate().toLocalDate().isBefore(today) || c.getEndDate().toLocalDate().isBefore(today)) {
                throw new BusinessException("Ngày bắt đầu và ngày kết thúc khi tạo mã mới không được ở trong quá khứ.");
            }
        }
        c.setCode(c.getCode().trim().toUpperCase().replaceAll("\\s+", ""));
        c.setDiscountType(c.getDiscountType().toUpperCase());
        if (c.getMinOrderValue() == null || c.getMinOrderValue().compareTo(BigDecimal.ZERO) < 0) {
            c.setMinOrderValue(BigDecimal.ZERO);
        }
        // Muc giam toi da chi co nghia voi ma giam theo %; de trong / 0 = khong gioi han
        if (!"PERCENT".equals(c.getDiscountType())
                || c.getMaxDiscountAmount() == null || c.getMaxDiscountAmount().signum() <= 0) {
            c.setMaxDiscountAmount(null);
        }
        if (c.getUsageLimit() < 0) c.setUsageLimit(0);
        couponDAO.saveCoupon(c, actorStaffId);
    }

    public void setCouponActive(int couponId, boolean active, int actorStaffId) throws SQLException {
        if (couponId <= 0) throw new IllegalArgumentException("Không tìm thấy mã giảm giá.");
        couponDAO.setCouponActive(couponId, active, actorStaffId);
    }

    public void deleteCoupon(int couponId, int actorStaffId) throws SQLException {
        couponDAO.deleteCoupon(couponId, actorStaffId);
    }

    // ---------- Payments ----------

    /**
     * Processes a customer or cashier payment (DEPOSIT, FULL_PREPAY, or REMAINING_AT_STORE).
     */
    public int processPayment(int bookingId,
                              Integer requestingCustomerId,
                              String paymentType,
                              String paymentMethod,
                              BigDecimal customAmount,
                              Integer actorStaffId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        if (requestingCustomerId != null && booking.getUserId() != requestingCustomerId) {
            throw new BusinessException("Bạn không có quyền thanh toán cho đơn này.");
        }
        if (BookingStatus.CANCELLED.equalsIgnoreCase(booking.getBookingStatus())) {
            throw new BusinessException("Không thể thanh toán cho đơn đặt bàn đã hủy.");
        }

        String normType = paymentType != null ? paymentType.trim().toUpperCase() : "DEPOSIT";
        String normMethod = paymentMethod != null ? paymentMethod.trim().toUpperCase() : "QR";
        if (!VALID_TYPES.contains(normType)) throw new BusinessException("Loại thanh toán không hợp lệ.");
        if (!VALID_METHODS.contains(normMethod)) {
            throw new BusinessException("Chỉ hỗ trợ thanh toán Tiền mặt hoặc Chuyển khoản QR.");
        }
        if (requestingCustomerId != null && !"QR".equals(normMethod)) {
            throw new BusinessException("Thanh toán online bắt buộc chuyển khoản bằng mã QR của nhà hàng.");
        }
        if (requestingCustomerId != null && booking.getPaymentDeadline() != null
                && BookingStatus.PENDING.equalsIgnoreCase(booking.getBookingStatus())
                && booking.getPaymentDeadline().isBefore(LocalDateTime.now())) {
            throw new BusinessException("Đã quá hạn chuyển khoản tiền cọc, đơn sẽ tự hủy. Vui lòng đặt bàn lại.");
        }

        BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
        if (bill == null) throw new BusinessException("Chưa có bảng tổng hợp chi phí cho đơn này.");

        BigDecimal remaining = bill.getRemainingAmount();
        if (remaining.compareTo(BigDecimal.ZERO) <= 0) {
            throw new BusinessException("Đơn đặt bàn này đã được thanh toán đủ.");
        }

        BigDecimal amountToPay;
        if ("FULL_PREPAY".equals(normType) || "REMAINING_AT_STORE".equals(normType)) {
            amountToPay = (customAmount != null && customAmount.compareTo(BigDecimal.ZERO) > 0)
                    ? customAmount.min(remaining) : remaining;
        } else {
            // DEPOSIT: pay required deposit (or remaining if smaller)
            BigDecimal depositNeeded = bill.getDepositAmount().subtract(booking.getTotalPaid()).max(BigDecimal.ZERO);
            amountToPay = depositNeeded.compareTo(BigDecimal.ZERO) > 0 ? depositNeeded : remaining;
        }

        String txnCode = "CASH".equals(normMethod)
                ? "CASH-" + booking.getBookingCode()
                : normMethod + "-" + txnSuffix();

        // Cashier at-store payments complete immediately as PAID; customer online/QR or CASH payments start as PENDING until confirmed
        String status = (actorStaffId != null)
                ? BookingStatus.PAYMENT_PAID
                : BookingStatus.PAYMENT_PENDING;

        // Ghi nhan giao dich & huy ma QR cu nguyen tu trong 1 transaction (chong thu trung)
        int savedId;
        try {
            savedId = paymentRefundDAO.recordPayment(bookingId, normType, normMethod, txnCode, amountToPay, status, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        if (actorStaffId != null) {
            bookingDAO.recordAutoCheckoutOnFullPayment(bookingId, actorStaffId);
        }
        return savedId;
    }

    public BookingPayment getPaymentById(int paymentId) throws SQLException {
        return withGroupAmount(paymentRefundDAO.findPaymentById(paymentId));
    }

    public BookingPayment getPaymentByTransactionCode(String txnCode) throws SQLException {
        return withGroupAmount(paymentRefundDAO.findPaymentByTransactionCode(txnCode));
    }

    public BookingPayment confirmQrPayment(String txnCode) throws SQLException {
        if (ValidationUtil.isBlank(txnCode)) {
            throw new BusinessException("Mã giao dịch QR không hợp lệ.");
        }
        BookingPayment existing = paymentRefundDAO.findPaymentByTransactionCode(txnCode.trim());
        if (existing != null && "FAILED".equalsIgnoreCase(existing.getPaymentStatus())) {
            throw new BusinessException("Giao dịch đã hết hạn chuyển khoản. Đơn đặt bàn đã được tự động hủy.");
        }
        if (existing != null) {
            Booking bk = bookingDAO.findBookingById(existing.getBookingId());
            if (bk != null && BookingStatus.CANCELLED.equalsIgnoreCase(bk.getBookingStatus())) {
                throw new BusinessException("Đơn đặt bàn đã bị hủy nên không thể xác nhận thanh toán.");
            }
        }
        BookingPayment p;
        try {
            p = paymentRefundDAO.confirmQrPaymentByCode(txnCode.trim());
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        if (p == null) {
            throw new BusinessException("Không tìm thấy giao dịch thanh toán với mã: " + txnCode);
        }
        if (isGroupQrMaster(txnCode.trim())) {
            confirmGroupSiblings(txnCode.trim());
            p = withGroupAmount(p);
        }
        bookingDAO.recordAutoCheckoutOnFullPayment(p.getBookingId(), p.getCollectedByStaffId());
        return p;
    }

    public List<BookingPayment> searchPayments(String keyword, String status, LocalDate fromDate, LocalDate toDate)
            throws SQLException {
        return paymentRefundDAO.searchPayments(keyword, status, fromDate, toDate);
    }

    public List<BookingPayment> searchPayments(String keyword, String status, LocalDate fromDate, LocalDate toDate,
                                               String method, String type) throws SQLException {
        return paymentRefundDAO.searchPayments(keyword, status, fromDate, toDate, method, type);
    }

    public void updatePaymentStatusByStaff(int paymentId, String status, int actorStaffId) throws SQLException {
        if (status == null || !VALID_PAYMENT_STATUS.contains(status.toUpperCase())) {
            throw new BusinessException("Trạng thái thanh toán không hợp lệ.");
        }
        if ("PAID".equalsIgnoreCase(status)) {
            // Chi luong thanh toan that (khach quet QR xac nhan / thu ngan thu tai quay) moi duoc ghi nhan da thu
            throw new BusinessException("Khách chưa giao dịch thành công nên không thể xác nhận đã thanh toán. "
                    + "Hãy chờ khách hoàn tất chuyển khoản hoặc thu tiền tại trang Thu ngân.");
        }
        try {
            paymentRefundDAO.updatePaymentStatus(paymentId, status.toUpperCase(), actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    // ---------- Refunds ----------

    public List<BookingRefund> getRefunds(String statusFilter) throws SQLException {
        return paymentRefundDAO.findRefunds(statusFilter);
    }

    public void processRefundByStaff(int refundId, String status, int actorStaffId) throws SQLException {
        if (status == null || !VALID_REFUND_STATUS.contains(status.toUpperCase())) {
            throw new BusinessException("Trạng thái hoàn tiền không hợp lệ (PENDING / PROCESSED / REJECTED).");
        }
        try {
            paymentRefundDAO.updateRefundStatus(refundId, status.toUpperCase(), actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        if ("PROCESSED".equalsIgnoreCase(status) || "REJECTED".equalsIgnoreCase(status)) {
            CustomerEmailService.refundProcessed(refundId, status.toUpperCase());
        }
    }

    // ===================== THANH TOAN TAI QUAY (TIEN MAT / QR) =====================

    public record CounterPaymentResult(int paymentId, String method, BigDecimal amount,
                                       BigDecimal cashReceived, BigDecimal change) {}

    /** Voucher trong kho cua khach dung duoc cho don (ma da luu + voucher rieng), ma giam nhieu nhat dung dau. */
    public List<Coupon> getCouponsForBooking(Booking booking, BookingBillSummary bill) throws SQLException {
        if (booking == null || booking.getUserId() <= 0) return List.of();
        BigDecimal subtotal = bill != null ? bill.getSubtotalBeforeDiscount() : BigDecimal.ZERO;
        return couponDAO.findWalletForUser(booking.getUserId(), subtotal, bill != null ? bill.getDecorCost() : null);
    }

    /**
     * Trang thu tien cua nhan vien: moi ma khach dung duoc cho don nay (ma cong khai con han + voucher rieng cua khach),
     * ma giam nhieu nhat dau tien. Truoc day chi lay "kho voucher" (ma rieng / ma khach da luu) nen don cua khach chua
     * luu ma nao bao "Khach chua co voucher phu hop" du van co ma cong khai giam duoc. Khach vang lai (khong tai khoan)
     * van thay ma cong khai.
     */
    public List<Coupon> getCouponsForCheckout(Booking booking, BookingBillSummary bill) throws SQLException {
        if (booking == null) return List.of();
        BigDecimal subtotal = bill != null ? bill.getSubtotalBeforeDiscount() : BigDecimal.ZERO;
        // Chi khach co tai khoan web moi dung voucher (khach vang lai tai quay: khong giam gia)
        if (isGuestBooking(booking)) return List.of();
        return couponDAO.findAvailableForUser(booking.getUserId(), subtotal, bill != null ? bill.getDecorCost() : null);
    }

    /** Don cua khach vang lai (ho so tao tu dong khi dat tai quay, khong co tai khoan web). */
    public boolean isGuestBooking(Booking booking) throws SQLException {
        if (booking == null || booking.getUserId() <= 0) return true;
        com.romanticdining.entity.User owner = new com.romanticdining.dao.UserDAO().findById(booking.getUserId());
        return owner == null || owner.isGuestPlaceholder();
    }

    /** Voucher trong kho cua khach, ma ngon nhat dau tien. */
    public List<Coupon> getCouponsForCustomer(int userId) throws SQLException {
        return couponDAO.findWalletForUser(userId, null);
    }

    public BigDecimal applyCouponToBookingByCustomer(int bookingId, int customerId, String code) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        if (booking.getUserId() != customerId) {
            throw new BusinessException("Bạn không có quyền áp mã giảm giá cho đơn này.");
        }
        return applyCouponToBooking(bookingId, code, null);
    }

    public BigDecimal applyCouponToBooking(int bookingId, String code, Integer actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(code)) throw new BusinessException("Vui lòng chọn hoặc nhập mã giảm giá.");
        try {
            return bookingDAO.applyCouponToBooking(bookingId, code.trim().toUpperCase(), actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    public String getAppliedCouponCode(int bookingId) throws SQLException {
        return couponDAO.findAppliedCode(bookingId);
    }

    public void removeCouponFromBooking(int bookingId, Integer actorStaffId) throws SQLException {
        try {
            bookingDAO.removeCouponFromBooking(bookingId, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    /**
     * Quan ly dat ho co dich vu: tao giao dich QR tien coc dang cho (PENDING).
     * Khach quet ma tai quay hoac mo link trong email va xac nhan tren dien thoai.
     */
    public BookingPayment createDepositQrForCounter(int bookingId, int actorStaffId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
        BigDecimal deposit = bill != null && bill.getDepositAmount() != null ? bill.getDepositAmount() : BigDecimal.ZERO;
        BigDecimal need = deposit.subtract(booking.getTotalPaid()).max(BigDecimal.ZERO);
        if (need.signum() <= 0) throw new BusinessException("Đơn không cần chuyển khoản tiền cọc.");
        paymentRefundDAO.failPendingPayments(bookingId);
        String txn = "QR-" + txnSuffix();
        int paymentId = paymentRefundDAO.recordPayment(bookingId, "DEPOSIT", "QR", txn, need,
                BookingStatus.PAYMENT_PENDING, actorStaffId);
        return paymentRefundDAO.findPaymentById(paymentId);
    }

    /**
     * Thu tien con lai tai quay.
     *  - CASH: nhap so tien khach dua, phai >= so tien can thu; ghi nhan PAID ngay va luu tien thoi.
     *  - QR: tao giao dich cho (PENDING), khach quet ma QR cua quan va xac nhan tren dien thoai.
     */
    public CounterPaymentResult processCounterPayment(int bookingId, String method, BigDecimal cashReceived,
                                                      int actorStaffId) throws SQLException {
        return processCounterPayment(bookingId, method, cashReceived, null, actorStaffId);
    }

    /**
     * Nhu tren, them MIXED (Hon hop): khach tra mot phan tien mat (cashPart, phai nho hon so can thu) ->
     * ghi 1 giao dich CASH da thu cho phan do, roi tao giao dich QR cho (PENDING) cho phan con lai
     * va chuyen sang man quet QR hien co. Thong ke / hoa don tach dung tien mat va chuyen khoan theo tung giao dich.
     */
    public CounterPaymentResult processCounterPayment(int bookingId, String method, BigDecimal cashReceived,
                                                      BigDecimal cashPart, int actorStaffId) throws SQLException {
        String m = method != null ? method.trim().toUpperCase() : "";
        if (!"CASH".equals(m) && !"QR".equals(m) && !"MIXED".equals(m)) {
            throw new BusinessException("Chỉ hỗ trợ thanh toán Tiền mặt, Chuyển khoản QR hoặc Hỗn hợp.");
        }
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        if (BookingStatus.CANCELLED.equalsIgnoreCase(booking.getBookingStatus())) {
            throw new BusinessException("Đơn đã hủy, không thể thanh toán.");
        }
        BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
        if (bill == null) throw new BusinessException("Đơn chưa có hóa đơn.");
        BigDecimal due = bill.getRemainingAmount();
        if (due.signum() <= 0) throw new BusinessException("Đơn đã được thanh toán đủ.");
        if (BookingStatus.PENDING.equalsIgnoreCase(booking.getBookingStatus())) {
            throw new BusinessException("Đơn chưa được xác nhận / chưa thanh toán cọc, không thể thu tiền tại quầy.");
        }

        try {
            if ("CASH".equals(m)) {
                validateCashReceivedBounds(cashReceived, due);
                BigDecimal change = cashReceived.subtract(due);
                int paymentId = paymentRefundDAO.recordPayment(bookingId, "REMAINING_AT_STORE", "CASH",
                        "CASH-" + booking.getBookingCode() + "-" + ThreadLocalRandom.current().nextInt(100, 999),
                        due, BookingStatus.PAYMENT_PAID, actorStaffId);
                paymentRefundDAO.saveCashDetails(paymentId, cashReceived, change);
                bookingDAO.recordAutoCheckoutOnFullPayment(bookingId, actorStaffId);
                return new CounterPaymentResult(paymentId, "CASH", due, cashReceived, change);
            }

            if ("MIXED".equals(m)) {
                BigDecimal part = validateCashPart(cashPart, due);
                String cashTxn = "CASH-" + booking.getBookingCode() + "-MIX" + ThreadLocalRandom.current().nextInt(100, 999);
                String qrTxn = "QR-" + txnSuffix();
                int qrId = paymentRefundDAO.recordCounterMixedPayment(bookingId, cashTxn, part, qrTxn, actorStaffId);
                BigDecimal qrAmount = due.subtract(part);
                return new CounterPaymentResult(qrId, "QR", qrAmount, part, null);
            }

            String txn = "QR-" + txnSuffix();
            int paymentId = paymentRefundDAO.recordPayment(bookingId, "REMAINING_AT_STORE", "QR", txn, due,
                    BookingStatus.PAYMENT_PENDING, actorStaffId);
            return new CounterPaymentResult(paymentId, "QR", due, null, null);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    /** Phan tien mat cua thanh toan hon hop: lon hon 0, nho hon so can thu, lam tron den dong. */
    private static BigDecimal validateCashPart(BigDecimal cashPart, BigDecimal due) {
        if (cashPart == null || cashPart.signum() <= 0) {
            throw new BusinessException("Vui lòng nhập số tiền khách trả bằng tiền mặt.");
        }
        BigDecimal part = cashPart.setScale(0, java.math.RoundingMode.DOWN);
        if (part.compareTo(due) >= 0) {
            throw new BusinessException("Phần tiền mặt phải nhỏ hơn số cần thu "
                    + String.format("%,d", due.longValue()).replace(',', '.') + "đ. Nếu khách trả đủ bằng tiền mặt, chọn Tiền mặt.");
        }
        if (part.signum() <= 0) throw new BusinessException("Phần tiền mặt không hợp lệ.");
        return part;
    }

    /**
     * Tien thua tra khach phai DUOI 500.000 d (to tien lon nhat): neu thua tu 500.000 tro len thi khach
     * da dua du mot to 500.000 khong can thiet -> gan nhu chac chan nhap nham (VD go thua so 0).
     */
    private static final BigDecimal MAX_CASH_EXCESS = new BigDecimal("499999");

    private static void validateCashReceivedBounds(BigDecimal cashReceived, BigDecimal due) {
        if (cashReceived == null || cashReceived.compareTo(due) < 0) {
            throw new BusinessException("Số tiền khách đưa phải từ " + String.format("%,d", due.longValue()).replace(',', '.') + "đ trở lên.");
        }
        BigDecimal maxAllowed = due.add(MAX_CASH_EXCESS);
        if (cashReceived.compareTo(maxAllowed) > 0) {
            throw new BusinessException("Tiền thừa trả khách phải dưới 500.000đ. Khách đưa tối đa "
                    + String.format("%,d", maxAllowed.longValue()).replace(',', '.') + "đ, vui lòng kiểm tra lại số tiền.");
        }
    }

    // ================= Thanh toan gop ca nhom ban lien ket =================

    public record GroupPaymentResult(int paymentId, String method, BigDecimal amount,
                                     BigDecimal cashReceived, BigDecimal change, int tableCount) {}

    /** Ma QR thu gop ca nhom: QRG-yyyyMMddHHmmss-XXXXXXXXXX (ma chinh); cac ban con lai: ma chinh + "-" + bookingId. */
    public static boolean isGroupQrMaster(String code) {
        // Ma cu: 3 chu so; ma moi: 10 ky tu ngau nhien. Ma con co them "-bookingId" nen khong khop
        return code != null && code.matches("QRG-[0-9]{14}-[0-9A-Z]{3,10}");
    }

    private static final java.security.SecureRandom TXN_RANDOM = new java.security.SecureRandom();
    private static final char[] TXN_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".toCharArray();

    /**
     * Phan duoi ma giao dich: yyyyMMddHHmmss + 10 ky tu ngau nhien (SecureRandom, ~10^15 kha nang moi giay).
     * Ma QR mo duoc trang xac nhan thanh toan cong khai nen khong duoc doan / do duoc.
     */
    static String txnSuffix() {
        StringBuilder sb = new StringBuilder(LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss"))).append('-');
        for (int i = 0; i < 10; i++) sb.append(TXN_CHARS[TXN_RANDOM.nextInt(TXN_CHARS.length)]);
        return sb.toString();
    }

    /**
     * Thu mot lan cho ca nhom ban (khach quen nhau, tra chung). Tien duoc chia vao tung don dung so con lai
     * cua ban do, nen hoa don / bao cao tung ban van chinh xac.
     *  - CASH: khach dua >= tong con lai ca nhom; tien thoi ghi vao giao dich cuoi.
     *  - QR: mot ma QR cho tong tien; khach xac nhan 1 lan -> tat ca giao dich cua nhom cung duoc ghi nhan.
     */
    public GroupPaymentResult processGroupCounterPayment(List<Integer> bookingIds, String method, BigDecimal cashReceived,
                                                         int actorStaffId) throws SQLException {
        return processGroupCounterPayment(bookingIds, method, cashReceived, null, actorStaffId);
    }

    /**
     * Nhu tren, them MIXED (Hon hop) cho ca nhom: phan tien mat (nho hon tong con lai) duoc chia lan luot vao tung ban
     * (ban dau tra du truoc), moi ban 1 giao dich CASH da thu; phan con lai cua cac ban gom vao 1 ma QR gop (QRG-...).
     */
    public GroupPaymentResult processGroupCounterPayment(List<Integer> bookingIds, String method, BigDecimal cashReceived,
                                                         BigDecimal cashPart, int actorStaffId) throws SQLException {
        String m = method != null ? method.trim().toUpperCase() : "";
        if (!"CASH".equals(m) && !"QR".equals(m) && !"MIXED".equals(m)) {
            throw new BusinessException("Chỉ hỗ trợ thanh toán Tiền mặt, Chuyển khoản QR hoặc Hỗn hợp.");
        }
        List<Booking> payable = new java.util.ArrayList<>();
        List<BigDecimal> dues = new java.util.ArrayList<>();
        BigDecimal total = BigDecimal.ZERO;
        for (Integer id : bookingIds) {
            Booking b = bookingDAO.findBookingById(id);
            if (b == null || BookingStatus.CANCELLED.equalsIgnoreCase(b.getBookingStatus())) continue;
            BookingBillSummary bill = bookingDAO.findBillByBookingId(id);
            BigDecimal due = bill != null && bill.getRemainingAmount() != null ? bill.getRemainingAmount() : BigDecimal.ZERO;
            if (due.signum() <= 0) continue;
            if (BookingStatus.PENDING.equalsIgnoreCase(b.getBookingStatus())) {
                throw new BusinessException("Bàn " + b.getTableNumber() + " (đơn " + b.getBookingCode()
                        + ") chưa được xác nhận / chưa thanh toán cọc, không thể thu tiền tại quầy.");
            }
            payable.add(b);
            dues.add(due);
            total = total.add(due);
        }
        if (payable.isEmpty()) throw new BusinessException("Cả nhóm bàn đã được thanh toán đủ.");

        for (Booking b : payable) paymentRefundDAO.failPendingPayments(b.getBookingId());

        if ("CASH".equals(m)) {
            validateCashReceivedBounds(cashReceived, total);
            BigDecimal change = cashReceived.subtract(total);
            int lastId = 0;
            for (int i = 0; i < payable.size(); i++) {
                Booking b = payable.get(i);
                BigDecimal due = dues.get(i);
                int pid = paymentRefundDAO.recordPayment(b.getBookingId(), "REMAINING_AT_STORE", "CASH",
                        "CASH-" + b.getBookingCode() + "-" + ThreadLocalRandom.current().nextInt(100, 999),
                        due, BookingStatus.PAYMENT_PAID, actorStaffId);
                boolean last = i == payable.size() - 1;
                paymentRefundDAO.saveCashDetails(pid, last ? due.add(change) : due, last ? change : BigDecimal.ZERO);
                bookingDAO.recordAutoCheckoutOnFullPayment(b.getBookingId(), actorStaffId);
                lastId = pid;
            }
            return new GroupPaymentResult(lastId, "CASH", total, cashReceived, change, payable.size());
        }

        BigDecimal cashUsed = BigDecimal.ZERO;
        if ("MIXED".equals(m)) {
            BigDecimal left = validateCashPart(cashPart, total);
            cashUsed = left;
            for (int i = 0; i < payable.size() && left.signum() > 0; i++) {
                Booking b = payable.get(i);
                BigDecimal take = left.min(dues.get(i));
                int pid = paymentRefundDAO.recordPayment(b.getBookingId(), "REMAINING_AT_STORE", "CASH",
                        "CASH-" + b.getBookingCode() + "-MIX" + ThreadLocalRandom.current().nextInt(100, 999),
                        take, BookingStatus.PAYMENT_PAID, actorStaffId);
                paymentRefundDAO.saveCashDetails(pid, take, BigDecimal.ZERO);
                dues.set(i, dues.get(i).subtract(take));
                if (dues.get(i).signum() <= 0) {
                    bookingDAO.recordAutoCheckoutOnFullPayment(b.getBookingId(), actorStaffId);
                }
                left = left.subtract(take);
            }
        }

        String base = "QRG-" + txnSuffix();
        int masterId = 0;
        for (int i = 0; i < payable.size(); i++) {
            if (dues.get(i).signum() <= 0) continue; // ban da tra du bang phan tien mat
            Booking b = payable.get(i);
            int pid = paymentRefundDAO.recordPayment(b.getBookingId(), "REMAINING_AT_STORE", "QR",
                    masterId == 0 ? base : base + "-" + b.getBookingId(), dues.get(i), BookingStatus.PAYMENT_PENDING, actorStaffId);
            if (masterId == 0) masterId = pid;
        }
        return new GroupPaymentResult(masterId, "QR", total.subtract(cashUsed), "MIXED".equals(m) ? cashUsed : null, null, payable.size());
    }

    /** Ma QR gop: hien tong tien ca nhom thay vi so tien cua rieng ban dau tien. */
    private BookingPayment withGroupAmount(BookingPayment p) throws SQLException {
        if (p == null || !isGroupQrMaster(p.getTransactionCode())) return p;
        BigDecimal sum = BigDecimal.ZERO;
        for (BookingPayment x : paymentRefundDAO.findPaymentsByCodeBase(p.getTransactionCode())) {
            if (!"FAILED".equalsIgnoreCase(x.getPaymentStatus()) && x.getAmount() != null) sum = sum.add(x.getAmount());
        }
        if (sum.signum() > 0) p.setAmount(sum);
        return p;
    }

    /** Khach xac nhan ma QR gop -> ghi nhan luon cac giao dich con lai cua nhom. */
    private void confirmGroupSiblings(String masterCode) throws SQLException {
        for (BookingPayment x : paymentRefundDAO.findPaymentsByCodeBase(masterCode)) {
            if (masterCode.equals(x.getTransactionCode()) || !"PENDING".equalsIgnoreCase(x.getPaymentStatus())) continue;
            try {
                paymentRefundDAO.confirmQrPaymentByCode(x.getTransactionCode());
                bookingDAO.recordAutoCheckoutOnFullPayment(x.getBookingId(), x.getCollectedByStaffId());
            } catch (IllegalArgumentException ex) {
                // ban nay da tra bang cach khac / da huy -> bo qua, cac ban con lai van ghi nhan
            }
        }
    }
}
