package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;

/**
 * Entity mapped 1:1 to table [bookings], enriched with joined restaurant, area, table, slot, and bill fields.
 */
public class Booking implements Serializable {

    private static final long serialVersionUID = 1L;

    private int bookingId;
    private String bookingCode;
    private int userId;
    private int restaurantId;
    private int tableId;
    private int slotId;
    private LocalDate bookingDate;
    private int guestCount = 2;
    private BigDecimal durationHours = new BigDecimal("2.0");
    private String bookerName;
    private String bookerPhone;
    private String partnerName;
    private String specialNotes;
    private String bookingStatus = "PENDING"; // PENDING, CONFIRMED, ARRIVED, COMPLETED, CANCELLED
    private LocalDateTime createdAt;

    // Transient joined display fields
    private String customerEmail;
    private String restaurantName;
    private String restaurantAddress;
    private String areaName;
    private String tableNumber;
    private String slotName;
    private LocalTime slotStartTime;
    private LocalTime slotEndTime;
    private BigDecimal totalAmount = BigDecimal.ZERO;
    private BigDecimal depositAmount = BigDecimal.ZERO;
    private BigDecimal remainingAmount = BigDecimal.ZERO;
    private BigDecimal totalPaid = BigDecimal.ZERO;

    // Luong dat ban moi: gio den tu chon, han chuyen khoan coc, kenh dat (ONLINE / WALK_IN / ADMIN)
    private LocalTime arrivalTime;
    private LocalDateTime paymentDeadline;
    private String bookingChannel;
    private String cancelType; // CUSTOMER | RESTAURANT | NO_SHOW | DEPOSIT_EXPIRED | MERGED (chi khi CANCELLED)
    private LocalDateTime cancelledAt;
    private LocalDateTime checkedInAt;
    private LocalDateTime checkedOutAt;
    private String customerAccountStatus; // trang thai tai khoan chu don (ACTIVE / LOCKED)

    public int getBookingId() { return bookingId; }
    public void setBookingId(int bookingId) { this.bookingId = bookingId; }
    public String getBookingCode() { return bookingCode; }
    public void setBookingCode(String bookingCode) { this.bookingCode = bookingCode; }
    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public int getTableId() { return tableId; }
    public void setTableId(int tableId) { this.tableId = tableId; }
    public int getSlotId() { return slotId; }
    public void setSlotId(int slotId) { this.slotId = slotId; }
    public LocalDate getBookingDate() { return bookingDate; }
    public void setBookingDate(LocalDate bookingDate) { this.bookingDate = bookingDate; }
    public int getGuestCount() { return guestCount; }
    public void setGuestCount(int guestCount) { this.guestCount = guestCount; }
    public BigDecimal getDurationHours() { return durationHours; }
    public void setDurationHours(BigDecimal durationHours) { this.durationHours = durationHours; }
    public String getBookerName() { return bookerName; }
    public void setBookerName(String bookerName) { this.bookerName = bookerName; }
    public String getBookerPhone() { return bookerPhone; }
    public void setBookerPhone(String bookerPhone) { this.bookerPhone = bookerPhone; }
    public String getPartnerName() { return partnerName; }
    public void setPartnerName(String partnerName) { this.partnerName = partnerName; }
    public String getSpecialNotes() { return specialNotes; }
    public void setSpecialNotes(String specialNotes) { this.specialNotes = specialNotes; }
    public String getBookingStatus() { return bookingStatus; }
    public void setBookingStatus(String bookingStatus) { this.bookingStatus = bookingStatus; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }

