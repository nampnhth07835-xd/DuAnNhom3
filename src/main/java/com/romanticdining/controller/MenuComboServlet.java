package com.romanticdining.controller;

import com.google.gson.Gson;
import com.romanticdining.config.AppConfig;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.ComboDetail;
import com.romanticdining.entity.CoupleCombo;
import com.romanticdining.entity.MenuItem;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.MenuComboService;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.text.NumberFormat;
import java.util.ArrayList;
import java.util.Enumeration;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * ==============================================================================
 * [VŨ - TỔNG HỢP 13 CHỨC NĂNG KHÁCH HÀNG] Controller: /menu
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Mẹo tìm nhanh trong IntelliJ: nhấn Ctrl + Shift + F, gõ "[VŨ - R217]" .. "[VŨ - R229]"
 * ------------------------------------------------------------------------------
 *  - [VŨ - R217] Xem danh sách Combo cặp đôi (giá ưu đãi, dịp, khung giờ, lọc đa tiêu chí)
 *  - [VŨ - R218] Xem & Tìm kiếm thực đơn món lẻ (hiển thị món chay, thành phần dị ứng)
 *  - [VŨ - R219] Xem chi tiết giá từng món & Tùy chỉnh đổi món Combo (trong giỏ & trên đơn đã đặt)
 *  - [VŨ - R220] Thêm món ăn lẻ ngoài Combo (EXTRA_ITEM) vào giỏ & vào đơn đang mở
 *  - [VŨ - R221] Tùy chỉnh yêu cầu phục vụ món & dị ứng (booking_dietary_requirements)
 *  - [VŨ - R222] Quản lý Giỏ món & Gắn Combo/Món lẻ vào đơn đặt bàn (booking_service_links)
 *  - [VŨ - R223] Xác nhận danh sách món ăn & tự động cập nhật hóa đơn (booking_bill_summaries)
 *  - [VŨ - R224] Lưu Combo & Món ăn yêu thích cho lần hẹn sau (user_favorite_menu_items)
 *  - [VŨ - R225] Cảnh báo tự động thành phần dị ứng (đối chiếu partner_preferences + ô khai báo)
 *  - [VŨ - R226] Xem lịch sử các Combo & Món ăn khách hàng đã từng đặt
 *  - [VŨ - R227] Đặt lại nhanh (Re-order) thực đơn từ lịch sử cũ (tự lọc bỏ món tạm ngưng)
 *  - [VŨ - R228] Lọc & Sắp xếp thực đơn theo khoảng giá (min-max) và chế độ ăn chay
 *  - [VŨ - R229] Gợi ý Combo tự động theo sở thích ẩm thực, dị ứng & ngân sách cặp đôi
 * ==============================================================================
 */
