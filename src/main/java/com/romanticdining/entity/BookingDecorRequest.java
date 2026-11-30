package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Entity mapped 1:1 to [booking_decor_requests], enriched with theme & linked booking info.
 */
public class BookingDecorRequest implements Serializable {

    private static final long serialVersionUID = 1L;

    private int decorRequestId;
    private Integer themeId;
    private String colorTone;
    private String tableStyle;
    private String customTextContent;
    private String customUploadedPhotoUrl;
    private boolean keepSecret = true;
    private LocalTime setupDeadlineTime;
    private String customDesignProofUrl;
    private String status = "PENDING"; // PENDING, APPROVED, REJECTED

    // Transient joined fields
    private String themeName;
    private BigDecimal themeBasePrice = BigDecimal.ZERO;
    private BigDecimal servicesTotalCost = BigDecimal.ZERO;
    private String bookingCode;
    private LocalDate bookingDate;
    private String bookerName;

    public int getDecorRequestId() { return decorRequestId; }
    public void setDecorRequestId(int decorRequestId) { this.decorRequestId = decorRequestId; }
    public Integer getThemeId() { return themeId; }
    public void setThemeId(Integer themeId) { this.themeId = themeId; }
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
    public String getCustomDesignProofUrl() { return customDesignProofUrl; }
    public void setCustomDesignProofUrl(String customDesignProofUrl) { this.customDesignProofUrl = customDesignProofUrl; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getThemeName() { return themeName; }
    public void setThemeName(String themeName) { this.themeName = themeName; }
    public BigDecimal getThemeBasePrice() { return themeBasePrice; }
    public void setThemeBasePrice(BigDecimal themeBasePrice) { this.themeBasePrice = themeBasePrice; }
    public BigDecimal getServicesTotalCost() { return servicesTotalCost; }
    public void setServicesTotalCost(BigDecimal servicesTotalCost) { this.servicesTotalCost = servicesTotalCost; }
    public BigDecimal getGrandTotalCost() {
        return (themeBasePrice != null ? themeBasePrice : BigDecimal.ZERO)
                .add(servicesTotalCost != null ? servicesTotalCost : BigDecimal.ZERO);
    }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public LocalDate getBookingDate() { return bookingDate; }
    public void setBookingDate(LocalDate bookingDate) { this.bookingDate = bookingDate; }
    public String getBookerName() { return bookerName; }
    public void setBookerName(String bookerName) { this.bookerName = bookerName; }
}
