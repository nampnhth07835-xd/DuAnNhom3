package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [complaint_compensations].
 */
public class ComplaintCompensation implements Serializable {

    private static final long serialVersionUID = 1L;

    private int compensationId;
    private int complaintId;
    private String compensationType; // REFUND_PARTIAL, VOUCHER, FREE_DECOR_NEXT_TIME
    private BigDecimal amount;
    private String voucherCode;
    private String resolutionNote;
    private LocalDateTime resolvedAt;

    public int getCompensationId() { return compensationId; }
    public void setCompensationId(int compensationId) { this.compensationId = compensationId; }
    public int getComplaintId() { return complaintId; }
    public void setComplaintId(int complaintId) { this.complaintId = complaintId; }
    public String getCompensationType() { return compensationType; }
    public void setCompensationType(String compensationType) { this.compensationType = compensationType; }
    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }
    public String getVoucherCode() { return voucherCode; }
    public void setVoucherCode(String voucherCode) { this.voucherCode = voucherCode; }
    public String getResolutionNote() { return resolutionNote; }
    public void setResolutionNote(String resolutionNote) { this.resolutionNote = resolutionNote; }
    public LocalDateTime getResolvedAt() { return resolvedAt; }
    public void setResolvedAt(LocalDateTime resolvedAt) { this.resolvedAt = resolvedAt; }

    public String getCompensationTypeLabel() {
        if ("REFUND_PARTIAL".equals(compensationType)) return "Hoàn tiền một phần";
        if ("VOUCHER".equals(compensationType)) return "Tặng mã Voucher";
        // Ban ghi cu "Mien phi trang tri lan sau": phieu nay da chuyen thanh phieu giam gia thuong (tru tong hoa don)
        if ("FREE_DECOR_NEXT_TIME".equals(compensationType)) return "Tặng mã Voucher";
        return compensationType != null ? compensationType : "";
    }
}
