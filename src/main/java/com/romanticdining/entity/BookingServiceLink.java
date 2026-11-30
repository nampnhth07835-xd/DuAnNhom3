package com.romanticdining.entity;

import java.io.Serializable;

/**
 * Entity mapped 1:1 to table [booking_service_links].
 */
public class BookingServiceLink implements Serializable {

    private static final long serialVersionUID = 1L;

    private int linkId;
    private int bookingId;
    private Integer decorRequestId;
    private Integer cakeOrderId;
    private Integer giftOrderId;
    private Integer menuOrderId;
    private Integer surpriseExecutionId;

    public int getLinkId() { return linkId; }
    public void setLinkId(int linkId) { this.linkId = linkId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public Integer getDecorRequestId() { return decorRequestId; }
    public void setDecorRequestId(Integer decorRequestId) { this.decorRequestId = decorRequestId; }
    public Integer getCakeOrderId() { return cakeOrderId; }
    public void setCakeOrderId(Integer cakeOrderId) { this.cakeOrderId = cakeOrderId; }
    public Integer getGiftOrderId() { return giftOrderId; }
    public void setGiftOrderId(Integer giftOrderId) { this.giftOrderId = giftOrderId; }
    public Integer getMenuOrderId() { return menuOrderId; }
    public void setMenuOrderId(Integer menuOrderId) { this.menuOrderId = menuOrderId; }
    public Integer getSurpriseExecutionId() { return surpriseExecutionId; }
    public void setSurpriseExecutionId(Integer surpriseExecutionId) { this.surpriseExecutionId = surpriseExecutionId; }
}
