package com.romanticdining.service;

import com.romanticdining.constant.BookingStatus;
import com.romanticdining.dao.AreaTableDAO;
import com.romanticdining.dao.RestaurantDAO;
import com.romanticdining.dao.TimeSlotDAO;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.FloorPlanWall;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantArea;
import com.google.gson.reflect.TypeToken;
import com.romanticdining.entity.RestaurantFilterCriteria;
import com.romanticdining.entity.RestaurantMedia;
import com.romanticdining.entity.RestaurantPolicy;
import com.romanticdining.entity.RestaurantServiceFee;
import com.romanticdining.entity.TableAvailabilitySlot;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.util.JsonResponseUtil;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Business service orchestrating Restaurant Master, Private Spaces, Floor Plan Tables,
 * Time Slots, Live Availability, Temporary Holds, Favorites, and Admin Space Operations.
 */
public class RestaurantSpaceService {

    /** Phu thu toi da cho 1 ban (chan go nham so tien qua lon). */
    public static final BigDecimal MAX_TABLE_SURCHARGE = new BigDecimal("10000000");

    private static final Set<String> VALID_PRIVACY = Set.of("STANDARD", "HIGH", "EXCLUSIVE_PRIVATE");
    private static final Set<String> VALID_SLOT_STATUS = Set.of(
            BookingStatus.SLOT_AVAILABLE,
            BookingStatus.SLOT_HOLD_TEMPORARY,
            BookingStatus.SLOT_BOOKED,
            BookingStatus.SLOT_BLOCKED
    );

    private final RestaurantDAO restaurantDAO = new RestaurantDAO();
    private final AreaTableDAO areaTableDAO = new AreaTableDAO();
    private final TimeSlotDAO timeSlotDAO = new TimeSlotDAO();

    // ---------- Customer Discovery & Detail ----------

    public List<Restaurant> searchRestaurants(RestaurantFilterCriteria criteria, Integer currentUserId, boolean logHistory)
            throws SQLException {
        if (logHistory && criteria != null && criteria.hasAnyFilter()) {
            String json = JsonResponseUtil.getGson().toJson(criteria);
            restaurantDAO.logSearchHistory(currentUserId, criteria.getKeyword(), json);
        }
        return restaurantDAO.searchRestaurants(criteria, currentUserId);
    }

    private static final long FILTER_CACHE_TTL_MS = 60_000L;
    private static volatile List<String> cachedCuisines;
    private static volatile long cachedCuisinesAt;
    private static volatile List<String> cachedDistricts;
    private static volatile long cachedDistrictsAt;

    public List<Restaurant> getFeaturedRestaurants(Integer currentUserId) throws SQLException {
        RestaurantFilterCriteria defaultCriteria = new RestaurantFilterCriteria();
        defaultCriteria.setSortBy("rating_desc");
        defaultCriteria.setLimit(6);
        return restaurantDAO.searchRestaurants(defaultCriteria, currentUserId);
    }

    public List<String> getDistinctCuisines() throws SQLException {
        long now = System.currentTimeMillis();
        List<String> cached = cachedCuisines;
        if (cached != null && (now - cachedCuisinesAt) < FILTER_CACHE_TTL_MS) {
            return cached;
        }
        List<String> fresh = List.copyOf(restaurantDAO.findDistinctCuisines());
        cachedCuisines = fresh;
        cachedCuisinesAt = now;
        return fresh;
    }

    public List<String> getDistinctDistricts() throws SQLException {
        long now = System.currentTimeMillis();
        List<String> cached = cachedDistricts;
        if (cached != null && (now - cachedDistrictsAt) < FILTER_CACHE_TTL_MS) {
            return cached;
        }
        List<String> fresh = List.copyOf(restaurantDAO.findDistinctDistricts());
        cachedDistricts = fresh;
        cachedDistrictsAt = now;
        return fresh;
    }

    public Restaurant getRestaurantById(int restaurantId, Integer currentUserId) throws SQLException {
        Restaurant r = restaurantDAO.findById(restaurantId, currentUserId);
        if (r == null) {
            throw new BusinessException("Không tìm thấy nhà hàng #" + restaurantId);
        }
        return r;
    }

