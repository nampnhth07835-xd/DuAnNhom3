package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Admin / Cashier Payments & Refunds Ledger Controller (/admin/payments, /admin/refunds).
 */
@WebServlet(name = "AdminPaymentRefundServlet", urlPatterns = {"/admin/payments", "/admin/refunds"})
public class AdminPaymentRefundServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminPaymentRefundServlet.class);
    private final PaymentCouponService service = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("isDashboardLayout", true);

        if ("/admin/refunds".equals(req.getServletPath())) {
            String statusFilter = ValidationUtil.trimOrNull(req.getParameter("status"));
            try {
                req.setAttribute("refunds", service.getRefunds(statusFilter));
            } catch (SQLException ex) {
                LOGGER.error("Error loading refunds", ex);
                FlashMessageUtil.setError(req, "Không thể tải danh sách yêu cầu hoàn tiền cọc.");
            }
            req.setAttribute("statusFilter", statusFilter);
            req.setAttribute("activeSidebar", "refunds");
            req.setAttribute("pageTitle", "Hủy bàn & Hoàn cọc | L'Amour Ops");
            req.setAttribute("pageHeading", "Quản lý Hủy bàn & Xử lý Hoàn cọc");
            req.setAttribute("pageSubtitle", "Duyệt hoàn tiền cọc (PROCESSED) hoặc từ chối (REJECTED) theo chính sách nhà hàng");
            req.getRequestDispatcher("/WEB-INF/views/admin/refunds.jsp").forward(req, resp);
            return;
        }

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String status = ValidationUtil.trimOrNull(req.getParameter("status"));
        LocalDate fromDate = ValidationUtil.parseDateOrNull(req.getParameter("fromDate"));
        LocalDate toDate = ValidationUtil.parseDateOrNull(req.getParameter("toDate"));

        try {
            req.setAttribute("payments", service.searchPayments(keyword, status, fromDate, toDate));
        } catch (SQLException ex) {
            LOGGER.error("Error searching payments", ex);
            FlashMessageUtil.setError(req, "Không thể tải lịch sử giao dịch thanh toán.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("statusFilter", status);
        req.setAttribute("fromDate", req.getParameter("fromDate"));
        req.setAttribute("toDate", req.getParameter("toDate"));
        req.setAttribute("activeSidebar", "payments");
        req.setAttribute("pageTitle", "Thanh toán & Hóa đơn | L'Amour Ops");
        req.setAttribute("pageHeading", "Nhật ký Thanh toán & Đối soát Hóa đơn");
        req.setAttribute("pageSubtitle", "Tra cứu giao dịch VNPAY, MoMo, ZaloPay, Thẻ, Tiền mặt và xác nhận thanh toán");
        req.getRequestDispatcher("/WEB-INF/views/admin/payments.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String path = req.getServletPath();

        try {
            if ("/admin/refunds".equals(path)) {
                int refundId = ValidationUtil.parseIntOrDefault(req.getParameter("refundId"), 0);
                String status = req.getParameter("refundStatus");
                service.processRefundByStaff(refundId, status, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xử lý phiếu hoàn cọc #" + refundId + " -> " + status);
            } else {
                int paymentId = ValidationUtil.parseIntOrDefault(req.getParameter("paymentId"), 0);
                String status = req.getParameter("paymentStatus");
                service.updatePaymentStatusByStaff(paymentId, status, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái thanh toán #" + paymentId + " -> " + status);
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Payment/Refund update error", ex);
            FlashMessageUtil.setError(req, "Lỗi cập nhật trạng thái giao dịch.");
        }

        resp.sendRedirect(req.getContextPath() + path);
    }
}
