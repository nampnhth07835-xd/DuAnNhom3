package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;

/**
 * Entity mapped to [booking_decor_requests], enriched with theme, decor style,
 * custom theme/sample-photo options, itemized services, and linked booking info.
 */
public class BookingDecorRequest implements Serializable {

    private static final long serialVersionUID = 1L;

    public static class DecorDetailItem implements Serializable {
        private static final long serialVersionUID = 1L;
        private int serviceId;
        private String serviceName;
        private String category;
        private int quantity;
        private BigDecimal unitPrice = BigDecimal.ZERO;

        public int getServiceId() { return serviceId; }
        public void setServiceId(int serviceId) { this.serviceId = serviceId; }
        public String getServiceName() { return serviceName; }
        public void setServiceName(String serviceName) { this.serviceName = serviceName; }
        public String getCategory() { return category; }
        public void setCategory(String category) { this.category = category; }
        public int getQuantity() { return quantity; }
        public void setQuantity(int quantity) { this.quantity = quantity; }
        public BigDecimal getUnitPrice() { return unitPrice; }
        public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }
        public BigDecimal getLineTotal() {
            return (unitPrice != null ? unitPrice : BigDecimal.ZERO).multiply(BigDecimal.valueOf(quantity));
        }
    }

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

    // Extended fields for separated Theme & Decor features
    private boolean customTheme;
    private String customThemeTitle;
    private String customThemeIdea;
    private String selectedSampleImageUrl;
    private Integer decorStyleId;
    private BigDecimal decorStyleFee = BigDecimal.ZERO;
    private boolean customerConfirmed;

    // Transient joined fields
    private String themeName;
    private BigDecimal themeBasePrice = BigDecimal.ZERO;
    private BigDecimal servicesTotalCost = BigDecimal.ZERO;
    private String bookingCode;
    private LocalDate bookingDate;
    private String bookerName;
    private List<DecorDetailItem> details = new ArrayList<>();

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

    public boolean isCustomTheme() { return customTheme; }
    public void setCustomTheme(boolean customTheme) { this.customTheme = customTheme; }
    public String getCustomThemeTitle() { return customThemeTitle; }
    public void setCustomThemeTitle(String customThemeTitle) { this.customThemeTitle = customThemeTitle; }
    public String getCustomThemeIdea() { return customThemeIdea; }
    public void setCustomThemeIdea(String customThemeIdea) { this.customThemeIdea = customThemeIdea; }
    public String getSelectedSampleImageUrl() { return selectedSampleImageUrl; }
    public void setSelectedSampleImageUrl(String selectedSampleImageUrl) { this.selectedSampleImageUrl = selectedSampleImageUrl; }
    public Integer getDecorStyleId() { return decorStyleId; }
    public void setDecorStyleId(Integer decorStyleId) { this.decorStyleId = decorStyleId; }
    public BigDecimal getDecorStyleFee() { return decorStyleFee; }
    public void setDecorStyleFee(BigDecimal decorStyleFee) { this.decorStyleFee = decorStyleFee; }
    public boolean isCustomerConfirmed() { return customerConfirmed; }
    public void setCustomerConfirmed(boolean customerConfirmed) { this.customerConfirmed = customerConfirmed; }

    public String getThemeName() { return themeName; }
    public void setThemeName(String themeName) { this.themeName = themeName; }
    public BigDecimal getThemeBasePrice() { return themeBasePrice; }
    public void setThemeBasePrice(BigDecimal themeBasePrice) { this.themeBasePrice = themeBasePrice; }
    public BigDecimal getServicesTotalCost() { return servicesTotalCost; }
    public void setServicesTotalCost(BigDecimal servicesTotalCost) { this.servicesTotalCost = servicesTotalCost; }
    public BigDecimal getGrandTotalCost() {
        return (themeBasePrice != null ? themeBasePrice : BigDecimal.ZERO)
                .add(decorStyleFee != null ? decorStyleFee : BigDecimal.ZERO)
                .add(servicesTotalCost != null ? servicesTotalCost : BigDecimal.ZERO);
    }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public LocalDate getBookingDate() { return bookingDate; }
    public void setBookingDate(LocalDate bookingDate) { this.bookingDate = bookingDate; }
    public String getBookerName() { return bookerName; }
    public void setBookerName(String bookerName) { this.bookerName = bookerName; }
    /** Tien do tu dong theo don: WAITING / IN_PROGRESS / DONE / CANCELLED. */
    private String progressStatus;
    public String getProgressStatus() { return progressStatus; }
    public void setProgressStatus(String progressStatus) { this.progressStatus = progressStatus; }
    public List<DecorDetailItem> getDetails() { return details; }
    public void setDetails(List<DecorDetailItem> details) { this.details = details; }
}
