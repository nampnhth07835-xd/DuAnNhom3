package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Session-scoped Master Booking Draft linking all 5 optional service subsystems
 * (Table/Slot, Theme/Decor, Cake, Gift, Menu/Combo/Dietary, Surprise/Media/Photo)
 * directly into the atomic Master Booking Checkout in Phase 5.
 */
public class BookingDraft implements Serializable {

    private static final long serialVersionUID = 1L;

    // 1. Restaurant, Table & Time Slot
    private Integer restaurantId;
    private Integer tableId;
    private Integer slotId;
    private LocalDate bookingDate;
    private int guestCount = 2;
    private BigDecimal durationHours = new BigDecimal("2.0");

    // 2. Theme & Decor Request
    private Integer themeId;
    private String themeName;
    private BigDecimal themePrice = BigDecimal.ZERO;
    private String colorTone;
    private String tableStyle;
    private String customTextContent;
    private String customUploadedPhotoUrl;
    private boolean keepSecret = true;
    private LocalTime setupDeadlineTime;
    // serviceId -> quantity
    private Map<Integer, Integer> decorServiceQuantities = new LinkedHashMap<>();
    private BigDecimal estimatedDecorCost = BigDecimal.ZERO;

    // 3. Cake Order
    private Integer cakeId;
    private String cakeName;
    private String cakeWrittenText;
    private String cakeReferenceImageUrl;
    private String candleType;
    private LocalTime cakeSurpriseServingTime;
    private BigDecimal cakePrice = BigDecimal.ZERO;

    // 4. Gift & Flower Order
    private Integer giftId;
    private String giftName;
    private String giftCardMessage;
    private LocalTime giftDeliveryTimeSpot;
    private BigDecimal giftPrice = BigDecimal.ZERO;

    // 5. Menu, Combo & Dietary
    private Integer comboId;
    private String comboName;
    private BigDecimal comboPrice = BigDecimal.ZERO;
    // originalComboItemId -> replacementItemId
    private Map<Integer, Integer> swappedComboItems = new LinkedHashMap<>();
    // extraMenuItemId -> quantity
    private Map<Integer, Integer> extraMenuItemQuantities = new LinkedHashMap<>();
    private BigDecimal extraMenuCost = BigDecimal.ZERO;
    private String servingScheduleNote;
    private String foodAllergies;
    private boolean vegetarian;
    private String excludedIngredients;
    private String seasoningRequest;

    // 6. Surprise Script, Media & Photography
    private Integer scriptId;
    private String scriptTitle;
    private String songTitle;
    private String artistName;
    private String customVideoUrl;
    private LocalTime playTimeSpot;
    private boolean useProjector;
    private String photoServiceType; // STAFF_TAKE_PHOTO, PRO_PHOTOGRAPHER, PRO_VIDEOGRAPHER
    private Integer photoDurationMinutes;
    private BigDecimal photographyFee = BigDecimal.ZERO;
    private String secretPasscode;

    public BigDecimal getEstimatedMenuCost() {
        BigDecimal c = comboPrice != null ? comboPrice : BigDecimal.ZERO;
        BigDecimal e = extraMenuCost != null ? extraMenuCost : BigDecimal.ZERO;
        return c.add(e);
    }

    public BigDecimal getEstimatedServicesTotal() {
        return safe(estimatedDecorCost)
                .add(safe(cakePrice))
                .add(safe(giftPrice))
                .add(getEstimatedMenuCost())
                .add(safe(photographyFee));
    }

    public boolean hasDecorSelection() {
        return themeId != null || !decorServiceQuantities.isEmpty()
                || (customTextContent != null && !customTextContent.isBlank())
                || (customUploadedPhotoUrl != null && !customUploadedPhotoUrl.isBlank());
    }

    public boolean hasCakeSelection() {
        return cakeId != null;
    }

    public boolean hasGiftSelection() {
        return giftId != null;
    }

    public boolean hasMenuSelection() {
        return comboId != null || !extraMenuItemQuantities.isEmpty();
    }

    public boolean hasSurpriseSelection() {
        return scriptId != null
                || (songTitle != null && !songTitle.isBlank())
                || (customVideoUrl != null && !customVideoUrl.isBlank())
                || (photoServiceType != null && !photoServiceType.isBlank());
    }

