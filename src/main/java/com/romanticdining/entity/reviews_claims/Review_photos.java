package com.romanticdining.entity.reviews_claims;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

/** Anh ky niem dinh kem danh gia (bang review_photos). */
@Entity
@Table(name = "review_photos")
public class Review_photos {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "photo_id")
    private Integer photoId;

    @Column(name = "photo_url", nullable = false, length = 500)
    private String photo_url;

    @ManyToOne
    @JoinColumn(name = "review_id", referencedColumnName = "review_id", nullable = false)
    private Booking_reviews bookingReviews;

    public Review_photos() {}

    public Integer getPhotoId() { return photoId; }
    public void setPhotoId(Integer photoId) { this.photoId = photoId; }
    public String getPhoto_url() { return photo_url; }
    public void setPhoto_url(String photo_url) { this.photo_url = photo_url; }
    public Booking_reviews getBookingReviews() { return bookingReviews; }
    public void setBookingReviews(Booking_reviews bookingReviews) { this.bookingReviews = bookingReviews; }

    @Override
    public String toString() { return "Review_photos{" + photoId + ", " + photo_url + "}"; }
}
