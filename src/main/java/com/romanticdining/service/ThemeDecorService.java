package com.romanticdining.service;

import com.romanticdining.dao.ThemeDecorDAO;
import com.romanticdining.entity.BookingDecorRequest;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.DecorServiceItem;
import com.romanticdining.entity.DecorStyle;
import com.romanticdining.entity.RomanticTheme;
import com.romanticdining.entity.ThemeGallery;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Business service for separated Romantic Themes, Theme Gallery,
 * Decor Styles, Decor Services, Customer Draft Configuration, and Staff Approval.
 */
public class ThemeDecorService {

    private static final Set<String> VALID_DECOR_STATUS = Set.of("PENDING", "APPROVED", "REJECTED");
    private final ThemeDecorDAO dao = new ThemeDecorDAO();

    // ---------- Query Methods ----------

    public List<RomanticTheme> findThemes(String keyword, String sortBy) throws SQLException {
        return dao.findAllThemes(keyword, null, sortBy);
    }

    public List<RomanticTheme> findThemes(String keyword, String themeCategory, String sortBy) throws SQLException {
        return dao.findAllThemes(keyword, themeCategory, sortBy);
    }

    public RomanticTheme findThemeById(int themeId) throws SQLException {
        return dao.findThemeById(themeId);
    }

    public List<ThemeGallery> findGalleryImages(Integer themeId) throws SQLException {
        return dao.findAllGalleryImages(themeId);
    }

    public List<String> getColorTones() throws SQLException {
        return dao.findDistinctColorTones();
    }

    public List<DecorStyle> findDecorStyles(boolean activeOnly) throws SQLException {
        return dao.findAllDecorStyles(activeOnly);
    }

    public List<DecorServiceItem> findDecorServices(String category, BigDecimal minPrice, BigDecimal maxPrice, String sortBy)
            throws SQLException {
        return dao.findDecorServices(category, null, minPrice, maxPrice, sortBy);
    }

    public List<DecorServiceItem> findDecorServices(String category, String keyword, BigDecimal minPrice, BigDecimal maxPrice, String sortBy)
            throws SQLException {
        return dao.findDecorServices(category, keyword, minPrice, maxPrice, sortBy);
    }

    public Map<Integer, DecorServiceItem> findDecorServiceMap() throws SQLException {
        return dao.findDecorServiceMap();
    }

    // ---------- Separated Customer Draft Operations: THEME ----------

    /**
     * Selects a catalog romantic theme (and optional theme color tone) into BookingDraft
     * without disturbing any already-configured decor services.
     */
    public void applyThemeToDraft(BookingDraft draft, Integer themeId, String themeColorTone) throws SQLException {
        if (themeId == null || themeId <= 0) {
            throw new BusinessException("Vui lòng chọn một chủ đề hẹn hò hợp lệ.");
        }
        RomanticTheme theme = dao.findThemeById(themeId);
        if (theme == null) {
            throw new BusinessException("Chủ đề hẹn hò đã chọn không tồn tại.");
        }
        draft.setThemeId(theme.getThemeId());
        draft.setThemeName(theme.getThemeName());
        draft.setThemeCategory(theme.getThemeCategory());
        draft.setThemePrice(theme.getBasePrice());
        draft.setCustomThemeRequested(false);
        draft.setCustomThemeTitle(null);
        draft.setCustomThemeIdea(null);

        String resolvedColor = ValidationUtil.trimOrNull(themeColorTone);
        if (resolvedColor == null) resolvedColor = theme.getDefaultColorTone();
        draft.setThemeColorTone(resolvedColor);
        if (resolvedColor != null && ValidationUtil.isBlank(draft.getColorTone())) {
            draft.setColorTone(resolvedColor);
        }
        draft.recalculateEstimatedDecorCost();
    }

    /**
     * Saves a Custom Theme Design Request ("Yêu cầu thiết kế chủ đề riêng") into BookingDraft.
     */
    public void applyCustomThemeRequestToDraft(BookingDraft draft,
                                               String customThemeTitle,
                                               String customThemeIdea,
                                               String preferredColorTone,
                                               String uploadedPhotoUrl) {
        applyCustomThemeRequestToDraft(draft, customThemeTitle, customThemeIdea, preferredColorTone,
                uploadedPhotoUrl, null, null, null, false);
    }