    private BigDecimal safe(BigDecimal v) {
        return v != null ? v : BigDecimal.ZERO;
    }

    // Standard Getters & Setters
    public Integer getRestaurantId() { return restaurantId; }
    public void setRestaurantId(Integer restaurantId) { this.restaurantId = restaurantId; }
    public Integer getTableId() { return tableId; }
    public void setTableId(Integer tableId) { this.tableId = tableId; }
    public Integer getSlotId() { return slotId; }
    public void setSlotId(Integer slotId) { this.slotId = slotId; }
    public LocalDate getBookingDate() { return bookingDate; }
    public void setBookingDate(LocalDate bookingDate) { this.bookingDate = bookingDate; }
    public int getGuestCount() { return guestCount; }
    public void setGuestCount(int guestCount) { this.guestCount = guestCount; }
    public BigDecimal getDurationHours() { return durationHours; }
    public void setDurationHours(BigDecimal durationHours) { this.durationHours = durationHours; }

    public Integer getThemeId() { return themeId; }
    public void setThemeId(Integer themeId) { this.themeId = themeId; }
    public String getThemeName() { return themeName; }
    public void setThemeName(String themeName) { this.themeName = themeName; }
    public BigDecimal getThemePrice() { return themePrice; }
    public void setThemePrice(BigDecimal themePrice) { this.themePrice = themePrice; }
    public String getColorTone() { return colorTone; }
    public void setColorTone(String colorTone) { this.colorTone = colorTone; }
    public String getTableStyle() { return tableStyle; }
    public void setTableStyle(String tableStyle) { this.tableStyle = tableStyle; }
    public String getCustomTextContent() { return customTextContent; }
    public void setCustomTextContent(String customTextContent) { this.customTextContent = customTextContent; }
    public String getCustomUploadedPhotoUrl() { return customUploadedPhotoUrl; }
    public void setCustomUploadedPhotoUrl(String customUploadedPhotoUrl) { this.customUploadedPhotoUrl = customUploadedPhotoUrl; }
    public boolean isKeepSecret() { return keepSecret; }
    public void setKeepSecret(boolean keepSecret) { this.keepSecret = keepSecret; }
    public LocalTime getSetupDeadlineTime() { return setupDeadlineTime; }
    public void setSetupDeadlineTime(LocalTime setupDeadlineTime) { this.setupDeadlineTime = setupDeadlineTime; }
    public Map<Integer, Integer> getDecorServiceQuantities() { return decorServiceQuantities; }
    public void setDecorServiceQuantities(Map<Integer, Integer> decorServiceQuantities) { this.decorServiceQuantities = decorServiceQuantities; }
    public BigDecimal getEstimatedDecorCost() { return estimatedDecorCost; }
    public void setEstimatedDecorCost(BigDecimal estimatedDecorCost) { this.estimatedDecorCost = estimatedDecorCost; }

    public Integer getCakeId() { return cakeId; }
    public void setCakeId(Integer cakeId) { this.cakeId = cakeId; }
    public String getCakeName() { return cakeName; }
    public void setCakeName(String cakeName) { this.cakeName = cakeName; }
    public String getCakeWrittenText() { return cakeWrittenText; }
    public void setCakeWrittenText(String cakeWrittenText) { this.cakeWrittenText = cakeWrittenText; }
    public String getCakeReferenceImageUrl() { return cakeReferenceImageUrl; }
    public void setCakeReferenceImageUrl(String cakeReferenceImageUrl) { this.cakeReferenceImageUrl = cakeReferenceImageUrl; }
    public String getCandleType() { return candleType; }
    public void setCandleType(String candleType) { this.candleType = candleType; }
    public LocalTime getCakeSurpriseServingTime() { return cakeSurpriseServingTime; }
    public void setCakeSurpriseServingTime(LocalTime cakeSurpriseServingTime) { this.cakeSurpriseServingTime = cakeSurpriseServingTime; }
    public BigDecimal getCakePrice() { return cakePrice; }
    public void setCakePrice(BigDecimal cakePrice) { this.cakePrice = cakePrice; }

