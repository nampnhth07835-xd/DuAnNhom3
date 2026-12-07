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
@WebServlet(name = "AdminPaymentRefundServlet", urlPatterns = {"/admin/payments", "/admin/refunds", "/staff/payments"})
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
                    "Hủy bàn & hoàn cọc | L'Amour Ops",
                    "Quản lý hủy bàn & xử lý hoàn cọc",
                    "Duyệt hoàn tiền cọc hoặc từ chối theo chính sách nhà hàng");
            return;
        }

        // Thu ngan (Nhan vien): ban dang cho thanh toan + giao dich hom nay; ?history=1 de tra cuu nhat ky cu
        if ("/staff/payments".equals(req.getServletPath()) && req.getParameter("history") == null) {
            LocalDate today = LocalDate.now();
            try {
                java.util.List<com.romanticdining.entity.Booking> waiting = new com.romanticdining.service.BookingService()
                        .findAllAdminBookings(null, "ARRIVED", null).stream()
                        .filter(b -> b.getRemainingAmount() != null && b.getRemainingAmount().signum() > 0)
                        .sorted(java.util.Comparator.comparing(com.romanticdining.entity.Booking::getBookingDate)
                                .thenComparing(com.romanticdining.entity.Booking::getDisplayTime,
                                        java.util.Comparator.nullsLast(java.util.Comparator.naturalOrder())))
                        .toList();
                java.util.List<com.romanticdining.entity.BookingPayment> dayPayments = service.searchPayments(null, null, today, today);
                java.math.BigDecimal collected = java.math.BigDecimal.ZERO, cash = java.math.BigDecimal.ZERO, transfer = java.math.BigDecimal.ZERO;
                for (com.romanticdining.entity.BookingPayment p : dayPayments) {
                    if (!"PAID".equalsIgnoreCase(p.getPaymentStatus()) || p.getAmount() == null) continue;
                    collected = collected.add(p.getAmount());
                    if ("CASH".equalsIgnoreCase(p.getPaymentMethod())) cash = cash.add(p.getAmount());
                    else transfer = transfer.add(p.getAmount());
                }
                req.setAttribute("waitingBills", waiting);
                req.setAttribute("dayPayments", dayPayments);
                req.setAttribute("collected", collected);
                req.setAttribute("collectedCash", cash);
                req.setAttribute("collectedTransfer", transfer);
            } catch (SQLException ex) {
                LOGGER.error("Cashier load error", ex);
                FlashMessageUtil.setError(req, "Không thể tải dữ liệu thu ngân.");
            }
            req.setAttribute("todayDate", today);
            forwardAdminView(req, resp, "/WEB-INF/views/admin/cashier.jsp", "staff-payments",
                    "Thu ngân | L'Amour Staff", "Thu ngân",
                    "Bàn đang chờ thanh toán và các khoản đã thu trong ca hôm nay");
            return;
        }

        String keyword = getStr(req, "keyword");
        String status = getStr(req, "status");
        LocalDate fromDate = getDate(req, "fromDate");
        LocalDate toDate = getDate(req, "toDate");
        // Loc theo phuong thuc (Tien mat / Chuyen khoan QR) va loai (Dat coc / Thanh toan tai quan / Tra truoc toan bo)
        String method = getStr(req, "method");
        if (method != null && !method.equals("CASH") && !method.equals("QR")) method = null;
        String type = getStr(req, "type");
        if (type != null && !java.util.Set.of("DEPOSIT", "REMAINING_AT_STORE", "FULL_PREPAY").contains(type)) type = null;

        try {
            req.setAttribute("payments", service.searchPayments(keyword, status, fromDate, toDate, method, type));
        } catch (SQLException ex) {
            LOGGER.error("Error searching payments", ex);
            FlashMessageUtil.setError(req, "Không thể tải lịch sử giao dịch thanh toán.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("statusFilter", status);
        req.setAttribute("methodFilter", method);
        req.setAttribute("typeFilter", type);
        req.setAttribute("fromDate", req.getParameter("fromDate"));
        req.setAttribute("toDate", req.getParameter("toDate"));
        boolean staffPortal = req.getServletPath().startsWith("/staff");
        forwardAdminView(req, resp, "/WEB-INF/views/admin/payments.jsp", staffPortal ? "staff-payments" : "payments",
                staffPortal ? "Thu ngân | L'Amour Staff" : "Thanh toán & hóa đơn | L'Amour Ops",
                "Nhật ký thanh toán & đối soát hóa đơn",
                "Tra cứu giao dịch VNPAY, MoMo, ZaloPay, thẻ, tiền mặt và xác nhận thanh toán");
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
