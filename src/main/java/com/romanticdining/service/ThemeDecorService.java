package com.romanticdining.service;

import com.romanticdining.dao.ThemeDecorDAO;
import com.romanticdining.entity.BookingDecorRequest;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.DecorServiceItem;
import com.romanticdining.entity.RomanticTheme;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Business service for Romantic Themes, Theme Gallery, Decor Services,
 * Customer Decor Draft Configuration, and Staff Design Proof Approval.
 */
public class ThemeDecorService {

    private static final Set<String> VALID_DECOR_STATUS = Set.of("PENDING", "APPROVED", "REJECTED");
    private final ThemeDecorDAO dao = new ThemeDecorDAO();

    public List<RomanticTheme> findThemes(String keyword, String sortBy) throws SQLException {
        return dao.findAllThemes(keyword, sortBy);
    }

    public List<String> getColorTones() throws SQLException {
        return dao.findDistinctColorTones();
    }

    public List<DecorServiceItem> findDecorServices(String category, BigDecimal minPrice, BigDecimal maxPrice, String sortBy)
            throws SQLException {
        return dao.findDecorServices(category, minPrice, maxPrice, sortBy);
    }

    /**
     * Populates the session BookingDraft with selected theme, custom decor preferences,
     * and itemized decor services, recalculating exact estimated cost from DB prices.
     */
    public void applyDecorToDraft(BookingDraft draft,
                                  Integer themeId,
                                  String colorTone,
                                  String tableStyle,
                                  String customTextContent,
                                  String uploadedPhotoUrl,
                                  boolean keepSecret,
                                  LocalTime setupDeadlineTime,
                                  Map<Integer, Integer> serviceQuantities) throws SQLException {
        BigDecimal totalCost = BigDecimal.ZERO;

        if (themeId != null && themeId > 0) {
            RomanticTheme theme = dao.findThemeById(themeId);
            if (theme == null) {
                throw new BusinessException("Chủ đề hẹn hò đã chọn không tồn tại.");
            }
            draft.setThemeId(theme.getThemeId());
            draft.setThemeName(theme.getThemeName());
            draft.setThemePrice(theme.getBasePrice());
            totalCost = totalCost.add(theme.getBasePrice());
        } else {
            draft.setThemeId(null);
            draft.setThemeName("Thiết kế riêng theo yêu cầu");
            draft.setThemePrice(BigDecimal.ZERO);
        }

        draft.setColorTone(ValidationUtil.trimOrNull(colorTone));
        draft.setTableStyle(ValidationUtil.trimOrNull(tableStyle));
        draft.setCustomTextContent(ValidationUtil.trimOrNull(customTextContent));
        if (uploadedPhotoUrl != null && !uploadedPhotoUrl.isBlank()) {
            draft.setCustomUploadedPhotoUrl(uploadedPhotoUrl);
        }
        draft.setKeepSecret(keepSecret);
        draft.setSetupDeadlineTime(setupDeadlineTime);

        Map<Integer, DecorServiceItem> serviceMap = dao.findDecorServiceMap();
        Map<Integer, Integer> cleanQty = new LinkedHashMap<>();
        if (serviceQuantities != null) {
            for (Map.Entry<Integer, Integer> e : serviceQuantities.entrySet()) {
                int qty = e.getValue() != null ? e.getValue() : 0;
                DecorServiceItem svc = serviceMap.get(e.getKey());
                if (qty > 0 && svc != null) {
                    cleanQty.put(e.getKey(), Math.min(qty, 50));
                    totalCost = totalCost.add(svc.getUnitPrice().multiply(BigDecimal.valueOf(Math.min(qty, 50))));
                }
            }
        }
        draft.setDecorServiceQuantities(cleanQty);
        draft.setEstimatedDecorCost(totalCost);
    }

    public void clearDecorFromDraft(BookingDraft draft) {
        draft.setThemeId(null);
        draft.setThemeName(null);
        draft.setThemePrice(BigDecimal.ZERO);
        draft.setColorTone(null);
        draft.setTableStyle(null);
        draft.setCustomTextContent(null);
        draft.setCustomUploadedPhotoUrl(null);
        draft.setSetupDeadlineTime(null);
        draft.setDecorServiceQuantities(new LinkedHashMap<>());
        draft.setEstimatedDecorCost(BigDecimal.ZERO);
    }

    // ---------- Admin Operations ----------

    public void saveTheme(RomanticTheme theme, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(theme.getThemeCode()) || ValidationUtil.isBlank(theme.getThemeName())) {
            throw new BusinessException("Mã chủ đề và tên chủ đề không được để trống.");
        }
        if (!ValidationUtil.isNonNegative(theme.getBasePrice())) {
            throw new BusinessException("Giá cơ bản chủ đề không hợp lệ.");
        }
        theme.setThemeCode(theme.getThemeCode().trim().toUpperCase().replaceAll("\\s+", "_"));
        theme.setThemeName(theme.getThemeName().trim());
        dao.saveTheme(theme, actorStaffId);
    }

    public void deleteTheme(int themeId, int actorStaffId) throws SQLException {
        if (!dao.deleteTheme(themeId, actorStaffId)) {
            throw new BusinessException("Không thể xóa chủ đề này vì đã có đơn trang trí sử dụng.");
        }
    }

    public void addGalleryImage(int themeId, String imageUrl, String colorTone, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(imageUrl)) {
            throw new BusinessException("Vui lòng chọn tệp ảnh mẫu hoặc nhập URL ảnh.");
        }
        dao.addGalleryImage(themeId, imageUrl.trim(), ValidationUtil.trimOrNull(colorTone), actorStaffId);
    }

    public void deleteGalleryImage(int galleryId, int actorStaffId) throws SQLException {
        dao.deleteGalleryImage(galleryId, actorStaffId);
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
