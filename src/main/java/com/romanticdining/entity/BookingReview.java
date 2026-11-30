package com.romanticdining.entity;

import java.io.Serializable;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * Entity mapped 1:1 to table [booking_reviews], enriched with [review_photos] and booking metadata.
 */
public class BookingReview implements Serializable {

    private static final long serialVersionUID = 1L;

    private int reviewId;
    private int bookingId;
    private int userId;
    private int overallRating;
    private int privacyRating;
    private int foodRating;
    private int decorRating;
    private int serviceRating;
    private String comment;
    private LocalDateTime createdAt;

    // Transient joined fields
    private String bookingCode;
    private String customerName;
    private String restaurantName;
    private int restaurantId;
    private LocalDate bookingDate;
    private List<String> photoUrls = new ArrayList<>();

    public int getReviewId() { return reviewId; }
    public void setReviewId(int reviewId) { this.reviewId = reviewId; }
    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    public int getOverallRating() { return overallRating; }
    public void setOverallRating(int overallRating) { this.overallRating = overallRating; }
    public int getPrivacyRating() { return privacyRating; }
    public void setPrivacyRating(int privacyRating) { this.privacyRating = privacyRating; }
    public int getFoodRating() { return foodRating; }
    public void setFoodRating(int foodRating) { this.foodRating = foodRating; }
    public int getDecorRating() { return decorRating; }
    public void setDecorRating(int decorRating) { this.decorRating = decorRating; }
    public int getServiceRating() { return serviceRating; }
    public void setServiceRating(int serviceRating) { this.serviceRating = serviceRating; }
    public String getComment() { return comment; }
    public void setComment(String comment) { this.comment = comment; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }

    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public LocalDate getBookingDate() { return bookingDate; }
    public void setBookingDate(LocalDate bookingDate) { this.bookingDate = bookingDate; }
    public List<String> getPhotoUrls() { return photoUrls; }
    public void setPhotoUrls(List<String> photoUrls) { this.photoUrls = photoUrls; }

    public double getAverageFiveCriteria() {
        return (overallRating + privacyRating + foodRating + decorRating + serviceRating) / 5.0;
    }
}
