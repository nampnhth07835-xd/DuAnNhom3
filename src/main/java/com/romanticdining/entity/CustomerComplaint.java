package com.romanticdining.entity;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [customer_complaints], enriched with booking info and [complaint_compensations].
 */
public class CustomerComplaint implements Serializable {

    private static final long serialVersionUID = 1L;

    private int complaintId;
    private int bookingId;
    private int userId;
    private String complaintType; // WRONG_DECOR, LATE_CAKE, NO_PRIVACY, BAD_SERVICE, OTHER
    private String content;
    private String status = "OPEN"; // OPEN, INVESTIGATING, RESOLVED, REJECTED
    private LocalDateTime createdAt;

    // Transient joined fields
    private String bookingCode;
    private String customerName;
    private String customerPhone;
    private String restaurantName;
    private ComplaintCompensation compensation;

    public int getComplaintId() { return complaintId; }
    public void setComplaintId(int complaintId) { this.complaintId = complaintId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    public String getComplaintType() { return complaintType; }
    public void setComplaintType(String complaintType) { this.complaintType = complaintType; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }

    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public String getCustomerPhone() { return customerPhone; }
    public void setCustomerPhone(String customerPhone) { this.customerPhone = customerPhone; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public ComplaintCompensation getCompensation() { return compensation; }
    public void setCompensation(ComplaintCompensation compensation) { this.compensation = compensation; }

    public String getComplaintTypeLabel() {
        if ("WRONG_DECOR".equals(complaintType)) return "Trang trí sai cam kết";
        if ("LATE_CAKE".equals(complaintType)) return "Bánh / Quà phục vụ muộn";
        if ("NO_PRIVACY".equals(complaintType)) return "Không đảm bảo riêng tư";
        if ("BAD_SERVICE".equals(complaintType)) return "Chất lượng phục vụ kém";
        return "Khiếu nại khác";
    }
}
