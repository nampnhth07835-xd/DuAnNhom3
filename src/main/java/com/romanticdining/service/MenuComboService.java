package com.romanticdining.service;

import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.dao.PartnerPreferenceDAO;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.ComboDetail;
import com.romanticdining.entity.CoupleCombo;
import com.romanticdining.entity.MenuItem;
import com.romanticdining.entity.PartnerPreference;
import com.romanticdining.util.SimplePdfExporter;
import com.romanticdining.util.ValidationUtil;
import org.apache.poi.ss.usermodel.Cell;
import org.apache.poi.ss.usermodel.CellStyle;
import org.apache.poi.ss.usermodel.CellType;
import org.apache.poi.ss.usermodel.FillPatternType;
import org.apache.poi.ss.usermodel.Font;
import org.apache.poi.ss.usermodel.IndexedColors;
import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.ss.usermodel.Workbook;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.text.NumberFormat;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

/**
 * ==============================================================================
 * [VŨ - TẦNG SERVICE THỰC ĐƠN & COMBO] Xử lý nghiệp vụ cho 22 chức năng (R207–R215, R217–R229)
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Vai trò: Kiểm tra dữ liệu đầu vào (validate), quét chéo dị ứng, gợi ý Combo thông minh,
 *          đặt lại thực đơn an toàn (bỏ qua món tạm ngưng), gọi DAO lưu Transaction,
 *          và xuất/nhập file Excel (Apache POI) / PDF (SimplePdfExporter).
 * ==============================================================================
 */
public class MenuComboService {

    private static final Set<String> VALID_PREP_STATUS = Set.of("PENDING", "PREPARING", "COMPLETED");

    public record ReorderResult(String restoredComboName, int restoredExtrasCount, List<String> skippedItems) {}

    public record ComboMaintenanceSummary(int expiredPromosCleared, int affectedCombosCount) {}

    private final MenuComboDAO dao = new MenuComboDAO();
    private final PartnerPreferenceDAO preferenceDAO = new PartnerPreferenceDAO();

    // ---------- Customer Menu, Combos & Allergen Detection (R217, R218, R225, R228, R229) ----------

    public List<MenuItem> findCustomerMenuItems(Integer restaurantId, String keyword, String category,
                                                Boolean vegetarianOnly, BigDecimal maxPrice, String sortBy,
                                                Integer currentUserId) throws SQLException {
        return findCustomerMenuItems(restaurantId, keyword, category, vegetarianOnly, null, maxPrice, sortBy, currentUserId, null);
    }

    // [VŨ - R218, R225, R228] Lấy danh sách món lẻ AVAILABLE cho khách, lọc giá/chay/nhóm
    // và tự động so khớp allergen_ingredients với dị ứng trong hồ sơ người thương + ô nhập trực tiếp.
    public List<MenuItem> findCustomerMenuItems(Integer restaurantId, String keyword, String category,
                                                Boolean vegetarianOnly, BigDecimal minPrice, BigDecimal maxPrice,
                                                String sortBy, Integer currentUserId, String extraAllergyText)
            throws SQLException {
        List<MenuItem> items = dao.findMenuItems(restaurantId, keyword, category, vegetarianOnly, minPrice, maxPrice, null, sortBy, true, currentUserId);
        List<String> allergyTokens = collectCombinedAllergyTokens(currentUserId, extraAllergyText);
        if (!allergyTokens.isEmpty()) {
            for (MenuItem m : items) {
                String matched = matchAllergen(m.getAllergenIngredients(), allergyTokens);
                if (matched != null) {
                    m.setAllergenWarning(true);
                    m.setMatchedAllergenNote("Cảnh báo dị ứng: " + matched);
                }
            }
        }
        return items;
    }

    public List<CoupleCombo> findCustomerCombos(Integer restaurantId, String keyword, String comboType,
                                                String occasionTag, BigDecimal maxPrice, String sortBy,
                                                Integer currentUserId) throws SQLException {
        return findCustomerCombos(restaurantId, keyword, comboType, occasionTag, null, null, null, maxPrice, sortBy, currentUserId, null);
    }

    // [VŨ - R217, R225, R228] Lấy danh sách Combo ACTIVE cho khách, kèm chi tiết từng món và gắn cờ allergenWarning nếu trùng dị ứng.
    public List<CoupleCombo> findCustomerCombos(Integer restaurantId, String keyword, String comboType,
                                                String occasionTag, String cuisineType, Integer minItemsCount,
                                                BigDecimal minPrice, BigDecimal maxPrice, String sortBy,
                                                Integer currentUserId, String extraAllergyText) throws SQLException {
        List<CoupleCombo> combos = dao.findCombos(
                restaurantId, keyword, comboType, occasionTag, cuisineType, minItemsCount,
                minPrice, maxPrice, null, sortBy, true, currentUserId);
        List<String> allergyTokens = collectCombinedAllergyTokens(currentUserId, extraAllergyText);
        if (!allergyTokens.isEmpty()) {
            for (CoupleCombo c : combos) {
                for (ComboDetail d : c.getDetails()) {
                    if (matchAllergen(d.getAllergenIngredients(), allergyTokens) != null) {
                        c.setAllergenWarning(true);
                        break;
                    }
                }
            }
        }
        return combos;
    }

    /**
     * [VŨ - R229] Gợi ý Combo tự động theo sở thích ẩm thực, dị ứng & ngân sách cặp đôi.
     * Cách hoạt động: đọc partner_preferences (favorite_cuisine, allergies) -> loại bỏ mọi Combo có chất dị ứng
     * hoặc có món tạm ngưng -> ưu tiên xếp lên đầu các Combo hợp gu ẩm thực + trong ngân sách (budget) -> gắn nhãn lý do gợi ý.
     */
    public List<CoupleCombo> getRecommendedCombos(int userId) throws SQLException {
        return getRecommendedCombos(userId, null, null);
    }

