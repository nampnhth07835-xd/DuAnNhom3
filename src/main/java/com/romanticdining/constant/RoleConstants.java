package com.romanticdining.constant;

import java.util.Set;

public final class RoleConstants {
    public static final String ADMIN = "ADMIN";
    public static final String RECEPTIONIST = "RECEPTIONIST";
    public static final String SERVICE_STAFF = "SERVICE_STAFF";
    public static final String DECOR_STAFF = "DECOR_STAFF";
    public static final String CHEF = "CHEF";
    public static final String CASHIER = "CASHIER";
    public static final String EVENT_COORDINATOR = "EVENT_COORDINATOR";
    public static final String CUSTOMER = "CUSTOMER";

    public static final Set<String> ALL_STAFF_ROLES = Set.of(
            ADMIN, RECEPTIONIST, SERVICE_STAFF, DECOR_STAFF, CHEF, CASHIER, EVENT_COORDINATOR
    );
    public static final Set<String> ADMIN_ONLY = Set.of(ADMIN);
    public static final Set<String> BOOKING_OPERATIONS_ROLES = Set.of(ADMIN, RECEPTIONIST, EVENT_COORDINATOR, CASHIER);
    public static final Set<String> SPACE_MANAGE_ROLES = Set.of(ADMIN, RECEPTIONIST, EVENT_COORDINATOR);
    public static final Set<String> DECOR_MANAGE_ROLES = Set.of(ADMIN, DECOR_STAFF, EVENT_COORDINATOR);
    public static final Set<String> CAKE_GIFT_MANAGE_ROLES = Set.of(ADMIN, DECOR_STAFF, RECEPTIONIST, EVENT_COORDINATOR);
    public static final Set<String> MENU_MANAGE_ROLES = Set.of(ADMIN, CHEF, EVENT_COORDINATOR);
    public static final Set<String> FINANCE_MANAGE_ROLES = Set.of(ADMIN, CASHIER, RECEPTIONIST);
    public static final Set<String> ANALYTICS_ROLES = Set.of(ADMIN, EVENT_COORDINATOR, CASHIER);
    public static final Set<String> REVIEW_COMPLAINT_ROLES = Set.of(ADMIN, RECEPTIONIST, EVENT_COORDINATOR);

    private RoleConstants() {}
}
