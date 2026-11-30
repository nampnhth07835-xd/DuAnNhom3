package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantArea;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.Part;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;

/**
 * Admin Areas, Floor-Plan Tables & Table Photos Management Controller (/admin/areas, /admin/tables).
 */
@WebServlet(name = "AdminAreaTableServlet", urlPatterns = {"/admin/areas", "/admin/tables"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminAreaTableServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminAreaTableServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));

        try {
            List<Restaurant> restaurants = spaceService.findAllAdminRestaurants(null);
            if (restaurantId == null && !restaurants.isEmpty()) {
                restaurantId = restaurants.get(0).getRestaurantId();
            }

            req.setAttribute("restaurants", restaurants);
            req.setAttribute("selectedRestaurantId", restaurantId);

            if (restaurantId != null) {
                String[] floorShape = spaceService.getRestaurantFloorShape(restaurantId);
                req.setAttribute("floorShapePreset", floorShape[0]);
                req.setAttribute("floorBoundaryPoints", floorShape[1]);
                req.setAttribute("areas", spaceService.getAreasByRestaurant(restaurantId));
                req.setAttribute("walls", spaceService.getFloorPlanWalls(restaurantId));
                req.setAttribute("tables", spaceService.getLiveTableMap(
                        restaurantId, LocalDate.now(), null, null, null, null, null, null));
            }
            req.setAttribute("activeTab", ValidationUtil.isBlank(req.getParameter("tab")) ? "svg" : req.getParameter("tab"));
        } catch (SQLException ex) {
            LOGGER.error("Error loading areas and tables", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách khu vực và sơ đồ bàn.");
        }

        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "areas");
        req.setAttribute("pageTitle", "Khu vực & Sơ đồ Bàn | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Khu vực & Sơ đồ Bàn");
        req.setAttribute("pageSubtitle", "Thiết lập phòng VIP, ban công, cấu hình vị trí bàn, phụ phí riêng tư và ảnh thực tế");
        req.getRequestDispatcher("/WEB-INF/views/admin/areas-tables.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));

        try {
            if ("saveFloorPlanSvg".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                String payload = req.getParameter("layoutJson");
                java.util.Map<String, Integer> stats = spaceService.saveSvgFloorPlanJson(
                        restaurantId, payload, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu sơ đồ không gian 2D SVG thành công ("
                        + stats.get("areas") + " khu vực · " + stats.get("walls") + " tường/cửa · " + stats.get("tables") + " bàn).");

            } else if ("saveArea".equals(action)) {
                RestaurantArea area = new RestaurantArea();
                area.setAreaId(ValidationUtil.parseIntOrDefault(req.getParameter("areaId"), 0));
                area.setRestaurantId(ValidationUtil.parseIntOrDefault(req.getParameter("restaurantId"), 0));
                area.setAreaName(req.getParameter("areaName"));
                area.setPrivacyLevel(req.getParameter("privacyLevel"));
                area.setDescription(req.getParameter("description"));
                area.setColorTheme(ValidationUtil.isBlank(req.getParameter("colorTheme")) ? "#FCE4EC" : req.getParameter("colorTheme"));
                area.setPosX(ValidationUtil.parseIntOrDefault(req.getParameter("posX"), 60));
                area.setPosY(ValidationUtil.parseIntOrDefault(req.getParameter("posY"), 60));
                area.setWidth(ValidationUtil.parseIntOrDefault(req.getParameter("width"), 420));
                area.setHeight(ValidationUtil.parseIntOrDefault(req.getParameter("height"), 260));
                spaceService.saveArea(area, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu thông tin khu vực không gian.");

            } else if ("deleteArea".equals(action)) {
                Integer areaId = ValidationUtil.parseIntOrNull(req.getParameter("areaId"));
                if (areaId == null) throw new BusinessException("Thiếu mã khu vực.");
                spaceService.deleteArea(areaId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa khu vực #" + areaId + ".");

            } else if ("saveTable".equals(action)) {
                DiningTable t = new DiningTable();
                t.setTableId(ValidationUtil.parseIntOrDefault(req.getParameter("tableId"), 0));
                t.setAreaId(ValidationUtil.parseIntOrDefault(req.getParameter("areaId"), 0));
                t.setTableNumber(req.getParameter("tableNumber"));
                t.setCapacity(ValidationUtil.parseIntOrDefault(req.getParameter("capacity"), 2));
                t.setWindowSide(isChecked(req.getParameter("windowSide")));
                t.setHasCityView(isChecked(req.getParameter("hasCityView")));
                t.setHasCurtainDivider(isChecked(req.getParameter("hasCurtainDivider")));
                t.setQuietZone(isChecked(req.getParameter("quietZone")));
                BigDecimal surcharge = ValidationUtil.parseBigDecimalOrNull(req.getParameter("surcharge"));
                t.setSurcharge(surcharge != null ? surcharge : BigDecimal.ZERO);
                t.setStatus(ValidationUtil.isBlank(req.getParameter("status")) ? "AVAILABLE" : req.getParameter("status"));
                t.setShapeType(ValidationUtil.isBlank(req.getParameter("shapeType")) ? "ROUND" : req.getParameter("shapeType"));
                t.setViewDescription(ValidationUtil.trimOrNull(req.getParameter("viewDescription")));

                String photoUrl = ValidationUtil.trimOrNull(req.getParameter("photoUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part photoPart = req.getPart("tablePhotoFile");
                    String uploaded = FileUploadUtil.saveImage(photoPart, getServletContext(), "tables");
                    if (uploaded != null) photoUrl = uploaded;
                }

                spaceService.saveTable(t, photoUrl, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu cấu hình bàn " + t.getTableNumber() + ".");

            } else if ("deleteTable".equals(action)) {
                Integer tableId = ValidationUtil.parseIntOrNull(req.getParameter("tableId"));
                if (tableId == null) throw new BusinessException("Thiếu mã bàn.");
                spaceService.deleteTable(tableId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa bàn #" + tableId + ".");

            } else if ("addTablePhoto".equals(action)) {
                Integer tableId = ValidationUtil.parseIntOrNull(req.getParameter("tableId"));
                if (tableId == null) throw new BusinessException("Thiếu mã bàn.");
                String photoUrl = ValidationUtil.trimOrNull(req.getParameter("photoUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("tablePhotoFile");
                    String uploaded = FileUploadUtil.saveImage(part, getServletContext(), "tables");
                    if (uploaded != null) photoUrl = uploaded;
                }
                spaceService.addTablePhoto(tableId, photoUrl, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã tải thêm ảnh thực tế cho bàn #" + tableId + ".");

            } else if ("deleteTablePhoto".equals(action)) {
                Integer photoId = ValidationUtil.parseIntOrNull(req.getParameter("photoId"));
                if (photoId == null) throw new BusinessException("Thiếu mã ảnh.");
                spaceService.deleteTablePhoto(photoId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa ảnh bàn.");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin area/table write error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu khu vực/bàn vào cơ sở dữ liệu.");
        }

        String redirect = req.getContextPath() + "/admin/areas"
                + (restaurantId != null ? "?restaurantId=" + restaurantId : "");
        resp.sendRedirect(redirect);
    }

    private boolean isChecked(String val) {
        return "1".equals(val) || "true".equalsIgnoreCase(val) || "on".equalsIgnoreCase(val);
    }
}
