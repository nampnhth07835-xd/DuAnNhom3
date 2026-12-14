package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.config.ScheduledJobsManager;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.entity.CoupleCombo;
import com.romanticdining.entity.MenuItem;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.MenuComboService;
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
import java.io.InputStream;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * ==============================================================================
 * [VŨ - TỔNG HỢP 9 CHỨC NĂNG ADMIN / BẾP] Controller: /admin/menu & /admin/combos
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Mẹo tìm nhanh trong IntelliJ: nhấn Ctrl + Shift + F, gõ "[VŨ - R207]" .. "[VŨ - R215]"
 * ------------------------------------------------------------------------------
 *  - [VŨ - R207] Quản lý danh mục Món ăn (Xem/Tìm/Lọc/Thêm/Sửa/Xóa menu_items)
 *  - [VŨ - R208] Quản lý Combo cặp đôi (CRUD couple_combos, món đổi combo_details, Job ngầm)
 *  - [VŨ - R209] Tiếp nhận & chế biến món ăn tại Bếp (booking_menu_item_details.prep_status)
 *  - [VŨ - R210] Quản lý khung giờ phục vụ (CRUD time_slots ngay tại /admin/menu & /admin/slots)
 *  - [VŨ - R211] Quản lý trạng thái phục vụ theo ngày (AVAILABLE <-> OUT_OF_STOCK & bật lại đầu ngày)
 *  - [VŨ - R212] Export bảng giá Thực đơn & Combo (Excel .xlsx / PDF nhị phân .pdf / Bản in PDF)
 *  - [VŨ - R213] Thiết lập giá ưu đãi Combo theo Dịp đặc biệt & Khung giờ (promotional_price, occasion_tag)
 *  - [VŨ - R214] Cảnh báo & xử lý nhanh Combo đang có món tạm ngưng (thay món / mở bán lại / ẩn combo)
 *  - [VŨ - R215] Import hàng loạt Món ăn & Combo từ Excel (.xlsx 2 sheet + tải file mẫu)
 * ==============================================================================
 */
