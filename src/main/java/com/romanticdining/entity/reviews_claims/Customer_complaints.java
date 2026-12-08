package com.romanticdining.entity.reviews_claims;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import jakarta.persistence.Transient;

import java.time.LocalDateTime;

/** Khieu nai cua khach ve 1 don dat ban (bang customer_complaints). */
@Entity
@Table(name = "customer_complaints")
public class Customer_complaints {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "complaint_id")
    private Integer complaint_id;

    @Column(name = "booking_id", nullable = false)
    private Integer booking_id;

    @Column(name = "user_id", nullable = false)
    private Integer user_id;

    @Column(name = "complaint_type", nullable = false, length = 50)
    private String complaint_type;

    @Column(name = "content", nullable = false)
    private String content;

    @Column(name = "status", nullable = false, length = 20)
    private String status;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime created_at;

    /** Phuong an boi hoan (neu da xu ly). */
    @OneToOne(mappedBy = "complaint")
    private Complaint_compensations compensation;

    @Transient
    private String bookingCode;
    @Transient
    private String customerName;
    @Transient
    private String customerPhone;

    public Customer_complaints() {}

    public Integer getComplaint_id() { return complaint_id; }
    public void setComplaint_id(Integer complaint_id) { this.complaint_id = complaint_id; }
    public Integer getBooking_id() { return booking_id; }
    public void setBooking_id(Integer booking_id) { this.booking_id = booking_id; }
    public Integer getUser_id() { return user_id; }
    public void setUser_id(Integer user_id) { this.user_id = user_id; }
    public String getComplaint_type() { return complaint_type; }
    public void setComplaint_type(String complaint_type) { this.complaint_type = complaint_type; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public LocalDateTime getCreated_at() { return created_at; }
    public void setCreated_at(LocalDateTime created_at) { this.created_at = created_at; }
    public Complaint_compensations getCompensation() { return compensation; }
    public void setCompensation(Complaint_compensations compensation) { this.compensation = compensation; }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public String getCustomerName() { return customerName; }
    public void setCustomerName(String customerName) { this.customerName = customerName; }
    public String getCustomerPhone() { return customerPhone; }
    public void setCustomerPhone(String customerPhone) { this.customerPhone = customerPhone; }

    @Override
    public String toString() { return "Customer_complaints{" + complaint_id + ", " + status + "}"; }
}
