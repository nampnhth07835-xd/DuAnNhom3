package com.romanticdining.util;

import com.romanticdining.entity.BookingDraft;
import com.romanticdining.service.BusinessException;

import java.math.BigDecimal;
import java.time.LocalTime;

/**
 * Khung gio khach ngoi tai ban (gio den -> gio den + so gio dung bua).
 * Dung de gioi han gio mang banh, gio trao hoa/qua, gio phat nhac/video... nam trong thoi gian khach con o ban.
 * Ho tro ca khung gio qua nua dem (VD 22:00 -> 01:00).
 */
public final class StayWindow {

    private StayWindow() {}

    /** Gio ket thuc du kien = gio den + so gio dung bua (mac dinh theo tham so default_stay_hours). */
    public static LocalTime end(LocalTime start, BigDecimal hours) {
        if (start == null) return null;
        BigDecimal h = hours != null && hours.signum() > 0
                ? hours : BigDecimal.valueOf(com.romanticdining.service.BookingService.defaultStayHours());
        return start.plusMinutes(h.multiply(BigDecimal.valueOf(60)).longValue());
    }

    /** t nam trong [start, end] (tinh ca truong hop qua nua dem). */
    public static boolean contains(LocalTime start, LocalTime end, LocalTime t) {
        if (t == null || start == null || end == null) return true;
        if (!end.isBefore(start)) return !t.isBefore(start) && !t.isAfter(end);
        return !t.isBefore(start) || !t.isAfter(end);
    }

    public static String hm(LocalTime t) { return t == null ? "--:--" : t.toString().substring(0, 5); }

    /** Bao loi neu gio t nam ngoai khung gio khach ngoi; bo qua khi chua chon gio den. */
    public static void require(LocalTime t, LocalTime start, LocalTime end, String label) {
        if (t == null || start == null || end == null) return;
        if (!contains(start, end, t)) {
            throw new BusinessException(label + " (" + hm(t) + ") phải nằm trong thời gian bạn ngồi tại bàn: "
                    + hm(start) + " – " + hm(end) + ".");
        }
    }

    public static void require(BookingDraft draft, LocalTime t, String label) {
        if (draft == null) return;
        require(t, draft.getArrivalTime(), end(draft.getArrivalTime(), draft.getDurationHours()), label);
    }

    /** Dua khung gio ngoi (stayStart / stayEnd dang HH:mm) cho JSP gan min/max vao o chon gio. */
    public static void exposeTo(jakarta.servlet.http.HttpServletRequest req, BookingDraft draft) {
        if (req == null || draft == null || draft.getArrivalTime() == null) return;
        req.setAttribute("stayStart", hm(draft.getArrivalTime()));
        req.setAttribute("stayEnd", hm(end(draft.getArrivalTime(), draft.getDurationHours())));
    }

    /** Kiem tra tat ca cac gio dich vu trong don nhap (goi truoc khi tao don). */
    public static void requireAll(BookingDraft draft) {
        if (draft == null || draft.getArrivalTime() == null) return;
        require(draft, draft.getSetupDeadlineTime(), "Giờ hoàn tất trang trí");
        if (draft.hasCakeSelection()) require(draft, draft.getCakeServingTime(), "Thời gian dự kiến phục vụ bánh");
        if (draft.hasCakeSelection()) require(draft, draft.getCakeSurpriseServingTime(), "Giờ mang bánh bất ngờ");
        if (draft.hasGiftSelection()) require(draft, draft.getGiftDeliveryTimeSpot(), "Giờ trao hoa / quà");
        require(draft, draft.getPlayTimeSpot(), "Giờ phát nhạc / video");
    }
}
