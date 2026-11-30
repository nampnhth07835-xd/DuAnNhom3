package com.romanticdining.entity;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [event_progress_logs].
 */
public class EventProgressLog implements Serializable {

    private static final long serialVersionUID = 1L;

    private int logId;
    private int bookingId;
    private String statusStep;
    private String note;
    private LocalDateTime loggedAt;

    public int getLogId() { return logId; }
    public void setLogId(int logId) { this.logId = logId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public String getStatusStep() { return statusStep; }
    public void setStatusStep(String statusStep) { this.statusStep = statusStep; }
    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }
    public LocalDateTime getLoggedAt() { return loggedAt; }
    public void setLoggedAt(LocalDateTime loggedAt) { this.loggedAt = loggedAt; }
}
