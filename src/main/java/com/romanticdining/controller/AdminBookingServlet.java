package com.romanticdining.controller;

import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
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
public class AdminBookingServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminBookingServlet.class);
    private final BookingService bookingService = new BookingService();
    private final PaymentCouponService paymentCouponService = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);

        if ("/admin/bookings/detail".equals(req.getServletPath())) {
            Integer id = getIntOrNull(req, "id");
            if (id == null) {
                redirectTo(req, resp, "/admin/bookings");
                return;
            }
            try {
                BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(id, null);
                req.setAttribute("booking", bundle.booking());
                req.setAttribute("bill", bundle.bill());
                req.setAttribute("linkedServices", bundle.linkedServices());
                req.setAttribute("payments", bundle.payments());
                req.setAttribute("refunds", bundle.refunds());
                forwardAdminView(req, resp, "/WEB-INF/views/admin/booking-detail.jsp", "bookings",
                        "Đơn " + bundle.booking().getBookingCode() + " | L'Amour Ops",
                        "Chi tiết Đơn Đặt bàn " + bundle.booking().getBookingCode(),
                        bundle.booking().getRestaurantName() + " · Bàn " + bundle.booking().getTableNumber());
            } catch (Exception ex) {
                handleWriteError(req, LOGGER, "Admin booking detail error", ex,
                        "Lỗi tải chi tiết đơn đặt bàn.");
                redirectTo(req, resp, "/admin/bookings");
            }
            return;
        }

        String keyword = getStr(req, "keyword");
        String status = getStr(req, "status");
        LocalDate bookingDate = getDate(req, "bookingDate");

        try {
            req.setAttribute("bookings", bookingService.findAllAdminBookings(keyword, status, bookingDate));
        } catch (SQLException ex) {
            LOGGER.error("Admin booking list error", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách đơn đặt bàn.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("statusFilter", status);
        req.setAttribute("bookingDateFilter", req.getParameter("bookingDate"));
        forwardAdminView(req, resp, "/WEB-INF/views/admin/bookings.jsp", "bookings",
                "Quản lý Đặt bàn | L'Amour Ops",
                "Quản lý Đơn Đặt bàn Trung tâm",
                "Xác nhận đơn, check-in khách đến (ARRIVED), hoàn tất (COMPLETED), hủy & thu tiền tại quán");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        Integer bookingId = getIntOrNull(req, "bookingId");
        String returnTo = getStr(req, "returnTo");

        try {
            if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");

            if ("updateStatus".equals(action)) {
                String newStatus = req.getParameter("bookingStatus");
                bookingService.updateBookingStatusByStaff(bookingId, newStatus, actorId);
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái đơn #" + bookingId + " -> " + newStatus);

            } else if ("cancelWithRefund".equals(action)) {
                bookingService.cancelBooking(bookingId, null, req.getParameter("cancellationReason"), actorId);
                FlashMessageUtil.setSuccess(req, "Đã hủy đơn #" + bookingId + ", giải phóng bàn và tạo phiếu hoàn cọc.");

            } else if ("recordStorePayment".equals(action)) {
                String method = req.getParameter("paymentMethod");
                BigDecimal amount = getDecimal(req, "amount");
                paymentCouponService.processPayment(
                        bookingId, null, "REMAINING_AT_STORE", method, amount, actorId);
                FlashMessageUtil.setSuccess(req, "Đã ghi nhận thanh toán trực tiếp tại nhà hàng.");
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin booking operation failed", ex,
                    "Lỗi cập nhật đơn đặt bàn.");
        }

        if ("detail".equals(returnTo) && bookingId != null) {
            redirectTo(req, resp, "/admin/bookings/detail?id=" + bookingId);
        } else {
            redirectTo(req, resp, "/admin/bookings");
        }
    }
}
