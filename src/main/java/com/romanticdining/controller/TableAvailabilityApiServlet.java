package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.User;
import com.romanticdining.service.AuthService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.JsonResponseUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * AJAX JSON API for real-time Table Availability lookup & concurrency-safe Temporary Table Hold:
 *   - GET  /api/tables/availability?restaurantId=...&bookingDate=...&slotId=...
 *   - POST /api/booking/hold (requires login via AuthFilter)
 */
@WebServlet(name = "TableAvailabilityApiServlet", urlPatterns = {"/api/tables/availability", "/api/booking/hold"})
public class TableAvailabilityApiServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(TableAvailabilityApiServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
        Integer slotId = ValidationUtil.parseIntOrNull(req.getParameter("slotId"));
        LocalDate bookingDate = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));

        if (restaurantId == null) {
            restaurantId = com.romanticdining.config.AppConfig.getPrimaryRestaurantId();
        }
        // Cho phep tra cuu theo gio den tu chon (arrivalTime) thay vi ca co dinh
        java.time.LocalTime arrivalTime = ValidationUtil.parseTimeOrNull(req.getParameter("arrivalTime"));
        if (bookingDate != null && bookingDate.isBefore(LocalDate.now())) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_OK, "Ngày đã chọn đã qua.");
            return;
        }
        if (arrivalTime != null && bookingDate != null && "1".equals(req.getParameter("online"))) {
            // Trang khach dat online: ap dung thoi gian dat truoc toi thieu (Tham so he thong)
            String leadError = com.romanticdining.service.BookingService.onlineArrivalError(bookingDate, arrivalTime);
            if (leadError != null) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_OK, leadError);
                return;
            }
        } else if (arrivalTime != null && LocalDate.now().equals(bookingDate)) {
            // Khach dat online: gio den phai sau hien tai. Dat tai quay (counter=1): cho tre toi da 15 phut nhu khi tao don.
            java.time.LocalTime now = java.time.LocalTime.now().withSecond(0).withNano(0);
            boolean counter = "1".equals(req.getParameter("counter"));
            boolean past = counter
                    ? now.isAfter(java.time.LocalTime.of(0, 15)) && arrivalTime.isBefore(now.minusMinutes(15))
                    : !arrivalTime.isAfter(now);
            if (past) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_OK,
                        "Giờ đến " + arrivalTime + " đã qua. Vui lòng chọn giờ sau " + now + ".");
                return;
            }
        }
        if (slotId == null && arrivalTime != null && bookingDate != null) {
            try {
                List<com.romanticdining.entity.TimeSlot> open = spaceService.getOpenTimeSlotsByRestaurantAndDate(restaurantId, bookingDate);
                com.romanticdining.entity.TimeSlot ts = com.romanticdining.service.BookingService.resolveSlotForTime(open, arrivalTime);
                if (ts == null) {
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_OK,
                            "Giờ " + arrivalTime + " nằm ngoài giờ phục vụ của ngày đã chọn."
                                    + ("1".equals(req.getParameter("counter")) ? " Nhà hàng đã đóng / chưa mở cửa, không nhận khách vào bàn lúc này." : ""));
                    return;
                }
                if ("1".equals(req.getParameter("counter"))) {
                    // Khach vao an ngay: ngoi qua gio dong cua thi bao truoc khi chon ban
                    double dh = 0;
                    try { dh = Double.parseDouble(String.valueOf(req.getParameter("durationHours")).trim()); } catch (NumberFormatException ignored) { }
                    String closeErr = com.romanticdining.service.BookingService.stayPastCloseError(open, arrivalTime, dh);
                    if (closeErr != null) {
                        JsonResponseUtil.sendError(resp, HttpServletResponse.SC_OK, closeErr);
                        return;
                    }
                }
                slotId = ts.getSlotId();
            } catch (SQLException ex) {
                LOGGER.error("Resolve slot error", ex);
            }
        }

        if (slotId == null || bookingDate == null) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST,
                    "Thiếu tham số ngày hoặc giờ.");
            return;
        }

        Integer areaId = ValidationUtil.parseIntOrNull(req.getParameter("areaId"));
        Boolean windowOnly = "1".equals(req.getParameter("windowSide")) ? Boolean.TRUE : null;
        Boolean cityViewOnly = "1".equals(req.getParameter("cityView")) ? Boolean.TRUE : null;
        Boolean curtainOnly = "1".equals(req.getParameter("curtain")) ? Boolean.TRUE : null;
        Boolean quietOnly = "1".equals(req.getParameter("quiet")) ? Boolean.TRUE : null;

        try {
            // Ban chi bi coi la "da dat" khi co don con hieu luc TRUNG khoang gio khach ngoi
            double stayHours = 0;
            String dh = req.getParameter("durationHours");
            if (dh != null && !dh.isBlank()) {
                try {
                    stayHours = Double.parseDouble(dh.trim());
                } catch (NumberFormatException ignored) {
                    stayHours = 0;
                }
            }
            java.time.LocalTime[] win = RestaurantSpaceService.stayWindow(arrivalTime, stayHours);
            java.time.LocalTime winStart = win[0];
            java.time.LocalTime winEnd = win[1];
            List<DiningTable> tables = spaceService.getLiveTableMap(
                    restaurantId, bookingDate, slotId, areaId, windowOnly, cityViewOnly, curtainOnly, quietOnly,
                    winStart, winEnd);
            int availableCount = 0;
            for (DiningTable t : tables) {
                if ("AVAILABLE".equalsIgnoreCase(t.getCurrentSlotStatus())) availableCount++;
            }

            Map<String, Object> payload = new LinkedHashMap<>();
            payload.put("restaurantId", restaurantId);
            payload.put("slotId", slotId);
            payload.put("bookingDate", bookingDate);
            payload.put("availableCount", availableCount);
            // Ban kem khu vuc, do rieng tu, anh goc ngoi, tieu chi hen ho (cua so / view / rem / yen tinh)
            payload.put("tables", FloorMapJson.tables(tables));
            if ("1".equals(req.getParameter("withLayout"))) {
                // Tang & khu vuc (anh khong gian, do rieng tu, mo ta) cho the ban o trang dat ban
                payload.put("areas", FloorMapJson.areas(spaceService.getAreasByRestaurant(restaurantId)));
            }
            JsonResponseUtil.sendSuccess(resp, "Đã cập nhật trạng thái bàn theo khung giờ.", payload);
        } catch (SQLException ex) {
            LOGGER.error("Availability API query error", ex);
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR,
                    "Không thể kiểm tra lịch trống của bàn lúc này.");
        }
    }

    static Object parseBoundary(String json) {
        try {
            if (json != null && !json.isBlank()) return new com.google.gson.Gson().fromJson(json, List.class);
        } catch (RuntimeException ignored) {
            // du lieu cu khong hop le -> dung mac dinh
        }
        return List.of(List.of(30, 30), List.of(1160, 30), List.of(1160, 660), List.of(30, 660));
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        if (!"/api/booking/hold".equals(req.getServletPath())) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_METHOD_NOT_ALLOWED, "Method not allowed.");
            return;
        }

        Integer tableId = ValidationUtil.parseIntOrNull(req.getParameter("tableId"));
        Integer slotId = ValidationUtil.parseIntOrNull(req.getParameter("slotId"));
        LocalDate bookingDate = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));

        if (tableId == null || slotId == null || bookingDate == null) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST,
                    "Vui lòng chọn đầy đủ bàn, khung giờ và ngày hẹn.");
            return;
        }

        try {
            User current = SessionKeys.resolvePortalUser(req);
            if (current != null && !authService.isEmailVerified(current.getUserId())) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_FORBIDDEN,
                        "Vui lòng xác thực Email trước khi giữ chỗ đặt bàn.");
                return;
            }
            LocalDateTime holdExpiresAt = spaceService.holdTableTemporarily(
                    tableId, slotId, bookingDate, current != null ? current.getUserId() : null);
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("tableId", tableId);
            data.put("slotId", slotId);
            data.put("bookingDate", bookingDate);
            data.put("status", "HOLD_TEMPORARY");
            data.put("holdExpiresAt", holdExpiresAt);
            JsonResponseUtil.sendSuccess(resp,
                    "Đã giữ chỗ tạm thời thành công! Vui lòng hoàn tất đặt bàn trước khi hết giờ giữ chỗ.",
                    data);
        } catch (BusinessException ex) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_CONFLICT, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Table hold API error", ex);
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR,
                    "Lỗi hệ thống khi giữ chỗ bàn tạm thời.");
        }
    }
}
