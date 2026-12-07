package com.romanticdining.controller;

import com.google.gson.Gson;
import com.romanticdining.config.AppConfig;
import com.romanticdining.dao.TableOpsDAO;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.FloorPlanWall;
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
     * Nap du lieu so do ban (JSON + so ban trong / co khach / da dat) vao request cho trang Check-in.
     */
    public static void populateFloorMap(HttpServletRequest req, LocalDate date, LocalTime time) {
        RestaurantSpaceService spaceService = new RestaurantSpaceService();
        TableOpsDAO tableOpsDAO = new TableOpsDAO();
        int restaurantId = AppConfig.getPrimaryRestaurantId();
        try {
            List<TimeSlot> slots = spaceService.getOpenTimeSlotsByRestaurantAndDate(restaurantId, date);
            TimeSlot slot = BookingService.resolveSlotForTime(slots, time);
            List<DiningTable> tables = spaceService.getLiveTableMap(restaurantId, date,
                    slot != null ? slot.getSlotId() : null, null, null, null, null, null);
            List<RestaurantArea> areas = spaceService.getAreasByRestaurant(restaurantId);
            List<FloorPlanWall> walls = spaceService.getFloorPlanWalls(restaurantId);
            List<Map<String, Object>> occupancy = tableOpsDAO.findDayOccupancy(restaurantId, date);
            boolean liveDay = date.equals(LocalDate.now());
            // Quan mo qua dem: don cua ngay hom sau trong vong 24 gio toi (vd. 03:00 sang mai) cung phai thay de giu ban
            List<Map<String, Object>> nextDay = new ArrayList<>();
            for (Map<String, Object> o : tableOpsDAO.findDayOccupancy(restaurantId, date.plusDays(1))) {
                LocalTime s = (LocalTime) o.get("start");
                if (isWaiting(o) && s != null && s.isBefore(time)) nextDay.add(o);
            }
            int upcomingCount = 0;

            int free = 0, occupied = 0, booked = 0, pending = 0;
            List<Map<String, Object>> tableJson = new ArrayList<>();
            for (DiningTable t : tables) {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("tableId", t.getTableId());
                m.put("tableNumber", t.getTableNumber());
                m.put("capacity", t.getCapacity());
                m.put("tableType", t.getTableType());
                m.put("tableTypeLabel", t.getTableTypeLabel());
                m.put("floorNumber", t.getFloorNumber());
                m.put("floorName", t.getFloorName());
                m.put("areaName", t.getAreaName());
                m.put("surcharge", t.getSurcharge());
                m.put("posX", t.getPosX());
                m.put("posY", t.getPosY());
                m.put("width", t.getWidth());
                m.put("height", t.getHeight());
                m.put("rotation", t.getRotation());
                m.put("shapeType", t.getShapeType());

                // Don dang dung ban tai thoi diem chon + lich trong ngay cua ban
                Map<String, Object> current = null;
                List<Map<String, Object>> schedule = new ArrayList<>();
                for (Map<String, Object> o : occupancy) {
                    if (((Integer) o.get("tableId")) != t.getTableId()) continue;
                    Map<String, Object> view = toView(o);
                    schedule.add(view);
                    String st = String.valueOf(o.get("status"));
                    // Khach da check-in ma chua thanh toan / hoan tat thi ban van dang co khach, du qua gio ket thuc
                    boolean stillSeated = "ARRIVED".equalsIgnoreCase(st) && liveDay && o.get("start") != null
                            && !time.isBefore(((LocalTime) o.get("start")).minusMinutes(30));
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
                    if (upStart == null || s.isBefore(upStart)) { upStart = s; upcoming = toView(o); }
                }
                for (Map<String, Object> o : nextDay) {
                    if (((Integer) o.get("tableId")) != t.getTableId()) continue;
                    Map<String, Object> view = toView(o);
                    view.put("nextDay", true);
                    schedule.add(view);
                    if (upcoming == null) {
                        LocalTime s = (LocalTime) o.get("start");
                        if (upStart == null || s.isBefore(upStart)) { upStart = s; upcoming = view; }
                    }
                }
                if (upcoming != null) {
                    upcomingCount++;
                    boolean tomorrow = Boolean.TRUE.equals(upcoming.get("nextDay"));
                    m.put("upcoming", upcoming);
                    m.put("upcomingLabel", "Đặt " + upStart.format(HM) + (tomorrow ? " mai" : ""));
                }
                String mapStatus;
                if (!"AVAILABLE".equalsIgnoreCase(t.getStatus())) {
                    mapStatus = "BLOCKED";
                } else if (current != null) {
                    String st = String.valueOf(current.get("status"));
                    mapStatus = "ARRIVED".equalsIgnoreCase(st) ? "OCCUPIED" : ("PENDING".equalsIgnoreCase(st) ? "PENDING" : "BOOKED");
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
                    default -> { }
                }
                m.put("mapStatus", mapStatus);
                m.put("booking", current);
                m.put("schedule", schedule);
                tableJson.add(m);
            }

            List<Map<String, Object>> areaJson = new ArrayList<>();
            for (RestaurantArea a : areas) {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("areaName", a.getAreaName());
                m.put("posX", a.getPosX());
                m.put("posY", a.getPosY());
                m.put("width", a.getWidth());
                m.put("height", a.getHeight());
                m.put("colorTheme", a.getColorTheme());
                m.put("floorNumber", a.getFloorNumber());
                m.put("floorName", a.getFloorName());
                areaJson.add(m);
            }
            List<Map<String, Object>> wallJson = new ArrayList<>();
            for (FloorPlanWall w : walls) {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("label", w.getLabel());
                m.put("wallType", w.getWallType());
                m.put("posX", w.getPosX());
                m.put("posY", w.getPosY());
                m.put("width", w.getWidth());
                m.put("height", w.getHeight());
                m.put("rotation", w.getRotation());
                m.put("color", w.getColor());
                m.put("floorNumber", w.getFloorNumber());
                wallJson.add(m);
            }

            Map<String, Object> data = new LinkedHashMap<>();
            data.put("boundary", TableAvailabilityApiServlet.parseBoundary(spaceService.getRestaurantFloorShape(restaurantId)[1]));
            data.put("areas", areaJson);
            data.put("walls", wallJson);
            data.put("tables", tableJson);
            // </script> trong ten khach khong duoc dong the script
            req.setAttribute("floorMapJson", new Gson().toJson(data).replace("</", "<\\/"));
            req.setAttribute("slotName", slot != null ? slot.getSlotName() : null);
            req.setAttribute("countFree", free);
            req.setAttribute("countOccupied", occupied);
            req.setAttribute("countBooked", booked);
            req.setAttribute("countPending", pending);
            req.setAttribute("countTables", tables.size());
            req.setAttribute("countUpcoming", upcomingCount);
        } catch (Exception ex) {
            LOGGER.error("Floor map load error", ex);
            FlashMessageUtil.setError(req, "Không tải được sơ đồ bàn.");
            req.setAttribute("floorMapJson", "{\"areas\":[],\"walls\":[],\"tables\":[]}");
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

    private static Map<String, Object> toView(Map<String, Object> o) {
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
        LocalTime s = (LocalTime) o.get("start");
        LocalTime e = (LocalTime) o.get("end");
        v.put("time", (s != null ? s.format(HM) : "?") + (e != null ? " - " + e.format(HM) : ""));
        v.put("total", o.get("total") != null ? ((BigDecimal) o.get("total")).longValue() : 0);
        v.put("remaining", o.get("remaining") != null ? ((BigDecimal) o.get("remaining")).longValue() : 0);
        return v;
    }
}
