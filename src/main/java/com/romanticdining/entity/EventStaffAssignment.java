package com.romanticdining.entity;

import java.io.Serializable;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [event_staff_assignments].
 */
public class EventStaffAssignment implements Serializable {

    private static final long serialVersionUID = 1L;

    private int assignmentId;
    private int bookingId;
    private int staffId;
    private String assignedRole; // EVENT_LEAD (Phu trach chinh) | con lai = Nhan vien ho tro
    private LocalDateTime assignedAt;
    private LocalDateTime completedAt; // null = dang phuc vu; co gia tri = don da hoan tat, ket thuc phan cong

    // Transient joined display fields
    private String staffName;
    private String staffEmail;
    private String bookingCode;
    private LocalDate bookingDate;
    private String slotName;
    private String restaurantName;
    private String tableNumber;
    private String bookerName;
    private String bookingStatus;
    private int totalChecklistItems;
    private int completedChecklistItems;

    public int getAssignmentId() { return assignmentId; }
    public void setAssignmentId(int assignmentId) { this.assignmentId = assignmentId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public int getStaffId() { return staffId; }
    public void setStaffId(int staffId) { this.staffId = staffId; }
    public String getAssignedRole() { return assignedRole; }
    public void setAssignedRole(String assignedRole) { this.assignedRole = assignedRole; }
    public LocalDateTime getAssignedAt() { return assignedAt; }
    public void setAssignedAt(LocalDateTime assignedAt) { this.assignedAt = assignedAt; }

    public String getStaffName() { return staffName; }
    public void setStaffName(String staffName) { this.staffName = staffName; }
    public String getStaffEmail() { return staffEmail; }
    public void setStaffEmail(String staffEmail) { this.staffEmail = staffEmail; }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public LocalDate getBookingDate() { return bookingDate; }
    public void setBookingDate(LocalDate bookingDate) { this.bookingDate = bookingDate; }
    public String getSlotName() { return slotName; }
    public void setSlotName(String slotName) { this.slotName = slotName; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public String getTableNumber() { return tableNumber; }
    public void setTableNumber(String tableNumber) { this.tableNumber = tableNumber; }
    public String getBookerName() { return bookerName; }
    public void setBookerName(String bookerName) { this.bookerName = bookerName; }
    public String getBookingStatus() { return bookingStatus; }
    public void setBookingStatus(String bookingStatus) { this.bookingStatus = bookingStatus; }
    public int getTotalChecklistItems() { return totalChecklistItems; }
    public void setTotalChecklistItems(int totalChecklistItems) { this.totalChecklistItems = totalChecklistItems; }
    public int getCompletedChecklistItems() { return completedChecklistItems; }
    public void setCompletedChecklistItems(int completedChecklistItems) { this.completedChecklistItems = completedChecklistItems; }

    public int getChecklistProgressPercent() {
        if (totalChecklistItems <= 0) return 0;
        return (int) Math.round((completedChecklistItems * 100.0) / totalChecklistItems);
    }

    public String getAssignedRoleLabel() {
        // He thong chi con 2 vai tro noi bo (ADMIN, STAFF): phan cong su kien chi chia Phu trach chinh / Ho tro
        if ("EVENT_LEAD".equals(assignedRole)) return "Phụ trách chính";
        return "Nhân viên hỗ trợ";
    }

    public LocalDateTime getCompletedAt() { return completedAt; }
    public void setCompletedAt(LocalDateTime completedAt) { this.completedAt = completedAt; }
    public boolean isCompleted() { return completedAt != null; }
}
