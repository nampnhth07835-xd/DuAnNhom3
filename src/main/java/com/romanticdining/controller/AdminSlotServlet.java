package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.entity.User;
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
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Admin Time Slots & Daily Table Availability Matrix Controller (/admin/slots).
 */
@WebServlet(name = "AdminSlotServlet", urlPatterns = {"/admin/slots"})
public class AdminSlotServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminSlotServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
        LocalDate today = LocalDate.now();
        LocalDate bookingDate = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));
        if (bookingDate == null || bookingDate.isBefore(today)) {
            bookingDate = today;
        }
        Integer selectedSlotId = ValidationUtil.parseIntOrNull(req.getParameter("slotId"));

        try {
            List<Restaurant> restaurants = spaceService.findAllAdminRestaurants(null);
            if (restaurantId == null && !restaurants.isEmpty()) {
                restaurantId = restaurants.get(0).getRestaurantId();
            }

            List<LocalDate> scheduleDates = new ArrayList<>();
            for (int i = 0; i < 7; i++) {
                scheduleDates.add(bookingDate.plusDays(i));
            }

            req.setAttribute("restaurants", restaurants);
            req.setAttribute("selectedRestaurantId", restaurantId);
            req.setAttribute("today", today);
            req.setAttribute("bookingDate", bookingDate);
            req.setAttribute("scheduleDates", scheduleDates);
            req.setAttribute("scheduleEndDate", bookingDate.plusDays(6));

            if (restaurantId != null) {
                List<TimeSlot> slots = spaceService.getTimeSlotsByRestaurant(restaurantId);
                req.setAttribute("timeSlots", slots);
                req.setAttribute("disabledSlotKeys",
                        spaceService.getDisabledSlotKeys(restaurantId, bookingDate, bookingDate.plusDays(6)));

                if (selectedSlotId == null && !slots.isEmpty()) {
                    selectedSlotId = slots.get(0).getSlotId();
                }
                req.setAttribute("selectedSlotId", selectedSlotId);

                if (selectedSlotId != null) {
                    req.setAttribute("availabilityRows",
                            spaceService.getAvailabilityMatrix(restaurantId, bookingDate, selectedSlotId));
                }
            }
        } catch (SQLException ex) {
            LOGGER.error("Error loading time slots and availability", ex);
            FlashMessageUtil.setError(req, "Không thể tải khung giờ và lịch trống bàn.");
        }

        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "slots");
        req.setAttribute("pageTitle", "Khung giờ & Lịch Trống Bàn | L'Amour Ops");
        req.setAttribute("pageHeading", "Khung giờ Phục vụ & Tình trạng Bàn");
        req.setAttribute("pageSubtitle", "Cấu hình ca phục vụ, phụ phí giờ vàng và cập nhật trạng thái bàn theo ngày");
        req.getRequestDispatcher("/WEB-INF/views/admin/slots.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
        String bookingDateStr = req.getParameter("bookingDate");
        Integer slotId = ValidationUtil.parseIntOrNull(req.getParameter("slotId"));

        try {
            if ("saveSlot".equals(action)) {
                TimeSlot slot = new TimeSlot();
                slot.setSlotId(ValidationUtil.parseIntOrDefault(req.getParameter("slotId"), 0));
                slot.setRestaurantId(ValidationUtil.parseIntOrDefault(req.getParameter("restaurantId"), 0));
                slot.setSlotName(req.getParameter("slotName"));
                slot.setStartTime(ValidationUtil.parseTimeOrNull(req.getParameter("startTime")));
                slot.setEndTime(ValidationUtil.parseTimeOrNull(req.getParameter("endTime")));
                BigDecimal surcharge = ValidationUtil.parseBigDecimalOrNull(req.getParameter("slotSurcharge"));
                slot.setSlotSurcharge(surcharge != null ? surcharge : BigDecimal.ZERO);
                spaceService.saveTimeSlot(slot, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu khung giờ phục vụ '" + slot.getSlotName() + "'.");

            } else if ("deleteSlot".equals(action)) {
                if (slotId == null) throw new BusinessException("Thiếu mã khung giờ.");
                spaceService.deleteTimeSlot(slotId, actor.getUserId());
                slotId = null;
                FlashMessageUtil.setSuccess(req, "Đã xóa khung giờ phục vụ.");

            } else if ("updateAvailability".equals(action)) {
                Integer tableId = ValidationUtil.parseIntOrNull(req.getParameter("tableId"));
                LocalDate bookingDate = ValidationUtil.parseDateOrNull(bookingDateStr);
                String status = req.getParameter("status");
                if (tableId == null || slotId == null || bookingDate == null) {
                    throw new BusinessException("Thiếu thông tin bàn, ca hoặc ngày.");
                }
                spaceService.updateSlotAvailability(tableId, slotId, bookingDate, status, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái bàn #" + tableId + " thành " + status + ".");

            } else if ("saveDateSchedule".equals(action)) {
                LocalDate fromDate = ValidationUtil.parseDateOrNull(req.getParameter("fromDate"));
                LocalDate toDate = ValidationUtil.parseDateOrNull(req.getParameter("toDate"));
                if (restaurantId == null || fromDate == null || toDate == null) {
                    throw new BusinessException("Thiếu thông tin khoảng ngày cần lưu.");
                }
                String[] checked = req.getParameterValues("openSlotKey");
                Set<String> enabledKeys = checked != null ? new HashSet<>(Arrays.asList(checked)) : new HashSet<>();
                spaceService.saveDateScheduleRange(restaurantId, fromDate, toDate, enabledKeys, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu sơ đồ lịch phục vụ Sáng / Chiều / Tối từ " + fromDate + " đến " + toDate + ".");

            } else if ("releaseExpired".equals(action)) {
                int released = spaceService.releaseExpiredHolds(actor.getUserId());
                FlashMessageUtil.setInfo(req, "Đã giải phóng " + released + " lượt giữ chỗ tạm thời quá hạn.");
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin slot write error", ex);
            FlashMessageUtil.setError(req, "Lỗi cập nhật khung giờ/trạng thái bàn.");
        }

        StringBuilder redirect = new StringBuilder(req.getContextPath() + "/admin/slots?");
        if (restaurantId != null) redirect.append("restaurantId=").append(restaurantId).append("&");
        if (!ValidationUtil.isBlank(bookingDateStr)) redirect.append("bookingDate=").append(bookingDateStr).append("&");
        if (slotId != null) redirect.append("slotId=").append(slotId);
        resp.sendRedirect(redirect.toString());
    }
}
