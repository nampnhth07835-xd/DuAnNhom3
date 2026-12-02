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

    private static final Set<String> VALID_METHODS = Set.of("VNPAY", "ZALOPAY", "MOMO", "CREDIT_CARD", "CASH");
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

    public Map<String, Object> previewCouponDiscount(String code, BigDecimal subtotal) throws SQLException {
        if (ValidationUtil.isBlank(code)) {
            throw new BusinessException("Vui lòng nhập mã giảm giá.");
        }
        Coupon coupon = couponDAO.findValidByCode(code);
        if (coupon == null) {
            throw new BusinessException("Mã giảm giá '" + code.trim().toUpperCase() + "' không hợp lệ, đã hết hạn hoặc đã hết lượt.");
        }
        BigDecimal safeSub = subtotal != null ? subtotal : BigDecimal.ZERO;
        if (safeSub.compareTo(coupon.getMinOrderValue()) < 0) {
            throw new BusinessException("Mã " + coupon.getCode() + " yêu cầu đơn tối thiểu " + coupon.getMinOrderValue().longValue() + "đ.");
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
        if (c.getStartDate() == null || c.getEndDate() == null || !c.getEndDate().isAfter(c.getStartDate())) {
            throw new BusinessException("Thời gian kết thúc phải sau thời gian bắt đầu.");
        }
        c.setCode(c.getCode().trim().toUpperCase().replaceAll("\\s+", ""));
        c.setDiscountType(c.getDiscountType().toUpperCase());
        if (c.getMinOrderValue() == null || c.getMinOrderValue().compareTo(BigDecimal.ZERO) < 0) {
            c.setMinOrderValue(BigDecimal.ZERO);
        }
        if (c.getUsageLimit() < 0) c.setUsageLimit(0);
        couponDAO.saveCoupon(c, actorStaffId);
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
        String normMethod = paymentMethod != null ? paymentMethod.trim().toUpperCase() : "VNPAY";
        if (!VALID_TYPES.contains(normType)) throw new BusinessException("Loại thanh toán không hợp lệ.");
        if (!VALID_METHODS.contains(normMethod)) throw new BusinessException("Phương thức thanh toán không hợp lệ.");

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
                : normMethod + "-" + LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss"))
                  + "-" + ThreadLocalRandom.current().nextInt(100, 999);

        // Cashier at-store payments complete immediately as PAID; customer online/QR or CASH payments start as PENDING until confirmed
        String status = (actorStaffId != null)
                ? BookingStatus.PAYMENT_PAID
                : BookingStatus.PAYMENT_PENDING;

        return paymentRefundDAO.recordPayment(bookingId, normType, normMethod, txnCode, amountToPay, status, actorStaffId);
    }

    public BookingPayment getPaymentById(int paymentId) throws SQLException {
        return paymentRefundDAO.findPaymentById(paymentId);
    }

    public BookingPayment getPaymentByTransactionCode(String txnCode) throws SQLException {
        return paymentRefundDAO.findPaymentByTransactionCode(txnCode);
    }

    public BookingPayment confirmQrPayment(String txnCode) throws SQLException {
        if (ValidationUtil.isBlank(txnCode)) {
            throw new BusinessException("Mã giao dịch QR không hợp lệ.");
        }
        BookingPayment p = paymentRefundDAO.confirmQrPaymentByCode(txnCode.trim());
        if (p == null) {
            throw new BusinessException("Không tìm thấy giao dịch thanh toán với mã: " + txnCode);
        }
        return p;
    }

    public List<BookingPayment> searchPayments(String keyword, String status, LocalDate fromDate, LocalDate toDate)
            throws SQLException {
        return paymentRefundDAO.searchPayments(keyword, status, fromDate, toDate);
    }

    public void updatePaymentStatusByStaff(int paymentId, String status, int actorStaffId) throws SQLException {
        if (status == null || !VALID_PAYMENT_STATUS.contains(status.toUpperCase())) {
            throw new BusinessException("Trạng thái thanh toán không hợp lệ.");
        }
        paymentRefundDAO.updatePaymentStatus(paymentId, status.toUpperCase(), actorStaffId);
    }

    // ---------- Refunds ----------

    public List<BookingRefund> getRefunds(String statusFilter) throws SQLException {
        return paymentRefundDAO.findRefunds(statusFilter);
    }

    public void processRefundByStaff(int refundId, String status, int actorStaffId) throws SQLException {
        if (status == null || !VALID_REFUND_STATUS.contains(status.toUpperCase())) {
            throw new BusinessException("Trạng thái hoàn tiền không hợp lệ (PENDING / PROCESSED / REJECTED).");
        }
        paymentRefundDAO.updateRefundStatus(refundId, status.toUpperCase(), actorStaffId);
    }
}
