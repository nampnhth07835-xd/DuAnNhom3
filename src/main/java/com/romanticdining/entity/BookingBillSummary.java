package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to table [booking_bill_summaries].
 */
public class BookingBillSummary implements Serializable {

    private static final long serialVersionUID = 1L;

    private int billId;
    private int bookingId;
    private BigDecimal tableSurcharge = BigDecimal.ZERO;
    private BigDecimal decorCost = BigDecimal.ZERO;
    private BigDecimal cakeCost = BigDecimal.ZERO;
    private BigDecimal giftCost = BigDecimal.ZERO;
    private BigDecimal menuCost = BigDecimal.ZERO;
    private BigDecimal photographyCost = BigDecimal.ZERO;
    private BigDecimal discountAmount = BigDecimal.ZERO;
    private BigDecimal totalAmount = BigDecimal.ZERO;
    private BigDecimal depositAmount = BigDecimal.ZERO;
    private BigDecimal remainingAmount = BigDecimal.ZERO;

    public int getBillId() { return billId; }
    public void setBillId(int billId) { this.billId = billId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public BigDecimal getTableSurcharge() { return tableSurcharge; }
    public void setTableSurcharge(BigDecimal tableSurcharge) { this.tableSurcharge = tableSurcharge; }
    public BigDecimal getDecorCost() { return decorCost; }
    public void setDecorCost(BigDecimal decorCost) { this.decorCost = decorCost; }
    public BigDecimal getCakeCost() { return cakeCost; }
    public void setCakeCost(BigDecimal cakeCost) { this.cakeCost = cakeCost; }
    public BigDecimal getGiftCost() { return giftCost; }
    public void setGiftCost(BigDecimal giftCost) { this.giftCost = giftCost; }
    public BigDecimal getMenuCost() { return menuCost; }
    public void setMenuCost(BigDecimal menuCost) { this.menuCost = menuCost; }
    public BigDecimal getPhotographyCost() { return photographyCost; }
    public void setPhotographyCost(BigDecimal photographyCost) { this.photographyCost = photographyCost; }
    public BigDecimal getDiscountAmount() { return discountAmount; }
    public void setDiscountAmount(BigDecimal discountAmount) { this.discountAmount = discountAmount; }
    public BigDecimal getTotalAmount() { return totalAmount; }
    public void setTotalAmount(BigDecimal totalAmount) { this.totalAmount = totalAmount; }
    public BigDecimal getDepositAmount() { return depositAmount; }
    public void setDepositAmount(BigDecimal depositAmount) { this.depositAmount = depositAmount; }
    public BigDecimal getRemainingAmount() { return remainingAmount; }
    public void setRemainingAmount(BigDecimal remainingAmount) { this.remainingAmount = remainingAmount; }

    public BigDecimal getSubtotalBeforeDiscount() {
        return tableSurcharge.add(decorCost).add(cakeCost).add(giftCost).add(menuCost).add(photographyCost);
    }

    public BigDecimal getTotalServiceCost() {
        return decorCost.add(cakeCost).add(giftCost).add(menuCost).add(photographyCost);
    }
}
