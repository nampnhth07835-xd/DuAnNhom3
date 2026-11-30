package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Multi-criteria search & filter parameters for discovering romantic restaurants and private spaces.
 */
public class RestaurantFilterCriteria implements Serializable {

    private static final long serialVersionUID = 1L;

    private String keyword;
    private String district;
    private String cuisineType;
    private String privacyLevel; // STANDARD, HIGH, EXCLUSIVE_PRIVATE
    private boolean privateRoomOnly;
    private boolean balconyOnly;
    private boolean windowSideOnly;
    private boolean cityViewOnly;
    private boolean curtainDividerOnly;
    private Integer minTables;
    private Integer maxTables;
    private BigDecimal minPrice;
    private BigDecimal maxPrice;
    private String sortBy; // rating_desc, price_asc, price_desc, popular
    private Integer limit;

    public String getKeyword() { return keyword; }
    public void setKeyword(String keyword) { this.keyword = keyword; }
    public String getDistrict() { return district; }
    public void setDistrict(String district) { this.district = district; }
    public String getCuisineType() { return cuisineType; }
    public void setCuisineType(String cuisineType) { this.cuisineType = cuisineType; }
    public String getPrivacyLevel() { return privacyLevel; }
    public void setPrivacyLevel(String privacyLevel) { this.privacyLevel = privacyLevel; }
    public boolean isPrivateRoomOnly() { return privateRoomOnly; }
    public void setPrivateRoomOnly(boolean privateRoomOnly) { this.privateRoomOnly = privateRoomOnly; }
    public boolean isBalconyOnly() { return balconyOnly; }
    public void setBalconyOnly(boolean balconyOnly) { this.balconyOnly = balconyOnly; }
    public boolean isWindowSideOnly() { return windowSideOnly; }
    public void setWindowSideOnly(boolean windowSideOnly) { this.windowSideOnly = windowSideOnly; }
    public boolean isCityViewOnly() { return cityViewOnly; }
    public void setCityViewOnly(boolean cityViewOnly) { this.cityViewOnly = cityViewOnly; }
    public boolean isCurtainDividerOnly() { return curtainDividerOnly; }
    public void setCurtainDividerOnly(boolean curtainDividerOnly) { this.curtainDividerOnly = curtainDividerOnly; }
    public Integer getMinTables() { return minTables; }
    public void setMinTables(Integer minTables) { this.minTables = minTables; }
    public Integer getMaxTables() { return maxTables; }
    public void setMaxTables(Integer maxTables) { this.maxTables = maxTables; }
    public BigDecimal getMinPrice() { return minPrice; }
    public void setMinPrice(BigDecimal minPrice) { this.minPrice = minPrice; }
    public BigDecimal getMaxPrice() { return maxPrice; }
    public void setMaxPrice(BigDecimal maxPrice) { this.maxPrice = maxPrice; }
    public String getSortBy() { return sortBy; }
    public void setSortBy(String sortBy) { this.sortBy = sortBy; }
    public Integer getLimit() { return limit; }
    public void setLimit(Integer limit) { this.limit = limit; }

    public boolean hasAnyFilter() {
        return (keyword != null && !keyword.isBlank())
                || (district != null && !district.isBlank())
                || (cuisineType != null && !cuisineType.isBlank())
                || (privacyLevel != null && !privacyLevel.isBlank())
                || privateRoomOnly || balconyOnly || windowSideOnly || cityViewOnly || curtainDividerOnly
                || minTables != null || maxTables != null
                || minPrice != null || maxPrice != null;
    }
}