    public List<CoupleCombo> getRecommendedCombos(int userId, BigDecimal budget, String extraAllergyText)
            throws SQLException {
        List<PartnerPreference> prefs = preferenceDAO.findByUserId(userId);
        List<CoupleCombo> all = findCustomerCombos(
                com.romanticdining.config.AppConfig.getPrimaryRestaurantId(),
                null, null, null, null, null, null, budget, "price_asc", userId, extraAllergyText);

        String preferredCuisine = prefs.stream()
                .map(PartnerPreference::getFavoriteCuisine)
                .filter(c -> c != null && !c.isBlank())
                .findFirst().orElse("").trim();
        String preferredLower = preferredCuisine.toLowerCase(Locale.ROOT);

        List<CoupleCombo> tier1CuisineAndSafe = new ArrayList<>();
        List<CoupleCombo> tier2SafeOnly = new ArrayList<>();

        for (CoupleCombo c : all) {
            if (c.isAllergenWarning() || c.isHasOutOfStockItem()) continue;
            boolean cuisineMatch = !preferredLower.isEmpty() && c.getCuisineType() != null
                    && c.getCuisineType().toLowerCase(Locale.ROOT).contains(preferredLower);

            List<String> reasons = new ArrayList<>();
            if (cuisineMatch) reasons.add("Hợp gu ẩm thực " + preferredCuisine);
            reasons.add("An toàn dị ứng");
            if (budget != null) reasons.add("Trong ngân sách");
            if (c.isPromoActiveNow()) reasons.add("Đang giảm giá");
            c.setRecommendationReason(String.join(" · ", reasons));

            if (cuisineMatch) tier1CuisineAndSafe.add(c);
            else tier2SafeOnly.add(c);
        }

        List<CoupleCombo> result = new ArrayList<>(tier1CuisineAndSafe);
        for (CoupleCombo c : tier2SafeOnly) {
            if (result.size() >= 4) break;
            result.add(c);
        }
        return result;
    }

    public List<String> getUserAllergySummary(int userId) throws SQLException {
        return extractUserAllergyTokens(userId);
    }

    // [VŨ - R219, R220, R221, R222] Áp dụng Combo, danh sách món đổi (swappedItems), món lẻ thêm (extraItemQuantities)
    // và khai báo dị ứng/lịch lên món vào giỏ tạm BookingDraft trong Session (tự tính tổng giá từ giá live trong DB).
    public void applyMenuToDraft(BookingDraft draft,
                                 Integer comboId,
                                 Map<Integer, Integer> swappedItems,
                                 Map<Integer, Integer> extraItemQuantities,
                                 String servingScheduleNote,
                                 String foodAllergies,
                                 boolean vegetarian,
                                 String excludedIngredients,
                                 String seasoningRequest) throws SQLException {
        if (comboId != null && comboId > 0) {
            CoupleCombo combo = dao.findComboById(comboId);
            if (combo == null) {
                throw new BusinessException("Combo cặp đôi đã chọn không tồn tại.");
            }
            if (!"ACTIVE".equalsIgnoreCase(combo.getStatus())) {
                throw new BusinessException("Combo '" + combo.getComboName() + "' hiện đang tạm ngưng phục vụ.");
            }
            draft.setComboId(combo.getComboId());
            draft.setComboName(combo.getComboName());
            draft.setComboPrice(combo.getEffectivePrice());
            if (draft.getRestaurantId() == null) {
                draft.setRestaurantId(combo.getRestaurantId());
            }
        } else {
            draft.setComboId(null);
            draft.setComboName(null);
            draft.setComboPrice(BigDecimal.ZERO);
        }

        // Kiem tra lai tung lan doi mon o server: chi mon combo cho phep doi, sang mon CUNG LOAI dang ban.
        // Phu thu chenh lech (mon moi dat hon) duoc tinh khi ghi don (MenuComboDAO.insertMenuOrderForBooking).
        Map<Integer, Integer> cleanSwaps = new LinkedHashMap<>();
        Map<Integer, Integer> cleanQty = new LinkedHashMap<>();
        BigDecimal swapSurcharge = BigDecimal.ZERO;
        if (swappedItems != null && draft.getComboId() != null) {
            for (Map.Entry<Integer, Integer> e : swappedItems.entrySet()) {
                Integer orig = e.getKey(), repl = e.getValue();
                if (orig == null || repl == null || repl <= 0 || repl.equals(orig)) continue;
                MenuComboDAO.SwapQuote quote = dao.quoteSwap(draft.getComboId(), orig, repl);
                if (quote == null) {
                    MenuItem bad = dao.findMenuItemById(repl);
                    throw new BusinessException("Không đổi được sang món \"" + (bad != null ? bad.getItemName() : ("#" + repl))
                            + "\": chỉ đổi sang món cùng loại đang phục vụ, và combo phải cho phép đổi món đó.");
                }
                cleanSwaps.put(orig, repl);
                // Mon co nhieu phan (VD 2x sup): khach chon doi 1 phan hay ca 2; khong chon = doi het
                int total = comboQty(draft.getComboId(), orig);
                Integer want = draft.getSwappedComboQty().get(orig);
                int portions = want == null ? total : Math.max(1, Math.min(want, total));
                if (portions < total) cleanQty.put(orig, portions);
                swapSurcharge = swapSurcharge.add(quote.surchargePerUnit().multiply(BigDecimal.valueOf(portions)));
            }
        }
        draft.setSwappedComboQty(cleanQty);
        draft.setSwappedComboItems(cleanSwaps);
        draft.setComboSwapSurcharge(swapSurcharge);

        Map<Integer, Integer> cleanExtras = new LinkedHashMap<>();
        BigDecimal extraTotal = BigDecimal.ZERO;
        if (extraItemQuantities != null) {
            for (Map.Entry<Integer, Integer> e : extraItemQuantities.entrySet()) {
                int qty = e.getValue() != null ? e.getValue() : 0;
                if (qty <= 0) continue;
                MenuItem item = dao.findMenuItemById(e.getKey());
                if (item != null && "AVAILABLE".equalsIgnoreCase(item.getStatus())) {
                    int safeQty = Math.min(qty, 20);
                    cleanExtras.put(item.getItemId(), safeQty);
                    extraTotal = extraTotal.add(item.getUnitPrice().multiply(BigDecimal.valueOf(safeQty)));
                }
            }
        }
        draft.setExtraMenuItemQuantities(cleanExtras);
        draft.setExtraMenuCost(extraTotal);
        draft.setServingScheduleNote(ValidationUtil.trimOrNull(servingScheduleNote));
        draft.setFoodAllergies(ValidationUtil.trimOrNull(foodAllergies));
        draft.setVegetarian(vegetarian);
        draft.setExcludedIngredients(ValidationUtil.trimOrNull(excludedIngredients));
        draft.setSeasoningRequest(ValidationUtil.trimOrNull(seasoningRequest));
    }

    /** So phan cua 1 mon trong combo (de nhan phu thu doi mon). */
    private int comboQty(int comboId, int itemId) throws SQLException {
        int qty = 0;
        CoupleCombo c = dao.findComboById(comboId);
        if (c != null && c.getDetails() != null) {
            for (ComboDetail d : c.getDetails()) {
                if (d.getItemId() == itemId && d.isOptionalSwap()) qty += Math.max(1, d.getQuantity());
            }
        }
        return qty > 0 ? qty : 1;
    }

