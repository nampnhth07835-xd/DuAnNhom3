package com.romanticdining.entity;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [event_prep_checklists].
 */
public class EventPrepChecklist implements Serializable {

    private static final long serialVersionUID = 1L;

    private int checklistId;
    private int bookingId;
    private String itemName;
    private boolean completed;
    private LocalDateTime completedAt;
    private Integer completedByStaffId;

    // Transient joined display field
    private String completedByStaffName;

    public int getChecklistId() { return checklistId; }
    public void setChecklistId(int checklistId) { this.checklistId = checklistId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public String getItemName() { return itemName; }
    public void setItemName(String itemName) { this.itemName = itemName; }
    public boolean isCompleted() { return completed; }
    public void setCompleted(boolean completed) { this.completed = completed; }
    public LocalDateTime getCompletedAt() { return completedAt; }
    /** Gio xac nhan de hien thi: "HH:mm dd/MM". */
    public String getCompletedAtText() {
        return completedAt == null ? "" : completedAt.format(java.time.format.DateTimeFormatter.ofPattern("HH:mm dd/MM"));
    }
    public void setCompletedAt(LocalDateTime completedAt) { this.completedAt = completedAt; }
    public Integer getCompletedByStaffId() { return completedByStaffId; }
    public void setCompletedByStaffId(Integer completedByStaffId) { this.completedByStaffId = completedByStaffId; }

    public String getCompletedByStaffName() { return completedByStaffName; }
    public void setCompletedByStaffName(String completedByStaffName) { this.completedByStaffName = completedByStaffName; }
}
