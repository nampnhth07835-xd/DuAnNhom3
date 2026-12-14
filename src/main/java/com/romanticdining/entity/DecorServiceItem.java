package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to [decor_services].
 */
public class DecorServiceItem implements Serializable {

    private static final long serialVersionUID = 1L;

    private int serviceId;
    private String serviceCode;
    private String serviceName;
    private String category; // FLOWER, CANDLE, BALLOON, STRING_LIGHT, LED_LIGHT, LIGHTING, PHOTO_FRAME, MEMORY_PHOTO, WALKWAY, PRIVATE_ROOM, COLOR_TONE, BANNER
    private BigDecimal unitPrice = BigDecimal.ZERO;

    public int getServiceId() { return serviceId; }
    public void setServiceId(int serviceId) { this.serviceId = serviceId; }
    public String getServiceCode() { return serviceCode; }
    public void setServiceCode(String serviceCode) { this.serviceCode = serviceCode; }
    public String getServiceName() { return serviceName; }
    public void setServiceName(String serviceName) { this.serviceName = serviceName; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public BigDecimal getUnitPrice() { return unitPrice; }
    public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }

    public String getCategoryLabel() {
        return resolveCategoryLabel(category);
    }

    public String getParentGroupCode() {
        if (category == null) return "GROUP_SPACE";
        return switch (category.toUpperCase()) {
            case "FLOWER" -> "GROUP_FLOWER";
            case "CANDLE", "STRING_LIGHT", "LED_LIGHT", "LIGHTING" -> "GROUP_LIGHT";
            case "BALLOON", "BANNER" -> "GROUP_DECOR";
            case "PHOTO_FRAME", "MEMORY_PHOTO" -> "GROUP_MEMORY";
            default -> "GROUP_SPACE";
        };
    }

    public String getParentGroupLabel() {
        return switch (getParentGroupCode()) {
            case "GROUP_FLOWER" -> "Hoa tươi trang trí";
            case "GROUP_LIGHT" -> "Nến & Ánh sáng";
            case "GROUP_DECOR" -> "Bóng bay & Banner";
            case "GROUP_MEMORY" -> "Ảnh kỷ niệm & Khung ảnh";
            default -> "Không gian & Phong cách";
        };
    }

    public static String resolveCategoryLabel(String category) {
        if (category == null) return "Khác";
        return switch (category.toUpperCase()) {
            case "MEMORY_PHOTO" -> "Ảnh kỷ niệm";
            case "COLOR_TONE" -> "Theo tông màu";
            case "PRIVATE_ROOM" -> "Phòng riêng";
            case "WALKWAY" -> "Lối đi";
            case "CANDLE" -> "Nến";
            case "PHOTO_FRAME" -> "Khung ảnh";
            case "BALLOON" -> "Bóng bay";
            case "STRING_LIGHT" -> "Đèn dây";
            case "LED_LIGHT" -> "Đèn LED";
            case "LIGHTING" -> "Đèn & Ánh sáng";
            case "FLOWER" -> "Hoa tươi";
            case "BANNER" -> "Banner / Bảng tên";
            default -> category;
        };
    }
}