    public List<RestaurantMedia> getRestaurantMedia(int restaurantId) throws SQLException {
        return restaurantDAO.findMediaByRestaurantId(restaurantId);
    }

    public RestaurantPolicy getRestaurantPolicy(int restaurantId) throws SQLException {
        return restaurantDAO.findPolicyByRestaurantId(restaurantId);
    }

    public List<RestaurantServiceFee> getRestaurantServiceFees(int restaurantId) throws SQLException {
        return restaurantDAO.findServiceFeesByRestaurantId(restaurantId);
    }

    public List<RestaurantArea> getAreasByRestaurant(int restaurantId) throws SQLException {
        return areaTableDAO.findAreasByRestaurant(restaurantId);
    }

    public List<FloorPlanWall> getFloorPlanWalls(int restaurantId) throws SQLException {
        return areaTableDAO.findWallsByRestaurant(restaurantId);
    }

    public String[] getRestaurantFloorShape(int restaurantId) throws SQLException {
        return areaTableDAO.findRestaurantFloorShape(restaurantId);
    }

    @SuppressWarnings("unchecked")
    public Map<String, Integer> saveSvgFloorPlanJson(int restaurantId, String layoutJson, int actorStaffId)
            throws SQLException {
        if (ValidationUtil.isBlank(layoutJson)) {
            throw new BusinessException("Dữ liệu sơ đồ SVG không hợp lệ hoặc đang trống.");
        }
        Map<String, Object> root;
        try {
            root = JsonResponseUtil.getGson().fromJson(layoutJson,
                    new TypeToken<Map<String, Object>>() {}.getType());
        } catch (Exception ex) {
            throw new BusinessException("Không thể phân tích dữ liệu JSON sơ đồ SVG.");
        }
        if (root == null) {
            throw new BusinessException("Dữ liệu sơ đồ SVG bị rỗng.");
        }
        String preset = root.get("floorShapePreset") != null ? String.valueOf(root.get("floorShapePreset")) : "RECTANGLE";
        String boundary = root.get("floorBoundaryPoints") != null ? String.valueOf(root.get("floorBoundaryPoints")) : null;
        List<Map<String, Object>> areas = (List<Map<String, Object>>) root.get("areas");
        List<Map<String, Object>> walls = (List<Map<String, Object>>) root.get("walls");
        List<Map<String, Object>> tables = (List<Map<String, Object>>) root.get("tables");
        if (tables != null) {
            java.util.Set<String> seen = new java.util.HashSet<>();
            for (Map<String, Object> t : tables) {
                Object label = t.get("label");
                String no = label == null ? "" : String.valueOf(label).trim().toUpperCase();
                if (!no.isEmpty() && !seen.add(no)) {
                    throw new BusinessException("Sơ đồ có 2 bàn cùng số " + no + ". Đổi số một bàn rồi lưu lại.");
                }
            }
        }
        return areaTableDAO.saveSvgFloorPlan(restaurantId, preset, boundary, areas, walls, tables, actorStaffId);
    }

    public List<TimeSlot> getAllTimeSlots() throws SQLException {
        return timeSlotDAO.findAll();
    }

    public List<TimeSlot> getTimeSlotsByRestaurant(int restaurantId) throws SQLException {
        return timeSlotDAO.findByRestaurantId(restaurantId);
    }

    public List<TimeSlot> getOpenTimeSlotsByRestaurantAndDate(int restaurantId, LocalDate bookingDate) throws SQLException {
        return timeSlotDAO.findOpenByRestaurantAndDate(restaurantId, bookingDate);
    }

    public java.util.Set<String> getDisabledSlotKeys(int restaurantId, LocalDate fromDate, LocalDate toDate) throws SQLException {
        return timeSlotDAO.findDisabledSlotKeys(restaurantId, fromDate, toDate);
    }

