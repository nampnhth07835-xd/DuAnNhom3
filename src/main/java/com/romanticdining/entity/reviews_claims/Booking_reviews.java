package com.romanticdining.entity.reviews_claims;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Transient;

import java.time.LocalDateTime;

/**
 * Danh gia 5 tieu chi cua khach cho 1 don dat ban (bang booking_reviews, moi don 1 danh gia).
 * Cot is_responded, review_response, responded_at do SchemaUpgrader them (phan hoi cua nha hang).
 */
@Entity
@Table(name = "booking_reviews")
public class Booking_reviews {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "review_id")
    private Integer reviewId;

    @Column(name = "booking_id", nullable = false)
    private Integer bookingId;

    @Column(name = "user_id", nullable = false)
    private Integer userId;

    @Column(name = "overall_rating", nullable = false)
    private Integer overallRating;

    @Column(name = "privacy_rating", nullable = false)
    private Integer privacyRating;

    @Column(name = "food_rating", nullable = false)
    private Integer foodRating;

    @Column(name = "decor_rating", nullable = false)
    private Integer decorRating;

    @Column(name = "service_rating", nullable = false)
    private Integer serviceRating;

    @Column(name = "comment")
    private String comment;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    @Column(name = "is_responded", nullable = false)
    private Boolean isResponded = false;

    @Column(name = "review_response")
    private String reviewResponse;

    @Column(name = "responded_at")
    private LocalDateTime respondedAt;

    // Thong tin hien thi (doc them tu bang bookings / users, khong luu)
    @Transient
    private String bookingCode;
    @Transient
    private String customerName;
    @Transient
    private String restaurantName;
    /** Khach vang lai (khong co tai khoan web): khong co nut phan hoi cua nha hang. */
    @Transient
    private boolean guestReview;

    public Booking_reviews() {}

    public Integer getReviewId() { return reviewId; }
    public void setReviewId(Integer reviewId) { this.reviewId = reviewId; }
    public Integer getBookingId() { return bookingId; }
    public void setBookingId(Integer bookingId) { this.bookingId = bookingId; }
    public Integer getUserId() { return userId; }
    public void setUserId(Integer userId) { this.userId = userId; }
    public Integer getOverallRating() { return overallRating; }
    public void setOverallRating(Integer overallRating) { this.overallRating = overallRating; }
    public Integer getPrivacyRating() { return privacyRating; }
    public void setPrivacyRating(Integer privacyRating) { this.privacyRating = privacyRating; }
    public Integer getFoodRating() { return foodRating; }
    public void setFoodRating(Integer foodRating) { this.foodRating = foodRating; }
    public Integer getDecorRating() { return decorRating; }
    public void setDecorRating(Integer decorRating) { this.decorRating = decorRating; }
    public Integer getServiceRating() { return serviceRating; }
    public void setServiceRating(Integer serviceRating) { this.serviceRating = serviceRating; }
    public String getComment() { return comment; }
    public void setComment(String comment) { this.comment = comment; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
    public Boolean getIsResponded() { return isResponded; }
    public void setIsResponded(Boolean isResponded) { this.isResponded = isResponded; }
    public String getReviewResponse() { return reviewResponse; }
    public void setReviewResponse(String reviewResponse) { this.reviewResponse = reviewResponse; }
    public LocalDateTime getRespondedAt() { return respondedAt; }
    public void setRespondedAt(LocalDateTime respondedAt) { this.respondedAt = respondedAt; }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public boolean isGuestReview() { return guestReview; }
    public void setGuestReview(boolean guestReview) { this.guestReview = guestReview; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }

    /** Diem trung binh 5 tieu chi. */
    public double getAverageRating() {
        int sum = n(overallRating) + n(privacyRating) + n(foodRating) + n(decorRating) + n(serviceRating);
        return sum / 5.0;
    }

    private static int n(Integer v) { return v != null ? v : 0; }

    @Override
    public String toString() { return "Booking_reviews{" + reviewId + ", booking " + bookingId + "}"; }
}
