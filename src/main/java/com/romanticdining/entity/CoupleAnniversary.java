package com.romanticdining.entity;

import java.io.Serializable;
import java.time.LocalDate;

/**
 * Entity mapped 1:1 to table [couple_anniversaries].
 */
public class CoupleAnniversary implements Serializable {

    private static final long serialVersionUID = 1L;

    private int anniversaryId;
    private int userId;
    private String partnerName;
    private LocalDate partnerDob;
    private String anniversaryType;
    private LocalDate anniversaryDate;
    private String notes;

    public CoupleAnniversary() {
    }

    public int getAnniversaryId() {
        return anniversaryId;
    }

    public void setAnniversaryId(int anniversaryId) {
        this.anniversaryId = anniversaryId;
    }

    public int getUserId() {
        return userId;
    }

    public void setUserId(int userId) {
        this.userId = userId;
    }

    public String getPartnerName() {
        return partnerName;
    }

    public void setPartnerName(String partnerName) {
        this.partnerName = partnerName;
    }

    public LocalDate getPartnerDob() {
        return partnerDob;
    }

    public void setPartnerDob(LocalDate partnerDob) {
        this.partnerDob = partnerDob;
    }

    public String getAnniversaryType() {
        return anniversaryType;
    }

    public void setAnniversaryType(String anniversaryType) {
        this.anniversaryType = anniversaryType;
    }

    public LocalDate getAnniversaryDate() {
        return anniversaryDate;
    }

    public void setAnniversaryDate(LocalDate anniversaryDate) {
        this.anniversaryDate = anniversaryDate;
    }

    public String getNotes() {
        return notes;
    }

    public void setNotes(String notes) {
        this.notes = notes;
    }

    public String getAnniversaryTypeLabel() {
        if (anniversaryType == null) return "Khác";
        return switch (anniversaryType.toUpperCase()) {
            case "DATING_DATE" -> "Kỷ niệm ngày yêu nhau";
            case "WEDDING_DATE" -> "Kỷ niệm ngày cưới";
            case "FIRST_DATE" -> "Ngày hẹn hò đầu tiên";
            case "ENGAGEMENT" -> "Ngày đính hôn";
            case "PARTNER_BIRTHDAY" -> "Sinh nhật người thương";
            default -> anniversaryType;
        };
    }
}