    public String getCustomerEmail() { return customerEmail; }
    public void setCustomerEmail(String customerEmail) { this.customerEmail = customerEmail; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public String getRestaurantAddress() { return restaurantAddress; }
    public void setRestaurantAddress(String restaurantAddress) { this.restaurantAddress = restaurantAddress; }
    public String getAreaName() { return areaName; }
    public void setAreaName(String areaName) { this.areaName = areaName; }
    public String getTableNumber() { return tableNumber; }
    public void setTableNumber(String tableNumber) { this.tableNumber = tableNumber; }
    public String getSlotName() { return slotName; }
    public void setSlotName(String slotName) { this.slotName = slotName; }
    public LocalTime getSlotStartTime() { return slotStartTime; }
    public void setSlotStartTime(LocalTime slotStartTime) { this.slotStartTime = slotStartTime; }
    public LocalTime getSlotEndTime() { return slotEndTime; }
    public void setSlotEndTime(LocalTime slotEndTime) { this.slotEndTime = slotEndTime; }
    public BigDecimal getTotalAmount() { return totalAmount; }
    public void setTotalAmount(BigDecimal totalAmount) { this.totalAmount = totalAmount; }
    public BigDecimal getDepositAmount() { return depositAmount; }
    public void setDepositAmount(BigDecimal depositAmount) { this.depositAmount = depositAmount; }
    public BigDecimal getRemainingAmount() { return remainingAmount; }
    public void setRemainingAmount(BigDecimal remainingAmount) { this.remainingAmount = remainingAmount; }
    public BigDecimal getTotalPaid() { return totalPaid; }
    public void setTotalPaid(BigDecimal totalPaid) { this.totalPaid = totalPaid; }

    public boolean isModifiable() {
        return "PENDING".equalsIgnoreCase(bookingStatus) || "CONFIRMED".equalsIgnoreCase(bookingStatus);
    }

    public boolean isReviewable() {
        return "COMPLETED".equalsIgnoreCase(bookingStatus);
    }

    public LocalTime getArrivalTime() { return arrivalTime; }
    public void setArrivalTime(LocalTime arrivalTime) { this.arrivalTime = arrivalTime; }
    public LocalDateTime getPaymentDeadline() { return paymentDeadline; }
    public void setPaymentDeadline(LocalDateTime paymentDeadline) { this.paymentDeadline = paymentDeadline; }
    public String getBookingChannel() { return bookingChannel; }
    public void setBookingChannel(String bookingChannel) { this.bookingChannel = bookingChannel; }

    /** Gio hien thi: uu tien gio khach tu chon, neu khong co thi lay gio bat dau ca. */
    public LocalTime getDisplayTime() { return arrivalTime != null ? arrivalTime : slotStartTime; }

    public String getBookingChannelLabel() {
        if ("WALK_IN".equalsIgnoreCase(bookingChannel)) return "Tại quầy";
        if ("ADMIN".equalsIgnoreCase(bookingChannel)) return "Quản lý đặt hộ";
        return "Online";
    }

    /** Don dang cho chuyen khoan coc va con han. */
    public boolean isAwaitingDeposit() {
        return "PENDING".equalsIgnoreCase(bookingStatus) && paymentDeadline != null
                && paymentDeadline.isAfter(LocalDateTime.now());
    }

    public long getPaymentDeadlineEpochMs() {
        return paymentDeadline == null ? 0
                : paymentDeadline.atZone(java.time.ZoneId.systemDefault()).toInstant().toEpochMilli();
    }

    public String getCancelType() { return cancelType; }
    public void setCancelType(String cancelType) { this.cancelType = cancelType; }
    public LocalDateTime getCancelledAt() { return cancelledAt; }
    public void setCancelledAt(LocalDateTime cancelledAt) { this.cancelledAt = cancelledAt; }
    public LocalDateTime getCheckedInAt() { return checkedInAt; }
    public void setCheckedInAt(LocalDateTime checkedInAt) { this.checkedInAt = checkedInAt; }
    public LocalDateTime getCheckedOutAt() { return checkedOutAt; }
    public void setCheckedOutAt(LocalDateTime checkedOutAt) { this.checkedOutAt = checkedOutAt; }
    public String getCustomerAccountStatus() { return customerAccountStatus; }
    public void setCustomerAccountStatus(String s) { this.customerAccountStatus = s; }
    /** Tai khoan cua khach dat don da bi khoa: quay van check-in theo ma don / SDT, nhung hien canh bao. */
    public boolean isCustomerLocked() { return "LOCKED".equalsIgnoreCase(customerAccountStatus); }

    private String accountFullName; // ten chu tai khoan dat don (co the khac nguoi den an khi dat ho)
    private String accountPhone;
    public String getAccountFullName() { return accountFullName; }
    public void setAccountFullName(String s) { this.accountFullName = s; }
    public String getAccountPhone() { return accountPhone; }
    public void setAccountPhone(String s) { this.accountPhone = s; }

    /** Dat ho: don thuoc tai khoan web that nhung SDT nguoi den an khac SDT tai khoan. */
    public boolean isProxyBooking() {
        if (customerEmail == null || customerEmail.endsWith("@guest.lamour.local")) return false;
        String own = normPhone(accountPhone), guest = normPhone(bookerPhone);
        return !own.isEmpty() && !guest.isEmpty() && !own.equals(guest);
    }

    private static String normPhone(String p) {
        String d = p == null ? "" : p.replaceAll("\\D", "");
        return d.startsWith("84") && d.length() == 11 ? "0" + d.substring(2) : d;
    }

    public String getCancelledAtLabel() {
        return cancelledAt == null ? "" : cancelledAt.format(java.time.format.DateTimeFormatter.ofPattern("HH:mm dd/MM/yyyy"));
    }

    /** Gio vao in tren hoa don: uu tien gio check-in thuc te, chua check-in thi lay gio hen. */
    public String getCheckInDisplay() {
        if (checkedInAt != null) {
            return checkedInAt.format(java.time.format.DateTimeFormatter.ofPattern("HH:mm"))
                    + (bookingDate != null && !checkedInAt.toLocalDate().equals(bookingDate)
                            ? " (" + checkedInAt.format(java.time.format.DateTimeFormatter.ofPattern("dd/MM")) + ")" : "");
        }
        LocalTime t = getDisplayTime();
        return t != null ? t.format(java.time.format.DateTimeFormatter.ofPattern("HH:mm")) : "—";
    }

    /** Gio ra in tren hoa don (tu dong ghi nhan khi thanh toan du / hoan tat don). */
    public String getCheckOutDisplay() {
        if (checkedOutAt == null) return "";
        return checkedOutAt.format(java.time.format.DateTimeFormatter.ofPattern("HH:mm"))
                + (bookingDate != null && !checkedOutAt.toLocalDate().equals(bookingDate)
                        ? " (" + checkedOutAt.format(java.time.format.DateTimeFormatter.ofPattern("dd/MM")) + ")" : "");
    }

    /** Thoi luong phuc vu thuc te (neu da ra) hoac du kien. */
    public String getActualStayDisplay() {
        if (checkedInAt != null && checkedOutAt != null) {
            long mins = Math.max(1, java.time.Duration.between(checkedInAt, checkedOutAt).toMinutes());
            long h = mins / 60, m = mins % 60;
            return (h > 0 ? h + " giờ " : "") + (m > 0 || h == 0 ? m + " phút" : "");
        }
        return (durationHours != null ? durationHours.stripTrailingZeros().toPlainString() : "2") + " giờ (dự kiến)";
    }

    /** Ten loai huy de hien thi: Khach huy / Nha hang huy / Khach khong den / Het han dat coc / Da gop vao don khac. */
    public String getCancelTypeLabel() {
        if (!"CANCELLED".equals(bookingStatus)) return "";
        if (cancelType == null || cancelType.isBlank()) return "Đã hủy";
        return switch (cancelType) {
            case "CUSTOMER" -> "Khách hủy";
            case "RESTAURANT" -> "Nhà hàng hủy";
            case "NO_SHOW" -> "Khách không đến";
            case "DEPOSIT_EXPIRED" -> "Hết hạn đặt cọc";
            case "MERGED" -> "Đã gộp vào đơn khác";
            default -> "Đã hủy";
        };
    }
}
