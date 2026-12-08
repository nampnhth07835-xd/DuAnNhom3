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
import java.time.LocalDateTime;
import java.time.LocalTime;

/** Don hoa tuoi / qua tang kem thiep trong Don dat ban (bang booking_gift_orders). */
@Entity
@Table(name = "booking_gift_orders")
public class Booking_gift_orders {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "gift_order_id")
    private Integer giftOrderId;

    // Khoa ngoai lien ket voi Gift_catalog
    @ManyToOne
    @JoinColumn(name = "gift_id", nullable = false)
    private Gift_catalog giftCatalog;

    @Column(name = "card_message_content")
    private String cardMessageContent;

    @Column(name = "delivery_time_spot")
    private LocalTime deliveryTimeSpot;

    @Column(name = "price", nullable = false, precision = 18, scale = 2)
    private BigDecimal price;

    /** Nhan vien da len / da chuan bi xong qua cho khach (dat tu trang chi tiet don). Cot do SchemaUpgrader them, mac dinh 0. */
    @Column(name = "is_confirmed", insertable = false, updatable = false)
    private Boolean confirmed;

    @Column(name = "confirmed_at", insertable = false, updatable = false)
    private LocalDateTime confirmedAt;

    /** Khach tuy chinh mau co san: co (Tieu chuan / Lon / Dac biet), tong mau, yeu cau them. Cot do SchemaUpgrader them. */
    @Column(name = "gift_size", length = 30)
    private String giftSize;

    @Column(name = "color_tone", length = 50)
    private String colorTone;

    @Column(name = "special_request", length = 500)
    private String specialRequest;

    /** Tien do tu dong theo don: WAITING / IN_PROGRESS / DONE / CANCELLED. */
    @Transient
    private String progressStatus;

    @Transient
    private String bookingCode;
    @Transient
    private Integer bookingId;

    public Booking_gift_orders() {}

    public Integer getGiftOrderId() { return giftOrderId; }
    public void setGiftOrderId(Integer giftOrderId) { this.giftOrderId = giftOrderId; }
    public Gift_catalog getGiftCatalog() { return giftCatalog; }
    public void setGiftCatalog(Gift_catalog giftCatalog) { this.giftCatalog = giftCatalog; }
    public String getCardMessageContent() { return cardMessageContent; }
    public void setCardMessageContent(String cardMessageContent) { this.cardMessageContent = cardMessageContent; }
    public LocalTime getDeliveryTimeSpot() { return deliveryTimeSpot; }
    public void setDeliveryTimeSpot(LocalTime deliveryTimeSpot) { this.deliveryTimeSpot = deliveryTimeSpot; }
    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal price) { this.price = price; }
    public boolean isConfirmed() { return Boolean.TRUE.equals(confirmed); }
    public String getGiftSize() { return giftSize; }
    public void setGiftSize(String giftSize) { this.giftSize = giftSize; }
    public String getColorTone() { return colorTone; }
    public void setColorTone(String colorTone) { this.colorTone = colorTone; }
    public String getSpecialRequest() { return specialRequest; }
    public void setSpecialRequest(String specialRequest) { this.specialRequest = specialRequest; }
    public String getProgressStatus() { return progressStatus; }
    public void setProgressStatus(String progressStatus) { this.progressStatus = progressStatus; }
    /** Khach co doi co / tong mau / yeu cau rieng so voi mau co san. */
    public boolean isCustomized() {
        return (giftSize != null && !giftSize.isBlank()) || (colorTone != null && !colorTone.isBlank())
                || (specialRequest != null && !specialRequest.isBlank());
    }
    public LocalDateTime getConfirmedAt() { return confirmedAt; }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public Integer getBookingId() { return bookingId; }
    public void setBookingId(Integer bookingId) { this.bookingId = bookingId; }

    @Override
    public String toString() { return "Booking_gift_orders{" + giftOrderId + "}"; }
}
