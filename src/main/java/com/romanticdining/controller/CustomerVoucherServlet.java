package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.util.List;

/**
 * Trang "Phieu giam gia cua toi" cua khach hang:
 * ma giam gia chung dang hieu luc + voucher rieng cua khach (vd. voucher boi thuong khieu nai).
 * Ma giam nhieu nhat ("ngon nhat") hien dau tien.
 */
@WebServlet(name = "CustomerVoucherServlet", urlPatterns = {"/account/vouchers"})
public class CustomerVoucherServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(CustomerVoucherServlet.class);
    private final PaymentCouponService paymentCouponService = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User customer = SessionKeys.getCustomerUser(req);
        if (customer == null) {
            resp.sendRedirect(req.getContextPath() + "/auth/login?returnUrl=/account/vouchers");
            return;
        }
        try {
            req.setAttribute("vouchers", paymentCouponService.getCouponsForCustomer(customer.getUserId()));
        } catch (SQLException ex) {
            LOGGER.error("Load customer vouchers failed", ex);
            req.setAttribute("vouchers", List.of());
            req.setAttribute("flashError", "Không thể tải phiếu giảm giá lúc này.");
        }
        req.setAttribute("currentUser", customer);
        req.setAttribute("pageTitle", "Phiếu giảm giá của tôi | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/account/vouchers.jsp").forward(req, resp);
    }
}
