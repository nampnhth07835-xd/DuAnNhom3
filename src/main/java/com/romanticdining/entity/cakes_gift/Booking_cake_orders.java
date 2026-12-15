package com.romanticdining.entity.cakes_gift;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.Transient;

import java.math.BigDecimal;
import java.time.LocalTime;

/**
 * Don banh kem theo yeu cau trong Don dat ban (bang booking_cake_orders).
 * Don banh gan vao don dat ban qua bang booking_service_links (xem SonBookingLinkRepository).
 * Cac cot cake_color, serving_time, custom_flavor, custom_size, design_confirmed do SchemaUpgrader them.
 */
@Entity
@Table(name = "booking_cake_orders")
public class Booking_cake_orders {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "cake_order_id")
    private Integer cakeOrderId;

    // Khoa ngoai lien ket voi Cake_catalog
    @ManyToOne
    @JoinColumn(name = "cake_id", nullable = false)
    private Cake_catalog cakeCatalog;

    @Column(name = "custom_written_text", length = 100)
    private String customWrittenText;

    @Column(name = "reference_image_url", length = 500)
    private String referenceImageUrl;

    @Column(name = "candle_type", length = 50)
    private String candleType;

    @Column(name = "surprise_serving_time")
    private LocalTime surpriseServingTime;

    @Column(name = "price", nullable = false, precision = 18, scale = 2)
    private BigDecimal price;

    // Xac nhan mau banh (false: Chua xac nhan, true: Da xac nhan)
    @Column(name = "design_confirmed", nullable = false)
    private Boolean designConfirmed = false;

    // Mau sac banh
    @Column(name = "cake_color", length = 50)
    private String cakeColor;

    // Thoi gian phuc vu banh
    @Column(name = "serving_time")
    private LocalTime servingTime;

    // Banh thiet ke rieng: huong vi / kich co khach chon (khac mau trong danh muc)
    @Column(name = "custom_flavor", length = 50)
    private String customFlavor;

    @Column(name = "custom_size", length = 50)
    private String customSize;

    /** Ma don dat ban dang dung banh nay (doc tu booking_service_links, chi de hien thi). */
    @Transient
    private String bookingCode;
    @Transient
    private Integer bookingId;
    @Transient
    private String customerName;
    /** Tien do tu dong theo don: WAITING / IN_PROGRESS / DONE / CANCELLED (xem EventOperationsDAO.progressSql). */
    @Transient
    private String progressStatus;

    /** Yeu cau them cua khach (doi trang tri, mau kem, mo ta thiet ke...). Cot do SchemaUpgrader them. */
    @Column(name = "special_request", length = 500)
    private String specialRequest;

    public Booking_cake_orders() {}

    public String getProgressStatus() { return progressStatus; }
    public void setProgressStatus(String progressStatus) { this.progressStatus = progressStatus; }
    public String getSpecialRequest() { return specialRequest; }
    public void setSpecialRequest(String specialRequest) { this.specialRequest = specialRequest; }

    /** Banh thiet ke rieng (mau CUSTOM) hoac banh co san nhung khach da chinh (co, cot, mau, yeu cau them). */
    public boolean isCustomized() {
        return notBlank(customSize) || notBlank(customFlavor) || notBlank(cakeColor) || notBlank(specialRequest)
                || (cakeCatalog != null && "CUSTOM".equalsIgnoreCase(cakeCatalog.getCategory()));
    }

    private static boolean notBlank(String v) { return v != null && !v.isBlank(); }

    public Integer getCakeOrderId() { return cakeOrderId; }
    public void setCakeOrderId(Integer cakeOrderId) { this.cakeOrderId = cakeOrderId; }
    public Cake_catalog getCakeCatalog() { return cakeCatalog; }
    public void setCakeCatalog(Cake_catalog cakeCatalog) { this.cakeCatalog = cakeCatalog; }
    public String getCustomWrittenText() { return customWrittenText; }
    public void setCustomWrittenText(String customWrittenText) { this.customWrittenText = customWrittenText; }
    public String getReferenceImageUrl() { return referenceImageUrl; }
    public void setReferenceImageUrl(String referenceImageUrl) { this.referenceImageUrl = referenceImageUrl; }
    public String getCandleType() { return candleType; }
    public void setCandleType(String candleType) { this.candleType = candleType; }
    public LocalTime getSurpriseServingTime() { return surpriseServingTime; }
    public void setSurpriseServingTime(LocalTime surpriseServingTime) { this.surpriseServingTime = surpriseServingTime; }
    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal price) { this.price = price; }
    public Boolean getDesignConfirmed() { return designConfirmed; }
    public void setDesignConfirmed(Boolean designConfirmed) { this.designConfirmed = designConfirmed; }
    public String getCakeColor() { return cakeColor; }
    public void setCakeColor(String cakeColor) { this.cakeColor = cakeColor; }
    public LocalTime getServingTime() { return servingTime; }
    public void setServingTime(LocalTime servingTime) { this.servingTime = servingTime; }
    public String getCustomFlavor() { return customFlavor; }
    public void setCustomFlavor(String customFlavor) { this.customFlavor = customFlavor; }
    public String getCustomSize() { return customSize; }
    public void setCustomSize(String customSize) { this.customSize = customSize; }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public Integer getBookingId() { return bookingId; }
    public void setBookingId(Integer bookingId) { this.bookingId = bookingId; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }

    /** Huong vi hien thi: banh thiet ke rieng dung lua chon cua khach, banh thuong dung mau trong danh muc. */
    public String getDisplayFlavor() {
        return customFlavor != null && !customFlavor.isBlank() ? customFlavor : (cakeCatalog != null ? cakeCatalog.getFlavor() : null);
    }

    public String getDisplaySize() {
        return com.romanticdining.service.CakeGiftOptions.effectiveSize(customSize, cakeCatalog != null ? cakeCatalog.getSize() : null);
    }

    @Override
    public String toString() { return "Booking_cake_orders{" + cakeOrderId + "}"; }
}
