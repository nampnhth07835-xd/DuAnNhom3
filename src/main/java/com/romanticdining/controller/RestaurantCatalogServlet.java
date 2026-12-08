package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantFilterCriteria;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;

/**
 * Customer Restaurant Discovery, Multi-Criteria Filter & Interactive Table Floor Plan Controller:
 *   - GET /restaurants         (search, filter by privacy, private room, balcony, table count, price, cuisine, sort)
 *   - GET /restaurants/detail  (media, areas, live table map by date+slot, policies, service fees, menu, combos, reviews)
 */
@WebServlet(name = "RestaurantCatalogServlet", urlPatterns = {"/restaurants", "/restaurants/detail"})
public class RestaurantCatalogServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(RestaurantCatalogServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("activeNav", "restaurants");
        Integer currentUserId = resolveUserId(req);

        handleDetail(req, resp, currentUserId);
    }

    private void handleList(HttpServletRequest req, HttpServletResponse resp, Integer currentUserId)
            throws ServletException, IOException {
        RestaurantFilterCriteria criteria = new RestaurantFilterCriteria();
        criteria.setKeyword(ValidationUtil.trimOrNull(req.getParameter("keyword")));
        criteria.setDistrict(ValidationUtil.trimOrNull(req.getParameter("district")));
        criteria.setCuisineType(ValidationUtil.trimOrNull(req.getParameter("cuisine")));
        criteria.setPrivacyLevel(ValidationUtil.trimOrNull(req.getParameter("privacy")));
        criteria.setPrivateRoomOnly("1".equals(req.getParameter("privateRoom")) || "true".equalsIgnoreCase(req.getParameter("privateRoom")));
        criteria.setBalconyOnly("1".equals(req.getParameter("balcony")) || "true".equalsIgnoreCase(req.getParameter("balcony")));
        criteria.setWindowSideOnly("1".equals(req.getParameter("windowSide")));
        criteria.setCityViewOnly("1".equals(req.getParameter("cityView")));
        criteria.setCurtainDividerOnly("1".equals(req.getParameter("curtain")));
        criteria.setMinTables(ValidationUtil.parseIntOrNull(req.getParameter("minTables")));
        criteria.setMaxTables(ValidationUtil.parseIntOrNull(req.getParameter("maxTables")));
        criteria.setMinPrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("minPrice")));
        criteria.setMaxPrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("maxPrice")));
        criteria.setSortBy(ValidationUtil.isBlank(req.getParameter("sortBy")) ? "rating_desc" : req.getParameter("sortBy"));

        try {
            req.setAttribute("restaurants", spaceService.searchRestaurants(criteria, currentUserId, true));
            req.setAttribute("cuisines", spaceService.getDistinctCuisines());
            req.setAttribute("districts", spaceService.getDistinctDistricts());
        } catch (SQLException ex) {
            LOGGER.error("Error searching restaurants", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách nhà hàng từ cơ sở dữ liệu.");
        }

        req.setAttribute("criteria", criteria);
        req.setAttribute("pageTitle", "Không gian nhà hàng & lọc bàn hẹn hò | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/restaurants/list.jsp").forward(req, resp);
    }

    private void handleDetail(HttpServletRequest req, HttpServletResponse resp, Integer currentUserId)
            throws ServletException, IOException {
        int restaurantId = AppConfig.getPrimaryRestaurantId();

        LocalDate today = LocalDate.now();
        LocalDate maxDate = today.plusDays(com.romanticdining.service.BookingService.maxAdvanceDays());
        LocalDate selectedDate = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));
        if (selectedDate == null || selectedDate.isBefore(today)) {
            selectedDate = today;
        } else if (selectedDate.isAfter(maxDate)) {
            selectedDate = maxDate;
        }
        req.setAttribute("todayDate", today);
        req.setAttribute("maxDate", maxDate);
        Integer selectedSlotId = ValidationUtil.parseIntOrNull(req.getParameter("slotId"));
        Integer areaIdFilter = ValidationUtil.parseIntOrNull(req.getParameter("areaId"));
        String searchQuery = ValidationUtil.trimOrNull(req.getParameter("q"));
        Boolean windowOnly = "1".equals(req.getParameter("windowSide")) ? Boolean.TRUE : null;
        Boolean cityViewOnly = "1".equals(req.getParameter("cityView")) ? Boolean.TRUE : null;
        Boolean curtainOnly = "1".equals(req.getParameter("curtain")) ? Boolean.TRUE : null;
        Boolean quietOnly = "1".equals(req.getParameter("quiet")) ? Boolean.TRUE : null;

        try {
            Restaurant restaurant = spaceService.getRestaurantById(restaurantId, currentUserId);
            List<TimeSlot> timeSlots = spaceService.getOpenTimeSlotsByRestaurantAndDate(restaurantId, selectedDate);
            if (selectedSlotId == null && !timeSlots.isEmpty()) {
                selectedSlotId = timeSlots.get(0).getSlotId();
            }

            List<com.romanticdining.entity.RestaurantArea> allAreas = spaceService.getAreasByRestaurant(restaurantId);
            List<com.romanticdining.entity.RestaurantArea> displayedAreas = new java.util.ArrayList<>();
            java.util.Set<Integer> allowedAreaIds = new java.util.HashSet<>();
            if (areaIdFilter != null) {
                com.romanticdining.entity.RestaurantArea targetArea = null;
                for (var a : allAreas) {
                    if (a.getAreaId() == areaIdFilter) {
                        targetArea = a;
                        break;
                    }
                }
                for (var a : allAreas) {
                    boolean isTarget = (a.getAreaId() == areaIdFilter);
                    boolean isNestedInside = false;
                    if (targetArea != null && !isTarget) {
                        int cx = a.getPosX() + a.getWidth() / 2;
                        int cy = a.getPosY() + a.getHeight() / 2;
                        isNestedInside = cx >= targetArea.getPosX() && cx <= targetArea.getPosX() + targetArea.getWidth()
                                && cy >= targetArea.getPosY() && cy <= targetArea.getPosY() + targetArea.getHeight();
                    }
                    if (isTarget || isNestedInside) {
                        displayedAreas.add(a);
                        allowedAreaIds.add(a.getAreaId());
                    }
                }
            } else {
                displayedAreas.addAll(allAreas);
            }

            List<DiningTable> tables = spaceService.getLiveTableMap(
                    restaurantId, selectedDate, selectedSlotId, null,
                    windowOnly, cityViewOnly, curtainOnly, quietOnly);
            if (areaIdFilter != null) {
                tables.removeIf(t -> !allowedAreaIds.contains(t.getAreaId()));
            }
            if (searchQuery != null) {
                String kw = searchQuery.toLowerCase();
                List<DiningTable> matchedTables = new java.util.ArrayList<>();
                for (DiningTable t : tables) {
                    String num = t.getTableNumber() != null ? t.getTableNumber().toLowerCase() : "";
                    String desc = t.getViewDescription() != null ? t.getViewDescription().toLowerCase() : "";
                    if (num.contains(kw) || desc.contains(kw)) {
                        matchedTables.add(t);
                    }
                }
                if (!matchedTables.isEmpty()) {
                    tables = matchedTables;
                    java.util.Set<Integer> areaIds = new java.util.HashSet<>();
                    for (DiningTable t : matchedTables) areaIds.add(t.getAreaId());
                    displayedAreas.removeIf(a -> !areaIds.contains(a.getAreaId()));
                } else {
                    List<com.romanticdining.entity.RestaurantArea> matchedAreas = new java.util.ArrayList<>();
                    java.util.Set<Integer> matchedAreaIds = new java.util.HashSet<>();
                    for (var a : displayedAreas) {
                        String aName = a.getAreaName() != null ? a.getAreaName().toLowerCase() : "";
                        if (aName.contains(kw)) {
                            matchedAreas.add(a);
                            matchedAreaIds.add(a.getAreaId());
                        }
                    }
                    displayedAreas = matchedAreas;
                    List<DiningTable> areaTables = new java.util.ArrayList<>();
                    for (DiningTable t : tables) {
                        if (matchedAreaIds.contains(t.getAreaId())) areaTables.add(t);
                    }
                    tables = areaTables;
                }
            }
            int availableCount = (selectedSlotId != null)
                    ? spaceService.countAvailableTables(restaurantId, selectedDate, selectedSlotId)
                    : 0;

            req.setAttribute("restaurant", restaurant);
            req.setAttribute("mediaList", spaceService.getRestaurantMedia(restaurantId));
            req.setAttribute("policy", spaceService.getRestaurantPolicy(restaurantId));
            req.setAttribute("areas", allAreas);
            req.setAttribute("displayedAreas", displayedAreas);
            req.setAttribute("searchQuery", searchQuery);
            req.setAttribute("walls", spaceService.getFloorPlanWalls(restaurantId));
            String[] floorShape = spaceService.getRestaurantFloorShape(restaurantId);
            req.setAttribute("floorShapePreset", floorShape[0]);
            req.setAttribute("floorBoundaryPoints", floorShape[1]);
            req.setAttribute("timeSlots", timeSlots);
            req.setAttribute("tables", tables);
            // Visual Space Explorer: the khu vuc co anh + the ban hen ho (assets/js/floor-map.js, che do khach)
            java.util.Map<String, Object> guestMap = new java.util.LinkedHashMap<>();
            guestMap.put("areas", FloorMapJson.areas(allAreas));
            guestMap.put("tables", FloorMapJson.tables(tables));
            guestMap.put("defaultImageUrl", restaurant.getFeaturedImageUrl());
            req.setAttribute("guestMapJson", new com.google.gson.Gson().toJson(guestMap).replace("</", "<\\/"));
            req.setAttribute("availableTableCount", availableCount);
            req.setAttribute("menuPreview", spaceService.getMenuPreview(restaurantId));
            req.setAttribute("comboPreview", spaceService.getComboPreview(restaurantId));
            req.setAttribute("reviews", spaceService.getReviewsPreview(restaurantId));

            req.setAttribute("selectedDate", selectedDate);
            req.setAttribute("selectedSlotId", selectedSlotId);
            req.setAttribute("areaIdFilter", areaIdFilter);
            req.setAttribute("windowOnly", windowOnly);
            req.setAttribute("cityViewOnly", cityViewOnly);
            req.setAttribute("curtainOnly", curtainOnly);
            req.setAttribute("quietOnly", quietOnly);
            req.setAttribute("todayDate", LocalDate.now());
            req.setAttribute("pageTitle", restaurant.getRestaurantName() + " — Sơ đồ bàn & đặt chỗ | L'Amour Dining");

            req.getRequestDispatcher("/WEB-INF/views/restaurants/detail.jsp").forward(req, resp);
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
            resp.sendRedirect(req.getContextPath() + "/home");
        } catch (SQLException ex) {
            LOGGER.error("Error loading restaurant detail", ex);
            FlashMessageUtil.setError(req, "Không thể tải chi tiết nhà hàng lúc này.");
            resp.sendRedirect(req.getContextPath() + "/home");
        }
    }

    private Integer resolveUserId(HttpServletRequest req) {
        User u = SessionKeys.getCustomerUser(req);
        return u != null ? u.getUserId() : null;
    }
}
