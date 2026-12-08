package com.romanticdining.controller;

import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.RestaurantArea;
import com.romanticdining.entity.TimeSlot;

import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Du lieu JSON chung cho Quan ly khong gian (luoi ban / dong thoi gian / the ban cho khach):
 * dung o quay Check-in (FloorMapServlet), API ban trong (TableAvailabilityApiServlet) va trang nha hang.
 */
public final class FloorMapJson {

    private static final DateTimeFormatter HM = DateTimeFormatter.ofPattern("HH:mm");

    private FloorMapJson() {}

    public static Long epochMs(LocalDateTime t) {
        return t == null ? null : t.atZone(ZoneId.systemDefault()).toInstant().toEpochMilli();
    }

    /** Thong tin co dinh cua 1 ban (khong gom trang thai theo gio). */
    public static Map<String, Object> table(DiningTable t) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("tableId", t.getTableId());
        m.put("areaId", t.getAreaId());
        m.put("tableNumber", t.getTableNumber());
        m.put("capacity", t.getCapacity());
        m.put("tableType", t.getTableType());
        m.put("tableTypeLabel", t.getTableTypeLabel());
        m.put("floorNumber", t.getFloorNumber());
        m.put("floorName", t.getFloorName());
        m.put("areaName", t.getAreaName());
        m.put("privacyLevel", t.getPrivacyLevel());
        m.put("surcharge", t.getSurcharge());
        m.put("status", t.getStatus());
        m.put("currentSlotStatus", t.getCurrentSlotStatus());
        m.put("holdExpiresAt", t.getHoldExpiresAt() != null ? t.getHoldExpiresAt().format(HM) : null);
        m.put("primaryPhotoUrl", t.getPrimaryPhotoUrl());
        m.put("viewDescription", t.getViewDescription());
        m.put("isWindowSide", t.isWindowSide());
        m.put("hasCityView", t.isHasCityView());
        m.put("hasCurtainDivider", t.isHasCurtainDivider());
        m.put("isQuietZone", t.isQuietZone());
        // Ten cu (trang dat ban cu doc cac khoa nay)
        m.put("windowSide", t.isWindowSide());
        m.put("quietZone", t.isQuietZone());
        m.put("cleaningUntilMs", t.isCleaning() ? epochMs(t.getCleaningUntil()) : null);
        return m;
    }

    public static Map<String, Object> area(RestaurantArea a) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("areaId", a.getAreaId());
        m.put("areaName", a.getAreaName());
        m.put("privacyLevel", a.getPrivacyLevel());
        m.put("privacyLabel", a.getPrivacyLabel());
        m.put("description", a.getDescription());
        m.put("coverImageUrl", a.getCoverImageUrl());
        m.put("floorNumber", a.getFloorNumber());
        m.put("floorName", a.getFloorName() != null && !a.getFloorName().isBlank() ? a.getFloorName() : "Tầng " + a.getFloorNumber());
        m.put("tableCount", a.getTableCount());
        return m;
    }

    public static List<Map<String, Object>> tables(List<DiningTable> list) {
        List<Map<String, Object>> out = new ArrayList<>();
        if (list != null) for (DiningTable t : list) out.add(table(t));
        return out;
    }

    public static List<Map<String, Object>> areas(List<RestaurantArea> list) {
        List<Map<String, Object>> out = new ArrayList<>();
        if (list != null) for (RestaurantArea a : list) out.add(area(a));
        return out;
    }

    public static String privacyLabel(String level) {
        if (level == null) return "Tiêu chuẩn";
        return switch (level.toUpperCase()) {
            case "HIGH" -> "Riêng tư cao";
            case "EXCLUSIVE_PRIVATE" -> "Phòng riêng";
            default -> "Tiêu chuẩn";
        };
    }

    /** Gio mo / dong cua trong ngay tu cac ca phuc vu (dong cua qua dem -> phut > 1440). Mac dinh 10:00 - 23:00. */
    public static int[] openCloseMinutes(List<TimeSlot> slots) {
        int open = Integer.MAX_VALUE, close = Integer.MIN_VALUE;
        if (slots != null) {
            for (TimeSlot s : slots) {
                LocalTime st = s.getStartTime(), en = s.getEndTime();
                if (st == null) continue;
                int a = st.getHour() * 60 + st.getMinute();
                int b = en != null ? en.getHour() * 60 + en.getMinute() : a + 120;
                if (b <= a) b += 1440;
                open = Math.min(open, a);
                close = Math.max(close, b);
            }
        }
        if (open == Integer.MAX_VALUE) return new int[]{600, 1380};
        return new int[]{open, close};
    }

    public static String hm(int minutes) {
        int m = ((minutes % 1440) + 1440) % 1440;
        return String.format("%02d:%02d", m / 60, m % 60);
    }
}
