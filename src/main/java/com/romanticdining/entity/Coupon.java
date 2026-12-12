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

    public String getDiscountLabel() {
        if ("PERCENT".equalsIgnoreCase(discountType)) {
            return "-" + discountValue.stripTrailingZeros().toPlainString() + "%";
        }
        return "-" + String.format("%,d", discountValue.longValue()).replace(',', '.') + "đ";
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

    public String getStatusText() {
        if (isActiveNow()) return "Đang hiệu lực";
        if (!enabled) return "Đã tắt";
        if (isExpired()) return "Hết hiệu lực";
        return "Chưa đến ngày áp dụng";
    }
}
//hj