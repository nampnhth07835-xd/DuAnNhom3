package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.entity.User;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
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
 * Authenticated Customer Booking Self-Service Controller:
 *   - GET  /booking/my-bookings
 *   - GET  /booking/detail?id=...
 *   - GET  /booking/invoice?id=...
 *   - POST /booking/reschedule
 *   - POST /booking/cancel
 */
@WebServlet(name = "CustomerBookingServlet", urlPatterns = {
        "/booking/my-bookings", "/booking/detail", "/booking/invoice", "/booking/reschedule", "/booking/cancel"
})
public class CustomerBookingServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(CustomerBookingServlet.class);
    private final BookingService bookingService = new BookingService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User currentUser = SessionKeys.resolvePortalUser(req);
        String path = req.getServletPath();

        if ("/booking/my-bookings".equals(path)) {
            String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
            String status = ValidationUtil.trimOrNull(req.getParameter("status"));
            try {
                req.setAttribute("bookings", bookingService.findCustomerBookings(currentUser.getUserId(), keyword, status));
            } catch (SQLException ex) {
                LOGGER.error("Error listing customer bookings", ex);
                FlashMessageUtil.setError(req, "Không thể tải danh sách đơn đặt bàn của bạn.");
            }
            req.setAttribute("keyword", keyword);
            req.setAttribute("statusFilter", status);
            req.setAttribute("pageTitle", "Đơn đặt bàn của tôi | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/booking/my-bookings.jsp").forward(req, resp);
            return;
        }

        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("id"));
        if (bookingId == null) {
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
            return;
        }

        // Staff may view any invoice/detail; customers may only view their own
        Integer ownerGuard = (currentUser != null && currentUser.isStaff()
                && (SessionKeys.getCustomerUser(req) == null || "staff".equalsIgnoreCase(req.getParameter("portal")) || "admin".equalsIgnoreCase(req.getParameter("portal"))))
                ? null : currentUser.getUserId();
        try {
            BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(bookingId, ownerGuard);
            req.setAttribute("booking", bundle.booking());
            req.setAttribute("bill", bundle.bill());
            req.setAttribute("linkedServices", bundle.linkedServices());
            req.setAttribute("payments", bundle.payments());
            req.setAttribute("refunds", bundle.refunds());

            if ("/booking/invoice".equals(path)) {
                // Hoa don chi tiet: liet ke tung mon da goi
                try {
                    req.setAttribute("menuLines", new com.romanticdining.dao.MenuComboDAO().findBookingMenuLines(bookingId));
                    try { req.setAttribute("extraTables", new com.romanticdining.dao.TableOpsDAO().findExtraTables(bookingId)); } catch (java.sql.SQLException ignoredExtra) { /* chua co bang ban gop */ }
                } catch (Exception ignored) {
                    // khong chan in hoa don neu khong doc duoc chi tiet mon
                }
                req.setAttribute("pageTitle", "Hóa đơn " + bundle.booking().getBookingCode() + " | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/booking/invoice.jsp").forward(req, resp);
                return;
            }

            // Load slots & tables of the same restaurant for reschedule modal
            int restId = bundle.booking().getRestaurantId();
            req.setAttribute("restaurantPolicy", spaceService.getRestaurantPolicy(restId));
            req.setAttribute("restaurantSlots", spaceService.getTimeSlotsByRestaurant(restId));
            req.setAttribute("restaurantTables", spaceService.getLiveTableMap(
                    restId, bundle.booking().getBookingDate(), bundle.booking().getSlotId(),
                    null, null, null, null, null));
            req.setAttribute("todayDate", LocalDate.now());
            req.setAttribute("maxDate", LocalDate.now().plusDays(com.romanticdining.service.BookingService.maxAdvanceDays()));
            req.setAttribute("pageTitle", "Chi tiết đơn " + bundle.booking().getBookingCode() + " | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/booking/detail.jsp").forward(req, resp);
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
        } catch (SQLException ex) {
            LOGGER.error("Error loading booking detail", ex);
            FlashMessageUtil.setError(req, "Lỗi tải chi tiết đơn đặt bàn.");
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User currentUser = SessionKeys.getCustomerUser(req);
        String path = req.getServletPath();
        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));

        if (bookingId == null) {
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
            return;
        }

        try {
            if ("/booking/reschedule".equals(path)) {
                LocalDate newDate = ValidationUtil.parseDateOrNull(req.getParameter("newDate"));
                int newSlotId = ValidationUtil.parseIntOrDefault(req.getParameter("newSlotId"), 0);
                int newTableId = ValidationUtil.parseIntOrDefault(req.getParameter("newTableId"), 0);
                int newGuests = ValidationUtil.parseIntOrDefault(req.getParameter("newGuestCount"), 2);
                bookingService.rescheduleBooking(bookingId, currentUser.getUserId(),
                        newDate, newSlotId, newTableId, newGuests, null);
                FlashMessageUtil.setSuccess(req, "Đã cập nhật lịch hẹn / vị trí bàn và đồng bộ hóa đơn thành công!");

            } else if ("/booking/cancel".equals(path)) {
                String reason = req.getParameter("cancellationReason");
                BookingDAO.CancellationResult res = bookingService.cancelBooking(
                        bookingId, currentUser.getUserId(), reason, null);
                if (res.refundAmount().signum() > 0) {
                    FlashMessageUtil.setInfo(req, "Đã hủy đơn thành công. Số tiền hoàn cọc dự kiến: "
                            + res.refundAmount().longValue() + "đ (đang chờ thu ngân xử lý).");
                } else {
                    FlashMessageUtil.setInfo(req, "Đã hủy đơn đặt bàn và giải phóng bàn trống.");
                }
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Booking modification failed", ex);
            FlashMessageUtil.setError(req, "Lỗi xử lý thay đổi đơn đặt bàn.");
        }

        resp.sendRedirect(req.getContextPath() + "/booking/detail?id=" + bookingId);
    }
}