    public void saveDateScheduleRange(int restaurantId, LocalDate fromDate, LocalDate toDate,
                                      java.util.Set<String> enabledKeys, int actorStaffId) throws SQLException {
        if (fromDate == null || toDate == null || fromDate.isBefore(LocalDate.now())) {
            throw new BusinessException("Không thể chỉnh sửa lịch phục vụ của ngày trong quá khứ.");
        }
        List<TimeSlot> slots = timeSlotDAO.findByRestaurantId(restaurantId);
        timeSlotDAO.saveDateScheduleRange(restaurantId, fromDate, toDate, enabledKeys, slots, actorStaffId);
    }

    public List<DiningTable> getLiveTableMap(int restaurantId,
                                             LocalDate bookingDate,
                                             Integer slotId,
                                             Integer areaId,
                                             Boolean windowSide,
                                             Boolean cityView,
                                             Boolean curtain,
                                             Boolean quiet) throws SQLException {
        return areaTableDAO.findTablesByRestaurantWithAvailability(
                restaurantId, bookingDate, slotId, areaId, windowSide, cityView, curtain, quiet);
    }

    /** Trang thai ban tai dung khoang gio khach ngoi [start, end) (ban da co don trung gio = BOOKED). */
    public List<DiningTable> getLiveTableMap(int restaurantId, LocalDate bookingDate, Integer slotId, Integer areaId,
                                             Boolean windowSide, Boolean cityView, Boolean curtain, Boolean quiet,
                                             java.time.LocalTime start, java.time.LocalTime end) throws SQLException {
        return areaTableDAO.findTablesByRestaurantWithAvailability(
                restaurantId, bookingDate, slotId, areaId, windowSide, cityView, curtain, quiet, start, end);
    }

    /** Cua so [gio den, gio den + so gio ngoi); qua nua dem thi ket thuc 24:00 (tra ve MIDNIGHT). */
    public static java.time.LocalTime[] stayWindow(java.time.LocalTime arrival, double hours) {
        if (arrival == null) return new java.time.LocalTime[]{null, null};
        double h = hours > 0 ? Math.min(hours, 12) : BookingService.defaultStayHours();
        long endMin = arrival.toSecondOfDay() / 60 + Math.max(30, Math.round(h * 60));
        java.time.LocalTime end = endMin >= 1440 ? java.time.LocalTime.MIDNIGHT
                : java.time.LocalTime.ofSecondOfDay(endMin * 60);
        return new java.time.LocalTime[]{arrival, end};
    }

    public int countAvailableTables(int restaurantId, LocalDate bookingDate, int slotId) throws SQLException {
        return areaTableDAO.countAvailableTables(restaurantId, bookingDate, slotId);
    }

    public List<Map<String, Object>> getMenuPreview(int restaurantId) throws SQLException {
        return restaurantDAO.findMenuPreview(restaurantId);
    }

    public List<Map<String, Object>> getComboPreview(int restaurantId) throws SQLException {
        return restaurantDAO.findComboPreview(restaurantId);
    }

    public List<Map<String, Object>> getReviewsPreview(int restaurantId) throws SQLException {
        return restaurantDAO.findReviewsPreview(restaurantId);
    }

    public LocalDateTime holdTableTemporarily(int tableId, int slotId, LocalDate bookingDate) throws SQLException {
        return holdTableTemporarily(tableId, slotId, bookingDate, null);
    }

