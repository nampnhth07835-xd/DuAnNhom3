package com.romanticdining.entity.reviews_claims;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** Phuong an boi hoan cho 1 khieu nai (bang complaint_compensations, moi khieu nai 1 dong). */
@Entity
@Table(name = "complaint_compensations")
public class Complaint_compensations {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "compensation_id")
    private Integer compensation_id;

    @OneToOne
    @JoinColumn(name = "complaint_id", nullable = false, unique = true)
    private Customer_complaints complaint;

    @Column(name = "compensation_type", nullable = false, length = 30)
    private String compensation_type;

    @Column(name = "amount", precision = 18, scale = 2)
    private BigDecimal amount;

    @Column(name = "voucher_code", length = 50)
    private String voucher_code;

    @Column(name = "resolution_note", nullable = false)
    private String resolution_note;

    @Column(name = "resolved_at", nullable = false)
    private LocalDateTime resolved_at;

    public Complaint_compensations() {}

    public Integer getCompensation_id() { return compensation_id; }
    public void setCompensation_id(Integer compensation_id) { this.compensation_id = compensation_id; }
    public Customer_complaints getComplaint() { return complaint; }
    public void setComplaint(Customer_complaints complaint) { this.complaint = complaint; }
    public String getCompensation_type() { return compensation_type; }
    public void setCompensation_type(String compensation_type) { this.compensation_type = compensation_type; }
    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }
    public String getVoucher_code() { return voucher_code; }
    public void setVoucher_code(String voucher_code) { this.voucher_code = voucher_code; }
    public String getResolution_note() { return resolution_note; }
    public void setResolution_note(String resolution_note) { this.resolution_note = resolution_note; }
    public LocalDateTime getResolved_at() { return resolved_at; }
    public void setResolved_at(LocalDateTime resolved_at) { this.resolved_at = resolved_at; }

    @Override
    public String toString() { return "Complaint_compensations{" + compensation_id + ", " + compensation_type + "}"; }
}