    /**
     * Gop luon Yeu cau thiet ke chu de rieng + Yeu cau thiet ke trang tri rieng vao BookingDraft.
     */
    public void applyCustomThemeRequestToDraft(BookingDraft draft,
                                               String customThemeTitle,
                                               String customThemeIdea,
                                               String preferredColorTone,
                                               String uploadedPhotoUrl,
                                               String customTableStyle,
                                               String customTextContent,
                                               LocalTime setupDeadlineTime,
                                               boolean keepSecret) {
        String title = ValidationUtil.trimOrNull(customThemeTitle);
        String idea = ValidationUtil.trimOrNull(customThemeIdea);
        if (title == null) {
            throw new BusinessException("Vui lòng nhập tên hoặc ý tưởng thiết kế chủ đề & trang trí riêng.");
        }
        draft.setThemeId(null);
        draft.setThemeName("Thiết kế riêng: " + title);
        draft.setThemeCategory("CUSTOM");
        draft.setThemePrice(BigDecimal.ZERO);
        draft.setCustomThemeRequested(true);
        draft.setCustomThemeTitle(title);
        draft.setCustomThemeIdea(idea);

        String tone = ValidationUtil.trimOrNull(preferredColorTone);
        draft.setThemeColorTone(tone);
        if (tone != null) {
            draft.setColorTone(tone);
        }
        if (uploadedPhotoUrl != null && !uploadedPhotoUrl.isBlank()) {
            draft.setCustomUploadedPhotoUrl(uploadedPhotoUrl);
        }
        String styleTxt = ValidationUtil.trimOrNull(customTableStyle);
        if (styleTxt != null) {
            draft.setDecorStyleId(null);
            draft.setTableStyle(styleTxt);
            draft.setDecorStyleFee(BigDecimal.ZERO);
        }
        String textTxt = ValidationUtil.trimOrNull(customTextContent);
        if (textTxt != null) {
            draft.setCustomTextContent(textTxt);
        }
        if (setupDeadlineTime != null) {
            com.romanticdining.util.StayWindow.require(draft, setupDeadlineTime, "Giờ hoàn tất trang trí");
            draft.setSetupDeadlineTime(setupDeadlineTime);
        }
        draft.setKeepSecret(keepSecret);
        draft.setDecorConfirmed(true);
        draft.recalculateEstimatedDecorCost();
    }

    public void clearThemeFromDraft(BookingDraft draft) {
        draft.setThemeId(null);
        draft.setThemeName(null);
        draft.setThemeCategory(null);
        draft.setThemePrice(BigDecimal.ZERO);
        draft.setCustomThemeRequested(false);
        draft.setCustomThemeTitle(null);
        draft.setCustomThemeIdea(null);
        draft.setThemeColorTone(null);
        draft.recalculateEstimatedDecorCost();
    }

    // ---------- Separated Customer Draft Operations: DECOR ----------

    /**
     * Saves selected Decor Style, Color Tone, Sample Image Reference, Uploaded Photo,
     * Itemized Decor Services, and Confirmation flag into BookingDraft without wiping out the selected Theme.
     */
    public void applyDecorServicesToDraft(BookingDraft draft,
                                          Integer decorStyleId,
                                          String customTableStyle,
                                          String colorTone,
                                          String selectedSampleImageUrl,
                                          String customTextContent,
                                          String uploadedPhotoUrl,
                                          boolean keepSecret,
                                          LocalTime setupDeadlineTime,
                                          Map<Integer, Integer> serviceQuantities,
                                          boolean confirmRequest) throws SQLException {
        if (decorStyleId != null && decorStyleId > 0) {
            DecorStyle style = dao.findDecorStyleById(decorStyleId);
            if (style != null) {
                draft.setDecorStyleId(style.getStyleId());
                draft.setTableStyle(style.getStyleName());
                draft.setDecorStyleFee(style.getSurchargePrice());
            } else {
                draft.setDecorStyleId(null);
                draft.setTableStyle(ValidationUtil.trimOrNull(customTableStyle));
                draft.setDecorStyleFee(BigDecimal.ZERO);
            }
        } else {
            draft.setDecorStyleId(null);
            draft.setTableStyle(ValidationUtil.trimOrNull(customTableStyle));
            draft.setDecorStyleFee(BigDecimal.ZERO);
        }

        draft.setColorTone(ValidationUtil.trimOrNull(colorTone));
        if (selectedSampleImageUrl != null) {
            draft.setSelectedSampleImageUrl(ValidationUtil.trimOrNull(selectedSampleImageUrl));
        }
        draft.setCustomTextContent(ValidationUtil.trimOrNull(customTextContent));
        if (uploadedPhotoUrl != null && !uploadedPhotoUrl.isBlank()) {
            draft.setCustomUploadedPhotoUrl(uploadedPhotoUrl);
        }
        draft.setKeepSecret(keepSecret);
        com.romanticdining.util.StayWindow.require(draft, setupDeadlineTime, "Giờ hoàn tất trang trí");
        draft.setSetupDeadlineTime(setupDeadlineTime);

        Map<Integer, DecorServiceItem> serviceMap = dao.findDecorServiceMap();
        Map<Integer, Integer> cleanQty = new LinkedHashMap<>();
        BigDecimal servicesTotal = BigDecimal.ZERO;
        if (serviceQuantities != null) {
            for (Map.Entry<Integer, Integer> e : serviceQuantities.entrySet()) {
                int qty = e.getValue() != null ? e.getValue() : 0;
                DecorServiceItem svc = serviceMap.get(e.getKey());
                if (qty > 0 && svc != null) {
                    int boundedQty = Math.min(qty, 50);
                    cleanQty.put(e.getKey(), boundedQty);
                    servicesTotal = servicesTotal.add(svc.getUnitPrice().multiply(BigDecimal.valueOf(boundedQty)));
                }
            }
        }
        draft.setDecorServiceQuantities(cleanQty);
        draft.setDecorServicesCost(servicesTotal);
        if (confirmRequest) {
            draft.setDecorConfirmed(true);
        }
        draft.recalculateEstimatedDecorCost();
    }

