package com.romanticdining.repository;

import com.romanticdining.entity.reviews_claims.Review_photos;
import com.romanticdining.hibernate.HibernateUtils;

import java.util.List;

/** Anh ky niem cua danh gia (module son, Hibernate). Anh moi duoc luu cung danh gia trong Booking_reviewsResponsitory.add. */
public class Review_photosRepository {

    public List<Review_photos> getAll() {
        return HibernateUtils.read(s -> s.createQuery("FROM Review_photos p ORDER BY p.photoId", Review_photos.class).list());
    }

    public Review_photos getOne(Integer id) {
        if (id == null) return null;
        return HibernateUtils.read(s -> s.find(Review_photos.class, id));
    }

    public List<Review_photos> findByReview(Integer reviewId) {
        return HibernateUtils.read(s -> s.createQuery(
                "FROM Review_photos p WHERE p.bookingReviews.reviewId = :id ORDER BY p.photoId", Review_photos.class)
                .setParameter("id", reviewId).list());
    }

    public static void main(String[] args) {
        System.out.println(new Review_photosRepository().getAll());
    }
}
