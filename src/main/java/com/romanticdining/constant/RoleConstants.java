package com.romanticdining.constant;

import java.util.Set;

/**
 * Hệ thống phân quyền 3 vai trò chuẩn: ADMIN (Quản lý), STAFF (Nhân viên), CUSTOMER (Khách hàng).
 */
public final class RoleConstants {
    public static final String ADMIN = "ADMIN";
    public static final String STAFF = "STAFF";
    public static final String CUSTOMER = "CUSTOMER";

    public static final Set<String> ALL_STAFF_ROLES = Set.of(ADMIN, STAFF);
    public static final Set<String> ADMIN_ONLY = Set.of(ADMIN);
    public static final Set<String> STAFF_PORTAL_ROLES = Set.of(ADMIN, STAFF);

    // Giữ các hằng số tập quyền trỏ về ADMIN_ONLY để phân tách rạch ròi trang Quản lý (/admin/*) và trang Nhân viên (/staff/*)
    public static final Set<String> BOOKING_OPERATIONS_ROLES = ADMIN_ONLY;
    public static final Set<String> SPACE_MANAGE_ROLES = ADMIN_ONLY;
    public static final Set<String> DECOR_MANAGE_ROLES = ADMIN_ONLY;
    public static final Set<String> CAKE_GIFT_MANAGE_ROLES = ADMIN_ONLY;
    public static final Set<String> MENU_MANAGE_ROLES = ADMIN_ONLY;
    public static final Set<String> FINANCE_MANAGE_ROLES = ADMIN_ONLY;
    public static final Set<String> ANALYTICS_ROLES = ADMIN_ONLY;
    public static final Set<String> REVIEW_COMPLAINT_ROLES = ADMIN_ONLY;

    private RoleConstants() {}
}