    /**
     * Removes a single decor service from the customer's current draft and recalculates total cost.
     */
    public void removeDecorServiceFromDraft(BookingDraft draft, int serviceId) throws SQLException {
        if (draft.getDecorServiceQuantities() != null) {
            draft.getDecorServiceQuantities().remove(serviceId);
        }
        Map<Integer, DecorServiceItem> serviceMap = dao.findDecorServiceMap();
        BigDecimal servicesTotal = BigDecimal.ZERO;
        if (draft.getDecorServiceQuantities() != null) {
            for (Map.Entry<Integer, Integer> e : draft.getDecorServiceQuantities().entrySet()) {
                DecorServiceItem svc = serviceMap.get(e.getKey());
                if (svc != null && e.getValue() != null && e.getValue() > 0) {
                    servicesTotal = servicesTotal.add(svc.getUnitPrice().multiply(BigDecimal.valueOf(e.getValue())));
                }
            }
        }
        draft.setDecorServicesCost(servicesTotal);
        draft.recalculateEstimatedDecorCost();
    }

    public void clearDecorServicesFromDraft(BookingDraft draft) {
        draft.setDecorStyleId(null);
        draft.setTableStyle(null);
        draft.setDecorStyleFee(BigDecimal.ZERO);
        draft.setColorTone(draft.getThemeColorTone());
        draft.setSelectedSampleImageUrl(null);
        draft.setCustomTextContent(null);
        draft.setCustomUploadedPhotoUrl(null);
        draft.setSetupDeadlineTime(null);
        draft.setDecorServiceQuantities(new LinkedHashMap<>());
        draft.setDecorServicesCost(BigDecimal.ZERO);
        draft.setDecorConfirmed(false);
        draft.recalculateEstimatedDecorCost();
    }

    public void clearDecorFromDraft(BookingDraft draft) {
        clearThemeFromDraft(draft);
        clearDecorServicesFromDraft(draft);
    }

    // ---------- Admin Operations: THEMES & SAMPLE GALLERY ----------

