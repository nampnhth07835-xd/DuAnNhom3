package com.romanticdining.controller;

import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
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
public class AdminPaymentRefundServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminPaymentRefundServlet.class);
    private final PaymentCouponService service = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);

        if ("/admin/refunds".equals(req.getServletPath())) {
            String statusFilter = getStr(req, "status");
            try {
                req.setAttribute("refunds", service.getRefunds(statusFilter));
            } catch (SQLException ex) {
                LOGGER.error("Error loading refunds", ex);
                FlashMessageUtil.setError(req, "Không thể tải danh sách yêu cầu hoàn tiền cọc.");
            }
            req.setAttribute("statusFilter", statusFilter);
            forwardAdminView(req, resp, "/WEB-INF/views/admin/refunds.jsp", "refunds",
                    "Hủy bàn & Hoàn cọc | L'Amour Ops",
                    "Quản lý Hủy bàn & Xử lý Hoàn cọc",
                    "Duyệt hoàn tiền cọc (PROCESSED) hoặc từ chối (REJECTED) theo chính sách nhà hàng");
            return;
        }

        String keyword = getStr(req, "keyword");
        String status = getStr(req, "status");
        LocalDate fromDate = getDate(req, "fromDate");
        LocalDate toDate = getDate(req, "toDate");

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
        forwardAdminView(req, resp, "/WEB-INF/views/admin/payments.jsp", "payments",
                "Thanh toán & Hóa đơn | L'Amour Ops",
                "Nhật ký Thanh toán & Đối soát Hóa đơn",
                "Tra cứu giao dịch VNPAY, MoMo, ZaloPay, Thẻ, Tiền mặt và xác nhận thanh toán");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String path = req.getServletPath();

        try {
            if ("/admin/refunds".equals(path)) {
                int refundId = getInt(req, "refundId", 0);
                String status = req.getParameter("refundStatus");
                service.processRefundByStaff(refundId, status, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xử lý phiếu hoàn cọc #" + refundId + " -> " + status);
            } else {
                int paymentId = getInt(req, "paymentId", 0);
                String status = req.getParameter("paymentStatus");
                service.updatePaymentStatusByStaff(paymentId, status, actorId);
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái thanh toán #" + paymentId + " -> " + status);
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Payment/Refund update error", ex,
                    "Lỗi cập nhật trạng thái giao dịch.");
        }

        redirectTo(req, resp, path);
    }
}
