package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.BookingService;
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
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Admin / Receptionist Master Booking Operations Controller:
 *   - GET  /admin/bookings        (list & filter by code/name/phone, status, bookingDate)
 *   - GET  /admin/bookings/detail (complete service bundle, bill, payments, refunds, status controls)
 *   - POST /admin/bookings        (confirm, check-in ARRIVED, COMPLETE, CANCEL+refund, record at-store payment)
 */
@WebServlet(name = "AdminBookingServlet", urlPatterns = {"/admin/bookings", "/admin/bookings/detail"})
public class AdminBookingServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminBookingServlet.class);
    private final BookingService bookingService = new BookingService();
    private final PaymentCouponService paymentCouponService = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "bookings");

        if ("/admin/bookings/detail".equals(req.getServletPath())) {
            Integer id = ValidationUtil.parseIntOrNull(req.getParameter("id"));
            if (id == null) {
                resp.sendRedirect(req.getContextPath() + "/admin/bookings");
                return;
            }
            try {
                BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(id, null);
                req.setAttribute("booking", bundle.booking());
                req.setAttribute("bill", bundle.bill());
                req.setAttribute("linkedServices", bundle.linkedServices());
                req.setAttribute("payments", bundle.payments());
                req.setAttribute("refunds", bundle.refunds());
                req.setAttribute("pageTitle", "Đơn " + bundle.booking().getBookingCode() + " | L'Amour Ops");
                req.setAttribute("pageHeading", "Chi tiết Đơn Đặt bàn " + bundle.booking().getBookingCode());
                req.setAttribute("pageSubtitle", bundle.booking().getRestaurantName() + " · Bàn " + bundle.booking().getTableNumber());
                req.getRequestDispatcher("/WEB-INF/views/admin/booking-detail.jsp").forward(req, resp);
            } catch (BusinessException ex) {
                FlashMessageUtil.setError(req, ex.getMessage());
                resp.sendRedirect(req.getContextPath() + "/admin/bookings");
            } catch (SQLException ex) {
                LOGGER.error("Admin booking detail error", ex);
                FlashMessageUtil.setError(req, "Lỗi tải chi tiết đơn đặt bàn.");
                resp.sendRedirect(req.getContextPath() + "/admin/bookings");
            }
            return;
        }

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String status = ValidationUtil.trimOrNull(req.getParameter("status"));
        LocalDate bookingDate = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));

        try {
            req.setAttribute("bookings", bookingService.findAllAdminBookings(keyword, status, bookingDate));
        } catch (SQLException ex) {
            LOGGER.error("Admin booking list error", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách đơn đặt bàn.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("statusFilter", status);
        req.setAttribute("bookingDateFilter", req.getParameter("bookingDate"));
        req.setAttribute("pageTitle", "Quản lý Đặt bàn | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Đơn Đặt bàn Trung tâm");
        req.setAttribute("pageSubtitle", "Xác nhận đơn, check-in khách đến (ARRIVED), hoàn tất (COMPLETED), hủy & thu tiền tại quán");
        req.getRequestDispatcher("/WEB-INF/views/admin/bookings.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));
        String returnTo = req.getParameter("returnTo");

        try {
            if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");

            if ("updateStatus".equals(action)) {
                String newStatus = req.getParameter("bookingStatus");
                bookingService.updateBookingStatusByStaff(bookingId, newStatus, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái đơn #" + bookingId + " -> " + newStatus);

            } else if ("cancelWithRefund".equals(action)) {
                String reason = req.getParameter("cancellationReason");
                bookingService.cancelBooking(bookingId, null, reason, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã hủy đơn #" + bookingId + ", giải phóng bàn và tạo phiếu hoàn cọc.");

            } else if ("recordStorePayment".equals(action)) {
                String method = req.getParameter("paymentMethod");
                BigDecimal amount = ValidationUtil.parseBigDecimalOrNull(req.getParameter("amount"));
                paymentCouponService.processPayment(
                        bookingId, null, "REMAINING_AT_STORE", method, amount, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã ghi nhận thanh toán trực tiếp tại nhà hàng.");
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin booking operation failed", ex);
            FlashMessageUtil.setError(req, "Lỗi cập nhật đơn đặt bàn.");
        }

        if ("detail".equals(returnTo) && bookingId != null) {
            resp.sendRedirect(req.getContextPath() + "/admin/bookings/detail?id=" + bookingId);
        } else {
            resp.sendRedirect(req.getContextPath() + "/admin/bookings");
        }
    }
}
