package com.romanticdining.controller;

import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantArea;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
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
public class AdminAreaTableServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminAreaTableServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        Integer restaurantId = getIntOrNull(req, "restaurantId");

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
            req.setAttribute("activeTab", ValidationUtil.isBlank(req.getParameter("tab")) ? "areas" : req.getParameter("tab"));
        } catch (SQLException ex) {
            LOGGER.error("Error loading areas and tables", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách khu vực và sơ đồ bàn.");
        }

        forwardAdminView(req, resp, "/WEB-INF/views/admin/areas-tables.jsp", "areas",
                "Tầng, khu vực & bàn | L'Amour Ops",
                "Quản lý tầng, khu vực & bàn",
                "Thiết lập tầng, khu vực (ảnh không gian, độ riêng tư), bàn (sức chứa, phụ phí, tiêu chí hẹn hò) và ảnh góc ngồi");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        Integer restaurantId = getIntOrNull(req, "restaurantId");

        try {
            if ("saveFloorPlanSvg".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                String payload = req.getParameter("layoutJson");
                java.util.Map<String, Integer> stats = spaceService.saveSvgFloorPlanJson(
                        restaurantId, payload, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu sơ đồ không gian 2D SVG thành công ("
                        + stats.get("areas") + " khu vực · " + stats.get("walls") + " tường/cửa · " + stats.get("tables") + " bàn).");

            } else if ("saveArea".equals(action)) {
                RestaurantArea area = new RestaurantArea();
                area.setAreaId(getInt(req, "areaId", 0));
                area.setRestaurantId(getInt(req, "restaurantId", 0));
                area.setAreaName(req.getParameter("areaName"));
                area.setPrivacyLevel(req.getParameter("privacyLevel"));
                area.setDescription(req.getParameter("description"));
                area.setColorTheme(ValidationUtil.isBlank(req.getParameter("colorTheme")) ? "#FCE4EC" : req.getParameter("colorTheme"));
                area.setPosX(getInt(req, "posX", 60));
                area.setPosY(getInt(req, "posY", 60));
                area.setWidth(getInt(req, "width", 420));
                area.setHeight(getInt(req, "height", 260));
                area.setFloorNumber(Math.max(1, Math.min(20, getInt(req, "floorNumber", 1))));
                area.setFloorName(getStr(req, "floorName"));
                // Anh khong gian khu vuc: tai file len (thu muc media) hoac nhap URL; bo trong = giu anh cu
                String cover = uploadImage(req, "coverImageFile", "media", "coverImageUrl");
                if ("1".equals(getStr(req, "removeCover"))) cover = null;
                area.setCoverImageUrl(cover);
                spaceService.saveArea(area, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu thông tin khu vực không gian.");

            } else if ("deleteArea".equals(action)) {
                Integer areaId = getIntOrNull(req, "areaId");
                if (areaId == null) throw new BusinessException("Thiếu mã khu vực.");
                spaceService.deleteArea(areaId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa khu vực #" + areaId + ".");

            } else if ("saveTable".equals(action)) {
                DiningTable t = new DiningTable();
                t.setTableId(getInt(req, "tableId", 0));
                t.setAreaId(getInt(req, "areaId", 0));
                t.setTableNumber(req.getParameter("tableNumber"));
                t.setCapacity(getInt(req, "capacity", 2));
                t.setWindowSide(isChecked(req, "windowSide"));
                t.setHasCityView(isChecked(req, "hasCityView"));
                t.setHasCurtainDivider(isChecked(req, "hasCurtainDivider"));
                t.setQuietZone(isChecked(req, "quietZone"));
                BigDecimal surcharge = getDecimal(req, "surcharge");
                t.setSurcharge(surcharge != null ? surcharge : BigDecimal.ZERO);
                t.setStatus(ValidationUtil.isBlank(req.getParameter("status")) ? "AVAILABLE" : req.getParameter("status"));
                t.setShapeType(ValidationUtil.isBlank(req.getParameter("shapeType")) ? "ROUND" : req.getParameter("shapeType"));
                t.setViewDescription(getStr(req, "viewDescription"));

                String photoUrl = uploadImage(req, "tablePhotoFile", "tables", "photoUrl");
                spaceService.saveTable(t, photoUrl, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu cấu hình bàn " + t.getTableNumber() + ".");

            } else if ("deleteTable".equals(action)) {
                Integer tableId = getIntOrNull(req, "tableId");
                if (tableId == null) throw new BusinessException("Thiếu mã bàn.");
                spaceService.deleteTable(tableId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa bàn #" + tableId + ".");

            } else if ("addTablePhoto".equals(action)) {
                Integer tableId = getIntOrNull(req, "tableId");
                if (tableId == null) throw new BusinessException("Thiếu mã bàn.");
                String photoUrl = uploadImage(req, "tablePhotoFile", "tables", "photoUrl");
                spaceService.addTablePhoto(tableId, photoUrl, actorId);
                FlashMessageUtil.setSuccess(req, "Đã tải thêm ảnh thực tế cho bàn #" + tableId + ".");

            } else if ("deleteTablePhoto".equals(action)) {
                Integer photoId = getIntOrNull(req, "photoId");
                if (photoId == null) throw new BusinessException("Thiếu mã ảnh.");
                spaceService.deleteTablePhoto(photoId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa ảnh bàn.");

            } else if ("replaceTablePhoto".equals(action)) {
                // Doi anh ngay tai cho, giu nguyen vi tri anh (anh chinh van la anh chinh)
                Integer photoId = getIntOrNull(req, "photoId");
                if (photoId == null) throw new BusinessException("Thiếu mã ảnh.");
                String photoUrl = uploadImage(req, "tablePhotoFile", "tables", "photoUrl");
                spaceService.replaceTablePhoto(photoId, photoUrl, actorId);
                FlashMessageUtil.setSuccess(req, "Đã đổi ảnh bàn.");

            } else if ("primaryTablePhoto".equals(action)) {
                Integer photoId = getIntOrNull(req, "photoId");
                if (photoId == null) throw new BusinessException("Thiếu mã ảnh.");
                spaceService.makePrimaryTablePhoto(photoId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã đặt làm ảnh chính của bàn.");
            }
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin area/table write error", ex,
                    "Lỗi lưu khu vực/bàn vào cơ sở dữ liệu.");
        }

        String redirectUrl = "/admin/areas" + (restaurantId != null ? "?restaurantId=" + restaurantId : "");
        String returnTab = getStr(req, "returnTab");
        if (returnTab != null && !returnTab.isBlank()) {
            redirectUrl += (redirectUrl.contains("?") ? "&" : "?") + "tab=" + returnTab;
        }
        // Dang sua anh cua mot ban: quay lai mo tiep trang sua ban do
        Integer returnEdit = getIntOrNull(req, "returnEdit");
        if (returnEdit != null && returnEdit > 0) {
            redirectUrl += (redirectUrl.contains("?") ? "&" : "?") + "editTable=" + returnEdit;
        }
        redirectTo(req, resp, redirectUrl);
    }
}
