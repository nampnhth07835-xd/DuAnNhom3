package com.romanticdining.entity;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [event_setup_proof_photos].
 */
public class EventSetupProofPhoto implements Serializable {

    private static final long serialVersionUID = 1L;

    private int proofId;
    private int bookingId;
    private String photoUrl;
    private LocalDateTime uploadedAt;
    private boolean sentToCustomer;

    public int getProofId() { return proofId; }
    public void setProofId(int proofId) { this.proofId = proofId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public String getPhotoUrl() { return photoUrl; }
    public void setPhotoUrl(String photoUrl) { this.photoUrl = photoUrl; }
    public LocalDateTime getUploadedAt() { return uploadedAt; }
    public void setUploadedAt(LocalDateTime uploadedAt) { this.uploadedAt = uploadedAt; }
    public boolean isSentToCustomer() { return sentToCustomer; }
    public void setSentToCustomer(boolean sentToCustomer) { this.sentToCustomer = sentToCustomer; }
}
