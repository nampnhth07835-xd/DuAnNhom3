package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * Entity mapped 1:1 to table [tables], enriched with area info, [table_photos],
 * and real-time slot availability from [table_availability_slots].
 */
public class DiningTable implements Serializable {

    private static final long serialVersionUID = 1L;

    private int tableId;
    private int areaId;
    private String tableNumber;
    private int capacity;
    private boolean windowSide;
    private boolean hasCityView;
    private boolean hasCurtainDivider;
    private boolean quietZone;
    private BigDecimal surcharge;
    private String status;
    private int posX = 140;
    private int posY = 140;
    private int width = 72;
    private int height = 72;
    private int rotation = 0;
    private String shapeType = "ROUND"; // ROUND, SQUARE, RECT, SOFA
    private String viewDescription;

    // Transient joined fields
    private int restaurantId;
    private String areaName;
    private String privacyLevel;
    private String primaryPhotoUrl;
    private List<TablePhoto> photos = new ArrayList<>();
    private String currentSlotStatus; // AVAILABLE, HOLD_TEMPORARY, BOOKED, BLOCKED
    private LocalDateTime holdExpiresAt;
    private boolean lockedByBooking;

    public DiningTable() {
        this.capacity = 2;
        this.surcharge = BigDecimal.ZERO;
        this.status = "AVAILABLE";
        this.currentSlotStatus = "AVAILABLE";
    }

    public int getTableId() { return tableId; }
    public void setTableId(int tableId) { this.tableId = tableId; }
    public int getAreaId() { return areaId; }
    public void setAreaId(int areaId) { this.areaId = areaId; }
    public String getTableNumber() { return tableNumber; }
    public void setTableNumber(String tableNumber) { this.tableNumber = tableNumber; }
    public int getCapacity() { return capacity; }
    public void setCapacity(int capacity) { this.capacity = capacity; }
    public boolean isWindowSide() { return windowSide; }
    public void setWindowSide(boolean windowSide) { this.windowSide = windowSide; }
    public boolean isHasCityView() { return hasCityView; }
    public void setHasCityView(boolean hasCityView) { this.hasCityView = hasCityView; }
    public boolean isHasCurtainDivider() { return hasCurtainDivider; }
    public void setHasCurtainDivider(boolean hasCurtainDivider) { this.hasCurtainDivider = hasCurtainDivider; }
    public boolean isQuietZone() { return quietZone; }
    public void setQuietZone(boolean quietZone) { this.quietZone = quietZone; }
    public BigDecimal getSurcharge() { return surcharge; }
    public void setSurcharge(BigDecimal surcharge) { this.surcharge = surcharge; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getAreaName() { return areaName; }
    public void setAreaName(String areaName) { this.areaName = areaName; }
    public String getPrivacyLevel() { return privacyLevel; }
    public void setPrivacyLevel(String privacyLevel) { this.privacyLevel = privacyLevel; }
    public String getPrimaryPhotoUrl() { return primaryPhotoUrl; }
    public void setPrimaryPhotoUrl(String primaryPhotoUrl) { this.primaryPhotoUrl = primaryPhotoUrl; }
    public List<TablePhoto> getPhotos() { return photos; }
    public void setPhotos(List<TablePhoto> photos) { this.photos = photos; }
    public String getCurrentSlotStatus() { return currentSlotStatus; }
    public void setCurrentSlotStatus(String currentSlotStatus) { this.currentSlotStatus = currentSlotStatus; }
    public LocalDateTime getHoldExpiresAt() { return holdExpiresAt; }
    public void setHoldExpiresAt(LocalDateTime holdExpiresAt) { this.holdExpiresAt = holdExpiresAt; }
    public int getPosX() { return posX; }
    public void setPosX(int posX) { this.posX = posX; }
    public int getPosY() { return posY; }
    public void setPosY(int posY) { this.posY = posY; }
    public int getWidth() { return width; }
    public void setWidth(int width) { this.width = width; }
    public int getHeight() { return height; }
    public void setHeight(int height) { this.height = height; }
    public int getRotation() { return rotation; }
    public void setRotation(int rotation) { this.rotation = rotation; }
    public String getShapeType() { return shapeType; }
    public void setShapeType(String shapeType) { this.shapeType = shapeType; }
    public String getViewDescription() { return viewDescription; }
    public void setViewDescription(String viewDescription) { this.viewDescription = viewDescription; }
    public boolean isLockedByBooking() { return lockedByBooking; }
    public void setLockedByBooking(boolean lockedByBooking) { this.lockedByBooking = lockedByBooking; }

    public boolean isBookableNow() {
        return "AVAILABLE".equalsIgnoreCase(this.status)
                && "AVAILABLE".equalsIgnoreCase(this.currentSlotStatus);
    }
}
