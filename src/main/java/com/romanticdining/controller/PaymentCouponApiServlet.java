package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.JsonResponseUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.util.Map;

/**
 * Payment Processing & Live Coupon Validation Controller:
 *   - GET  /api/coupons/validate?code=...&subtotal=...  (AJAX JSON discount preview)
 *   - POST /payments/process                             (Customer online deposit / full payment)
 */
@WebServlet(name = "PaymentCouponApiServlet", urlPatterns = {"/api/coupons/validate", "/payments/process"})
public class PaymentCouponApiServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(PaymentCouponApiServlet.class);
    private final PaymentCouponService paymentCouponService = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        if (!"/api/coupons/validate".equals(req.getServletPath())) {
            resp.sendError(HttpServletResponse.SC_METHOD_NOT_ALLOWED);
            return;
        }
        String code = req.getParameter("code");
        BigDecimal subtotal = ValidationUtil.parseBigDecimalOrNull(req.getParameter("subtotal"));
        try {
            User customer = SessionKeys.getCustomerUser(req);
            Map<String, Object> data = paymentCouponService.previewCouponDiscount(code, subtotal,
                    customer != null ? customer.getUserId() : null);
            JsonResponseUtil.sendSuccess(resp, "Áp dụng mã giảm giá thành công!", data);
        } catch (BusinessException ex) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Coupon validation error", ex);
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể kiểm tra mã giảm giá.");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User currentUser = SessionKeys.resolvePortalUser(req);
        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));
        String paymentType = req.getParameter("paymentType");
        // Khach thanh toan online chi dung chuyen khoan quet QR cua quan
        String paymentMethod = "QR";

        if (bookingId == null) {
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
            return;
        }

        try {
            String couponCode = req.getParameter("couponCode");
            if ("FULL_PREPAY".equalsIgnoreCase(paymentType) && !ValidationUtil.isBlank(couponCode)) {
                paymentCouponService.applyCouponToBookingByCustomer(bookingId, currentUser.getUserId(), couponCode);
            }
            int paymentId = paymentCouponService.processPayment(
                    bookingId, currentUser.getUserId(), paymentType, paymentMethod, null, null);
            if (!"CASH".equalsIgnoreCase(paymentMethod)) {
                FlashMessageUtil.setInfo(req, "Quét mã QR bằng điện thoại và bấm xác nhận để hoàn tất thanh toán.");
                resp.sendRedirect(req.getContextPath() + "/payments/qr?id=" + paymentId);
                return;
            }
            FlashMessageUtil.setSuccess(req, "Đã ghi nhận yêu cầu thanh toán tiền mặt tại nhà hàng.");
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Customer payment processing error", ex);
            FlashMessageUtil.setError(req, "Lỗi ghi nhận giao dịch thanh toán.");
        }
        resp.sendRedirect(req.getContextPath() + "/booking/detail?id=" + bookingId);
    }
}
