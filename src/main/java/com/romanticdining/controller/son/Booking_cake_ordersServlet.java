package com.romanticdining.controller.son;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.controller.BaseServlet;
import com.romanticdining.dao.SystemParameterDAO;
import com.romanticdining.entity.User;
import com.romanticdining.entity.cakes_gift.Booking_cake_orders;
import com.romanticdining.entity.cakes_gift.Cake_catalog;
import com.romanticdining.repository.Cake_catalogRepository;
import com.romanticdining.repository.SonBookingLinkRepository;
import com.romanticdining.service.CakeGiftOptions;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.time.LocalTime;
import java.util.List;

/**
 * Khach dat banh cho DON DAT BAN DA CO (module son, Hibernate). Bat buoc dang nhap (AuthFilter).
 * <ul>
 *   <li>GET  /booking_cake_order/hien-thi | search : danh muc banh + loc, chon don dat ban</li>
 *   <li>POST /booking_cake_order/add : banh co san - giu nguyen hoac tuy chinh (doi co, cot banh, mau kem, yeu cau them)</li>
 *   <li>POST /booking_cake_order/custom : banh thiet ke rieng (huong vi, co, mau, mo ta thiet ke, anh mau, nen, gio)</li>
 * </ul>
 * Quy tac (CakeGiftOptions + tham so he thong):
 * <ul>
 *   <li>Gia tinh o server tu gia danh muc: chenh lech co, phu thu nen. Doi cot / mau / ghi chu mien phi.</li>
 *   <li>Banh co chinh sua phai dat truoc {@code cake_modify_lead_hours} gio; thiet ke rieng truoc {@code cake_custom_lead_hours} gio.</li>
 *   <li>Gio mang banh ra phai nam trong thoi gian khach ngoi tai ban.</li>
 * </ul>
 * Banh duoc gan vao don dat ban, cong vao hoa don va tao hang muc chuan bi; tien do tu chay Cho lam -> Dang lam -> Da xong.
 */
