package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to table [restaurants], with optional transient display fields.
 */
public class Restaurant implements Serializable {

    private static final long serialVersionUID = 1L;

    private int restaurantId;
    private String restaurantName;
    private String phone;
    private String email;
    private String address;
    private String district;
    private String city;
    private BigDecimal latitude;
    private BigDecimal longitude;
    private String cuisineType;
    private BigDecimal avgPricePerCouple;
    private BigDecimal romanticRating;
    private String status;
    private String floorShapePreset = "RECTANGLE";
    private String floorBoundaryPoints = "[[30,30],[1160,30],[1160,660],[30,660]]";

    // Transient aggregated display fields
    private String featuredImageUrl;
    private int totalTables;
    private int privateAreaCount;
    private int reviewCount;
    private boolean favorited;

    public Restaurant() {
        this.status = "ACTIVE";
    }

    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getAddress() { return address; }
    public void setAddress(String address) { this.address = address; }
    public String getDistrict() { return district; }
    public void setDistrict(String district) { this.district = district; }
    public String getCity() { return city; }
    public void setCity(String city) { this.city = city; }
    public BigDecimal getLatitude() { return latitude; }
    public void setLatitude(BigDecimal latitude) { this.latitude = latitude; }
    public BigDecimal getLongitude() { return longitude; }
    public void setLongitude(BigDecimal longitude) { this.longitude = longitude; }
    public String getCuisineType() { return cuisineType; }
    public void setCuisineType(String cuisineType) { this.cuisineType = cuisineType; }
    public BigDecimal getAvgPricePerCouple() { return avgPricePerCouple; }
    public void setAvgPricePerCouple(BigDecimal avgPricePerCouple) { this.avgPricePerCouple = avgPricePerCouple; }
    public BigDecimal getRomanticRating() { return romanticRating; }
    public void setRomanticRating(BigDecimal romanticRating) { this.romanticRating = romanticRating; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getFeaturedImageUrl() { return featuredImageUrl; }
    public void setFeaturedImageUrl(String featuredImageUrl) { this.featuredImageUrl = featuredImageUrl; }
    public int getTotalTables() { return totalTables; }
    public void setTotalTables(int totalTables) { this.totalTables = totalTables; }
    public int getPrivateAreaCount() { return privateAreaCount; }
    public void setPrivateAreaCount(int privateAreaCount) { this.privateAreaCount = privateAreaCount; }
    public int getReviewCount() { return reviewCount; }
    public void setReviewCount(int reviewCount) { this.reviewCount = reviewCount; }
    public boolean isFavorited() { return favorited; }
    public void setFavorited(boolean favorited) { this.favorited = favorited; }
    public String getFloorShapePreset() { return floorShapePreset; }
    public void setFloorShapePreset(String floorShapePreset) { this.floorShapePreset = floorShapePreset; }
    public String getFloorBoundaryPoints() { return floorBoundaryPoints; }
    public void setFloorBoundaryPoints(String floorBoundaryPoints) { this.floorBoundaryPoints = floorBoundaryPoints; }
}