    public void clearDraftMenu(BookingDraft draft) {
        draft.setComboSwapSurcharge(BigDecimal.ZERO);
        draft.setComboId(null);
        draft.setComboName(null);
        draft.setComboPrice(BigDecimal.ZERO);
        draft.setSwappedComboItems(new LinkedHashMap<>());
        draft.setSwappedComboQty(new LinkedHashMap<>());
        draft.setExtraMenuItemQuantities(new LinkedHashMap<>());
        draft.setExtraMenuCost(BigDecimal.ZERO);
        draft.setServingScheduleNote(null);
        draft.setFoodAllergies(null);
        draft.setVegetarian(false);
        draft.setExcludedIngredients(null);
        draft.setSeasoningRequest(null);
    }

    // [VŨ - R224] Lưu hoặc bỏ lưu Combo/Món ăn yêu thích vào bảng user_favorite_menu_items
    public boolean toggleFavoriteMenu(int userId, Integer comboId, Integer itemId) throws SQLException {
        if ((comboId == null && itemId == null) || (comboId != null && itemId != null)) {
            throw new BusinessException("Chỉ được chọn một Combo hoặc một Món ăn để lưu yêu thích.");
        }
        return dao.toggleFavoriteMenu(userId, comboId, itemId);
    }

    public List<Map<String, Object>> getFavoriteMenuByUser(int userId) throws SQLException {
        return dao.findFavoriteMenuByUser(userId);
    }

    public List<Map<String, Object>> getPastMenuOrdersByUser(int userId) throws SQLException {
        return dao.findPastMenuOrdersByUser(userId);
    }

    public List<Map<String, Object>> getPastMenuOrdersByUser(int userId, Integer restaurantId, String keyword)
            throws SQLException {
        return dao.findPastMenuOrdersByUser(userId, restaurantId, keyword);
    }

    /**
     * [VŨ - R227] Đặt lại nhanh (Re-order) thực đơn từ lịch sử hẹn hò cũ (an toàn trạng thái món).
     * Cách hoạt động: đọc snapshot đơn cũ -> nếu Combo còn ACTIVE thì phục hồi, từng món lẻ EXTRA_ITEM còn AVAILABLE
     * thì thêm vào giỏ -> tự động bỏ qua các món đang OUT_OF_STOCK và trả về danh sách skippedItems để cảnh báo khách.
     */
    @SuppressWarnings("unchecked")
    public ReorderResult reorderPastMenuOrderToDraft(int userId, int menuOrderId, BookingDraft draft) throws SQLException {
        Map<String, Object> snap = dao.findMenuOrderSnapshotForReorder(userId, menuOrderId);
        if (snap == null) {
            throw new BusinessException("Không tìm thấy lịch sử thực đơn #" + menuOrderId + " thuộc tài khoản của bạn.");
        }

        List<String> skipped = new ArrayList<>();
        Integer comboId = (Integer) snap.get("comboId");
        String comboStatus = (String) snap.get("comboStatus");
        String comboName = (String) snap.get("comboName");

        Integer targetComboId = null;
        if (comboId != null) {
            if ("ACTIVE".equalsIgnoreCase(comboStatus)) {
                CoupleCombo liveCombo = dao.findComboById(comboId);
                if (liveCombo != null) {
                    targetComboId = liveCombo.getComboId();
                    comboName = liveCombo.getComboName();
                    if (liveCombo.isHasOutOfStockItem()) {
                        skipped.add("Combo '" + comboName + "' có món tạm hết, vui lòng kiểm tra hoặc đổi món.");
                    }
                }
            } else {
                skipped.add("Combo cũ '" + (comboName != null ? comboName : ("#" + comboId)) + "' đã ngừng kinh doanh.");
                comboName = null;
            }
        }

        Map<Integer, Integer> extras = new LinkedHashMap<>();
        List<Map<String, Object>> items = (List<Map<String, Object>>) snap.get("items");
        if (items != null) {
            for (Map<String, Object> row : items) {
                String source = (String) row.get("itemSource");
                String itemStatus = (String) row.get("itemStatus");
                String itemName = (String) row.get("itemName");
                int itemId = ((Number) row.get("itemId")).intValue();
                int qty = ((Number) row.get("quantity")).intValue();

                if ("EXTRA_ITEM".equalsIgnoreCase(source)) {
                    if ("AVAILABLE".equalsIgnoreCase(itemStatus)) {
                        extras.put(itemId, extras.getOrDefault(itemId, 0) + qty);
                    } else {
                        skipped.add("Món lẻ '" + itemName + "' hiện hết hàng - đã bỏ qua.");
                    }
                } else if (!"AVAILABLE".equalsIgnoreCase(itemStatus)) {
                    skipped.add("Món trong combo '" + itemName + "' hiện tạm hết hàng.");
                }
            }
        }

        if (targetComboId == null && extras.isEmpty()) {
            throw new BusinessException("Tất cả món và combo trong đơn cũ hiện đều tạm ngưng/hết hàng nên không thể đặt lại.");
        }

        Integer restId = (Integer) snap.get("restaurantId");
        if (restId != null && draft.getRestaurantId() == null) {
            draft.setRestaurantId(restId);
        }

        applyMenuToDraft(
                draft,
                targetComboId,
                new LinkedHashMap<>(),
                extras,
                (String) snap.get("servingScheduleNote"),
                (String) snap.get("foodAllergies"),
                Boolean.TRUE.equals(snap.get("vegetarian")),
                (String) snap.get("excludedIngredients"),
                (String) snap.get("seasoningRequest")
        );

        return new ReorderResult(comboName, extras.size(), skipped);
    }

    // ---------- Direct Active-Booking Menu Cart & Confirmation (R219, R220, R221, R222, R223) ----------

    public List<Map<String, Object>> getEditableBookingsWithMenu(int userId) throws SQLException {
        return dao.findEditableCustomerBookingsWithMenu(userId);
    }

