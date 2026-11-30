package com.romanticdining.controller;

import com.romanticdining.config.ScheduledJobsManager;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.entity.CoupleCombo;
import com.romanticdining.entity.MenuItem;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.MenuComboService;
import com.romanticdining.service.RestaurantSpaceService;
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
import java.io.InputStream;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * Admin Menu Items, Couple Combos, Time Slots, Daily Stock Reset, Promo Pricing,
 * Affected Combo Alerts, Kitchen Prep Queue, Background Maintenance Job & Excel/PDF Export-Import:
 *   - Covers ALL 9 Admin/Kitchen UCs: R207, R208, R209, R210, R211, R212, R213, R214, R215.
 */
@WebServlet(name = "AdminMenuComboServlet", urlPatterns = {"/admin/menu", "/admin/combos"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminMenuComboServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminMenuComboServlet.class);
    private final MenuComboService menuService = new MenuComboService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
        String action = req.getParameter("action");
        String dateTag = LocalDate.now().toString();

        // R212: Export Excel (.xlsx)
        if ("exportExcel".equals(action)) {
            resp.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            resp.setHeader("Content-Disposition",
                    "attachment; filename=\"ThucDon_Combo_RomanticDining_" + dateTag + ".xlsx\"");
            try {
                menuService.exportMenuAndCombosExcel(restaurantId, resp.getOutputStream());
            } catch (SQLException ex) {
                LOGGER.error("Excel export failed", ex);
                resp.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể xuất file Excel thực đơn.");
            }
            return;
        }

        // R212: Export Binary PDF (.pdf)
        if ("exportPdf".equals(action)) {
            resp.setContentType("application/pdf");
            resp.setHeader("Content-Disposition",
                    "attachment; filename=\"BangGia_ThucDon_Combo_" + dateTag + ".pdf\"");
            try {
                menuService.exportMenuAndCombosPdf(restaurantId, resp.getOutputStream());
            } catch (SQLException ex) {
                LOGGER.error("PDF export failed", ex);
                resp.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể xuất file PDF bảng giá.");
            }
            return;
        }

        // R212: Printable UTF-8 Vietnamese Price List (Print-to-PDF)
        if ("printMenu".equals(action)) {
            try {
                req.setAttribute("menuItems", menuService.findAdminMenuItems(restaurantId, null));
                req.setAttribute("combos", menuService.findAdminCombos(restaurantId, null));
                req.setAttribute("restaurantId", restaurantId);
                req.setAttribute("printedDate", dateTag);
                req.getRequestDispatcher("/WEB-INF/views/admin/menu-print.jsp").forward(req, resp);
            } catch (SQLException ex) {
                LOGGER.error("Print menu view failed", ex);
                resp.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể tải bảng giá in PDF.");
            }
            return;
        }

        // R215: Download Excel Import Template (.xlsx)
        if ("downloadTemplate".equals(action)) {
            resp.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            resp.setHeader("Content-Disposition", "attachment; filename=\"Mau_Import_ThucDon_Combo.xlsx\"");
            menuService.exportExcelImportTemplate(resp.getOutputStream());
            return;
        }

        FlashMessageUtil.consumeToRequest(req);
        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String categoryFilter = ValidationUtil.trimOrNull(req.getParameter("category"));
        String stockFilter = ValidationUtil.trimOrNull(req.getParameter("stockStatus"));
        String promoFilter = ValidationUtil.trimOrNull(req.getParameter("promoStatus"));
        String prepFilter = ValidationUtil.trimOrNull(req.getParameter("prepStatus"));
        String kitchenKeyword = ValidationUtil.trimOrNull(req.getParameter("kitchenKeyword"));

        try {
            List<MenuItem> menuItems = menuService.findAdminMenuItems(restaurantId, keyword, categoryFilter, stockFilter);
            List<MenuItem> allMenuItems = menuService.findAdminMenuItems(null, null, null, null);
            List<CoupleCombo> combos = menuService.findAdminCombos(restaurantId, keyword, null, promoFilter);
            List<Map<String, Object>> affectedCombos = menuService.getAffectedCombosAlert();
            List<Map<String, Object>> kitchenQueue = menuService.getKitchenQueue(prepFilter, kitchenKeyword);
            List<TimeSlot> allTimeSlots = (restaurantId != null && restaurantId > 0)
                    ? spaceService.getTimeSlotsByRestaurant(restaurantId)
                    : spaceService.getAllTimeSlots();

            long outOfStockCount = allMenuItems.stream().filter(i -> "OUT_OF_STOCK".equalsIgnoreCase(i.getStatus())).count();
            long activePromoCount = combos.stream().filter(CoupleCombo::isPromoActiveNow).count();
            long pendingKitchenCount = kitchenQueue.stream().filter(q -> "PENDING".equals(q.get("prepStatus"))).count();

            req.setAttribute("restaurants", spaceService.findAllAdminRestaurants(null));
            req.setAttribute("menuItems", menuItems);
            req.setAttribute("allMenuItems", allMenuItems);
            req.setAttribute("combos", combos);
            req.setAttribute("affectedCombos", affectedCombos);
            req.setAttribute("kitchenQueue", kitchenQueue);
            req.setAttribute("allTimeSlots", allTimeSlots);
            req.setAttribute("scheduledJobs", ScheduledJobsManager.getJobStatuses());

            req.setAttribute("totalItemsCount", allMenuItems.size());
            req.setAttribute("outOfStockCount", outOfStockCount);
            req.setAttribute("activePromoCount", activePromoCount);
            req.setAttribute("pendingKitchenCount", pendingKitchenCount);
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin menu and combos", ex);
            FlashMessageUtil.setError(req, "Không thể tải dữ liệu thực đơn, combo và khung giờ.");
        }

        req.setAttribute("restaurantId", restaurantId);
        req.setAttribute("keyword", keyword);
        req.setAttribute("categoryFilter", categoryFilter);
        req.setAttribute("stockFilter", stockFilter);
        req.setAttribute("promoFilter", promoFilter);
        req.setAttribute("prepFilter", prepFilter);
        req.setAttribute("kitchenKeyword", kitchenKeyword);
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "menu");
        req.setAttribute("pageTitle", "Quản lý Thực đơn, Combo, Khung giờ & Bếp | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Thực đơn, Combo Cặp đôi, Khung giờ & Bếp");
        req.setAttribute("pageSubtitle", "Đủ 9 nghiệp vụ Admin/Bếp: Món ăn, Combo & món đổi, Khung giờ, Hết món đầu ngày, Ưu đãi, Cảnh báo, Bếp, Xuất PDF/Excel & Import hàng loạt");
        req.getRequestDispatcher("/WEB-INF/views/admin/menu-combos.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        Integer filterRestaurantId = ValidationUtil.parseIntOrNull(req.getParameter("filterRestaurantId"));

        try {
            if ("saveMenuItem".equals(action)) {
                MenuItem item = new MenuItem();
                item.setItemId(ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0));
                item.setRestaurantId(ValidationUtil.parseIntOrDefault(req.getParameter("restaurantId"), 0));
                item.setItemName(req.getParameter("itemName"));
                item.setCategory(req.getParameter("category"));
                item.setUnitPrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("unitPrice")));
                item.setVegetarian("1".equals(req.getParameter("isVegetarian")) || "on".equals(req.getParameter("isVegetarian")));
                item.setAllergenIngredients(req.getParameter("allergenIngredients"));
                item.setStatus(req.getParameter("status"));
                item.setImageUrl(ValidationUtil.trimOrNull(req.getParameter("imageUrl")));
                menuService.saveMenuItem(item, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu món ăn '" + item.getItemName() + "' vào thực đơn.");

            } else if ("toggleStock".equals(action)) {
                int itemId = ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0);
                String newStatus = req.getParameter("status");
                menuService.toggleMenuItemStock(itemId, newStatus, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã chuyển trạng thái kho món #" + itemId + " sang " + newStatus + ".");

            } else if ("restoreAllStock".equals(action)) {
                Integer targetRestId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
                int count = menuService.restoreAllMenuItemsToAvailable(targetRestId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã khôi phục đầu ngày " + count + " món ăn từ OUT_OF_STOCK sang AVAILABLE!");

            } else if ("deleteMenuItem".equals(action)) {
                menuService.deleteMenuItem(ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa món ăn khỏi danh mục.");

            } else if ("saveCombo".equals(action)) {
                CoupleCombo c = new CoupleCombo();
                c.setComboId(ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0));
                c.setRestaurantId(ValidationUtil.parseIntOrDefault(req.getParameter("restaurantId"), 0));
                c.setComboName(req.getParameter("comboName"));
                c.setComboType(req.getParameter("comboType"));
                c.setTotalItemsCount(ValidationUtil.parseIntOrDefault(req.getParameter("totalItemsCount"), 3));
                c.setComboPrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("comboPrice")));
                c.setPromotionalPrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("promotionalPrice")));
                c.setOccasionTag(ValidationUtil.trimOrNull(req.getParameter("occasionTag")));
                c.setApplicableSlotId(ValidationUtil.parseIntOrNull(req.getParameter("applicableSlotId")));
                c.setPromoStartDate(ValidationUtil.parseDateOrNull(req.getParameter("promoStartDate")));
                c.setPromoEndDate(ValidationUtil.parseDateOrNull(req.getParameter("promoEndDate")));
                c.setDescription(req.getParameter("description"));
                c.setStatus(req.getParameter("status"));
                menuService.saveCombo(c, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu Combo cặp đôi & cấu hình ưu đãi thành công.");

            } else if ("deleteCombo".equals(action)) {
                menuService.deleteCombo(ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa Combo cặp đôi.");

            } else if ("toggleComboStatus".equals(action)) {
                int comboId = ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0);
                String newStatus = req.getParameter("status");
                menuService.toggleComboStatus(comboId, newStatus, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái Combo #" + comboId + " -> " + newStatus);

            } else if ("clearPromo".equals(action)) {
                int comboId = ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0);
                menuService.clearComboPromotion(comboId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã gỡ bỏ giá khuyến mãi & dịp ưu đãi của Combo #" + comboId + ".");

            } else if ("addComboDetail".equals(action)) {
                menuService.addComboDetail(
                        ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0),
                        ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0),
                        ValidationUtil.parseIntOrDefault(req.getParameter("quantity"), 1),
                        "1".equals(req.getParameter("isOptionalSwap")) || "on".equals(req.getParameter("isOptionalSwap")),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã thêm món vào chi tiết Combo và tự động cập nhật tổng số món.");

            } else if ("deleteComboDetail".equals(action)) {
                menuService.deleteComboDetail(ValidationUtil.parseIntOrDefault(req.getParameter("comboDetailId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã gỡ món khỏi Combo và tự động đồng bộ tổng số món.");

            } else if ("toggleDetailSwap".equals(action)) {
                menuService.toggleComboDetailSwap(ValidationUtil.parseIntOrDefault(req.getParameter("comboDetailId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật quyền cho phép đổi món trong Combo.");

            } else if ("replaceComboItem".equals(action)) {
                menuService.replaceComboDetailItem(
                        ValidationUtil.parseIntOrDefault(req.getParameter("comboDetailId"), 0),
                        ValidationUtil.parseIntOrDefault(req.getParameter("newItemId"), 0),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã thay thế món hết hàng trong Combo bằng món còn hàng!");

            } else if ("saveTimeSlot".equals(action)) {
                TimeSlot slot = new TimeSlot();
                slot.setSlotId(ValidationUtil.parseIntOrDefault(req.getParameter("slotId"), 0));
                slot.setRestaurantId(ValidationUtil.parseIntOrDefault(req.getParameter("restaurantId"), 0));
                slot.setSlotName(req.getParameter("slotName"));
                slot.setStartTime(ValidationUtil.parseTimeOrNull(req.getParameter("startTime")));
                slot.setEndTime(ValidationUtil.parseTimeOrNull(req.getParameter("endTime")));
                slot.setSlotSurcharge(ValidationUtil.parseBigDecimalOrNull(req.getParameter("slotSurcharge")));
                spaceService.saveTimeSlot(slot, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu khung giờ phục vụ '" + slot.getSlotName() + "'.");

            } else if ("deleteTimeSlot".equals(action)) {
                spaceService.deleteTimeSlot(ValidationUtil.parseIntOrDefault(req.getParameter("slotId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa khung giờ phục vụ.");

            } else if ("updatePrepStatus".equals(action)) {
                menuService.updateKitchenPrepStatus(
                        ValidationUtil.parseIntOrDefault(req.getParameter("detailId"), 0),
                        req.getParameter("prepStatus"),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã cập nhật tiến độ chế biến bếp.");

            } else if ("runComboJob".equals(action)) {
                MenuComboService.ComboMaintenanceSummary res = ScheduledJobsManager.runComboMaintenanceJob(actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Job kiểm tra Combo hoàn tất: Đã gỡ " + res.expiredPromosCleared()
                        + " khuyến mãi quá hạn · Phát hiện " + res.affectedCombosCount() + " dòng combo bị ảnh hưởng hết món.");

            } else if ("importExcel".equals(action)) {
                int targetRestId = ValidationUtil.parseIntOrDefault(req.getParameter("importRestaurantId"), 1);
                Part excelPart = req.getPart("excelFile");
                if (excelPart == null || excelPart.getSize() == 0) {
                    throw new BusinessException("Vui lòng chọn file Excel (.xlsx) cần import.");
                }
                try (InputStream is = excelPart.getInputStream()) {
                    MenuComboDAO.ExcelImportResult res =
                            menuService.importMenuAndCombosFromExcel(targetRestId, is, actor.getUserId());
                    FlashMessageUtil.setSuccess(req, "Import Excel thành công! Món ăn: +" + res.menuInserted()
                            + " mới, cập nhật " + res.menuUpdated() + " món | Combo: +" + res.comboInserted()
                            + " mới, cập nhật " + res.comboUpdated() + " combo.");
                }
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Admin menu/combo action failed", ex);
            FlashMessageUtil.setError(req, "Lỗi xử lý dữ liệu thực đơn/Excel. Vui lòng kiểm tra lại định dạng.");
        }

        String redirect = req.getContextPath() + "/admin/menu"
                + (filterRestaurantId != null ? "?restaurantId=" + filterRestaurantId : "");
        resp.sendRedirect(redirect);
    }
}
