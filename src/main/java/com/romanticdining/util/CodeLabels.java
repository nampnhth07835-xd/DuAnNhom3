package com.romanticdining.util;

import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

/**
 * Doi ma ky thuat (APPETIZER, ROSE_BOX, TABLE_READY...) sang nhan tieng Viet de hien cho nguoi dung.
 * Dung trong JSP: <%@ page import="com.romanticdining.util.CodeLabels" %> roi ${CodeLabels.of(x)}.
 * Ma chua co trong bang thi tra lai nguyen ma de khong mat thong tin.
 */
public final class CodeLabels {

    private static final Map<String, String> LABELS = new HashMap<>();

    static {
        // Nhom mon
        put("APPETIZER", "Khai vị");
        put("MAIN_COURSE", "Món chính");
        put("DESSERT", "Tráng miệng");
        put("DRINK", "Đồ uống");
        put("WINE", "Rượu vang");
        // Loai combo / loai banh
        put("ANNIVERSARY", "Kỷ niệm");
        put("BASIC", "Cơ bản");
        put("ITALIAN", "Ẩm thực Ý");
        put("PREMIUM", "Cao cấp");
        put("PROPOSAL", "Cầu hôn");
        put("SPECIAL", "Đặc biệt");
        put("BIRTHDAY", "Sinh nhật");
        put("VALENTINE", "Valentine");
        put("CUSTOM", "Thiết kế riêng");
        // Nhom hoa & qua
        put("CARD", "Thiệp");
        put("FLOWER_BOUQUET", "Bó hoa");
        put("GIFT_BOX", "Hộp quà");
        put("ROSE_BOX", "Hộp hoa hồng");
        // Goi chup anh / quay phim
        put("STAFF_TAKE_PHOTO", "Nhân viên hỗ trợ chụp ảnh");
        put("PRO_PHOTOGRAPHER", "Nhiếp ảnh gia chuyên nghiệp");
        put("PRO_VIDEOGRAPHER", "Quay phim chuyên nghiệp");
        put("PHOTOGRAPHER", "Nhiếp ảnh gia");
        // Nguon gui email bao cao
        put("SCHEDULED_AUTO", "Tự động theo lịch");
        put("MANUAL_ADMIN", "Quản trị viên gửi tay");
        put("MANUAL_BATCH", "Gửi hàng loạt");
        // Cac buoc tien do su kien
        put("BOOKING_CREATED", "Tạo đơn");
        put("BOOKING_MERGED", "Gộp bàn");
        put("BOOKING_SPLIT", "Tách bàn");
        put("DEPOSIT_PAID_CONFIRMED", "Đã nhận cọc");
        put("STAFF_ASSIGNED", "Đã phân công nhân sự");
        put("DECORATING", "Đang trang trí");
        put("SOUND_TESTED", "Đã thử âm thanh");
        put("CHECKLIST_DONE", "Xong danh sách chuẩn bị");
        put("TABLE_READY", "Bàn đã sẵn sàng");
        put("TABLE_MOVED", "Đổi bàn");
        put("TABLE_UNMERGED", "Bỏ gộp bàn");
        put("PROOF_UPLOADED", "Đã tải ảnh nghiệm thu");
        put("CAKE_ARRIVED", "Bánh đã tới");
        put("MENU_CONFIRMED", "Đã chốt thực đơn");
        put("MENU_EXTRA_ADDED", "Gọi thêm món");
        put("MENU_SERVED", "Đã lên món");
        put("DIETARY_UPDATED", "Cập nhật ăn kiêng");
        put("SERVICE_ADDED", "Thêm dịch vụ");
        put("ALL_SERVICES_DONE", "Xong mọi dịch vụ");
        put("COMPANION_JOIN", "Khách đi cùng vào bàn");
        put("COMPANION_NEW_TABLE", "Khách đi cùng mở bàn mới");
        put("RESCHEDULED", "Đổi lịch");
        put("CANCELLED", "Đã hủy");
        put("NO_SHOW", "Khách không đến");
        // Trang thai don (ghi kem tien to STATUS_ trong nhat ky)
        put("PENDING", "Chờ xác nhận");
        put("CONFIRMED", "Đã xác nhận");
        put("ARRIVED", "Đang phục vụ");
        put("STATUS_ARRIVED", "Khách đã đến");
        put("COMPLETED", "Hoàn tất");
    }

    private CodeLabels() {}

    private static void put(String code, String label) {
        LABELS.put(code, label);
    }

    // ---------- Nhat ky thao tac nhan su (staff_audit_logs) ----------
    private static final Map<String, String> AUDIT_ACTIONS = new HashMap<>();
    private static final Map<String, String> AUDIT_TABLES = new HashMap<>();

