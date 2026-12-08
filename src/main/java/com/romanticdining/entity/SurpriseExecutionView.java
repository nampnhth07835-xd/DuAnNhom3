package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Joined view model for [booking_surprise_executions] + [surprise_scripts]
 * + [booking_media_requests] + [booking_photography_services] + [bookings].
 */
public class SurpriseExecutionView implements Serializable {

    private static final long serialVersionUID = 1L;

    private int executionId;
    private Integer scriptId;
    private String scriptTitle;
    private String scriptType;
    private String songTitle;
    private String artistName;
    private String customVideoUrl;
    private LocalTime playTimeSpot;
    private boolean useProjector;
    private String photoServiceType;
    private Integer photoDurationMinutes;
    private BigDecimal photographyFee = BigDecimal.ZERO;
    private String secretPasscode;
    private boolean approvedByRestaurant;

    // Linked booking info
    private String bookingCode;
    private LocalDate bookingDate;
    private String bookerName;

    public int getExecutionId() { return executionId; }
    public void setExecutionId(int executionId) { this.executionId = executionId; }
    public Integer getScriptId() { return scriptId; }
    public void setScriptId(Integer scriptId) { this.scriptId = scriptId; }
    public String getScriptTitle() { return scriptTitle; }
    public void setScriptTitle(String scriptTitle) { this.scriptTitle = scriptTitle; }
    public String getScriptType() { return scriptType; }
    public void setScriptType(String scriptType) { this.scriptType = scriptType; }
    public String getSongTitle() { return songTitle; }
    public void setSongTitle(String songTitle) { this.songTitle = songTitle; }
    public String getArtistName() { return artistName; }
    public void setArtistName(String artistName) { this.artistName = artistName; }
    public String getCustomVideoUrl() { return customVideoUrl; }
    public void setCustomVideoUrl(String customVideoUrl) { this.customVideoUrl = customVideoUrl; }
    public LocalTime getPlayTimeSpot() { return playTimeSpot; }
    public void setPlayTimeSpot(LocalTime playTimeSpot) { this.playTimeSpot = playTimeSpot; }
    public boolean isUseProjector() { return useProjector; }
    public void setUseProjector(boolean useProjector) { this.useProjector = useProjector; }
    public String getPhotoServiceType() { return photoServiceType; }
    public void setPhotoServiceType(String photoServiceType) { this.photoServiceType = photoServiceType; }
    public Integer getPhotoDurationMinutes() { return photoDurationMinutes; }
    public void setPhotoDurationMinutes(Integer photoDurationMinutes) { this.photoDurationMinutes = photoDurationMinutes; }
    public BigDecimal getPhotographyFee() { return photographyFee; }
    public void setPhotographyFee(BigDecimal photographyFee) { this.photographyFee = photographyFee; }
    public String getSecretPasscode() { return secretPasscode; }
    public void setSecretPasscode(String secretPasscode) { this.secretPasscode = secretPasscode; }
    public boolean isApprovedByRestaurant() { return approvedByRestaurant; }
    public void setApprovedByRestaurant(boolean approvedByRestaurant) { this.approvedByRestaurant = approvedByRestaurant; }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public LocalDate getBookingDate() { return bookingDate; }
    public void setBookingDate(LocalDate bookingDate) { this.bookingDate = bookingDate; }
    public String getBookerName() { return bookerName; }
    public void setBookerName(String bookerName) { this.bookerName = bookerName; }
    /** Tien do tu dong theo don: WAITING / IN_PROGRESS / DONE / CANCELLED. */
    private String progressStatus;
    public String getProgressStatus() { return progressStatus; }
    public void setProgressStatus(String progressStatus) { this.progressStatus = progressStatus; }
}