    public void saveTheme(RomanticTheme theme, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(theme.getThemeCode()) || ValidationUtil.isBlank(theme.getThemeName())) {
            throw new BusinessException("Mã chủ đề và tên chủ đề không được để trống.");
        }
        if (!ValidationUtil.isNonNegative(theme.getBasePrice())) {
            throw new BusinessException("Giá cơ bản chủ đề không hợp lệ.");
        }
        theme.setThemeCode(theme.getThemeCode().trim().toUpperCase().replaceAll("\\s+", "_"));
        theme.setThemeName(theme.getThemeName().trim());
        theme.setThemeCategory(ValidationUtil.isBlank(theme.getThemeCategory()) ? "LUXURY_ROMANTIC" : theme.getThemeCategory().trim().toUpperCase());
        theme.setDefaultColorTone(ValidationUtil.trimOrNull(theme.getDefaultColorTone()));
        dao.saveTheme(theme, actorStaffId);
    }

    public void deleteTheme(int themeId, int actorStaffId) throws SQLException {
        if (!dao.deleteTheme(themeId, actorStaffId)) {
            throw new BusinessException("Không thể xóa chủ đề này vì đã có đơn trang trí sử dụng.");
        }
    }

    public void addGalleryImage(int themeId, String imageUrl, String colorTone, String caption, boolean isPrimary, int actorStaffId) throws SQLException {
        if (themeId <= 0) {
            throw new BusinessException("Vui lòng chọn chủ đề cho hình ảnh mẫu.");
        }
        if (ValidationUtil.isBlank(imageUrl)) {
            throw new BusinessException("Vui lòng chọn tệp ảnh mẫu hoặc nhập URL ảnh.");
        }
        dao.addGalleryImage(themeId, imageUrl.trim(), ValidationUtil.trimOrNull(colorTone), ValidationUtil.trimOrNull(caption), isPrimary, actorStaffId);
    }

    public void updateGalleryImage(int galleryId, int themeId, String imageUrl, String colorTone, String caption, boolean isPrimary, int actorStaffId) throws SQLException {
        if (galleryId <= 0) {
            throw new BusinessException("Hình ảnh mẫu không hợp lệ.");
        }
        dao.updateGalleryImage(galleryId, themeId, ValidationUtil.trimOrNull(imageUrl), ValidationUtil.trimOrNull(colorTone), ValidationUtil.trimOrNull(caption), isPrimary, actorStaffId);
    }

    public void deleteGalleryImage(int galleryId, int actorStaffId) throws SQLException {
        dao.deleteGalleryImage(galleryId, actorStaffId);
    }

    // ---------- Admin Operations: DECOR STYLES & DECOR SERVICES ----------

    public void saveDecorStyle(DecorStyle style, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(style.getStyleCode()) || ValidationUtil.isBlank(style.getStyleName())) {
            throw new BusinessException("Mã và tên phong cách trang trí không được để trống.");
        }
        if (style.getSurchargePrice() == null) {
            style.setSurchargePrice(BigDecimal.ZERO);
        }
        if (!ValidationUtil.isNonNegative(style.getSurchargePrice())) {
            throw new BusinessException("Phụ phí phong cách trang trí không hợp lệ.");
        }
        style.setStyleCode(style.getStyleCode().trim().toUpperCase().replaceAll("\\s+", "_"));
        style.setStyleName(style.getStyleName().trim());
        style.setDefaultColorTone(ValidationUtil.trimOrNull(style.getDefaultColorTone()));
        dao.saveDecorStyle(style, actorStaffId);
    }

    public void deleteDecorStyle(int styleId, int actorStaffId) throws SQLException {
        if (!dao.deleteDecorStyle(styleId, actorStaffId)) {
            throw new BusinessException("Không thể xóa phong cách này vì đã được sử dụng trong đơn trang trí.");
        }
    }

    public void saveDecorService(DecorServiceItem item, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(item.getServiceCode()) || ValidationUtil.isBlank(item.getServiceName())) {
            throw new BusinessException("Mã và tên dịch vụ trang trí không được để trống.");
        }
        if (ValidationUtil.isBlank(item.getCategory())) {
            throw new BusinessException("Vui lòng chọn nhóm dịch vụ trang trí.");
        }
        if (!ValidationUtil.isNonNegative(item.getUnitPrice())) {
            throw new BusinessException("Đơn giá dịch vụ trang trí không hợp lệ.");
        }
        item.setServiceCode(item.getServiceCode().trim().toUpperCase().replaceAll("\\s+", "_"));
        item.setServiceName(item.getServiceName().trim());
        item.setCategory(item.getCategory().trim().toUpperCase());
        dao.saveDecorService(item, actorStaffId);
    }

    public void deleteDecorService(int serviceId, int actorStaffId) throws SQLException {
        if (!dao.deleteDecorService(serviceId, actorStaffId)) {
            throw new BusinessException("Không thể xóa dịch vụ này vì đã được đặt trong đơn trang trí.");
        }
    }

    public List<BookingDecorRequest> findDecorRequests(String statusFilter) throws SQLException {
        return dao.findAllDecorRequests(statusFilter);
    }

    public void reviewDecorRequest(int decorRequestId, String status, String proofUrl, int actorStaffId)
            throws SQLException {
        if (status == null || !VALID_DECOR_STATUS.contains(status.toUpperCase())) {
            throw new BusinessException("Trạng thái duyệt mẫu không hợp lệ (PENDING / APPROVED / REJECTED).");
        }
        dao.updateDecorRequestReview(decorRequestId, status.toUpperCase(), ValidationUtil.trimOrNull(proofUrl), actorStaffId);
    }
}