@WebServlet(name = "MenuComboServlet", urlPatterns = {"/menu"})
public class MenuComboServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(MenuComboServlet.class);
    private final MenuComboService menuService = new MenuComboService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final Gson gson = new Gson();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("activeNav", "menu");

        User currentUser = SessionKeys.getCustomerUser(req);
        Integer userId = currentUser != null ? currentUser.getUserId() : null;
        BookingDraft draft = getOrCreateDraft(req);

        Integer restaurantId = AppConfig.getPrimaryRestaurantId();
        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String category = ValidationUtil.trimOrNull(req.getParameter("category"));
        String comboType = ValidationUtil.trimOrNull(req.getParameter("comboType"));
        String occasion = ValidationUtil.trimOrNull(req.getParameter("occasion"));
        String cuisine = ValidationUtil.trimOrNull(req.getParameter("cuisine"));
        Integer minItems = ValidationUtil.parseIntOrNull(req.getParameter("minItems"));
        Boolean vegetarianOnly = "1".equals(req.getParameter("vegetarian")) ? Boolean.TRUE : null;
        BigDecimal minPrice = ValidationUtil.parseBigDecimalOrNull(req.getParameter("minPrice"));
        BigDecimal maxPrice = ValidationUtil.parseBigDecimalOrNull(req.getParameter("maxPrice"));
        BigDecimal budget = ValidationUtil.parseBigDecimalOrNull(req.getParameter("budget"));
        String sortBy = ValidationUtil.isBlank(req.getParameter("sortBy")) ? "price_asc" : req.getParameter("sortBy");
        String historyKeyword = ValidationUtil.trimOrNull(req.getParameter("historyKeyword"));

        try {
            // [VŨ - R217, R225, R228] Lấy danh sách Combo ACTIVE, lọc theo loại/dịp/giá & tự gắn cờ cảnh báo dị ứng
            List<CoupleCombo> combos = menuService.findCustomerCombos(
                    restaurantId, keyword, comboType, occasion, cuisine, minItems,
                    minPrice, maxPrice, sortBy, userId, draft.getFoodAllergies());
            // [VŨ - R218, R225, R228] Lấy thực đơn món lẻ AVAILABLE, lọc theo nhóm/chay/giá & gắn cảnh báo dị ứng
            List<MenuItem> menuItems = menuService.findCustomerMenuItems(
                    restaurantId, keyword, category, vegetarianOnly, minPrice, maxPrice,
                    sortBy, userId, draft.getFoodAllergies());
            boolean noItemFilter = keyword == null && category == null
                    && vegetarianOnly == null && minPrice == null && maxPrice == null
                    && "price_asc".equals(sortBy);
            List<MenuItem> allAvailableMenuItems = noItemFilter
                    ? menuItems
                    : menuService.findCustomerMenuItems(
                            restaurantId, null, null, null, null, null, "price_asc", userId, draft.getFoodAllergies());

            req.setAttribute("restaurants", List.of(spaceService.getRestaurantById(restaurantId, userId)));
            req.setAttribute("cuisines", spaceService.getDistinctCuisines());
            req.setAttribute("combos", combos);
            req.setAttribute("menuItems", menuItems);
            req.setAttribute("allAvailableMenuItems", allAvailableMenuItems);

            // [VŨ - R219] Đóng gói JSON chi tiết từng Combo (kèm giá lẻ từng món & số tiền tiết kiệm) cho Modal Xem chi tiết
            List<Map<String, Object>> combosMeta = new ArrayList<>();
            for (CoupleCombo c : combos) {
                Map<String, Object> cm = new LinkedHashMap<>();
                cm.put("comboId", c.getComboId());
                cm.put("comboName", c.getComboName());
                cm.put("comboType", c.getComboType());
                cm.put("restaurantName", c.getRestaurantName());
                cm.put("cuisineType", c.getCuisineType());
                cm.put("occasionTag", c.getOccasionTag());
                cm.put("applicableSlotName", c.getApplicableSlotName());
                cm.put("description", c.getDescription());
                cm.put("comboPrice", c.getComboPrice());
                cm.put("effectivePrice", c.getEffectivePrice());
                cm.put("originalItemsTotal", c.getOriginalItemsTotal());
                cm.put("savingsAmount", c.getSavingsAmount());
                cm.put("promoActive", c.isPromoActiveNow());
                cm.put("imageUrl", c.getImageUrl());
                List<Map<String, Object>> dList = new ArrayList<>();
                for (ComboDetail d : c.getDetails()) {
                    Map<String, Object> dm = new LinkedHashMap<>();
                    dm.put("itemId", d.getItemId());
                    dm.put("itemName", d.getItemName());
                    dm.put("category", d.getItemCategory());
                    dm.put("quantity", d.getQuantity());
                    dm.put("unitPrice", d.getItemUnitPrice());
                    dm.put("optionalSwap", d.isOptionalSwap() && !"MAIN_COURSE".equalsIgnoreCase(String.valueOf(d.getItemCategory()).trim()));
                    dm.put("itemStatus", d.getItemStatus());
                    dm.put("allergens", d.getAllergenIngredients());
                    dm.put("imageUrl", d.getItemImageUrl());
                    dList.add(dm);
                }
                cm.put("details", dList);
                combosMeta.add(cm);
            }
            req.setAttribute("combosMetaJson", gson.toJson(combosMeta));

            List<Map<String, Object>> menuItemsMeta = new ArrayList<>();
            for (MenuItem m : allAvailableMenuItems) {
                Map<String, Object> mm = new LinkedHashMap<>();
                mm.put("itemId", m.getItemId());
                mm.put("itemName", m.getItemName());
                mm.put("category", m.getCategory());
                mm.put("unitPrice", m.getUnitPrice());
                mm.put("imageUrl", m.getImageUrl());
                menuItemsMeta.add(mm);
            }
            req.setAttribute("menuItemsMetaJson", gson.toJson(menuItemsMeta));

            // Map itemId -> MenuItem for Draft Cart summary display
            Map<Integer, MenuItem> menuById = new LinkedHashMap<>();
            for (MenuItem m : allAvailableMenuItems) menuById.put(m.getItemId(), m);
            req.setAttribute("menuById", menuById);

            if (userId != null) {
                // [VŨ - R225] Lấy danh sách từ khóa dị ứng từ hồ sơ người đi cùng (partner_preferences.allergies)
                List<String> profileAllergies = menuService.getUserAllergySummary(userId);
                req.setAttribute("userAllergies", profileAllergies);
                req.setAttribute("profileAllergiesJson", gson.toJson(profileAllergies));
                // [VŨ - R229] Gợi ý Combo thông minh theo gu ẩm thực + an toàn dị ứng + ngân sách (budget)
                req.setAttribute("recommendedCombos", menuService.getRecommendedCombos(userId, budget, draft.getFoodAllergies()));
                // [VŨ - R224] Danh sách Combo & Món ăn khách hàng đã bấm yêu thích (user_favorite_menu_items)
                req.setAttribute("favoriteMenuItems", menuService.getFavoriteMenuByUser(userId));
                // [VŨ - R226] Lịch sử các đơn thực đơn khách hàng đã từng đặt (kèm chi tiết từng món)
                req.setAttribute("pastMenuOrders", menuService.getPastMenuOrdersByUser(userId, restaurantId, historyKeyword));
                // [VŨ - R219..R223] Các đơn đặt bàn PENDING/CONFIRMED của khách để cho phép đổi/thêm/xác nhận món trực tiếp
                req.setAttribute("editableBookings", menuService.getEditableBookingsWithMenu(userId));
            } else {
                req.setAttribute("profileAllergiesJson", "[]");
            }
        } catch (SQLException ex) {
            LOGGER.error("Error loading customer menu and combos", ex);
            FlashMessageUtil.setError(req, "Không thể tải thực đơn và combo cặp đôi.");
        }

        req.setAttribute("restaurantId", restaurantId);
        req.setAttribute("keyword", keyword);
        req.setAttribute("categoryFilter", category);
        req.setAttribute("comboTypeFilter", comboType);
        req.setAttribute("occasionFilter", occasion);
        req.setAttribute("cuisineFilter", cuisine);
        req.setAttribute("minItemsFilter", minItems);
        req.setAttribute("vegetarianOnly", vegetarianOnly);
        req.setAttribute("minPrice", minPrice);
        req.setAttribute("maxPrice", maxPrice);
        req.setAttribute("budgetFilter", budget);
        req.setAttribute("sortBy", sortBy);
        req.setAttribute("historyKeyword", historyKeyword);
        req.setAttribute("draft", draft);
        req.setAttribute("pageTitle", "Thực đơn, combo cặp đôi & cảnh báo dị ứng | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/menu/catalog.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        BookingDraft draft = getOrCreateDraft(req);
        User currentUser = SessionKeys.getCustomerUser(req);
        String action = req.getParameter("action");
        NumberFormat nf = NumberFormat.getIntegerInstance(Locale.US);

        try {
            // [VŨ - R222] Làm trống giỏ thực đơn tạm thời trong Session (BookingDraft)
            if ("clearDraft".equals(action)) {
                menuService.clearDraftMenu(draft);
                FlashMessageUtil.setSuccess(req, "Đã làm trống giỏ thực đơn tạm thời.");

            // [VŨ - R224 & R229] Chọn nhanh 1-click Combo từ mục Gợi ý thông minh hoặc mục Yêu thích
            } else if ("quickSelectCombo".equals(action)) {
                Integer comboId = ValidationUtil.parseIntOrNull(req.getParameter("comboId"));
                menuService.applyMenuToDraft(draft, comboId, draft.getSwappedComboItems(),
                        draft.getExtraMenuItemQuantities(), draft.getServingScheduleNote(),
                        draft.getFoodAllergies(), draft.isVegetarian(),
                        draft.getExcludedIngredients(), draft.getSeasoningRequest());
                FlashMessageUtil.setSuccess(req, "Đã chọn nhanh Combo '" + draft.getComboName() + "' vào giỏ thực đơn!");

            // [VŨ - R227] Đặt lại nhanh (Re-order) từ lịch sử đặt món cũ: tự lọc bỏ món đang tạm ngưng và cảnh báo khách
            } else if ("reorderOrder".equals(action)) {
                requireLogin(currentUser);
                int menuOrderId = ValidationUtil.parseIntOrDefault(req.getParameter("menuOrderId"), 0);
                MenuComboService.ReorderResult res = menuService.reorderPastMenuOrderToDraft(currentUser.getUserId(), menuOrderId, draft);
                String msg = "Đã đặt lại nhanh thực đơn cũ"
                        + (res.restoredComboName() != null ? (" (Combo: " + res.restoredComboName() + ")") : "")
                        + (res.restoredExtrasCount() > 0 ? (" + " + res.restoredExtrasCount() + " món gọi thêm") : "")
                        + " vào giỏ hiện tại!";
                if (res.skippedItems() != null && !res.skippedItems().isEmpty()) {
                    FlashMessageUtil.setWarning(req, msg + " Lưu ý đã bỏ qua món hết hàng: " + String.join(" | ", res.skippedItems()));
                } else {
                    FlashMessageUtil.setSuccess(req, msg);
                }

            // [VŨ - R227] Fallback đặt lại nhanh chỉ theo comboId
            } else if ("reorderCombo".equals(action)) {
                Integer comboId = ValidationUtil.parseIntOrNull(req.getParameter("comboId"));
                String note = req.getParameter("servingScheduleNote");
                menuService.applyMenuToDraft(draft, comboId, null, draft.getExtraMenuItemQuantities(),
                        note, draft.getFoodAllergies(), draft.isVegetarian(),
                        draft.getExcludedIngredients(), draft.getSeasoningRequest());
                FlashMessageUtil.setSuccess(req, "Đã đặt lại nhanh Combo từ lịch sử hẹn hò vào đơn hiện tại!");

            // [VŨ - R222 & R223] Gắn toàn bộ Giỏ thực đơn (BookingDraft) trực tiếp vào 1 đơn đặt bàn đang mở
            // Cách hoạt động: 1 Transaction tạo booking_menu_orders + details + dietary -> gắn booking_service_links -> tính lại booking_bill_summaries.
            } else if ("attachMenuToBooking".equals(action)) {
                requireLogin(currentUser);
                int bookingId = ValidationUtil.parseIntOrDefault(req.getParameter("bookingId"), 0);
                BigDecimal newCost = menuService.attachDraftMenuToBooking(currentUser.getUserId(), bookingId, draft);
                FlashMessageUtil.setSuccess(req, "Đã gắn thực đơn vào Đơn đặt bàn #" + bookingId
                        + " & cập nhật hóa đơn (Chi phí thực đơn: " + nf.format(newCost) + " đ)!");

            // [VŨ - R219] Đổi 1 món trong Combo trực tiếp trên đơn đặt bàn hiện có (UPDATE item_source = 'COMBO_SWAPPED')
            } else if ("swapBookingItem".equals(action)) {
                requireLogin(currentUser);
                int detailId = ValidationUtil.parseIntOrDefault(req.getParameter("detailId"), 0);
                int replId = ValidationUtil.parseIntOrDefault(req.getParameter("replacementItemId"), 0);
                BigDecimal surcharge = menuService.swapItemInBookingMenu(currentUser.getUserId(), detailId, replId);
                FlashMessageUtil.setSuccess(req, surcharge != null && surcharge.signum() > 0
                        ? "Đã đổi món. Món mới đắt hơn món gốc nên cộng phụ thu " + nf.format(surcharge) + " đ/phần vào hóa đơn (trả tại quán)."
                        : "Đã đổi món trong đơn đặt bàn (không phụ thu).");

            // [VŨ - R220 & R223] Gọi thêm món lẻ ngoài Combo (INSERT item_source = 'EXTRA_ITEM') trực tiếp vào đơn đang mở & đồng bộ hóa đơn
            } else if ("addBookingExtraItem".equals(action)) {
                requireLogin(currentUser);
                int bookingId = ValidationUtil.parseIntOrDefault(req.getParameter("bookingId"), 0);
                int itemId = ValidationUtil.parseIntOrDefault(req.getParameter("itemId"), 0);
                int qty = ValidationUtil.parseIntOrDefault(req.getParameter("quantity"), 1);
                BigDecimal newCost = menuService.addExtraItemToBookingMenu(currentUser.getUserId(), bookingId, itemId, qty);
                FlashMessageUtil.setSuccess(req, "Đã gọi thêm món ngoài Combo vào Đơn #" + bookingId
                        + " (Tổng thực đơn mới: " + nf.format(newCost) + " đ)!");

            // [VŨ - R222 & R223] Xóa món lẻ EXTRA_ITEM khỏi đơn đặt bàn (khi bếp chưa làm) & cập nhật lại hóa đơn
            } else if ("removeBookingExtraItem".equals(action)) {
                requireLogin(currentUser);
                int detailId = ValidationUtil.parseIntOrDefault(req.getParameter("detailId"), 0);
                BigDecimal newCost = menuService.removeItemFromBookingMenu(currentUser.getUserId(), detailId);
                FlashMessageUtil.setSuccess(req, "Đã xóa món gọi thêm và cập nhật lại hóa đơn (Tổng thực đơn: " + nf.format(newCost) + " đ).");

            // [VŨ - R221] Cập nhật yêu cầu dị ứng, khẩu vị & thời điểm lên món trực tiếp trên đơn đang mở
            } else if ("updateBookingDietary".equals(action)) {
                requireLogin(currentUser);
                int bookingId = ValidationUtil.parseIntOrDefault(req.getParameter("bookingId"), 0);
                menuService.updateDietaryAndScheduleOnBooking(
                        currentUser.getUserId(),
                        bookingId,
                        req.getParameter("servingScheduleNote"),
                        req.getParameter("foodAllergies"),
                        "1".equals(req.getParameter("isVegetarian")) || "on".equals(req.getParameter("isVegetarian")),
                        req.getParameter("excludedIngredients"),
                        req.getParameter("seasoningRequest")
                );
                FlashMessageUtil.setSuccess(req, "Đã lưu yêu cầu dị ứng & lịch lên món trực tiếp cho Đơn #" + bookingId + "!");

            // [VŨ - R223] Xác nhận danh sách món ăn đã đặt & tính lại chính xác hóa đơn (menu_cost, total_amount, deposit, remaining)
            } else if ("confirmBookingMenu".equals(action)) {
                requireLogin(currentUser);
                int bookingId = ValidationUtil.parseIntOrDefault(req.getParameter("bookingId"), 0);
                BigDecimal totalMenu = menuService.confirmBookingMenuAndSyncBill(currentUser.getUserId(), bookingId);
                FlashMessageUtil.setSuccess(req, "Đã xác nhận danh sách món ăn & đồng bộ hóa đơn Đơn #" + bookingId
                        + " (Chi phí thực đơn: " + nf.format(totalMenu) + " đ)!");

            // [VŨ - R219, R220, R221, R222] Lưu toàn bộ lựa chọn (Combo + món đổi swap_* + món thêm extraQty_* + yêu cầu dị ứng) vào BookingDraft
            } else {
                Integer comboId = ValidationUtil.parseIntOrNull(req.getParameter("comboId"));
                Map<Integer, Integer> swapped = new LinkedHashMap<>();
                Map<Integer, Integer> extraQty = new LinkedHashMap<>();
                Map<Integer, Integer> swapQty = new LinkedHashMap<>();

                Enumeration<String> names = req.getParameterNames();
                while (names.hasMoreElements()) {
                    String name = names.nextElement();
                    if (name.startsWith("swap_")) {
                        // Ô đổi món tên swap_{comboId}_{itemId}: chỉ lấy ô thuộc combo đang chọn.
                        String rest = name.substring("swap_".length());
                        int us = rest.indexOf('_');
                        if (us >= 0) {
                            Integer ofCombo = ValidationUtil.parseIntOrNull(rest.substring(0, us));
                            if (comboId == null || !comboId.equals(ofCombo)) continue;
                            rest = rest.substring(us + 1);
                        }
                        Integer origId = ValidationUtil.parseIntOrNull(rest);
                        Integer replId = ValidationUtil.parseIntOrNull(req.getParameter(name));
                        if (origId != null && replId != null && replId > 0) {
                            swapped.put(origId, replId);
                        }
                    } else if (comboId != null && name.startsWith("swapqty_" + comboId + "_")) {
                        // So phan muon doi cua mon combo nhieu phan (swapqty_{comboId}_{itemId})
                        Integer origId = ValidationUtil.parseIntOrNull(name.substring(("swapqty_" + comboId + "_").length()));
                        Integer portions = ValidationUtil.parseIntOrNull(req.getParameter(name));
                        if (origId != null && portions != null && portions > 0) swapQty.put(origId, portions);
                    } else if (name.startsWith("extraQty_")) {
                        Integer itemId = ValidationUtil.parseIntOrNull(name.substring("extraQty_".length()));
                        Integer qty = ValidationUtil.parseIntOrNull(req.getParameter(name));
                        if (itemId != null && qty != null && qty > 0) {
                            extraQty.put(itemId, qty);
                        }
                    }
                }

                draft.setSwappedComboQty(swapQty);
                menuService.applyMenuToDraft(
                        draft,
                        comboId,
                        swapped,
                        extraQty,
                        req.getParameter("servingScheduleNote"),
                        req.getParameter("foodAllergies"),
                        "1".equals(req.getParameter("isVegetarian")) || "on".equals(req.getParameter("isVegetarian")),
                        req.getParameter("excludedIngredients"),
                        req.getParameter("seasoningRequest")
                );
                FlashMessageUtil.setSuccess(req, "Đã lưu Thực đơn, Combo & yêu cầu dị ứng/khẩu vị vào giỏ đặt bàn!");
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Error processing customer menu action", ex);
            FlashMessageUtil.setError(req, "Không thể cập nhật thực đơn lúc này. Vui lòng thử lại.");
        }

        if ("1".equals(req.getParameter("goCheckout"))) {
            resp.sendRedirect(req.getContextPath() + "/booking/create");
        } else {
            resp.sendRedirect(req.getContextPath() + "/menu");
        }
    }

    private void requireLogin(User user) {
        if (user == null) {
            throw new BusinessException("Vui lòng đăng nhập tài khoản khách hàng để thực hiện thao tác trên đơn đặt bàn.");
        }
    }

    private BookingDraft getOrCreateDraft(HttpServletRequest req) {
        HttpSession session = req.getSession(true);
        BookingDraft draft = (BookingDraft) session.getAttribute(SessionKeys.BOOKING_DRAFT);
        if (draft == null) {
            draft = new BookingDraft();
            session.setAttribute(SessionKeys.BOOKING_DRAFT, draft);
        }
        return draft;
    }
}
