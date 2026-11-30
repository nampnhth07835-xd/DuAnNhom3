package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * Entity mapped 1:1 to [couple_combos] including all extended promotional columns.
 */
public class CoupleCombo implements Serializable {

    private static final long serialVersionUID = 1L;

    private int comboId;
    private int restaurantId;
    private String comboName;
    private String comboType;
    private int totalItemsCount;
    private BigDecimal comboPrice = BigDecimal.ZERO;
    private String description;
    private BigDecimal promotionalPrice;
    private String occasionTag;
    private Integer applicableSlotId;
    private LocalDate promoStartDate;
    private LocalDate promoEndDate;
    private String imageUrl;
    private String status = "ACTIVE";

    // Transient joined fields
    private String restaurantName;
    private String cuisineType;
    private String applicableSlotName;
    private boolean favorited;
    private boolean hasOutOfStockItem;
    private boolean allergenWarning;
    private String recommendationReason;
    private List<ComboDetail> details = new ArrayList<>();

    public BigDecimal getEffectivePrice() {
        LocalDate today = LocalDate.now();
        if (promotionalPrice != null && promotionalPrice.compareTo(BigDecimal.ZERO) > 0) {
            boolean afterStart = (promoStartDate == null) || !today.isBefore(promoStartDate);
            boolean beforeEnd = (promoEndDate == null) || !today.isAfter(promoEndDate);
            if (afterStart && beforeEnd) {
                return promotionalPrice;
            }
        }
        return comboPrice != null ? comboPrice : BigDecimal.ZERO;
    }

    public boolean isPromoActiveNow() {
        return promotionalPrice != null && getEffectivePrice().compareTo(comboPrice) < 0;
    }

    public BigDecimal getOriginalItemsTotal() {
        BigDecimal sum = BigDecimal.ZERO;
        if (details != null) {
            for (ComboDetail d : details) {
                if (d.getItemUnitPrice() != null && d.getQuantity() > 0) {
                    sum = sum.add(d.getItemUnitPrice().multiply(BigDecimal.valueOf(d.getQuantity())));
                }
            }
        }
        return sum;
    }

    public BigDecimal getSavingsAmount() {
        BigDecimal itemsTotal = getOriginalItemsTotal();
        BigDecimal eff = getEffectivePrice();
        if (itemsTotal.compareTo(eff) > 0) {
            return itemsTotal.subtract(eff);
        }
        if (isPromoActiveNow() && comboPrice != null && comboPrice.compareTo(eff) > 0) {
            return comboPrice.subtract(eff);
        }
        return BigDecimal.ZERO;
    }

    public int getComboId() { return comboId; }
    public void setComboId(int comboId) { this.comboId = comboId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getComboName() { return comboName; }
    public void setComboName(String comboName) { this.comboName = comboName; }
    public String getComboType() { return comboType; }
    public void setComboType(String comboType) { this.comboType = comboType; }
    public int getTotalItemsCount() { return totalItemsCount; }
    public void setTotalItemsCount(int totalItemsCount) { this.totalItemsCount = totalItemsCount; }
    public BigDecimal getComboPrice() { return comboPrice; }
    public void setComboPrice(BigDecimal comboPrice) { this.comboPrice = comboPrice; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public BigDecimal getPromotionalPrice() { return promotionalPrice; }
    public void setPromotionalPrice(BigDecimal promotionalPrice) { this.promotionalPrice = promotionalPrice; }
    public String getOccasionTag() { return occasionTag; }
    public void setOccasionTag(String occasionTag) { this.occasionTag = occasionTag; }
    public Integer getApplicableSlotId() { return applicableSlotId; }
    public void setApplicableSlotId(Integer applicableSlotId) { this.applicableSlotId = applicableSlotId; }
    public LocalDate getPromoStartDate() { return promoStartDate; }
    public void setPromoStartDate(LocalDate promoStartDate) { this.promoStartDate = promoStartDate; }
    public LocalDate getPromoEndDate() { return promoEndDate; }
    public void setPromoEndDate(LocalDate promoEndDate) { this.promoEndDate = promoEndDate; }
    public String getImageUrl() { return imageUrl; }
    public void setImageUrl(String imageUrl) { this.imageUrl = imageUrl; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public String getCuisineType() { return cuisineType; }
    public void setCuisineType(String cuisineType) { this.cuisineType = cuisineType; }
    public String getApplicableSlotName() { return applicableSlotName; }
    public void setApplicableSlotName(String applicableSlotName) { this.applicableSlotName = applicableSlotName; }
    public boolean isFavorited() { return favorited; }
    public void setFavorited(boolean favorited) { this.favorited = favorited; }
    public boolean isHasOutOfStockItem() { return hasOutOfStockItem; }
    public void setHasOutOfStockItem(boolean hasOutOfStockItem) { this.hasOutOfStockItem = hasOutOfStockItem; }
    public boolean isAllergenWarning() { return allergenWarning; }
    public void setAllergenWarning(boolean allergenWarning) { this.allergenWarning = allergenWarning; }
    public String getRecommendationReason() { return recommendationReason; }
    public void setRecommendationReason(String recommendationReason) { this.recommendationReason = recommendationReason; }
    public List<ComboDetail> getDetails() { return details; }
    public void setDetails(List<ComboDetail> details) { this.details = details; }
}