    static {
        String[][] actions = {
                {"LOGIN", "Đăng nhập"}, {"LOGOUT", "Đăng xuất"},
                {"CREATE", "Tạo mới"}, {"UPDATE", "Cập nhật"}, {"DELETE", "Xóa"},
                {"UPDATE_STATUS", "Đổi trạng thái"}, {"CREATE_PAYMENT", "Thu tiền"}, {"UPDATE_PAYMENT", "Sửa thanh toán"},
                {"COMPLETE_SERVICES", "Hoàn thành dịch vụ"}, {"ADD_SERVICE", "Thêm dịch vụ"},
                {"ADD_MENU_ITEM", "Gọi thêm món"}, {"REMOVE_MENU_ITEM", "Bỏ món"}, {"REPLACE_COMBO_ITEM", "Đổi món trong combo"},
                {"SYNC_ANALYTICS", "Đồng bộ thống kê"}, {"SEND_EMAIL_REPORT", "Gửi báo cáo email"},
                {"SAVE_SVG_FLOORPLAN", "Lưu sơ đồ bàn"}, {"COMPENSATE", "Bồi thường khiếu nại"},
                {"APPLY_COUPON", "Áp mã giảm giá"}, {"FINISH_CLEANING", "Dọn bàn xong"},
                {"UPDATE_PARAMETERS", "Đổi tham số hệ thống"}, {"ROLE_CHANGE", "Đổi phân quyền"},
                {"ASSIGN_ROLE", "Thêm vai trò"}, {"SPLIT_BOOKING", "Tách đơn"}, {"MERGE_BOOKING", "Gộp đơn"},
                {"UNMERGE_TABLE", "Bỏ ghép bàn"}, {"IMPORT_EXCEL", "Nhập Excel"},
                {"LOCK_ACCOUNT", "Khóa tài khoản"}, {"UNLOCK_ACCOUNT", "Mở khóa tài khoản"},
                {"COMPANION_NEW_TABLE", "Khách đi cùng ngồi bàn mới"}, {"COMPANION_JOIN", "Khách đi cùng ghép bàn"},
                {"CLEAR_PROMO", "Gỡ ưu đãi"}, {"EXPIRE_PROMOS", "Gỡ ưu đãi hết hạn"},
                {"ASSIGN_STAFF", "Phân công nhân viên"}, {"CANCEL_BOOKING", "Hủy đơn"},
                {"CHECKIN_CHANGE_TABLE", "Đổi bàn khi check-in"}, {"MOVE_SERVING_TABLE", "Chuyển bàn đang phục vụ"},
                {"UPDATE_REFUND", "Cập nhật hoàn tiền"}, {"RELEASE_HOLD", "Nhả bàn giữ chỗ"},
                {"ENABLE_CUSTOMER", "Mở tài khoản khách hàng"}
        };
        for (String[] a : actions) AUDIT_ACTIONS.put(a[0], a[1]);

        String[][] tables = {
                {"users", "Tài khoản"}, {"user_roles", "Phân quyền"}, {"bookings", "Đơn đặt bàn"},
                {"booking_payments", "Thanh toán"}, {"booking_refunds", "Hoàn tiền"},
                {"event_prep_checklists", "Việc chuẩn bị sự kiện"}, {"event_progress_logs", "Tiến độ sự kiện"},
                {"event_staff_assignments", "Phân công nhân viên"}, {"combo_details", "Món trong combo"},
                {"couple_combos", "Combo cặp đôi"}, {"menu_items", "Món ăn"},
                {"booking_menu_item_details", "Món gọi thêm"}, {"daily_restaurant_analytics", "Thống kê ngày"},
                {"tables", "Bàn"}, {"restaurant_areas", "Khu vực"}, {"restaurants", "Nhà hàng"},
                {"restaurant_media", "Ảnh nhà hàng"}, {"booking_surprise_executions", "Kịch bản bất ngờ"},
                {"coupons", "Mã giảm giá"}, {"booking_decor_requests", "Yêu cầu trang trí"},
                {"system_parameters", "Tham số hệ thống"}, {"time_slots", "Khung giờ"},
                {"slot_date_schedules", "Lịch khung giờ"}, {"table_availability_slots", "Giữ chỗ bàn"},
                {"complaint_compensations", "Bồi thường"}, {"customer_complaints", "Khiếu nại"},
                {"booking_cake_orders", "Đặt bánh"}, {"booking_gift_orders", "Đặt quà"},
                {"table_photos", "Ảnh bàn"}, {"waitlist_entries", "Hàng chờ"}
        };
        for (String[] t : tables) AUDIT_TABLES.put(t[0], t[1]);
    }

    /** Nhan tieng Viet cho ma hanh dong trong nhat ky (LOGIN, UPDATE_STATUS...). */
    public static String auditAction(String code) {
        if (code == null) return "";
        String label = AUDIT_ACTIONS.get(code.trim().toUpperCase(Locale.ROOT));
        return label != null ? label : code;
    }

    /** Nhan tieng Viet cho bang du lieu bi tac dong (bookings, users...). */
    public static String auditTable(String table) {
        if (table == null) return "";
        String label = AUDIT_TABLES.get(table.trim().toLowerCase(Locale.ROOT));
        return label != null ? label : table;
    }

    /** Nhom mau cho nhan hanh dong: dang nhap / xoa-khoa / thu tien / con lai. */
    public static String auditTone(String code) {
        if (code == null) return "badge-neutral";
        String c = code.trim().toUpperCase(Locale.ROOT);
        if (c.equals("LOGIN") || c.equals("LOGOUT")) return "badge-neutral";
        if (c.startsWith("DELETE") || c.startsWith("CANCEL") || c.startsWith("LOCK") || c.startsWith("REMOVE")) return "badge-danger";
        if (c.contains("PAYMENT") || c.contains("REFUND") || c.equals("COMPENSATE")) return "badge-success";
        if (c.contains("ROLE") || c.contains("ACCOUNT") || c.equals("ENABLE_CUSTOMER")) return "badge-gold";
        return "badge-primary";
    }

    /** Dinh dang thoi gian dd/MM/yyyy HH:mm cho JSP (LocalDateTime khong dung duoc fmt:formatDate). */
    public static String time(java.time.LocalDateTime t) {
        return t == null ? "" : t.format(java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm"));
    }

    public static String of(String code) {
        if (code == null) return "";
        String key = code.trim().toUpperCase(Locale.ROOT);
        if (key.isEmpty()) return "";
        String label = LABELS.get(key);
        if (label != null) return label;
        if (key.startsWith("STATUS_")) {
            label = LABELS.get(key.substring(7));
            if (label != null) return label;
        }
        return code;
    }
}
