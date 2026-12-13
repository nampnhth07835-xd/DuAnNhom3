package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [coupons].
 */
public class Coupon implements Serializable {

    private static final long serialVersionUID = 1L;

    private int couponId;
    private String code;
    private String discountType; // PERCENT, FIXED
    private BigDecimal discountValue = BigDecimal.ZERO;
    private BigDecimal minOrderValue = BigDecimal.ZERO;
    private LocalDateTime startDate;
    private LocalDateTime endDate;
    private int usageLimit;
    private boolean enabled = true; // admin bat / tat hieu luc (cot is_active)
    private Integer assignedUserId; // voucher rieng cua 1 khach (vd: voucher boi thuong), null = ma chung
    private BigDecimal maxDiscountAmount; // muc giam toi da (ma %), null = khong gioi han
    private BigDecimal estimatedDiscount = BigDecimal.ZERO; // so tien giam uoc tinh cho don dang xet (sap xep "ma ngon nhat")
    private int perUserLimit = 1; // so lan toi da moi tai khoan duoc dung ma (cot per_user_limit)
    private int usedCount; // so don (chua huy) dang / da dung ma - chi nap o trang quan ly
    private int userUsedCount; // so lan khach dang xet da dung ma - chi nap o kho voucher / quay thanh toan

    public int getPerUserLimit() { return perUserLimit; }
    public void setPerUserLimit(int perUserLimit) { this.perUserLimit = perUserLimit; }
    public int getUsedCount() { return usedCount; }
    public void setUsedCount(int usedCount) { this.usedCount = usedCount; }
    public int getUserUsedCount() { return userUsedCount; }
    public void setUserUsedCount(int userUsedCount) { this.userUsedCount = userUsedCount; }
    /** So lan khach dang xet con dung duoc ma nay. */
    public int getUserRemainingUses() { return Math.max(0, Math.max(1, perUserLimit) - userUsedCount); }

    public int getCouponId() { return couponId; }
    public void setCouponId(int couponId) { this.couponId = couponId; }
    public String getCode() { return code; }
    public void setCode(String code) { this.code = code; }
    public String getDiscountType() { return discountType; }
    public void setDiscountType(String discountType) { this.discountType = discountType; }
    public BigDecimal getDiscountValue() { return discountValue; }
    public void setDiscountValue(BigDecimal discountValue) { this.discountValue = discountValue; }
    public BigDecimal getMinOrderValue() { return minOrderValue; }
    public void setMinOrderValue(BigDecimal minOrderValue) { this.minOrderValue = minOrderValue; }
    public LocalDateTime getStartDate() { return startDate; }
    public void setStartDate(LocalDateTime startDate) { this.startDate = startDate; }
    public LocalDateTime getEndDate() { return endDate; }
    public void setEndDate(LocalDateTime endDate) { this.endDate = endDate; }
    public int getUsageLimit() { return usageLimit; }
    public void setUsageLimit(int usageLimit) { this.usageLimit = usageLimit; }

    public Integer getAssignedUserId() { return assignedUserId; }
    public void setAssignedUserId(Integer assignedUserId) { this.assignedUserId = assignedUserId; }
    public BigDecimal getEstimatedDiscount() { return estimatedDiscount; }
    public void setEstimatedDiscount(BigDecimal estimatedDiscount) { this.estimatedDiscount = estimatedDiscount; }
    public BigDecimal getMaxDiscountAmount() { return maxDiscountAmount; }
    public void setMaxDiscountAmount(BigDecimal maxDiscountAmount) { this.maxDiscountAmount = maxDiscountAmount; }

    public boolean isPersonal() { return assignedUserId != null; }

    /** Pham vi ap dung: null = tru tren ca don; "DECOR" = chi tru vao tien trang tri (voucher "Mien phi trang tri lan sau"). */
    private String appliesTo;
    public static final String APPLIES_DECOR = "DECOR";
    public String getAppliesTo() { return appliesTo; }
    public void setAppliesTo(String appliesTo) { this.appliesTo = appliesTo; }
    /** Ma chi tru vao tien trang tri cua don (khong tru tien ban, mon, banh, qua, coc...). */
    public boolean isDecorOnly() { return APPLIES_DECOR.equalsIgnoreCase(appliesTo); }

    public String getDiscountLabel() {
        if ("PERCENT".equalsIgnoreCase(discountType)) {
            return "-" + discountValue.stripTrailingZeros().toPlainString() + "%";
        }
        return "-" + String.format("%,d", discountValue.longValue()).replace(',', '.') + "đ"
                + (isDecorOnly() ? " (chỉ trừ tiền trang trí)" : "");
    }

    private static final java.time.format.DateTimeFormatter VN_DT = java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");
    public String getStartDateText() { return startDate == null ? "" : startDate.format(VN_DT); }
    public String getEndDateText() { return endDate == null ? "" : endDate.format(VN_DT); }

    public boolean isEnabled() { return enabled; }
    public void setEnabled(boolean enabled) { this.enabled = enabled; }

    /** Het han theo ngay hoac het luot (khong tinh viec admin tat). */
    public boolean isExpired() {
        LocalDateTime now = LocalDateTime.now();
        return usageLimit <= 0 || (endDate != null && now.isAfter(endDate));
    }

    public boolean isActiveNow() {
        LocalDateTime now = LocalDateTime.now();
        return enabled && usageLimit > 0
                && (startDate == null || !now.isBefore(startDate))
                && (endDate == null || !now.isAfter(endDate));
    }

    public boolean isUpcoming() {
        LocalDateTime now = LocalDateTime.now();
        return enabled && usageLimit > 0 && startDate != null && now.isBefore(startDate);
    }

    /** Qua ngay ket thuc. */
    public boolean isDateExpired() { return endDate != null && LocalDateTime.now().isAfter(endDate); }

    /** Con han nhung da dung het luot. */
    public boolean isSoldOut() { return usageLimit <= 0 && !isDateExpired(); }

    /**
     * Trang thai duy nhat, uu tien: da tat (admin) > het han (qua ngay) > het luot > chua den ngay > dang hieu luc.
     * active | upcoming | expired | soldout | disabled
     */
    public String getStatusKey() {
        if (!enabled) return "disabled";
        if (isDateExpired()) return "expired";
        if (usageLimit <= 0) return "soldout";
        if (startDate != null && LocalDateTime.now().isBefore(startDate)) return "upcoming";
        return "active";
    }

    public String getStatusText() {
        switch (getStatusKey()) {
            case "disabled": return "Đã tắt";
            case "expired": return "Hết hạn";
            case "soldout": return "Hết lượt";
            case "upcoming": return "Chưa đến ngày áp dụng";
            default: return "Đang hiệu lực";
        }
    }

    /** Dong giai thich ngan duoi trang thai. */
    public String getStatusNote() {
        switch (getStatusKey()) {
            case "disabled": return "Quản lý đã tắt, khách không dùng được";
            case "expired": return "Đã kết thúc lúc " + getEndDateText();
            case "soldout": return "Đã dùng hết số lượt phát hành";
            case "upcoming": return "Bắt đầu dùng từ " + getStartDateText();
            default: return "Khách dùng được đến " + getEndDateText();
        }
    }
}
//hj