    public LocalDateTime holdTableTemporarily(int tableId, int slotId, LocalDate bookingDate, Integer heldByUserId) throws SQLException {
        if (bookingDate == null || bookingDate.isBefore(LocalDate.now())) {
            throw new BusinessException("Ngày đặt bàn phải từ hôm nay trở đi.");
        }
        if (bookingDate.isAfter(LocalDate.now().plusDays(BookingService.maxAdvanceDays()))) {
            throw new BusinessException("Chỉ được giữ bàn trước tối đa " + BookingService.maxAdvanceDays() + " ngày.");
        }
        TimeSlot slot = timeSlotDAO.findById(slotId);
        if (slot != null && !timeSlotDAO.isSlotOpenOnDate(slot.getRestaurantId(), slotId, bookingDate)) {
            throw new BusinessException("Khung giờ '" + slot.getSlotName() + "' tạm ngưng phục vụ vào ngày " + bookingDate + ".");
        }
        LocalDateTime expiresAt;
        try {
            expiresAt = timeSlotDAO.holdTableTemporarily(tableId, slotId, bookingDate, heldByUserId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        if (expiresAt == null) {
            throw new BusinessException("Bàn này hiện đã có người đặt, đang được giữ chỗ hoặc tạm khóa trong khung giờ đã chọn.");
        }
        return expiresAt;
    }

    // ---------- Favorites ----------

    public boolean toggleFavoriteRestaurant(int userId, int restaurantId) throws SQLException {
        return restaurantDAO.toggleFavoriteRestaurant(userId, restaurantId);
    }

    public List<Restaurant> getFavoriteRestaurants(int userId) throws SQLException {
        return restaurantDAO.findFavoriteRestaurantsByUser(userId);
    }

    // ---------- Admin Restaurant Management ----------

    public List<Restaurant> findAllAdminRestaurants(String keyword) throws SQLException {
        Restaurant primary = restaurantDAO.findById(com.romanticdining.config.AppConfig.getPrimaryRestaurantId(), null);
        return primary != null ? List.of(primary) : List.of();
    }

    public int createRestaurant(Restaurant r, int actorStaffId) throws SQLException {
        validateRestaurant(r);
        return restaurantDAO.createRestaurant(r, actorStaffId);
    }

    private static volatile Boolean cachedPrimaryActive;
    private static volatile long cachedPrimaryActiveAt;

    public static boolean isPrimaryRestaurantActive() {
        long now = System.currentTimeMillis();
        Boolean cached = cachedPrimaryActive;
        if (cached != null && (now - cachedPrimaryActiveAt) < 5_000L) {
            return cached;
        }
        try {
            Restaurant r = new RestaurantDAO().findById(com.romanticdining.config.AppConfig.getPrimaryRestaurantId(), null);
            boolean active = r != null && "ACTIVE".equalsIgnoreCase(r.getStatus());
            cachedPrimaryActive = active;
            cachedPrimaryActiveAt = now;
            if (r != null && r.getRestaurantName() != null && !r.getRestaurantName().isBlank()) {
                cachedPrimaryName = r.getRestaurantName();
                cachedPrimaryNameAt = now;
            }
            return active;
        } catch (SQLException e) {
            return true;
        }
    }

    private static volatile int[] cachedGuestRange;
    private static volatile long cachedGuestRangeAt;

    /** {min, max} so khach 1 don: theo ban nho nhat / lon nhat dang dung cua nha hang chinh (VD ban 2-6 cho -> 2..6), cache 60 giay. */
    public static int[] getGuestRange() {
        long now = System.currentTimeMillis();
        int[] cached = cachedGuestRange;
        if (cached != null && (now - cachedGuestRangeAt) < FILTER_CACHE_TTL_MS) return cached;
        try {
            int[] r = new AreaTableDAO().findCapacityRange(com.romanticdining.config.AppConfig.getPrimaryRestaurantId());
            cached = r != null ? r : new int[]{1, 20};
        } catch (SQLException ex) {
            return cached != null ? cached : new int[]{1, 20};
        }
        cachedGuestRange = cached;
        cachedGuestRangeAt = now;
        return cached;
    }

    /** Chan so khach ngoai khoang suc chua ban (dung chung cho dat online, dat tai quay, doi lich). */
    public static void requireGuestRange(int guests) {
        int[] r = getGuestRange();
        if (guests < r[0] || guests > r[1]) {
            throw new BusinessException("Số khách phải từ " + r[0] + " đến " + r[1] + " người (theo bàn nhỏ nhất / lớn nhất của nhà hàng).");
        }
    }

    private static volatile String cachedOpeningHours;
    private static volatile long cachedOpeningHoursAt;

    /** "01:00 – 23:00": gio mo / dong cua lay tu cac ca phuc vu (Khung gio) cua nha hang chinh, cache 60 giay. */
    public static String getOpeningHoursText() {
        long now = System.currentTimeMillis();
        String cached = cachedOpeningHours;
        if (cached != null && (now - cachedOpeningHoursAt) < FILTER_CACHE_TTL_MS) return cached;
        try {
            int[] oc = com.romanticdining.controller.FloorMapJson.openCloseMinutes(
                    new TimeSlotDAO().findByRestaurantId(com.romanticdining.config.AppConfig.getPrimaryRestaurantId()));
            cached = oc[1] - oc[0] >= 1440 ? "24/24"
                    : com.romanticdining.controller.FloorMapJson.hm(oc[0]) + " – " + com.romanticdining.controller.FloorMapJson.hm(oc[1]);
        } catch (SQLException ex) {
            return cached != null ? cached : "10:00 – 23:00";
        }
        cachedOpeningHours = cached;
        cachedOpeningHoursAt = now;
        return cached;
    }

    private static volatile String cachedPrimaryName;
    private static volatile long cachedPrimaryNameAt;
    private static volatile String cachedPrimaryImage;
    private static volatile long cachedPrimaryImageAt;

    public static String getPrimaryRestaurantName() {
        long now = System.currentTimeMillis();
        String cached = cachedPrimaryName;
        if (cached != null && (now - cachedPrimaryNameAt) < 5_000L) {
            return cached;
        }
        try {
            Restaurant r = new RestaurantDAO().findById(com.romanticdining.config.AppConfig.getPrimaryRestaurantId(), null);
            String name = (r != null && r.getRestaurantName() != null && !r.getRestaurantName().isBlank())
                    ? r.getRestaurantName() : "L'Amour Dining";
            cachedPrimaryName = name;
            cachedPrimaryNameAt = now;
            if (r != null) {
                cachedPrimaryActive = "ACTIVE".equalsIgnoreCase(r.getStatus());
                cachedPrimaryActiveAt = now;
                cachedPrimaryImage = r.getFeaturedImageUrl() != null ? r.getFeaturedImageUrl() : "";
                cachedPrimaryImageAt = now;
            }
            return name;
        } catch (SQLException e) {
            return "L'Amour Dining";
        }
    }

    public static String getPrimaryRestaurantFeaturedImage() {
        long now = System.currentTimeMillis();
        String cached = cachedPrimaryImage;
        if (cached != null && (now - cachedPrimaryImageAt) < 5_000L) {
            return cached.isEmpty() ? null : cached;
        }
        getPrimaryRestaurantName();
        String val = cachedPrimaryImage;
        return (val == null || val.isEmpty()) ? null : val;
    }

    public void updateRestaurant(Restaurant r, int actorStaffId) throws SQLException {
        validateRestaurant(r);
        restaurantDAO.updateRestaurant(r, actorStaffId);
        cachedPrimaryActive = null;
        cachedPrimaryName = null;
        cachedPrimaryImage = null;
    }

    public void addMedia(int restaurantId, String mediaType, String mediaUrl, String caption, boolean featured, int actorStaffId)
            throws SQLException {
        if (ValidationUtil.isBlank(mediaUrl)) {
            throw new BusinessException("Vui lòng chọn tệp hoặc nhập URL hình ảnh/video.");
        }
        RestaurantMedia m = new RestaurantMedia();
        m.setRestaurantId(restaurantId);
        m.setMediaType("VIDEO".equalsIgnoreCase(mediaType) ? "VIDEO" : "IMAGE");
        m.setMediaUrl(mediaUrl.trim());
        m.setCaption(ValidationUtil.trimOrNull(caption));
        m.setFeatured(featured);
        restaurantDAO.addMedia(m, actorStaffId);
        cachedPrimaryImage = null;
    }

    public void deleteMedia(int mediaId, int restaurantId, int actorStaffId) throws SQLException {
        restaurantDAO.deleteMedia(mediaId, restaurantId, actorStaffId);
        cachedPrimaryImage = null;
    }

    public void savePolicy(RestaurantPolicy p, int actorStaffId) throws SQLException {
        if (p.getCancellationLeadHours() < 0) {
            throw new BusinessException("Số giờ báo hủy trước không được âm.");
        }
        if (p.getRefundPercentage() == null || p.getRefundPercentage().compareTo(BigDecimal.ZERO) < 0
                || p.getRefundPercentage().compareTo(new BigDecimal("100")) > 0) {
            throw new BusinessException("Tỷ lệ hoàn tiền phải nằm trong khoảng 0 - 100%.");
        }
        if (p.getDepositRequirementPercent() == null || p.getDepositRequirementPercent().compareTo(BigDecimal.ZERO) < 0
                || p.getDepositRequirementPercent().compareTo(new BigDecimal("100")) > 0) {
            throw new BusinessException("Tỷ lệ đặt cọc phải nằm trong khoảng 0 - 100%.");
        }
        if (p.getMaxHoldTimeMinutes() < 5 || p.getMaxHoldTimeMinutes() > 120) {
            throw new BusinessException("Thời gian giữ bàn tạm thời nên từ 5 đến 120 phút.");
        }
        restaurantDAO.savePolicy(p, actorStaffId);
    }

    public void addServiceFee(int restaurantId, String feeName, BigDecimal amount, boolean isPercentage, int actorStaffId)
            throws SQLException {
        if (ValidationUtil.isBlank(feeName)) {
            throw new BusinessException("Tên phụ phí dịch vụ không được để trống.");
        }
        if (!ValidationUtil.isNonNegative(amount)) {
            throw new BusinessException("Mức phụ phí không hợp lệ.");
        }
        RestaurantServiceFee fee = new RestaurantServiceFee();
        fee.setRestaurantId(restaurantId);
        fee.setFeeName(feeName.trim());
        fee.setAmount(amount);
        fee.setPercentage(isPercentage);
        restaurantDAO.addServiceFee(fee, actorStaffId);
    }

    public void deleteServiceFee(int feeId, int restaurantId, int actorStaffId) throws SQLException {
        restaurantDAO.deleteServiceFee(feeId, restaurantId, actorStaffId);
    }

    // ---------- Admin Areas & Tables ----------

    public void saveArea(RestaurantArea area, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(area.getAreaName())) {
            throw new BusinessException("Tên khu vực không được để trống.");
        }
        if (area.getPrivacyLevel() == null || !VALID_PRIVACY.contains(area.getPrivacyLevel().toUpperCase())) {
            throw new BusinessException("Mức độ riêng tư không hợp lệ.");
        }
        area.setAreaName(area.getAreaName().trim());
        area.setPrivacyLevel(area.getPrivacyLevel().toUpperCase());
        area.setDescription(ValidationUtil.trimOrNull(area.getDescription()));

        if (area.getAreaId() > 0) {
            areaTableDAO.updateArea(area, actorStaffId);
        } else {
            areaTableDAO.createArea(area, actorStaffId);
        }
    }

    public void deleteArea(int areaId, int actorStaffId) throws SQLException {
        if (!areaTableDAO.deleteArea(areaId, actorStaffId)) {
            throw new BusinessException("Không thể xóa khu vực này vì đã có đơn đặt bàn gắn với bàn trong khu vực.");
        }
    }

    public void saveTable(DiningTable table, String initialPhotoUrl, int actorStaffId) throws SQLException {
        if (table.getAreaId() <= 0) {
            throw new BusinessException("Vui lòng chọn khu vực cho bàn.");
        }
        if (ValidationUtil.isBlank(table.getTableNumber())) {
            throw new BusinessException("Mã số bàn không được để trống (VD: VIP-01).");
        }
        if (table.getCapacity() < 1 || table.getCapacity() > 20) {
            throw new BusinessException("Sức chứa bàn phải từ 1 đến 20 khách.");
        }
        if (table.getSurcharge() == null || table.getSurcharge().compareTo(BigDecimal.ZERO) < 0) {
            table.setSurcharge(BigDecimal.ZERO);
        }
        // Tran phu thu ban: tranh go nham (vd 1.000.150.099 d) lam moi don dat ban do bi tinh sai
        if (table.getSurcharge().compareTo(MAX_TABLE_SURCHARGE) > 0) {
            throw new BusinessException("Phụ thu bàn tối đa " + String.format("%,d", MAX_TABLE_SURCHARGE.longValue()).replace(',', '.')
                    + " đ. Vui lòng kiểm tra lại số tiền đã nhập.");
        }
        table.setTableNumber(table.getTableNumber().trim().toUpperCase());
        if (areaTableDAO.tableNumberTaken(table.getAreaId(), table.getTableNumber(), table.getTableId())) {
            throw new BusinessException("Đã có bàn mang số " + table.getTableNumber() + ". Mỗi bàn cần một số riêng để nhân viên không xếp nhầm.");
        }
        if (ValidationUtil.isBlank(table.getStatus())) {
            table.setStatus("AVAILABLE");
        }

        if (table.getTableId() > 0) {
            areaTableDAO.updateTable(table, actorStaffId);
            if (!ValidationUtil.isBlank(initialPhotoUrl)) {
                areaTableDAO.addTablePhoto(table.getTableId(), initialPhotoUrl.trim(), actorStaffId);
            }
        } else {
            areaTableDAO.createTable(table, initialPhotoUrl, actorStaffId);
        }
    }

    public void deleteTable(int tableId, int actorStaffId) throws SQLException {
        if (!areaTableDAO.deleteTable(tableId, actorStaffId)) {
            throw new BusinessException("Không thể xóa bàn này vì đã phát sinh lịch sử đặt bàn.");
        }
    }

    public void addTablePhoto(int tableId, String photoUrl, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(photoUrl)) {
            throw new BusinessException("Vui lòng chọn tệp ảnh bàn.");
        }
        areaTableDAO.addTablePhoto(tableId, photoUrl.trim(), actorStaffId);
    }

