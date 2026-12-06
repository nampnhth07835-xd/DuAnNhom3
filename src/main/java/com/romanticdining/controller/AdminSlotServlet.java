package com.romanticdining.controller;

import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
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
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Admin Time Slots & Daily Table Availability Matrix Controller (/admin/slots).
 */
@WebServlet(name = "AdminSlotServlet", urlPatterns = {"/admin/slots"})
public class AdminSlotServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminSlotServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        Integer restaurantId = getIntOrNull(req, "restaurantId");
        LocalDate today = LocalDate.now();
        LocalDate maxDate = today.plusDays(com.romanticdining.service.BookingService.maxAdvanceDays());
        LocalDate bookingDate = getDate(req, "bookingDate");
        if (bookingDate == null || bookingDate.isBefore(today)) {
            bookingDate = today;
        } else if (bookingDate.isAfter(maxDate)) {
            bookingDate = maxDate;
        }
        Integer selectedSlotId = getIntOrNull(req, "slotId");

        try {
            List<Restaurant> restaurants = spaceService.findAllAdminRestaurants(null);
            if (restaurantId == null && !restaurants.isEmpty()) {
                restaurantId = restaurants.get(0).getRestaurantId();
            }

            List<LocalDate> scheduleDates = new ArrayList<>();
            for (int i = 0; i < 7; i++) {
                LocalDate d = bookingDate.plusDays(i);
                if (d.isAfter(maxDate)) break;
                scheduleDates.add(d);
            }

            req.setAttribute("restaurants", restaurants);
            req.setAttribute("selectedRestaurantId", restaurantId);
            req.setAttribute("today", today);
            req.setAttribute("maxDate", maxDate);
            req.setAttribute("bookingDate", bookingDate);
            req.setAttribute("scheduleDates", scheduleDates);
            req.setAttribute("scheduleEndDate", scheduleDates.get(scheduleDates.size() - 1));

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

        forwardAdminView(req, resp, "/WEB-INF/views/admin/slots.jsp", "slots",
                "Khung giờ & lịch trống bàn | L'Amour Ops",
                "Khung giờ phục vụ & tình trạng bàn",
                "Cấu hình ca phục vụ, phụ phí giờ vàng và cập nhật trạng thái bàn theo ngày");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        Integer restaurantId = getIntOrNull(req, "restaurantId");
        String bookingDateStr = req.getParameter("bookingDate");
        Integer slotId = getIntOrNull(req, "slotId");

        try {
            if ("saveSlot".equals(action)) {
                TimeSlot slot = new TimeSlot();
                slot.setSlotId(getInt(req, "slotId", 0));
                slot.setRestaurantId(getInt(req, "restaurantId", 0));
                slot.setSlotName(req.getParameter("slotName"));
                slot.setStartTime(getTime(req, "startTime"));
                slot.setEndTime(getTime(req, "endTime"));
                BigDecimal surcharge = getDecimal(req, "slotSurcharge");
                slot.setSlotSurcharge(surcharge != null ? surcharge : BigDecimal.ZERO);
                spaceService.saveTimeSlot(slot, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu khung giờ phục vụ '" + slot.getSlotName() + "'.");

            } else if ("deleteSlot".equals(action)) {
                if (slotId == null) throw new BusinessException("Thiếu mã khung giờ.");
                spaceService.deleteTimeSlot(slotId, actorId);
                slotId = null;
                FlashMessageUtil.setSuccess(req, "Đã xóa khung giờ phục vụ.");

            } else if ("updateAvailability".equals(action)) {
                Integer tableId = getIntOrNull(req, "tableId");
                LocalDate bookingDate = getDate(req, "bookingDate");
                String status = req.getParameter("status");
                if (tableId == null || slotId == null || bookingDate == null) {
                    throw new BusinessException("Thiếu thông tin bàn, ca hoặc ngày.");
                }
                spaceService.updateSlotAvailability(tableId, slotId, bookingDate, status, actorId);
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái bàn #" + tableId + " thành " + status + ".");

            } else if ("saveDateSchedule".equals(action)) {
                LocalDate fromDate = getDate(req, "fromDate");
                LocalDate toDate = getDate(req, "toDate");
                if (restaurantId == null || fromDate == null || toDate == null) {
                    throw new BusinessException("Thiếu thông tin khoảng ngày cần lưu.");
                }
                String[] checked = req.getParameterValues("openSlotKey");
                Set<String> enabledKeys = checked != null ? new HashSet<>(Arrays.asList(checked)) : new HashSet<>();
                spaceService.saveDateScheduleRange(restaurantId, fromDate, toDate, enabledKeys, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu sơ đồ lịch phục vụ Sáng / Chiều / Tối từ " + fromDate + " đến " + toDate + ".");

            } else if ("releaseExpired".equals(action)) {
                int released = spaceService.releaseExpiredHolds(actorId);
                FlashMessageUtil.setInfo(req, "Đã giải phóng " + released + " lượt giữ chỗ tạm thời quá hạn.");
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin slot write error", ex,
                    "Lỗi cập nhật khung giờ/trạng thái bàn.");
        }

        StringBuilder redirect = new StringBuilder("/admin/slots?");
        if (restaurantId != null) redirect.append("restaurantId=").append(restaurantId).append("&");
        if (!ValidationUtil.isBlank(bookingDateStr)) redirect.append("bookingDate=").append(bookingDateStr).append("&");
        if (slotId != null) redirect.append("slotId=").append(slotId);
        redirectTo(req, resp, redirect.toString());
    }
}
