package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [booking_payments].
 */
public class BookingPayment implements Serializable {

    private static final long serialVersionUID = 1L;

    private int paymentId;
    private int bookingId;
    private String paymentType; // DEPOSIT, FULL_PREPAY, REMAINING_AT_STORE
    private String paymentMethod; // VNPAY, ZALOPAY, MOMO, CREDIT_CARD, CASH
    private String transactionCode;
    private BigDecimal amount = BigDecimal.ZERO;
    private String paymentStatus = "PENDING"; // PENDING, PAID, FAILED
    private LocalDateTime paidAt;
    private BigDecimal cashReceived; // tien khach dua (tien mat)
    private BigDecimal changeAmount; // tien thoi lai
    private Integer collectedByStaffId;
    private String collectedByName;

    // Transient joined fields
    private String bookingCode;
    private String customerName;
    private String restaurantName;

    public int getPaymentId() { return paymentId; }
    public void setPaymentId(int paymentId) { this.paymentId = paymentId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public String getPaymentType() { return paymentType; }
    public void setPaymentType(String paymentType) { this.paymentType = paymentType; }
    public String getPaymentMethod() { return paymentMethod; }
    public void setPaymentMethod(String paymentMethod) { this.paymentMethod = paymentMethod; }
    public String getTransactionCode() { return transactionCode; }
    public void setTransactionCode(String transactionCode) { this.transactionCode = transactionCode; }
    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }
    public String getPaymentStatus() { return paymentStatus; }
    public void setPaymentStatus(String paymentStatus) { this.paymentStatus = paymentStatus; }
    public LocalDateTime getPaidAt() { return paidAt; }
    public void setPaidAt(LocalDateTime paidAt) { this.paidAt = paidAt; }

    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public BigDecimal getCashReceived() { return cashReceived; }
    public void setCashReceived(BigDecimal cashReceived) { this.cashReceived = cashReceived; }
    public BigDecimal getChangeAmount() { return changeAmount; }
    public void setChangeAmount(BigDecimal changeAmount) { this.changeAmount = changeAmount; }
    public Integer getCollectedByStaffId() { return collectedByStaffId; }
    public void setCollectedByStaffId(Integer collectedByStaffId) { this.collectedByStaffId = collectedByStaffId; }
    public String getCollectedByName() { return collectedByName; }
    public void setCollectedByName(String collectedByName) { this.collectedByName = collectedByName; }

    public String getPaymentMethodLabel() {
        if ("CASH".equalsIgnoreCase(paymentMethod)) return "Tiền mặt";
        if ("QR".equalsIgnoreCase(paymentMethod)) return "Chuyển khoản QR";
        return paymentMethod;
    }

    public String getPaymentTypeLabel() {
        if ("DEPOSIT".equalsIgnoreCase(paymentType)) return "Tiền cọc";
        if ("FULL_PREPAY".equalsIgnoreCase(paymentType)) return "Trả trước toàn bộ";
        return "Thanh toán tại quán";
    }
}
