package com.romanticdining.controller;

import com.google.gson.Gson;
import com.romanticdining.config.AppConfig;
import com.romanticdining.dao.TableOpsDAO;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.RestaurantArea;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * So do ban truc tiep theo tang cho check-in tai quay (Nhan vien) va Admin:
 * mau ban theo trang thai tai thoi diem chon (trong / cho coc / da dat / khach dang ngoi / bao tri),
 * bam ban de xem don, check-in, dat ban moi tai ban trong hoac mo chi tiet de gop / tach ban.
 */
@WebServlet(name = "FloorMapServlet", urlPatterns = {"/admin/floor-map", "/staff/floor-map"})
public class FloorMapServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(FloorMapServlet.class);
    private static final DateTimeFormatter HM = DateTimeFormatter.ofPattern("HH:mm");
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final TableOpsDAO tableOpsDAO = new TableOpsDAO();

    /** So do ban da duoc gop vao trang Check-in (quay le tan) -> giu URL cu va chuyen huong sang do. */
    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        boolean staffPortal = req.getServletPath().startsWith("/staff");
        String q = req.getQueryString();
        resp.sendRedirect(req.getContextPath() + (staffPortal ? "/staff/checkin" : "/admin/checkin") + (q != null ? "?" + q : ""));
    }

    /**
     * Nap du lieu so do ban (JSON + so ban trong / co khach / da dat / dang don) vao request cho trang Check-in.
     * JSON dung cho Luoi ban thong minh va Dong thoi gian (assets/js/floor-map.js).
     */
    public static void populateFloorMap(HttpServletRequest req, LocalDate date, LocalTime time) {
        RestaurantSpaceService spaceService = new RestaurantSpaceService();
        TableOpsDAO tableOpsDAO = new TableOpsDAO();
        com.romanticdining.dao.BookingDAO bookingDAO = new com.romanticdining.dao.BookingDAO();
        int restaurantId = AppConfig.getPrimaryRestaurantId();
        try {
            List<TimeSlot> slots = spaceService.getOpenTimeSlotsByRestaurantAndDate(restaurantId, date);
            TimeSlot slot = BookingService.resolveSlotForTime(slots, time);
            List<DiningTable> tables = spaceService.getLiveTableMap(restaurantId, date,
                    slot != null ? slot.getSlotId() : null, null, null, null, null, null);
            List<RestaurantArea> areas = spaceService.getAreasByRestaurant(restaurantId);
            List<Map<String, Object>> occupancy = tableOpsDAO.findDayOccupancy(restaurantId, date);
            boolean liveDay = date.equals(LocalDate.now());
            int bufferMin = com.romanticdining.dao.BookingDAO.bufferMinutes();
            // Quan mo qua dem: don cua ngay hom sau trong vong 24 gio toi (vd. 03:00 sang mai) cung phai thay de giu ban
            List<Map<String, Object>> nextDay = new ArrayList<>();
            for (Map<String, Object> o : tableOpsDAO.findDayOccupancy(restaurantId, date.plusDays(1))) {
                LocalTime s = (LocalTime) o.get("start");
                if (isWaiting(o) && s != null && s.isBefore(time)) nextDay.add(o);
            }
            // So ban gop (ban phu) cua moi don: de hien moc noi tren the ban chinh
            Map<Integer, String> tableNo = new LinkedHashMap<>();
            for (DiningTable t : tables) tableNo.put(t.getTableId(), t.getTableNumber());
            Map<Integer, List<String>> extraNumbers = new LinkedHashMap<>();
            Map<Integer, String> mainNumber = new LinkedHashMap<>();
            for (Map<String, Object> o : occupancy) {
                Integer bid = (Integer) o.get("bookingId");
                String no = tableNo.get((Integer) o.get("tableId"));
                if (Boolean.TRUE.equals(o.get("extra"))) extraNumbers.computeIfAbsent(bid, k -> new ArrayList<>()).add(no);
                else mainNumber.put(bid, no);
            }
            Map<Integer, Integer> pendingCache = new LinkedHashMap<>();
            int upcomingCount = 0;

            int free = 0, occupied = 0, booked = 0, pending = 0, cleaning = 0;
            List<Map<String, Object>> tableJson = new ArrayList<>();
            for (DiningTable t : tables) {
                Map<String, Object> m = FloorMapJson.table(t);
                m.put("posX", t.getPosX());
                m.put("posY", t.getPosY());

                // Don dang dung ban tai thoi diem chon + lich trong ngay cua ban
                Map<String, Object> current = null;
                List<Map<String, Object>> schedule = new ArrayList<>();
                for (Map<String, Object> o : occupancy) {
                    if (((Integer) o.get("tableId")) != t.getTableId()) continue;
                    Map<String, Object> view = toView(o, bufferMin, false);
                    schedule.add(view);
                    String st = String.valueOf(o.get("status"));
                    // Khach da check-in (ke ca vao som hon gio hen) ma chua tra ban: ban dang co khach, du qua gio ket thuc
                    boolean stillSeated = "ARRIVED".equalsIgnoreCase(st) && liveDay
                            && !Boolean.TRUE.equals(o.get("leftTable"));
                    if (!"COMPLETED".equalsIgnoreCase(st) && current == null && (covers(o, time) || stillSeated)) {
                        current = view;
                    }
                }
                // Don sap toi cua ban (chua den gio): trong ngay sau gio dang xem, roi toi sang hom sau trong 24 gio
                Map<String, Object> upcoming = null;
                LocalTime upStart = null;
                for (Map<String, Object> o : occupancy) {
                    if (((Integer) o.get("tableId")) != t.getTableId() || !isWaiting(o)) continue;
                    LocalTime s = (LocalTime) o.get("start");
                    if (s == null || !s.isAfter(time) || (current != null && o.get("bookingId").equals(current.get("bookingId")))) continue;
                    if (upStart == null || s.isBefore(upStart)) { upStart = s; upcoming = toView(o, bufferMin, false); }
                }
                for (Map<String, Object> o : nextDay) {
                    if (((Integer) o.get("tableId")) != t.getTableId()) continue;
                    Map<String, Object> view = toView(o, bufferMin, true);
                    schedule.add(view);
                    if (upcoming == null) {
                        LocalTime s = (LocalTime) o.get("start");
                        if (upStart == null || s.isBefore(upStart)) { upStart = s; upcoming = view; }
                    }
                }
                // Don ke tiep bat dau trong vong 1 luot ngoi mac dinh + don ban: ban da giu, khong con trong cho khach moi
                boolean heldSoon = false;
                if (upcoming != null) {
                    upcomingCount++;
                    boolean tomorrow = Boolean.TRUE.equals(upcoming.get("nextDay"));
                    int until = upStart.toSecondOfDay() / 60 - time.toSecondOfDay() / 60 + (tomorrow ? 1440 : 0);
                    heldSoon = until >= 0 && until < BookingService.defaultStayHours() * 60 + bufferMin;
                    m.put("upcoming", upcoming);
                    m.put("upcomingLabel", "Đặt " + upStart.format(HM) + (tomorrow ? " mai" : ""));
                }
                if (current != null) {
                    Integer bid = (Integer) current.get("bookingId");
                    current.put("extraTableNumbers", extraNumbers.getOrDefault(bid, List.of()));
                    current.put("mainTableNumber", mainNumber.get(bid));
                    if ("ARRIVED".equalsIgnoreCase(String.valueOf(current.get("status")))) {
                        Integer cnt = pendingCache.get(bid);
                        if (cnt == null) {
                            cnt = bookingDAO.countIncompleteChecklist(bid, false);
                            pendingCache.put(bid, cnt);
                        }
                        current.put("pendingServicesCount", cnt);
                        m.put("pendingServicesCount", cnt);
                        m.put("checkedInAtMs", current.get("checkedInAt"));
                    }
                    m.put("extraTableNumbers", current.get("extraTableNumbers"));
                }
                String mapStatus;
                boolean seated = current != null && "ARRIVED".equalsIgnoreCase(String.valueOf(current.get("status")));
                if (!"AVAILABLE".equalsIgnoreCase(t.getStatus())) {
                    mapStatus = "BLOCKED";
                } else if (current != null) {
                    String st = String.valueOf(current.get("status"));
                    mapStatus = "ARRIVED".equalsIgnoreCase(st) ? "OCCUPIED" : ("PENDING".equalsIgnoreCase(st) ? "PENDING" : "BOOKED");
                } else if (liveDay && t.isCleaning() && !seated) {
                    mapStatus = "CLEANING";
                } else if (heldSoon) {
                    mapStatus = "PENDING".equalsIgnoreCase(String.valueOf(upcoming.get("status"))) ? "PENDING" : "BOOKED";
                } else if ("HOLD_TEMPORARY".equalsIgnoreCase(t.getCurrentSlotStatus())) {
                    mapStatus = "HOLD";
                } else if ("BLOCKED".equalsIgnoreCase(t.getCurrentSlotStatus())) {
                    mapStatus = "BLOCKED";
                } else {
                    mapStatus = "AVAILABLE";
                }
                switch (mapStatus) {
                    case "AVAILABLE" -> free++;
                    case "OCCUPIED" -> occupied++;
                    case "BOOKED" -> booked++;
                    case "PENDING" -> pending++;
                    case "CLEANING" -> cleaning++;
                    default -> { }
                }
                m.put("mapStatus", mapStatus);
                m.put("booking", current != null ? current : (heldSoon && !"CLEANING".equals(mapStatus) ? upcoming : null));
                m.put("schedule", schedule);
                tableJson.add(m);
            }

            int[] oc = FloorMapJson.openCloseMinutes(slots);
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("areas", FloorMapJson.areas(areas));
            data.put("tables", tableJson);
            data.put("openTime", FloorMapJson.hm(oc[0]));
            data.put("closeTime", FloorMapJson.hm(oc[1]));
            data.put("openMin", oc[0]);
            data.put("closeMin", oc[1]);
            data.put("bufferMinutes", bufferMin);
            data.put("freeStayHours", BookingService.freeStayHours());
            data.put("mapDate", date.toString());
            data.put("mapTime", time.format(HM));
            data.put("isToday", liveDay);
            // </script> trong ten khach khong duoc dong the script
            req.setAttribute("floorMapJson", new Gson().toJson(data).replace("</", "<\\/"));
            req.setAttribute("slotName", slot != null ? slot.getSlotName() : null);
            req.setAttribute("countFree", free);
            req.setAttribute("countOccupied", occupied);
            req.setAttribute("countBooked", booked);
            req.setAttribute("countPending", pending);
            req.setAttribute("countCleaning", cleaning);
            req.setAttribute("countTables", tables.size());
            req.setAttribute("countUpcoming", upcomingCount);
        } catch (Exception ex) {
            LOGGER.error("Floor map load error", ex);
            FlashMessageUtil.setError(req, "Không tải được sơ đồ bàn.");
            req.setAttribute("floorMapJson", "{\"areas\":[],\"tables\":[],\"openTime\":\"10:00\",\"closeTime\":\"23:00\",\"openMin\":600,\"closeMin\":1380,\"bufferMinutes\":15,\"freeStayHours\":2}");
        }

        req.setAttribute("mapDate", date.toString());
        req.setAttribute("mapTime", time.format(HM));
        req.setAttribute("isToday", date.equals(LocalDate.now()));
    }

    /** Don dang cho khach den (chua check-in, chua huy / hoan tat). */
    private static boolean isWaiting(Map<String, Object> o) {
        String st = String.valueOf(o.get("status"));
        return "PENDING".equalsIgnoreCase(st) || "CONFIRMED".equalsIgnoreCase(st);
    }

    private static boolean covers(Map<String, Object> o, LocalTime time) {
        LocalTime start = (LocalTime) o.get("start");
        LocalTime end = (LocalTime) o.get("end");
        if (start == null || time == null) return false;
        // Tinh bang so phut trong ngay (0..1440) de khong bi wrap-around qua nua dem:
        // don 00:10 -> moc den som = -20 phut; don 23:00-01:00 -> ket thuc = 1500 phut.
        int startMin = start.getHour() * 60 + start.getMinute();
        int endMin;
        if (end == null || end.equals(start)) {
            endMin = startMin + 120;
        } else {
            endMin = end.getHour() * 60 + end.getMinute();
            if (endMin < startMin) endMin += 24 * 60; // chay qua nua dem
        }
        int t = time.getHour() * 60 + time.getMinute();
        // Cho khach den som 30 phut van tinh la ban da dat
        return t >= startMin - 30 && t < endMin;
    }

    private static Map<String, Object> toView(Map<String, Object> o, int bufferMin, boolean nextDay) {
        Map<String, Object> v = new LinkedHashMap<>();
        v.put("bookingId", o.get("bookingId"));
        v.put("bookingCode", o.get("bookingCode"));
        v.put("bookerName", o.get("bookerName"));
        v.put("bookerPhone", o.get("bookerPhone"));
        v.put("guestCount", o.get("guestCount"));
        v.put("status", o.get("status"));
        v.put("channel", o.get("channel"));
        v.put("awaitingDeposit", o.get("awaitingDeposit"));
        v.put("extra", o.get("extra"));
        v.put("hasDecor", o.get("hasDecor"));
        v.put("checkedInAt", o.get("checkedInAt")); // epoch ms: dem thoi gian khach dang dung bua
        v.put("checkedInAtMs", o.get("checkedInAt"));
        v.put("linkLabel", o.get("linkLabel")); // moc noi ban tach / khach den them
        v.put("leftTable", o.get("leftTable")); // het gio, da giai phong ban, cho thu tien
        LocalTime s = (LocalTime) o.get("start");
        LocalTime e = (LocalTime) o.get("end");
        v.put("time", (s != null ? s.format(HM) : "?") + (e != null ? " - " + e.format(HM) : ""));
        // Toa do tren dong thoi gian (phut tinh tu 00:00 cua ngay dang xem; don hom sau +1440)
        if (s != null) {
            int sm = s.getHour() * 60 + s.getMinute();
            int em = e != null ? e.getHour() * 60 + e.getMinute() : sm + 120;
            if (em <= sm) em += 1440;
            int shift = nextDay ? 1440 : 0;
            v.put("startMin", sm + shift);
            v.put("endMin", em + shift);
        }
        v.put("bufferMin", bufferMin);
        if (nextDay) v.put("nextDay", true);
        v.put("total", o.get("total") != null ? ((BigDecimal) o.get("total")).longValue() : 0);
        v.put("remaining", o.get("remaining") != null ? ((BigDecimal) o.get("remaining")).longValue() : 0);
        return v;
    }
}