@WebServlet(name = "AdminMenuComboServlet", urlPatterns = {"/admin/menu", "/admin/combos"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminMenuComboServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminMenuComboServlet.class);
    private final MenuComboService menuService = new MenuComboService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        Integer restaurantId = AppConfig.getPrimaryRestaurantId();
        String action = req.getParameter("action");
        String dateTag = LocalDate.now().toString();

        // [VŨ - R212] Export danh mục thực đơn & Bảng giá Combo ra file Excel (.xlsx) bằng Apache POI
        // Cách hoạt động: lấy danh sách món + combo từ DB -> ghi 2 sheet (Thuc_Don_Mon_Le, Combo_Cap_Doi) trực tiếp ra response stream.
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

        // [VŨ - R212] Export bảng giá Thực đơn & Combo ra file PDF nhị phân (.pdf) bằng SimplePdfExporter
        // Cách hoạt động: dựng tài liệu PDF 1.4 nhiều trang (header + bảng Combo + bảng Món lẻ) trả về Content-Type application/pdf.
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

        // [VŨ - R212] Bản in PDF tiếng Việt có dấu (Print-to-PDF) -> forward sang menu-print.jsp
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

        // [VŨ - R215] Tải file Excel mẫu chuẩn (.xlsx gồm 2 sheet: Món lẻ & Combo) để Admin điền rồi Import
        if ("downloadTemplate".equals(action)) {
            resp.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            resp.setHeader("Content-Disposition", "attachment; filename=\"Mau_Import_ThucDon_Combo.xlsx\"");
            menuService.exportExcelImportTemplate(resp.getOutputStream());
            return;
        }

        FlashMessageUtil.consumeToRequest(req);
        // [VŨ - R207, R208, R209, R211, R213] Nhận các tham số lọc từ thanh tìm kiếm trên /admin/menu
        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String categoryFilter = ValidationUtil.trimOrNull(req.getParameter("category"));
        String stockFilter = ValidationUtil.trimOrNull(req.getParameter("stockStatus"));
        String promoFilter = ValidationUtil.trimOrNull(req.getParameter("promoStatus"));
        String prepFilter = ValidationUtil.trimOrNull(req.getParameter("prepStatus"));
        String kitchenKeyword = ValidationUtil.trimOrNull(req.getParameter("kitchenKeyword"));

        try {
            // Khóa dữ liệu về nhà hàng chính La Vie en Rose (app.primaryRestaurantId=1)
            Restaurant primaryRestaurant = spaceService.getRestaurantById(restaurantId, null);
            // [VŨ - R207 & R211] Tải danh sách món ăn theo bộ lọc (nhóm, trạng thái phục vụ, từ khóa)
            List<MenuItem> menuItems = menuService.findAdminMenuItems(restaurantId, keyword, categoryFilter, stockFilter);
            List<MenuItem> allMenuItems = menuService.findAdminMenuItems(restaurantId, null, null, null);
            // [VŨ - R208 & R213] Tải danh sách Combo cặp đôi kèm chi tiết món (combo_details) & trạng thái ưu đãi
            List<CoupleCombo> combos = menuService.findAdminCombos(restaurantId, keyword, null, promoFilter);
            // [VŨ - R214] Quét các Combo đang ACTIVE nhưng chứa món bị tạm ngưng (OUT_OF_STOCK) để cảnh báo
            List<Map<String, Object>> affectedCombos = menuService.getAffectedCombosAlert(restaurantId);
            // [VŨ - R209] Tải hàng đợi món ăn cần Bếp chế biến (kèm ghi chú dị ứng & lịch lên món của khách)
            List<Map<String, Object>> kitchenQueue = menuService.getKitchenQueue(restaurantId, prepFilter, kitchenKeyword);
            // [VŨ - R210] Tải danh sách khung giờ phục vụ (time_slots) của nhà hàng
            List<TimeSlot> allTimeSlots = spaceService.getTimeSlotsByRestaurant(restaurantId);

            long outOfStockCount = allMenuItems.stream().filter(i -> "OUT_OF_STOCK".equalsIgnoreCase(i.getStatus())).count();
            long activePromoCount = combos.stream().filter(CoupleCombo::isPromoActiveNow).count();
            long pendingKitchenCount = kitchenQueue.stream().filter(q -> "PREPARING".equals(q.get("prepStatus"))).count(); // khach dang ngoi, can lam ngay

            req.setAttribute("primaryRestaurant", primaryRestaurant);
            req.setAttribute("restaurants", List.of(primaryRestaurant));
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
        req.setAttribute("pageTitle", "Quản lý thực đơn, combo, khung giờ & bếp | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý thực đơn, combo cặp đôi, khung giờ & bếp");
        req.setAttribute("pageSubtitle", "Nhà hàng la vie en rose — Món ăn, combo & món đổi, khung giờ, bật/tắt phục vụ, ưu đãi, bếp & xuất/nhập PDF/Excel");
        req.getRequestDispatcher("/WEB-INF/views/admin/menu-combos.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        User actor = SessionKeys.getAdminUser(req);
        String action = req.getParameter("action");
        int primaryRestId = AppConfig.getPrimaryRestaurantId();

        try {
            // [VŨ - R207] Thêm mới hoặc Cập nhật món ăn (INSERT/UPDATE menu_items + ghi staff_audit_logs)
            if ("saveMenuItem".equals(action)) {
                MenuItem item = new MenuItem();
                item.setItemId(ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0));
                item.setRestaurantId(primaryRestId);
                item.setItemName(req.getParameter("itemName"));
                item.setCategory(req.getParameter("category"));
                item.setUnitPrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("unitPrice")));
                item.setVegetarian("1".equals(req.getParameter("isVegetarian")) || "on".equals(req.getParameter("isVegetarian")));
                item.setAllergenIngredients(req.getParameter("allergenIngredients"));
                item.setStatus(req.getParameter("status"));
                item.setImageUrl(resolveImageUrl(req, "menu"));
                menuService.saveMenuItem(item, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu món ăn '" + item.getItemName() + "' vào thực đơn.");

            // [VŨ - R211] Bật/Tắt nhanh trạng thái phục vụ 1 món theo ngày (AVAILABLE <-> OUT_OF_STOCK)
            } else if ("toggleStock".equals(action)) {
                int itemId = ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0);
                String newStatus = req.getParameter("status");
                menuService.toggleMenuItemStock(itemId, newStatus, actor.getUserId());
                String label = "AVAILABLE".equalsIgnoreCase(newStatus) ? "Đang phục vụ" : "Tạm ngưng phục vụ";
                FlashMessageUtil.setSuccess(req, "Đã chuyển món #" + itemId + " sang trạng thái: " + label + ".");

            // [VŨ - R211] Bật phục vụ lại toàn bộ món đang tạm ngưng vào đầu ngày mới (bulk UPDATE menu_items)
            } else if ("restoreAllStock".equals(action)) {
                int count = menuService.restoreAllMenuItemsToAvailable(primaryRestId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã bật phục vụ lại đầu ngày cho " + count + " món ăn!");

            // [VŨ - R207] Xóa món ăn (chỉ cho xóa nếu chưa thuộc combo_details hoặc booking_menu_item_details)
            } else if ("deleteMenuItem".equals(action)) {
                menuService.deleteMenuItem(ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa món ăn khỏi danh mục.");

            // [VŨ - R208 & R213] Thêm/Sửa Combo cặp đôi & Thiết lập giá ưu đãi theo Dịp đặc biệt + Khung giờ
            // Cách hoạt động: Service kiểm tra giá KM < giá gốc, ngày kết thúc >= ngày bắt đầu rồi lưu couple_combos.
            } else if ("saveCombo".equals(action)) {
                CoupleCombo c = new CoupleCombo();
                c.setComboId(ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0));
                c.setRestaurantId(primaryRestId);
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
                c.setImageUrl(resolveImageUrl(req, "combos"));
                c.setStatus(req.getParameter("status"));
                // Danh sach mon trong form (moi o: detailItemId / detailQty / detailSwap cung thu tu); syncDetails=1 khi da chon mon
                java.util.List<int[]> rows = null;
                if ("1".equals(req.getParameter("syncDetails"))) {
                    String[] ids = req.getParameterValues("detailItemId");
                    String[] qtys = req.getParameterValues("detailQty");
                    String[] swaps = req.getParameterValues("detailSwap");
                    rows = new java.util.ArrayList<>();
                    for (int i = 0; ids != null && i < ids.length; i++) {
                        rows.add(new int[]{
                                ValidationUtil.parseIntOrDefault(ids[i], 0),
                                qtys != null && i < qtys.length ? ValidationUtil.parseIntOrDefault(qtys[i], 1) : 1,
                                swaps != null && i < swaps.length && "1".equals(swaps[i]) ? 1 : 0});
                    }
                }
                menuService.saveComboWithDetails(c, rows, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu Combo cặp đôi, danh sách món & cấu hình ưu đãi thành công.");

            // [VŨ - R208] Xóa Combo cặp đôi (chặn nếu đã có booking_menu_orders tham chiếu)
            } else if ("deleteCombo".equals(action)) {
                menuService.deleteCombo(ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa Combo cặp đôi.");

            // [VŨ - R208 & R214] Bật/Ẩn Combo (ACTIVE <-> INACTIVE), dùng cả khi xử lý nhanh Combo bị ảnh hưởng
            } else if ("toggleComboStatus".equals(action)) {
                int comboId = ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0);
                String newStatus = req.getParameter("status");
                menuService.toggleComboStatus(comboId, newStatus, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái Combo #" + comboId + " -> " + newStatus);

            // [VŨ - R213] Gỡ bỏ chương trình khuyến mãi của Combo (đặt promotional_price, ngày KM, dịp về NULL)
            } else if ("clearPromo".equals(action)) {
                int comboId = ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0);
                menuService.clearComboPromotion(comboId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã gỡ bỏ giá khuyến mãi & dịp ưu đãi của Combo #" + comboId + ".");

            // [VŨ - R208] Thêm món vào cấu thành Combo (combo_details) & tự đồng bộ total_items_count
            } else if ("addComboDetail".equals(action)) {
                menuService.addComboDetail(
                        ValidationUtil.parseIntOrDefault(req.getParameter("comboId"), 0),
                        ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0),
                        ValidationUtil.parseIntOrDefault(req.getParameter("quantity"), 1),
                        "1".equals(req.getParameter("isOptionalSwap")) || "on".equals(req.getParameter("isOptionalSwap")),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã thêm món vào chi tiết Combo và tự động cập nhật tổng số món.");

            // [VŨ - R208] Xóa món khỏi chi tiết Combo & tự tính lại total_items_count
            } else if ("deleteComboDetail".equals(action)) {
                menuService.deleteComboDetail(ValidationUtil.parseIntOrDefault(req.getParameter("comboDetailId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã gỡ món khỏi Combo và tự động đồng bộ tổng số món.");

            // [VŨ - R208] Bật/Tắt quyền cho phép khách tự đổi món (is_optional_swap) trong Combo
            } else if ("toggleDetailSwap".equals(action)) {
                menuService.toggleComboDetailSwap(ValidationUtil.parseIntOrDefault(req.getParameter("comboDetailId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật quyền cho phép đổi món trong Combo.");

            // [VŨ - R214] Thay thế ngay món đang tạm ngưng trong Combo bằng một món khác đang phục vụ
            } else if ("replaceComboItem".equals(action)) {
                menuService.replaceComboDetailItem(
                        ValidationUtil.parseIntOrDefault(req.getParameter("comboDetailId"), 0),
                        ValidationUtil.parseIntOrDefault(req.getParameter("newItemId"), 0),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã thay thế món tạm ngưng trong Combo bằng món đang phục vụ!");

            // [VŨ - R210] Thêm/Sửa khung giờ phục vụ (time_slots) trực tiếp từ trang quản trị thực đơn
            } else if ("saveTimeSlot".equals(action)) {
                TimeSlot slot = new TimeSlot();
                slot.setSlotId(ValidationUtil.parseIntOrDefault(req.getParameter("slotId"), 0));
                slot.setRestaurantId(primaryRestId);
                slot.setSlotName(req.getParameter("slotName"));
                slot.setStartTime(ValidationUtil.parseTimeOrNull(req.getParameter("startTime")));
                slot.setEndTime(ValidationUtil.parseTimeOrNull(req.getParameter("endTime")));
                slot.setSlotSurcharge(ValidationUtil.parseBigDecimalOrNull(req.getParameter("slotSurcharge")));
                spaceService.saveTimeSlot(slot, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu khung giờ phục vụ '" + slot.getSlotName() + "'.");

            // [VŨ - R210] Xóa khung giờ phục vụ (chặn nếu đã có đơn đặt bàn sử dụng)
            } else if ("deleteTimeSlot".equals(action)) {
                spaceService.deleteTimeSlot(ValidationUtil.parseIntOrDefault(req.getParameter("slotId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa khung giờ phục vụ.");

            // [VŨ - R209] Bếp cập nhật tiến độ chế biến từng món (PENDING -> PREPARING -> COMPLETED)
            } else if ("updatePrepStatus".equals(action)) {
                menuService.updateKitchenPrepStatus(
                        ValidationUtil.parseIntOrDefault(req.getParameter("detailId"), 0),
                        req.getParameter("prepStatus"),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "COMPLETED".equalsIgnoreCase(req.getParameter("prepStatus"))
                        ? "Đã lên món, món chuyển sang Đã xong." : "Đã hoàn tác, món quay lại Đang làm.");

            // [VŨ - R208] Kích hoạt thủ công Job ngầm rà soát Combo (tự gỡ khuyến mãi quá hạn & đếm cảnh báo)
            } else if ("runComboJob".equals(action)) {
                MenuComboService.ComboMaintenanceSummary res = ScheduledJobsManager.runComboMaintenanceJob(actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Job kiểm tra Combo hoàn tất: Đã gỡ " + res.expiredPromosCleared()
                        + " khuyến mãi quá hạn · Phát hiện " + res.affectedCombosCount() + " món tạm ngưng ảnh hưởng Combo.");

            // [VŨ - R215] Import hàng loạt Món ăn (Sheet 1) & Combo (Sheet 2) từ file Excel (.xlsx)
            // Cách hoạt động: đọc Multipart File -> Apache POI duyệt 2 sheet -> UPSERT nguyên tử vào DB.
            } else if ("importExcel".equals(action)) {
                Part excelPart = req.getPart("excelFile");
                if (excelPart == null || excelPart.getSize() == 0) {
                    throw new BusinessException("Vui lòng chọn file Excel (.xlsx) cần import.");
                }
                try (InputStream is = excelPart.getInputStream()) {
                    MenuComboDAO.ExcelImportResult res =
                            menuService.importMenuAndCombosFromExcel(primaryRestId, is, actor.getUserId());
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

        resp.sendRedirect(req.getContextPath() + "/admin/menu");
    }

    private String resolveImageUrl(HttpServletRequest req, String folder) throws IOException, ServletException {
        String existing = ValidationUtil.trimOrNull(req.getParameter("imageUrl"));
        String ct = req.getContentType();
        if (ct != null && ct.toLowerCase().contains("multipart/form-data")) {
            Part part = req.getPart("imageFile");
            if (part != null && part.getSize() > 0) {
                return FileUploadUtil.saveImage(part, getServletContext(), folder);
            }
        }
        return existing;
    }
}
