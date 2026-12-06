package com.romanticdining.controller;

import com.romanticdining.dao.SystemParameterDAO;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantPolicy;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Trang Quan ly tham so (/admin/parameters): tham so he thong (thoi han coc, so ngay dat truoc,
 * thoi luong ngoi, tai khoan nhan tien), chinh sach coc/huy cua nha hang va khung gio phuc vu.
 */
@WebServlet(name = "AdminParameterServlet", urlPatterns = {"/admin/parameters"})
public class AdminParameterServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminParameterServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final SystemParameterDAO parameterDAO = new SystemParameterDAO();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        Integer restaurantId = getIntOrNull(req, "restaurantId");
        try {
            List<Map<String, Object>> params = parameterDAO.findForAdmin();
            Map<String, List<Map<String, Object>>> grouped = new LinkedHashMap<>();
            for (Map<String, Object> p : params) {
                grouped.computeIfAbsent(String.valueOf(p.get("group")), k -> new java.util.ArrayList<>()).add(p);
            }
            req.setAttribute("paramGroups", grouped);

            List<Restaurant> restaurants = spaceService.findAllAdminRestaurants(null);
            if (restaurantId == null && !restaurants.isEmpty()) {
                restaurantId = restaurants.get(0).getRestaurantId();
            }
            req.setAttribute("restaurants", restaurants);
            req.setAttribute("selectedRestaurantId", restaurantId);
            if (restaurantId != null) {
                req.setAttribute("policy", spaceService.getRestaurantPolicy(restaurantId));
                req.setAttribute("timeSlots", spaceService.getTimeSlotsByRestaurant(restaurantId));
            }
        } catch (Exception e) {
            LOGGER.error("Loi tai trang tham so", e);
            req.setAttribute("errorMessage", "Không thể tải dữ liệu tham số.");
        }
        forwardAdminView(req, resp, "/WEB-INF/views/admin/parameters.jsp", "parameters",
                "Quản lý tham số | L'Amour Ops",
                "Quản lý tham số hệ thống",
                "Chỉnh thời hạn cọc, số ngày đặt trước, tài khoản nhận tiền, chính sách cọc/hủy và khung giờ phục vụ");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        Integer restaurantId = getIntOrNull(req, "restaurantId");
        try {
            if ("saveParams".equals(action)) {
                Map<String, String> input = new HashMap<>();
                for (SystemParameterDAO.ParamDef d : SystemParameterDAO.DEFINITIONS) {
                    String v = req.getParameter("param_" + d.key());
                    if (v != null) input.put(d.key(), v.trim());
                }
                try {
                    parameterDAO.saveAll(input, actorId);
                } catch (IllegalArgumentException iae) {
                    throw new BusinessException(iae.getMessage());
                }
                FlashMessageUtil.setSuccess(req, "Đã lưu tham số hệ thống.");

            } else if ("savePolicy".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                RestaurantPolicy p = new RestaurantPolicy();
                p.setRestaurantId(restaurantId);
                p.setCancellationLeadHours(getInt(req, "cancellationLeadHours", 24));
                p.setRefundPercentage(getDecimal(req, "refundPercentage"));
                p.setDepositRequirementPercent(getDecimal(req, "depositRequirementPercent"));
                p.setMaxHoldTimeMinutes(getInt(req, "maxHoldTimeMinutes", 15));
                p.setPolicyTerms(req.getParameter("policyTerms"));
                spaceService.savePolicy(p, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu chính sách cọc & hủy.");

            } else if ("saveSlot".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                TimeSlot slot = new TimeSlot();
                slot.setSlotId(getInt(req, "slotId", 0));
                slot.setRestaurantId(restaurantId);
                slot.setSlotName(req.getParameter("slotName"));
                slot.setStartTime(getTime(req, "startTime"));
                slot.setEndTime(getTime(req, "endTime"));
                BigDecimal surcharge = getDecimal(req, "slotSurcharge");
                slot.setSlotSurcharge(surcharge != null ? surcharge : BigDecimal.ZERO);
                spaceService.saveTimeSlot(slot, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu khung giờ '" + slot.getSlotName() + "'.");

            } else if ("deleteSlot".equals(action)) {
                Integer slotId = getIntOrNull(req, "slotId");
                if (slotId == null) throw new BusinessException("Thiếu mã khung giờ.");
                spaceService.deleteTimeSlot(slotId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa khung giờ.");

            } else {
                throw new BusinessException("Thao tác không hợp lệ.");
            }
        } catch (Exception e) {
            handleWriteError(req, LOGGER, "Loi luu tham so", e, "Không thể lưu thay đổi. Vui lòng thử lại.");
        }
        String target = req.getContextPath() + "/admin/parameters"
                + (restaurantId != null ? "?restaurantId=" + restaurantId : "");
        resp.sendRedirect(target);
    }
}
