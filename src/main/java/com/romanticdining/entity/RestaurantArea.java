package com.romanticdining.entity;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.List;

/**
 * Entity mapped 1:1 to table [restaurant_areas].
 */
public class RestaurantArea implements Serializable {

    private static final long serialVersionUID = 1L;

    private int areaId;
    private int restaurantId;
    private String areaName;
    private String privacyLevel; // STANDARD, HIGH, EXCLUSIVE_PRIVATE
    private String description;
    private int posX = 60;
    private int posY = 60;
    private int width = 420;
    private int height = 260;
    private String colorTheme = "#FCE4EC";

    // Transient display fields
    private String restaurantName;
    private int tableCount;
    private boolean lockedByBooking;
    private int floorNumber = 1;
    private String floorName;
    private String coverImageUrl; // anh dai dien khong gian khu vuc
    private List<DiningTable> tables = new ArrayList<>();

    public String getCoverImageUrl() { return coverImageUrl; }
    public void setCoverImageUrl(String coverImageUrl) { this.coverImageUrl = coverImageUrl; }
    public int getAreaId() { return areaId; }
    public void setAreaId(int areaId) { this.areaId = areaId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getAreaName() { return areaName; }
    public void setAreaName(String areaName) { this.areaName = areaName; }
    public String getPrivacyLevel() { return privacyLevel; }
    public void setPrivacyLevel(String privacyLevel) { this.privacyLevel = privacyLevel; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public int getTableCount() { return tableCount; }
    public void setTableCount(int tableCount) { this.tableCount = tableCount; }
    public List<DiningTable> getTables() { return tables; }
    public void setTables(List<DiningTable> tables) { this.tables = tables; }
    public int getPosX() { return posX; }
    public void setPosX(int posX) { this.posX = posX; }
    public int getPosY() { return posY; }
    public void setPosY(int posY) { this.posY = posY; }
    public int getWidth() { return width; }
    public void setWidth(int width) { this.width = width; }
    public int getHeight() { return height; }
    public void setHeight(int height) { this.height = height; }
    public String getColorTheme() { return colorTheme; }
    public void setColorTheme(String colorTheme) { this.colorTheme = colorTheme; }
    public boolean isLockedByBooking() { return lockedByBooking; }
    public void setLockedByBooking(boolean lockedByBooking) { this.lockedByBooking = lockedByBooking; }

    public String getPrivacyLabel() {
        if (privacyLevel == null) return "Tiêu chuẩn";
        return switch (privacyLevel.toUpperCase()) {
            case "EXCLUSIVE_PRIVATE" -> "Phòng riêng tuyệt đối";
            case "HIGH" -> "Riêng tư cao";
            default -> "Tiêu chuẩn";
        };
    }
    public int getFloorNumber() { return floorNumber; }
    public void setFloorNumber(int floorNumber) { this.floorNumber = floorNumber < 1 ? 1 : floorNumber; }
    public String getFloorName() { return floorName != null && !floorName.isBlank() ? floorName : "Tầng " + floorNumber; }
    public void setFloorName(String floorName) { this.floorName = floorName; }
}