    public Integer getGiftId() { return giftId; }
    public void setGiftId(Integer giftId) { this.giftId = giftId; }
    public String getGiftName() { return giftName; }
    public void setGiftName(String giftName) { this.giftName = giftName; }
    public String getGiftCardMessage() { return giftCardMessage; }
    public void setGiftCardMessage(String giftCardMessage) { this.giftCardMessage = giftCardMessage; }
    public LocalTime getGiftDeliveryTimeSpot() { return giftDeliveryTimeSpot; }
    public void setGiftDeliveryTimeSpot(LocalTime giftDeliveryTimeSpot) { this.giftDeliveryTimeSpot = giftDeliveryTimeSpot; }
    public BigDecimal getGiftPrice() { return giftPrice; }
    public void setGiftPrice(BigDecimal giftPrice) { this.giftPrice = giftPrice; }

    public Integer getComboId() { return comboId; }
    public void setComboId(Integer comboId) { this.comboId = comboId; }
    public String getComboName() { return comboName; }
    public void setComboName(String comboName) { this.comboName = comboName; }
    public BigDecimal getComboPrice() { return comboPrice; }
    public void setComboPrice(BigDecimal comboPrice) { this.comboPrice = comboPrice; }
    public Map<Integer, Integer> getSwappedComboItems() { return swappedComboItems; }
    public void setSwappedComboItems(Map<Integer, Integer> swappedComboItems) { this.swappedComboItems = swappedComboItems; }
    public Map<Integer, Integer> getExtraMenuItemQuantities() { return extraMenuItemQuantities; }
    public void setExtraMenuItemQuantities(Map<Integer, Integer> extraMenuItemQuantities) { this.extraMenuItemQuantities = extraMenuItemQuantities; }
    public BigDecimal getExtraMenuCost() { return extraMenuCost; }
    public void setExtraMenuCost(BigDecimal extraMenuCost) { this.extraMenuCost = extraMenuCost; }
    public String getServingScheduleNote() { return servingScheduleNote; }
    public void setServingScheduleNote(String servingScheduleNote) { this.servingScheduleNote = servingScheduleNote; }
    public String getFoodAllergies() { return foodAllergies; }
    public void setFoodAllergies(String foodAllergies) { this.foodAllergies = foodAllergies; }
    public boolean isVegetarian() { return vegetarian; }
    public void setVegetarian(boolean vegetarian) { this.vegetarian = vegetarian; }
    public String getExcludedIngredients() { return excludedIngredients; }
    public void setExcludedIngredients(String excludedIngredients) { this.excludedIngredients = excludedIngredients; }
    public String getSeasoningRequest() { return seasoningRequest; }
    public void setSeasoningRequest(String seasoningRequest) { this.seasoningRequest = seasoningRequest; }

    public Integer getScriptId() { return scriptId; }
    public void setScriptId(Integer scriptId) { this.scriptId = scriptId; }
    public String getScriptTitle() { return scriptTitle; }
    public void setScriptTitle(String scriptTitle) { this.scriptTitle = scriptTitle; }
    public String getSongTitle() { return songTitle; }
    public void setSongTitle(String songTitle) { this.songTitle = songTitle; }
    public String getArtistName() { return artistName; }
    public void setArtistName(String artistName) { this.artistName = artistName; }
    public String getCustomVideoUrl() { return customVideoUrl; }
    public void setCustomVideoUrl(String customVideoUrl) { this.customVideoUrl = customVideoUrl; }
    public LocalTime getPlayTimeSpot() { return playTimeSpot; }
    public void setPlayTimeSpot(LocalTime playTimeSpot) { this.playTimeSpot = playTimeSpot; }
    public boolean isUseProjector() { return useProjector; }
    public void setUseProjector(boolean useProjector) { this.useProjector = useProjector; }
    public String getPhotoServiceType() { return photoServiceType; }
    public void setPhotoServiceType(String photoServiceType) { this.photoServiceType = photoServiceType; }
    public Integer getPhotoDurationMinutes() { return photoDurationMinutes; }
    public void setPhotoDurationMinutes(Integer photoDurationMinutes) { this.photoDurationMinutes = photoDurationMinutes; }
    public BigDecimal getPhotographyFee() { return photographyFee; }
    public void setPhotographyFee(BigDecimal photographyFee) { this.photographyFee = photographyFee; }
    public String getSecretPasscode() { return secretPasscode; }
    public void setSecretPasscode(String secretPasscode) { this.secretPasscode = secretPasscode; }
}
