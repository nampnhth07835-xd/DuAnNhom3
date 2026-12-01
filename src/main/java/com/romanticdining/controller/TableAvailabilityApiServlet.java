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

        if (restaurantId == null || slotId == null || bookingDate == null) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST,
                    "Thiếu tham số restaurantId, slotId hoặc bookingDate.");
            return;
        }

        Integer areaId = ValidationUtil.parseIntOrNull(req.getParameter("areaId"));
        Boolean windowOnly = "1".equals(req.getParameter("windowSide")) ? Boolean.TRUE : null;
        Boolean cityViewOnly = "1".equals(req.getParameter("cityView")) ? Boolean.TRUE : null;
        Boolean curtainOnly = "1".equals(req.getParameter("curtain")) ? Boolean.TRUE : null;
        Boolean quietOnly = "1".equals(req.getParameter("quiet")) ? Boolean.TRUE : null;

        try {
            List<DiningTable> tables = spaceService.getLiveTableMap(
                    restaurantId, bookingDate, slotId, areaId, windowOnly, cityViewOnly, curtainOnly, quietOnly);
            int availableCount = spaceService.countAvailableTables(restaurantId, bookingDate, slotId);

            Map<String, Object> payload = new LinkedHashMap<>();
            payload.put("restaurantId", restaurantId);
            payload.put("slotId", slotId);
            payload.put("bookingDate", bookingDate);
            payload.put("availableCount", availableCount);
            payload.put("tables", tables);
            JsonResponseUtil.sendSuccess(resp, "Đã cập nhật trạng thái bàn theo khung giờ.", payload);
        } catch (SQLException ex) {
            LOGGER.error("Availability API query error", ex);
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR,
                    "Không thể kiểm tra lịch trống của bàn lúc này.");
        }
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
            jakarta.servlet.http.HttpSession session = req.getSession(false);
            User current = (session != null) ? (User) session.getAttribute(SessionKeys.CURRENT_USER) : null;
            if (current != null && !authService.isEmailVerified(current.getUserId())) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_FORBIDDEN,
                        "Vui lòng xác thực Email trước khi giữ chỗ đặt bàn.");
                return;
            }
            LocalDateTime holdExpiresAt = spaceService.holdTableTemporarily(tableId, slotId, bookingDate);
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