@WebServlet(name = "Booking_cake_ordersServlet", urlPatterns = {"/booking_cake_order/*"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class Booking_cake_ordersServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(Booking_cake_ordersServlet.class);
    private static final String PAGE_URL = "/booking_cake_order/hien-thi";

    private final Cake_catalogRepository cakeCataRepo = new Cake_catalogRepository();
    private final SonBookingLinkRepository linkRepo = new SonBookingLinkRepository();

    static int customLeadHours() { return SystemParameterDAO.getInt("cake_custom_lead_hours", 24); }
    static int modifyLeadHours() { return SystemParameterDAO.getInt("cake_modify_lead_hours", 6); }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        prepareFlash(request);
        User customer = SessionKeys.getCustomerUser(request);
        if (customer == null) {
            redirectTo(request, response, "/auth/login");
            return;
        }
        String action = SonPaths.action(request);
        try {
            List<Cake_catalog> listCake = "search".equals(action)
                    ? cakeCataRepo.searchAndFilter(getStr(request, "keyword"), getStr(request, "category"),
                            getStr(request, "flavor"), getStr(request, "size"), getStr(request, "priceRange"))
                    : cakeCataRepo.getAll();
            request.setAttribute("listCake", listCake);
            request.setAttribute("flavors", cakeCataRepo.distinctValues("flavor"));
            request.setAttribute("sizes", cakeCataRepo.distinctValues("size"));
            request.setAttribute("activeBookings", linkRepo.findActiveBookings(customer.getUserId()));
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai trang dat banh", ex);
            FlashMessageUtil.setError(request, "Không thể tải danh mục bánh. Vui lòng thử lại sau.");
            request.setAttribute("listCake", List.of());
            request.setAttribute("activeBookings", List.of());
        }
        request.setAttribute("selectedBookingId", getIntOrNull(request, "bookingId"));
        request.setAttribute("customFlavors", CakeGiftOptions.CAKE_FLAVORS);
        request.setAttribute("flavorLabels", CakeGiftOptions.CAKE_FLAVOR_LABEL);
        request.setAttribute("cakeSizeFees", CakeGiftOptions.CAKE_SIZE_FEE);
        request.setAttribute("cakeSizeLabels", CakeGiftOptions.CAKE_SIZE_LABEL);
        request.setAttribute("candleFees", CakeGiftOptions.CANDLE_FEE);
        request.setAttribute("customBasePrice", CakeGiftOptions.CUSTOM_BASE_PRICE);
        request.setAttribute("customLeadHours", customLeadHours());
        request.setAttribute("modifyLeadHours", modifyLeadHours());
        request.setAttribute("activeNav", "cakes");
        forwardView(request, response, "/WEB-INF/views/son/Booking_cake_orders.jsp", "Đặt bánh cho buổi hẹn | L'Amour Dining");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        User customer = SessionKeys.getCustomerUser(request);
        if (customer == null) {
            redirectTo(request, response, "/auth/login");
            return;
        }
        String action = SonPaths.action(request);
        Integer bookingId = getIntOrNull(request, "bookingId");
        try {
            if (bookingId == null) throw new IllegalArgumentException("Vui lòng chọn đơn đặt bàn để gắn bánh.");
            boolean custom = "custom".equals(action);
            Booking_cake_orders order = custom ? readCustomCake(request) : readCatalogCake(request);
            int lead = custom ? customLeadHours() : (order.isCustomized() ? modifyLeadHours() : 0);
            String code = linkRepo.attachCakeOrder(customer.getUserId(), bookingId, order, null, lead);
            FlashMessageUtil.setSuccess(request, "Đã thêm bánh vào đơn " + code + " (" + vnd(order.getPrice())
                    + "). Tiền bánh đã được cộng vào hóa đơn.");
            redirectTo(request, response, "/booking/detail?id=" + bookingId);
            return;
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi dat banh", ex);
            FlashMessageUtil.setError(request, "Không thể đặt bánh lúc này. Vui lòng thử lại.");
        }
        redirectTo(request, response, PAGE_URL + (bookingId != null ? "?bookingId=" + bookingId : ""));
    }

    /**
     * Banh co san: giu nguyen mau, hoac khach chinh kich co (tinh chenh lech), cot banh, mau kem, yeu cau them.
     * Gia = gia niem yet + chenh lech co + phu thu nen.
     */
    private Booking_cake_orders readCatalogCake(HttpServletRequest request) {
        Cake_catalog cake = cakeCataRepo.getOne(getIntOrNull(request, "cakeId"));
        if (cake == null) throw new IllegalArgumentException("Vui lòng chọn mẫu bánh.");
        if ("CUSTOM".equalsIgnoreCase(cake.getCategory())) {
            throw new IllegalArgumentException("Mẫu này dùng để đặt bánh thiết kế riêng. Vui lòng dùng form \"Đặt bánh thiết kế riêng\" bên dưới.");
        }
        String size = blankToNull(getStr(request, "size"));
        if (size != null && size.equals(CakeGiftOptions.cakeSizeKey(cake.getSize()))) size = null; // trung co goc = giu nguyen
        String flavor = blankToNull(getStr(request, "flavor"));
        if (flavor != null && !CakeGiftOptions.CAKE_FLAVORS.contains(flavor)) throw new IllegalArgumentException("Cốt bánh không hợp lệ.");
        if (flavor != null && flavor.equalsIgnoreCase(cake.getFlavor())) flavor = null;
        String candle = candle(getStr(request, "candleType"));

        Booking_cake_orders order = new Booking_cake_orders();
        order.setCakeCatalog(cake);
        order.setCustomSize(size);
        order.setCustomFlavor(flavor);
        order.setCakeColor(limit(getStr(request, "cakeColor"), 50, "Màu kem / trang trí"));
        order.setSpecialRequest(limit(getStr(request, "specialRequest"), 300, "Yêu cầu thêm"));
        order.setCustomWrittenText(limit(getStr(request, "customWrittenText"), 40, "Chữ viết trên bánh"));
        order.setCandleType(candle);
        LocalTime serve = getTime(request, "servingTime");
        if (serve == null) throw new IllegalArgumentException("Vui lòng chọn giờ mang bánh ra.");
        order.setServingTime(serve);
        order.setSurpriseServingTime(serve);
        order.setPrice(CakeGiftOptions.catalogCakePrice(cake.getBasePrice(), cake.getSize(), size, candle));
        order.setDesignConfirmed(false);
        return order;
    }

    /** Banh thiet ke rieng: gia = gia nen + phu thu co + phu thu nen (tinh o server). */
    private Booking_cake_orders readCustomCake(HttpServletRequest request) throws IOException, ServletException {
        if (!isChecked(request, "designConfirmed")) {
            throw new IllegalArgumentException("Vui lòng tích xác nhận đã kiểm tra thông số bánh trước khi đặt.");
        }
        String flavor = getStr(request, "flavor");
        if (flavor == null || !CakeGiftOptions.CAKE_FLAVORS.contains(flavor)) throw new IllegalArgumentException("Vui lòng chọn hương vị bánh.");
        String size = getStr(request, "size");
        if (size == null || !CakeGiftOptions.CAKE_SIZE_FEE.containsKey(size)) throw new IllegalArgumentException("Vui lòng chọn kích thước bánh.");
        String color = limit(getStr(request, "cakeColor"), 50, "Màu sắc bánh");
        if (color == null) throw new IllegalArgumentException("Vui lòng nhập màu sắc bánh.");
        String design = limit(getStr(request, "specialRequest"), 500, "Mô tả thiết kế");
        // 2 moc gio rieng: bep chuan bi xong banh luc servingTime, nhan vien mang ra tao bat ngo luc surpriseServingTime
        LocalTime serve = getTime(request, "servingTime");
        if (serve == null) throw new IllegalArgumentException("Vui lòng chọn thời gian dự kiến phục vụ bánh.");
        LocalTime surprise = getTime(request, "surpriseServingTime");
        if (surprise == null) throw new IllegalArgumentException("Vui lòng chọn thời điểm mang bánh ra bất ngờ.");
        String candle = candle(getStr(request, "candleType"));

        Cake_catalog template = cakeCataRepo.searchAndFilter(null, "CUSTOM", null, null, null).stream().findFirst().orElse(null);
        if (template == null) throw new IllegalArgumentException("Nhà hàng chưa mở nhận bánh thiết kế riêng (chưa có mẫu CUSTOM trong danh mục).");

        Booking_cake_orders order = new Booking_cake_orders();
        order.setCakeCatalog(template);
        order.setCustomFlavor(flavor);
        order.setCustomSize(size);
        order.setCakeColor(color);
        order.setSpecialRequest(design);
        order.setCustomWrittenText(limit(getStr(request, "customWrittenText"), 40, "Chữ viết trên bánh"));
        String ref = limit(uploadImage(request, "referenceImage", "cakes", "referenceImageUrl"), 500, "Link ảnh mẫu");
        // Link do khach nhap phai la http(s); anh tai len co duong dan noi bo "/uploads/..."
        if (ref != null && !ref.startsWith("/") && !ref.matches("(?i)https?://\\S+")) {
            throw new IllegalArgumentException("Link hình ảnh mẫu phải bắt đầu bằng http:// hoặc https://.");
        }
        order.setReferenceImageUrl(ref);
        order.setCandleType(candle);
        order.setServingTime(serve);
        order.setSurpriseServingTime(surprise);
        order.setPrice(CakeGiftOptions.customCakePrice(size, candle));
        order.setDesignConfirmed(false);
        return order;
    }

    private static String candle(String v) {
        if (v == null) return null;
        CakeGiftOptions.candleFee(v); // kiem tra hop le
        return "Không dùng nến".equals(v) ? null : v;
    }

    private static String blankToNull(String v) { return v == null || v.isBlank() ? null : v.trim(); }

    private static String limit(String v, int max, String label) {
        if (v == null || v.isBlank()) return null;
        v = v.trim();
        if (v.length() > max) throw new IllegalArgumentException(label + " tối đa " + max + " ký tự.");
        return v;
    }

    static String vnd(java.math.BigDecimal v) {
        return v == null ? "0đ" : String.format("%,d", v.longValue()).replace(',', '.') + "đ";
    }
}
