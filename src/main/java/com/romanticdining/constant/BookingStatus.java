package com.romanticdining.constant;

public final class BookingStatus {
    public static final String PENDING = "PENDING";
    public static final String CONFIRMED = "CONFIRMED";
    public static final String ARRIVED = "ARRIVED";
    public static final String COMPLETED = "COMPLETED";
    public static final String CANCELLED = "CANCELLED";

    public static final String SLOT_AVAILABLE = "AVAILABLE";
    public static final String SLOT_HOLD_TEMPORARY = "HOLD_TEMPORARY";
    public static final String SLOT_BOOKED = "BOOKED";
    public static final String SLOT_BLOCKED = "BLOCKED";

    public static final String PAYMENT_PENDING = "PENDING";
    public static final String PAYMENT_PAID = "PAID";
    public static final String PAYMENT_FAILED = "FAILED";

    public static final String REFUND_PENDING = "PENDING";
    public static final String REFUND_PROCESSED = "PROCESSED";
    public static final String REFUND_REJECTED = "REJECTED";

    public static final String USER_ACTIVE = "ACTIVE";
    public static final String USER_INACTIVE = "INACTIVE";
    public static final String USER_LOCKED = "LOCKED";

    private BookingStatus() {}
}