    public void deleteTablePhoto(int photoId, int actorStaffId) throws SQLException {
        areaTableDAO.deleteTablePhoto(photoId, actorStaffId);
    }

    public void replaceTablePhoto(int photoId, String photoUrl, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(photoUrl)) {
            throw new BusinessException("Vui lòng chọn ảnh mới để thay.");
        }
        if (!areaTableDAO.replaceTablePhoto(photoId, photoUrl.trim(), actorStaffId)) {
            throw new BusinessException("Không tìm thấy ảnh cần đổi (có thể đã bị xóa).");
        }
    }

    public void makePrimaryTablePhoto(int photoId, int actorStaffId) throws SQLException {
        if (!areaTableDAO.makePrimaryTablePhoto(photoId, actorStaffId)) {
            throw new BusinessException("Không tìm thấy ảnh cần đặt làm ảnh chính.");
        }
    }

    // ---------- Admin Time Slots & Availability ----------

    public void saveTimeSlot(TimeSlot slot, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(slot.getSlotName())) {
            throw new BusinessException("Tên khung giờ không được để trống.");
        }
        LocalTime start = slot.getStartTime();
        LocalTime end = slot.getEndTime();
        if (start == null || end == null || end.equals(start)) {
            throw new BusinessException("Giờ kết thúc phải khác giờ bắt đầu (ca qua nửa đêm: VD 23:00 - 01:00).");
        }
        List<TimeSlot> existingSlots = timeSlotDAO.findByRestaurantId(slot.getRestaurantId());
        for (TimeSlot other : existingSlots) {
            if (other.getSlotId() != slot.getSlotId() && other.getStartTime() != null && other.getEndTime() != null
                    && slotsOverlap(start, end, other.getStartTime(), other.getEndTime())) {
                throw new BusinessException("Khung giờ (" + start + " - " + end + ") bị trùng với ca '"
                        + other.getSlotName() + "' (" + other.getTimeRangeLabel() + ").");
            }
        }
        if (slot.getSlotSurcharge() == null || slot.getSlotSurcharge().compareTo(BigDecimal.ZERO) < 0) {
            slot.setSlotSurcharge(BigDecimal.ZERO);
        }
        slot.setSlotName(slot.getSlotName().trim());

        if (slot.getSlotId() > 0) {
            timeSlotDAO.updateTimeSlot(slot, actorStaffId);
        } else {
            timeSlotDAO.createTimeSlot(slot, actorStaffId);
        }
    }

    /** Hai ca co giao nhau khong, tinh ca ca qua nua dem (gio ket thuc < gio bat dau = sang hom sau). */
    static boolean slotsOverlap(LocalTime s1, LocalTime e1, LocalTime s2, LocalTime e2) {
        int[][] a = minuteRanges(s1, e1), b = minuteRanges(s2, e2);
        for (int[] x : a) for (int[] y : b) if (x[0] < y[1] && y[0] < x[1]) return true;
        return false;
    }

    private static int[][] minuteRanges(LocalTime s, LocalTime e) {
        int a = s.getHour() * 60 + s.getMinute(), b = e.getHour() * 60 + e.getMinute();
        return b > a ? new int[][]{{a, b}} : new int[][]{{a, 1440}, {0, b}};
    }

    public void deleteTimeSlot(int slotId, int actorStaffId) throws SQLException {
        int upcoming = timeSlotDAO.deleteTimeSlot(slotId, actorStaffId);
        if (upcoming > 0) {
            throw new BusinessException("Chưa thể xóa: khung giờ này còn " + upcoming
                    + " đơn đặt bàn sắp tới (chờ xử lý / đã xác nhận / đang phục vụ). Hãy hủy hoặc hoàn tất các đơn đó trước.");
        }
    }

    public List<TableAvailabilitySlot> getAvailabilityMatrix(int restaurantId, LocalDate bookingDate, int slotId)
            throws SQLException {
        return timeSlotDAO.findAvailabilityMatrix(restaurantId, bookingDate, slotId);
    }

    public void updateSlotAvailability(int tableId, int slotId, LocalDate bookingDate, String status, int actorStaffId)
            throws SQLException {
        if (bookingDate == null || bookingDate.isBefore(LocalDate.now())) {
            throw new BusinessException("Không thể cập nhật trạng thái bàn cho ngày trong quá khứ.");
        }
        if (status == null || !VALID_SLOT_STATUS.contains(status.toUpperCase())) {
            throw new BusinessException("Trạng thái lịch bàn không hợp lệ.");
        }
        if ("BOOKED".equalsIgnoreCase(status)) {
            throw new BusinessException("Trạng thái \"Đã đặt\" được tính tự động từ đơn đặt bàn, không đặt tay được.");
        }
        timeSlotDAO.upsertAvailabilityStatus(tableId, slotId, bookingDate, status.toUpperCase(), actorStaffId);
    }

    public int releaseExpiredHolds(int actorStaffId) throws SQLException {
        return timeSlotDAO.releaseExpiredHolds(actorStaffId);
    }

    private void validateRestaurant(Restaurant r) {
        if (ValidationUtil.isBlank(r.getRestaurantName())) {
            throw new BusinessException("Tên nhà hàng không được để trống.");
        }
        if (ValidationUtil.isBlank(r.getPhone())) {
            throw new BusinessException("Số điện thoại nhà hàng không được để trống.");
        }
        if (ValidationUtil.isBlank(r.getAddress()) || ValidationUtil.isBlank(r.getDistrict())
                || ValidationUtil.isBlank(r.getCity())) {
            throw new BusinessException("Vui lòng nhập đầy đủ địa chỉ, quận/huyện và thành phố.");
        }
        if (ValidationUtil.isBlank(r.getCuisineType())) {
            throw new BusinessException("Vui lòng nhập phong cách ẩm thực.");
        }
        if (!ValidationUtil.isPositive(r.getAvgPricePerCouple())) {
            throw new BusinessException("Ngân sách trung bình cho cặp đôi phải lớn hơn 0.");
        }
    }
}