    // [VŨ - R222 & R223] Gắn toàn bộ giỏ BookingDraft vào đơn đặt bàn đang mở & tự đồng bộ hóa đơn
    public BigDecimal attachDraftMenuToBooking(int userId, int bookingId, BookingDraft draft) throws SQLException {
        if (bookingId <= 0) {
            throw new BusinessException("Vui lòng chọn đơn đặt bàn hợp lệ để gắn thực đơn.");
        }
        if (draft == null || !draft.hasMenuSelection()) {
            throw new BusinessException("Giỏ thực đơn đang trống. Hãy chọn ít nhất 1 Combo hoặc 1 món lẻ trước.");
        }
        try {
            return dao.attachOrConfirmMenuOnBooking(userId, bookingId, draft);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    // [VŨ - R219] Đổi 1 món trong Combo đã gắn lên đơn đặt bàn: chỉ món combo cho phép đổi, sang món CÙNG LOẠI;
    // món đắt hơn thì cộng phụ thu chênh lệch vào hóa đơn. Trả về phụ thu / 1 phần.
    public BigDecimal swapItemInBookingMenu(int userId, int detailId, int replacementItemId) throws SQLException {
        if (detailId <= 0 || replacementItemId <= 0) {
            throw new BusinessException("Vui lòng chọn món thay thế hợp lệ.");
        }
        try {
            return dao.swapItemInBookingMenu(userId, detailId, replacementItemId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    // [VŨ - R220] Gọi thêm món lẻ (EXTRA_ITEM) trực tiếp vào đơn đặt bàn đang mở -> tính lại tổng thực đơn & hóa đơn
    public BigDecimal addExtraItemToBookingMenu(int userId, int bookingId, int itemId, int quantity) throws SQLException {
        if (bookingId <= 0 || itemId <= 0 || quantity <= 0 || quantity > 20) {
            throw new BusinessException("Số lượng món gọi thêm phải từ 1 đến 20.");
        }
        try {
            return dao.addExtraItemToBookingMenu(userId, bookingId, itemId, quantity);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    // [VŨ - R220] Xóa 1 dòng món gọi thêm (EXTRA_ITEM) khỏi thực đơn của đơn đặt bàn -> đồng bộ lại hóa đơn
    public BigDecimal removeItemFromBookingMenu(int userId, int detailId) throws SQLException {
        try {
            return dao.removeItemFromBookingMenu(userId, detailId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    // [VŨ - R221 & R222] Lưu ghi chú giờ lên món (R222) và yêu cầu dị ứng/ăn chay/nêm nếm (R221) vào đơn đặt bàn
    public void updateDietaryAndScheduleOnBooking(int userId, int bookingId, String servingScheduleNote,
                                                  String foodAllergies, boolean vegetarian,
                                                  String excludedIngredients, String seasoningRequest) throws SQLException {
        try {
            dao.updateDietaryAndScheduleOnBooking(
                    userId, bookingId,
                    ValidationUtil.trimOrNull(servingScheduleNote),
                    ValidationUtil.trimOrNull(foodAllergies),
                    vegetarian,
                    ValidationUtil.trimOrNull(excludedIngredients),
                    ValidationUtil.trimOrNull(seasoningRequest)
            );
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    // [VŨ - R223] Xác nhận chốt thực đơn cho đơn đặt bàn & đồng bộ menu_cost + total_amount vào bảng hóa đơn
    public BigDecimal confirmBookingMenuAndSyncBill(int userId, int bookingId) throws SQLException {
        try {
            return dao.confirmBookingMenuAndSyncBill(userId, bookingId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    // ---------- Admin Operations, Kitchen Queue, Maintenance Job & Export/Import (R207-R215) ----------

    public List<MenuItem> findAdminMenuItems(Integer restaurantId, String keyword) throws SQLException {
        return findAdminMenuItems(restaurantId, keyword, null, null);
    }

    public List<MenuItem> findAdminMenuItems(Integer restaurantId, String keyword, String category, String statusFilter)
            throws SQLException {
        return dao.findMenuItems(restaurantId, keyword, category, null, null, null, statusFilter, "price_asc", false, null);
    }

    public List<CoupleCombo> findAdminCombos(Integer restaurantId, String keyword) throws SQLException {
        return findAdminCombos(restaurantId, keyword, null, null);
    }

    public List<CoupleCombo> findAdminCombos(Integer restaurantId, String keyword, String comboType, String promoStatusFilter)
            throws SQLException {
        return dao.findCombos(restaurantId, keyword, comboType, null, null, null, null, null, promoStatusFilter, "price_asc", false, null);
    }

    public List<Map<String, Object>> getAffectedCombosAlert() throws SQLException {
        return dao.findCombosAffectedByOutOfStock();
    }

    public List<Map<String, Object>> getAffectedCombosAlert(Integer restaurantId) throws SQLException {
        return dao.findCombosAffectedByOutOfStock(restaurantId);
    }

    public List<Map<String, Object>> getKitchenQueue(String statusFilter) throws SQLException {
        return dao.findKitchenQueue(statusFilter, null);
    }

    public List<Map<String, Object>> getKitchenQueue(String statusFilter, String keyword) throws SQLException {
        return dao.findKitchenQueue(statusFilter, keyword);
    }

    public List<Map<String, Object>> getKitchenQueue(Integer restaurantId, String statusFilter, String keyword) throws SQLException {
        return dao.findKitchenQueue(restaurantId, statusFilter, keyword);
    }

    // [VŨ - R207] Kiểm tra hợp lệ & lưu món ăn (Thêm/Sửa menu_items)
    public void saveMenuItem(MenuItem item, int actorStaffId) throws SQLException {
        if (item.getRestaurantId() <= 0 || ValidationUtil.isBlank(item.getItemName())) {
            throw new BusinessException("Vui lòng chọn nhà hàng và nhập tên món ăn.");
        }
        if (!ValidationUtil.isPositive(item.getUnitPrice())) {
            throw new BusinessException("Đơn giá món ăn phải lớn hơn 0.");
        }
        item.setItemName(item.getItemName().trim());
        item.setCategory(ValidationUtil.isBlank(item.getCategory()) ? "MAIN_COURSE" : item.getCategory().trim().toUpperCase());
        item.setStatus(ValidationUtil.isBlank(item.getStatus()) ? "AVAILABLE" : item.getStatus().trim().toUpperCase());
        item.setAllergenIngredients(ValidationUtil.trimOrNull(item.getAllergenIngredients()));
        dao.saveMenuItem(item, actorStaffId);
    }

    // [VŨ - R211] Bật/tắt nhanh trạng thái phục vụ 1 món ăn (AVAILABLE <-> OUT_OF_STOCK)
    public void toggleMenuItemStock(int itemId, String newStatus, int actorStaffId) throws SQLException {
        String st = "OUT_OF_STOCK".equalsIgnoreCase(newStatus) ? "OUT_OF_STOCK" : "AVAILABLE";
        dao.updateMenuItemStatus(itemId, st, actorStaffId);
    }

    // [VŨ - R211] Mở phục vụ lại toàn bộ món đang tạm ngưng (OUT_OF_STOCK -> AVAILABLE) đầu ngày
    public int restoreAllMenuItemsToAvailable(Integer restaurantId, int actorStaffId) throws SQLException {
        return dao.restoreAllMenuItemsToAvailable(restaurantId, actorStaffId);
    }

    // [VŨ - R207] Xóa món ăn (bảo vệ khóa ngoại: chặn xóa nếu món đang nằm trong Combo hoặc đơn khách đặt)
    public void deleteMenuItem(int itemId, int actorStaffId) throws SQLException {
        if (!dao.deleteMenuItem(itemId, actorStaffId)) {
            throw new BusinessException("Không thể xóa món ăn đang thuộc Combo hoặc đơn đặt món.");
        }
    }

    // [VŨ - R208 & R213] Kiểm tra hợp lệ giá gốc, giá khuyến mãi (< giá gốc), khoảng ngày KM -> lưu couple_combos
    public int saveCombo(CoupleCombo combo, int actorStaffId) throws SQLException {
        if (combo.getRestaurantId() <= 0 || ValidationUtil.isBlank(combo.getComboName())) {
            throw new BusinessException("Vui lòng chọn nhà hàng và nhập tên Combo.");
        }
        if (!ValidationUtil.isPositive(combo.getComboPrice())) {
            throw new BusinessException("Giá gốc Combo phải lớn hơn 0.");
        }
        if (combo.getPromotionalPrice() != null) {
            if (combo.getPromotionalPrice().compareTo(BigDecimal.ZERO) <= 0) {
                throw new BusinessException("Giá khuyến mãi phải lớn hơn 0 (hoặc để trống nếu không khuyến mãi).");
            }
            if (combo.getPromotionalPrice().compareTo(combo.getComboPrice()) >= 0) {
                throw new BusinessException("Giá khuyến mãi phải nhỏ hơn giá gốc Combo.");
            }
        }
        if (combo.getPromoStartDate() != null && combo.getPromoEndDate() != null
                && combo.getPromoEndDate().isBefore(combo.getPromoStartDate())) {
            throw new BusinessException("Ngày kết thúc ưu đãi phải lớn hơn hoặc bằng ngày bắt đầu.");
        }
        java.time.LocalDate today = java.time.LocalDate.now();
        if (combo.getComboId() <= 0 && combo.getPromoStartDate() != null && combo.getPromoStartDate().isBefore(today)) {
            throw new BusinessException("Ngày bắt đầu ưu đãi không được ở trong quá khứ.");
        }
        if (combo.getComboId() <= 0 && combo.getPromoEndDate() != null && combo.getPromoEndDate().isBefore(today)) {
            throw new BusinessException("Ngày kết thúc ưu đãi không được ở trong quá khứ.");
        }
        java.math.BigDecimal cap = new java.math.BigDecimal("100000000");
        if (combo.getComboPrice().compareTo(cap) > 0
                || (combo.getPromotionalPrice() != null && combo.getPromotionalPrice().compareTo(cap) > 0)) {
            throw new BusinessException("Giá Combo tối đa 100.000.000đ.");
        }
        combo.setComboName(combo.getComboName().trim());
        combo.setComboType(ValidationUtil.isBlank(combo.getComboType()) ? "SPECIAL" : combo.getComboType().trim().toUpperCase());
        if (combo.getTotalItemsCount() <= 0) combo.setTotalItemsCount(3);
        if (ValidationUtil.isBlank(combo.getStatus())) combo.setStatus("ACTIVE");
        return dao.saveCombo(combo, actorStaffId);
    }

    /** Tong so mon toi da cua 1 combo (moi o trong danh sach chi tiet = 1 mon). */
    public static final int MAX_COMBO_ITEMS = 10;

    /**
     * Luu combo + danh sach mon tu form Sua combo (1 giao dich cho phan chi tiet).
     * rows: {itemId, quantity, swap(0/1)}; null = form khong gui danh sach (giu nguyen chi tiet cu).
     */
    public int saveComboWithDetails(CoupleCombo combo, List<int[]> rows, int actorStaffId) throws SQLException {
        if (rows != null) {
            int total = 0;
            for (int[] r : rows) {
                if (r[0] <= 0 || r[1] <= 0) throw new BusinessException("Mỗi ô trong danh sách món phải chọn món và số lượng ≥ 1.");
                MenuItem mi = dao.findMenuItemById(r[0]);
                if (mi == null || mi.getRestaurantId() != combo.getRestaurantId()) {
                    throw new BusinessException("Món #" + r[0] + " không thuộc thực đơn của nhà hàng.");
                }
                total += r[1];
            }
            if (total > MAX_COMBO_ITEMS) throw new BusinessException("Combo tối đa " + MAX_COMBO_ITEMS + " món (đang chọn " + total + ").");
            if (total > 0) combo.setTotalItemsCount(total);
        } else if (combo.getTotalItemsCount() > MAX_COMBO_ITEMS) {
            throw new BusinessException("Combo tối đa " + MAX_COMBO_ITEMS + " món.");
        }
        int id = saveCombo(combo, actorStaffId);
        if (rows != null && !rows.isEmpty()) dao.replaceComboDetails(id, rows, actorStaffId);
        return id;
    }

    public void deleteCombo(int comboId, int actorStaffId) throws SQLException {
        if (!dao.deleteCombo(comboId, actorStaffId)) {
            throw new BusinessException("Không thể xóa Combo đã phát sinh đơn đặt bàn (hãy chuyển sang INACTIVE).");
        }
    }

    public void toggleComboStatus(int comboId, String newStatus, int actorStaffId) throws SQLException {
        String st = "INACTIVE".equalsIgnoreCase(newStatus) ? "INACTIVE" : "ACTIVE";
        dao.updateComboStatus(comboId, st, actorStaffId);
    }

    public void clearComboPromotion(int comboId, int actorStaffId) throws SQLException {
        dao.clearComboPromotion(comboId, actorStaffId);
    }

    public void addComboDetail(int comboId, int itemId, int quantity, boolean optionalSwap, int actorStaffId)
            throws SQLException {
        if (comboId <= 0 || itemId <= 0 || quantity <= 0) {
            throw new BusinessException("Thông tin món trong Combo không hợp lệ.");
        }
        int current = dao.sumComboDetailQuantity(comboId);
        if (current + quantity > MAX_COMBO_ITEMS) {
            throw new BusinessException("Combo tối đa " + MAX_COMBO_ITEMS + " món (đang có " + current + ").");
        }
        dao.addComboDetail(comboId, itemId, quantity, optionalSwap, actorStaffId);
    }

    public void deleteComboDetail(int comboDetailId, int actorStaffId) throws SQLException {
        dao.deleteComboDetail(comboDetailId, actorStaffId);
    }

    public void toggleComboDetailSwap(int comboDetailId, int actorStaffId) throws SQLException {
        dao.toggleComboDetailSwap(comboDetailId, actorStaffId);
    }

    // [VŨ - R214] Thay thế nhanh 1 món đang tạm ngưng trong Combo bằng món khác đang phục vụ (1-click)
    public void replaceComboDetailItem(int comboDetailId, int newItemId, int actorStaffId) throws SQLException {
        if (comboDetailId <= 0 || newItemId <= 0) {
            throw new BusinessException("Vui lòng chọn món thay thế hợp lệ.");
        }
        dao.replaceComboDetailItem(comboDetailId, newItemId, actorStaffId);
    }

    /**
     * [VŨ - R208] Nghiệp vụ Job ngầm bảo trì Combo: tự động gỡ các khuyến mãi Combo quá hạn (promo_end_date < hôm nay)
     * và đếm số dòng Combo đang ACTIVE bị ảnh hưởng do chứa món tạm ngưng phục vụ.
     */
    public ComboMaintenanceSummary runComboMaintenanceJob(Integer actorStaffId) throws SQLException {
        int cleared = dao.expireOverdueComboPromotions(actorStaffId);
        int affected = dao.findCombosAffectedByOutOfStock().size();
        return new ComboMaintenanceSummary(cleared, affected);
    }

    // [VŨ - R209] Cập nhật tiến độ chế biến của từng món trong hàng đợi bếp (PENDING -> PREPARING -> SERVED)
    public void updateKitchenPrepStatus(int detailId, String status, int actorStaffId) throws SQLException {
        if (status == null || !VALID_PREP_STATUS.contains(status.toUpperCase())) {
            throw new BusinessException("Trạng thái chế biến không hợp lệ.");
        }
        try {
            dao.updateKitchenPrepStatus(detailId, status.toUpperCase(), actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    // ---------- Export Excel / PDF (R212) & Import Excel + Template (R215) ----------

    // [VŨ - R212] Xuất bảng giá Thực đơn món lẻ & Combo cặp đôi ra file Excel 2 Sheet (.xlsx) dùng Apache POI
    public void exportMenuAndCombosExcel(Integer restaurantId, OutputStream out) throws SQLException, IOException {
        List<MenuItem> items = dao.findMenuItems(restaurantId, null, null, null, null, null, null, "price_asc", false, null);
        List<CoupleCombo> combos = dao.findCombos(restaurantId, null, null, null, null, null, null, null, null, "price_asc", false, null);

        try (Workbook wb = new XSSFWorkbook()) {
            CellStyle headerStyle = wb.createCellStyle();
            Font bold = wb.createFont();
            bold.setBold(true);
            bold.setColor(IndexedColors.WHITE.getIndex());
            headerStyle.setFont(bold);
            headerStyle.setFillForegroundColor(IndexedColors.DARK_RED.getIndex());
            headerStyle.setFillPattern(FillPatternType.SOLID_FOREGROUND);

            Sheet s1 = wb.createSheet("Thuc_Don_Mon_Le");
            String[] h1 = {"ID", "Nhà hàng", "Tên món ăn", "Nhóm món", "Đơn giá (VND)", "Món chay", "Thành phần dị ứng", "Trạng thái"};
            Row r0 = s1.createRow(0);
            for (int i = 0; i < h1.length; i++) {
                Cell cell = r0.createCell(i);
                cell.setCellValue(h1[i]);
                cell.setCellStyle(headerStyle);
            }
            int rowIdx = 1;
            for (MenuItem m : items) {
                Row row = s1.createRow(rowIdx++);
                row.createCell(0).setCellValue(m.getItemId());
                row.createCell(1).setCellValue(m.getRestaurantName());
                row.createCell(2).setCellValue(m.getItemName());
                row.createCell(3).setCellValue(m.getCategory());
                row.createCell(4).setCellValue(m.getUnitPrice().doubleValue());
                row.createCell(5).setCellValue(m.isVegetarian() ? "Có" : "Không");
                row.createCell(6).setCellValue(m.getAllergenIngredients() != null ? m.getAllergenIngredients() : "");
                row.createCell(7).setCellValue(m.getStatus());
            }
            for (int i = 0; i < h1.length; i++) s1.autoSizeColumn(i);

            Sheet s2 = wb.createSheet("Combo_Cap_Doi");
            String[] h2 = {"ID", "Nhà hàng", "Tên Combo", "Phân loại", "Số món", "Dịp áp dụng", "Khung giờ", "Giá gốc (VND)", "Giá ưu đãi (VND)", "Trạng thái"};
            Row r20 = s2.createRow(0);
            for (int i = 0; i < h2.length; i++) {
                Cell cell = r20.createCell(i);
                cell.setCellValue(h2[i]);
                cell.setCellStyle(headerStyle);
            }
            rowIdx = 1;
            for (CoupleCombo c : combos) {
                Row row = s2.createRow(rowIdx++);
                row.createCell(0).setCellValue(c.getComboId());
                row.createCell(1).setCellValue(c.getRestaurantName());
                row.createCell(2).setCellValue(c.getComboName());
                row.createCell(3).setCellValue(c.getComboType());
                row.createCell(4).setCellValue(c.getTotalItemsCount());
                row.createCell(5).setCellValue(c.getOccasionTag() != null ? c.getOccasionTag() : "");
                row.createCell(6).setCellValue(c.getApplicableSlotName() != null ? c.getApplicableSlotName() : "Mọi khung giờ");
                row.createCell(7).setCellValue(c.getComboPrice().doubleValue());
                row.createCell(8).setCellValue(c.getPromotionalPrice() != null ? c.getPromotionalPrice().doubleValue() : 0);
                row.createCell(9).setCellValue(c.getStatus());
            }
            for (int i = 0; i < h2.length; i++) s2.autoSizeColumn(i);

            wb.write(out);
        }
    }

    /**
     * [VŨ - R212] Xuất bảng giá Thực đơn & Combo cặp đôi ra file PDF nhị phân (.pdf) thông qua SimplePdfExporter.
     */
    public void exportMenuAndCombosPdf(Integer restaurantId, OutputStream out) throws SQLException, IOException {
        List<MenuItem> items = dao.findMenuItems(restaurantId, null, null, null, null, null, null, "price_asc", false, null);
        List<CoupleCombo> combos = dao.findCombos(restaurantId, null, null, null, null, null, null, null, null, "price_asc", false, null);
        NumberFormat nf = NumberFormat.getIntegerInstance(Locale.US);

        long availableCount = items.stream().filter(i -> "AVAILABLE".equalsIgnoreCase(i.getStatus())).count();
        long promoCount = combos.stream().filter(CoupleCombo::isPromoActiveNow).count();

        List<String> summary = List.of(
                "Tổng số món ăn lẻ: " + items.size() + " (Còn hàng: " + availableCount + " | Tạm hết: " + (items.size() - availableCount) + ")",
                "Tổng số combo cặp đôi: " + combos.size() + " (Đang khuyến mãi: " + promoCount + ")"
        );

        List<List<String>> comboRows = new ArrayList<>();
        for (CoupleCombo c : combos) {
            comboRows.add(List.of(
                    "#" + c.getComboId(),
                    c.getRestaurantName() != null ? c.getRestaurantName() : "",
                    c.getComboName(),
                    com.romanticdining.util.CodeLabels.of(c.getComboType()),
                    c.getOccasionTag() != null ? c.getOccasionTag() : "-",
                    nf.format(c.getComboPrice()) + " đ",
                    c.getPromotionalPrice() != null ? (nf.format(c.getPromotionalPrice()) + " đ") : "-",
                    pdfStatus(c.getStatus())
            ));
        }

        List<List<String>> itemRows = new ArrayList<>();
        for (MenuItem m : items) {
            itemRows.add(List.of(
                    "#" + m.getItemId(),
                    m.getRestaurantName() != null ? m.getRestaurantName() : "",
                    m.getItemName(),
                    com.romanticdining.util.CodeLabels.of(m.getCategory()),
                    nf.format(m.getUnitPrice()) + " đ",
                    m.isVegetarian() ? "Chay" : "Mặn",
                    m.getAllergenIngredients() != null ? m.getAllergenIngredients() : "-",
                    pdfStatus(m.getStatus())
            ));
        }

        List<SimplePdfExporter.Section> sections = List.of(
                new SimplePdfExporter.Section(
                        "1. BẢNG GIÁ COMBO CẶP ĐÔI (" + combos.size() + ")",
                        List.of("ID", "Nhà hàng", "Tên combo", "Loại", "Dịp ưu đãi", "Giá gốc", "Giá KM", "Trạng thái"),
                        new float[]{40f, 130f, 165f, 70f, 95f, 90f, 90f, 90f},
                        comboRows
                ),
                new SimplePdfExporter.Section(
                        "2. DANH MỤC THỰC ĐƠN MÓN LẺ (" + items.size() + ")",
                        List.of("ID", "Nhà hàng", "Tên món ăn", "Nhóm", "Đơn giá", "Chế độ", "Dị ứng", "Kho"),
                        new float[]{40f, 130f, 170f, 80f, 85f, 55f, 125f, 85f},
                        itemRows
                )
        );

        SimplePdfExporter.writeReport(
                out,
                "BẢNG GIÁ THỰC ĐƠN & COMBO CẶP ĐÔI - L'AMOUR DINING",
                restaurantId != null ? ("Phạm vi: Nhà hàng #" + restaurantId) : "Phạm vi: Toàn hệ thống nhà hàng L'Amour Dining",
                summary,
                sections
        );
    }

    /** Trang thai mon / combo hien tren PDF bang tieng Viet (ma la thi giu nguyen). */
    private static String pdfStatus(String code) {
        if (code == null) return "-";
        return switch (code.trim().toUpperCase(Locale.ROOT)) {
            case "AVAILABLE" -> "Còn hàng";
            case "OUT_OF_STOCK" -> "Tạm hết";
            case "ACTIVE" -> "Đang bán";
            case "INACTIVE" -> "Ngừng bán";
            default -> code;
        };
    }

    /**
     * [VŨ - R215] Sinh file Excel mẫu (.xlsx) có sẵn 2 Sheet (Thuc_Don_Mon_Le & Combo_Cap_Doi) kèm 1 dòng ví dụ để Admin tải về nhập liệu.
     */
    public void exportExcelImportTemplate(OutputStream out) throws IOException {
        try (Workbook wb = new XSSFWorkbook()) {
            CellStyle headerStyle = wb.createCellStyle();
            Font bold = wb.createFont();
            bold.setBold(true);
            bold.setColor(IndexedColors.WHITE.getIndex());
            headerStyle.setFont(bold);
            headerStyle.setFillForegroundColor(IndexedColors.DARK_RED.getIndex());
            headerStyle.setFillPattern(FillPatternType.SOLID_FOREGROUND);

            Sheet s1 = wb.createSheet("Thuc_Don_Mon_Le");
            String[] h1 = {"Tên món ăn", "Nhóm (APPETIZER/MAIN_COURSE/DESSERT/DRINK/WINE)", "Đơn giá (VNĐ)", "Món chay (1/0)", "Thành phần dị ứng", "Trạng thái (AVAILABLE/OUT_OF_STOCK)"};
            Row r0 = s1.createRow(0);
            for (int i = 0; i < h1.length; i++) {
                Cell c = r0.createCell(i);
                c.setCellValue(h1[i]);
                c.setCellStyle(headerStyle);
            }
            Row sample1 = s1.createRow(1);
            sample1.createCell(0).setCellValue("Gan ngỗng Pháp áp chảo sốt dâu rừng");
            sample1.createCell(1).setCellValue("APPETIZER");
            sample1.createCell(2).setCellValue(390000);
            sample1.createCell(3).setCellValue(0);
            sample1.createCell(4).setCellValue("Bơ, Sữa");
            sample1.createCell(5).setCellValue("AVAILABLE");
            for (int i = 0; i < h1.length; i++) s1.autoSizeColumn(i);

            Sheet s2 = wb.createSheet("Combo_Cap_Doi");
            String[] h2 = {"Combo ID (để trống nếu tạo mới)", "Tên Combo", "Loại (BASIC/PREMIUM/PROPOSAL/SPECIAL)", "Giá gốc (VNĐ)", "Giá khuyến mãi (VNĐ - tùy chọn)", "Dịp áp dụng", "Số món", "Mô tả"};
            Row r20 = s2.createRow(0);
            for (int i = 0; i < h2.length; i++) {
                Cell c = r20.createCell(i);
                c.setCellValue(h2[i]);
                c.setCellStyle(headerStyle);
            }
            Row sample2 = s2.createRow(1);
            sample2.createCell(0).setCellValue("");
            sample2.createCell(1).setCellValue("Combo Ánh Nến Hoàng Hôn");
            sample2.createCell(2).setCellValue("SPECIAL");
            sample2.createCell(3).setCellValue(1490000);
            sample2.createCell(4).setCellValue(1290000);
            sample2.createCell(5).setCellValue("Valentine");
            sample2.createCell(6).setCellValue(4);
            sample2.createCell(7).setCellValue("Thực đơn 4 món lãng mạn kèm rượu vang đỏ.");
            for (int i = 0; i < h2.length; i++) s2.autoSizeColumn(i);

            wb.write(out);
        }
    }

    /**
     * [VŨ - R215] Đọc file Excel (.xlsx) Admin tải lên bằng Apache POI:
     *   - Sheet 1: Parse danh sách món ăn lẻ (validate đơn giá > 0, dị ứng, món chay).
     *   - Sheet 2 (tùy chọn): Parse danh sách Combo (thêm mới hoặc cập nhật giá gốc/giá KM theo ID/tên).
     *   - Gọi dao.batchUpsertMenuItemsAndCombos() để lưu nguyên tử trong 1 SQL Transaction.
     */
    public MenuComboDAO.ExcelImportResult importMenuAndCombosFromExcel(int restaurantId, InputStream excelStream, int actorStaffId)
            throws IOException, SQLException {
        List<MenuItem> parsedItems = new ArrayList<>();
        List<CoupleCombo> parsedCombos = new ArrayList<>();

        try (Workbook wb = new XSSFWorkbook(excelStream)) {
            if (wb.getNumberOfSheets() >= 1) {
                Sheet s1 = wb.getSheetAt(0);
                for (int i = 1; i <= s1.getLastRowNum(); i++) {
                    Row row = s1.getRow(i);
                    if (row == null) continue;
                    String name = readCellAsString(row.getCell(0));
                    if (ValidationUtil.isBlank(name)) continue;

                    String category = readCellAsString(row.getCell(1));
                    String priceStr = readCellAsString(row.getCell(2));
                    String vegStr = readCellAsString(row.getCell(3));
                    String allergen = readCellAsString(row.getCell(4));
                    String status = readCellAsString(row.getCell(5));

                    BigDecimal price = ValidationUtil.parseBigDecimalOrNull(priceStr);
                    if (price == null || price.compareTo(BigDecimal.ZERO) <= 0) continue;

                    MenuItem m = new MenuItem();
                    m.setRestaurantId(restaurantId);
                    m.setItemName(name.trim());
                    m.setCategory(ValidationUtil.isBlank(category) ? "MAIN_COURSE" : category.trim().toUpperCase());
                    m.setUnitPrice(price);
                    m.setVegetarian("1".equals(vegStr) || "true".equalsIgnoreCase(vegStr) || "có".equalsIgnoreCase(vegStr));
                    m.setAllergenIngredients(ValidationUtil.trimOrNull(allergen));
                    m.setStatus("OUT_OF_STOCK".equalsIgnoreCase(status) ? "OUT_OF_STOCK" : "AVAILABLE");
                    parsedItems.add(m);
                }
            }

            if (wb.getNumberOfSheets() >= 2) {
                Sheet s2 = wb.getSheetAt(1);
                for (int i = 1; i <= s2.getLastRowNum(); i++) {
                    Row row = s2.getRow(i);
                    if (row == null) continue;
                    String idStr = readCellAsString(row.getCell(0));
                    String comboName = readCellAsString(row.getCell(1));
                    if (ValidationUtil.isBlank(comboName)) continue;

                    String comboType = readCellAsString(row.getCell(2));
                    BigDecimal comboPrice = ValidationUtil.parseBigDecimalOrNull(readCellAsString(row.getCell(3)));
                    if (comboPrice == null || comboPrice.compareTo(BigDecimal.ZERO) <= 0) continue;

                    BigDecimal promoPrice = ValidationUtil.parseBigDecimalOrNull(readCellAsString(row.getCell(4)));
                    if (promoPrice != null && (promoPrice.compareTo(BigDecimal.ZERO) <= 0 || promoPrice.compareTo(comboPrice) >= 0)) {
                        promoPrice = null;
                    }
                    String occasion = readCellAsString(row.getCell(5));
                    Integer itemsCount = ValidationUtil.parseIntOrNull(readCellAsString(row.getCell(6)));
                    String desc = readCellAsString(row.getCell(7));

                    CoupleCombo c = new CoupleCombo();
                    Integer parsedId = ValidationUtil.parseIntOrNull(idStr);
                    c.setComboId(parsedId != null && parsedId > 0 ? parsedId : 0);
                    c.setRestaurantId(restaurantId);
                    c.setComboName(comboName.trim());
                    c.setComboType(ValidationUtil.isBlank(comboType) ? "SPECIAL" : comboType.trim().toUpperCase());
                    c.setComboPrice(comboPrice);
                    c.setPromotionalPrice(promoPrice);
                    c.setOccasionTag(ValidationUtil.trimOrNull(occasion));
                    c.setTotalItemsCount(itemsCount != null && itemsCount > 0 ? itemsCount : 3);
                    c.setDescription(ValidationUtil.trimOrNull(desc));
                    c.setStatus("ACTIVE");
                    parsedCombos.add(c);
                }
            }
        }

        if (parsedItems.isEmpty() && parsedCombos.isEmpty()) {
            throw new BusinessException("Không đọc được dòng Món ăn hoặc Combo hợp lệ nào từ file Excel. Hãy tải file mẫu (.xlsx) để kiểm tra đúng cấu trúc cột.");
        }
        return dao.batchUpsertMenuItemsAndCombos(parsedItems, parsedCombos, actorStaffId);
    }

    private String readCellAsString(Cell cell) {
        if (cell == null) return "";
        if (cell.getCellType() == CellType.NUMERIC) {
            return BigDecimal.valueOf(cell.getNumericCellValue()).stripTrailingZeros().toPlainString();
        }
        if (cell.getCellType() == CellType.BOOLEAN) {
            return String.valueOf(cell.getBooleanCellValue());
        }
        return cell.getStringCellValue() != null ? cell.getStringCellValue().trim() : "";
    }

    private List<String> collectCombinedAllergyTokens(Integer userId, String extraAllergyText) throws SQLException {
        Set<String> tokens = new LinkedHashSet<>();
        if (userId != null) {
            tokens.addAll(extractUserAllergyTokens(userId));
        }
        if (extraAllergyText != null && !extraAllergyText.isBlank()) {
            tokens.addAll(tokenizeAllergies(extraAllergyText));
        }
        return new ArrayList<>(tokens);
    }

    private List<String> extractUserAllergyTokens(int userId) throws SQLException {
        List<PartnerPreference> prefs = preferenceDAO.findByUserId(userId);
        Set<String> tokens = new LinkedHashSet<>();
        for (PartnerPreference p : prefs) {
            if (p.getAllergies() == null || p.getAllergies().isBlank()) continue;
            tokens.addAll(tokenizeAllergies(p.getAllergies()));
        }
        return new ArrayList<>(tokens);
    }

    private List<String> tokenizeAllergies(String raw) {
        List<String> out = new ArrayList<>();
        if (raw == null || raw.isBlank()) return out;
        String cleaned = raw.trim().toLowerCase(Locale.ROOT);
        if ("không".equals(cleaned) || "none".equals(cleaned) || "không có".equals(cleaned)) return out;
        cleaned = cleaned.replace("dị ứng", "").trim();
        for (String part : cleaned.split("[,;/]+")) {
            String tok = part.trim();
            if (tok.length() >= 2) out.add(tok);
        }
        return out;
    }

    private String matchAllergen(String allergenIngredients, List<String> userTokens) {
        if (allergenIngredients == null || allergenIngredients.isBlank()) return null;
        String lowerIng = allergenIngredients.toLowerCase(Locale.ROOT);
        for (String token : userTokens) {
            if (lowerIng.contains(token)) {
                return allergenIngredients;
            }
        }
        return null;
    }
}
