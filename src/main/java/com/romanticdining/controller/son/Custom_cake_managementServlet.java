package com.romanticdining.controller.son;

import com.romanticdining.controller.BaseAdminServlet;
import com.romanticdining.repository.Booking_cake_ordersRepository;
import com.romanticdining.repository.Cake_catalogRepository;
import com.romanticdining.service.CakeGiftService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.List;

/**
 * Quan ly don banh &amp; banh thiet ke rieng (module son, Hibernate).
 * <ul>
 *   <li>GET  /admin/custom_cake_management/hien-thi : tat ca don banh kem (kem ma don dat ban)</li>
 *   <li>GET  /admin/custom_cake_management/search : loc tu khoa, danh muc, huong vi, kich co, trang thai xac nhan mau</li>
 *   <li>POST /admin/custom_cake_management/confirm | unconfirm : bep xac nhan mau banh</li>
 *   <li>POST /admin/custom_cake_management/update-order : sua chu viet &amp; gio mang banh (JDBC)</li>
 * </ul>
 * Khach tao don banh o trang /booking_cake_order (gan vao don dat ban dang hoat dong).
 */
@WebServlet(name = "Custom_cake_managementServlet", urlPatterns = {"/admin/custom_cake_management/*"})
public class Custom_cake_managementServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(Custom_cake_managementServlet.class);
    private static final String LIST_URL = "/admin/custom_cake_management/hien-thi";

    private final Booking_cake_ordersRepository customCakeRepo = new Booking_cake_ordersRepository();
    private final Cake_catalogRepository cakeCataRepo = new Cake_catalogRepository();
    /** Ket noi JDBC (du an nhom) cho thao tac sua lich mang banh. */
    private final CakeGiftService scheduleService = new CakeGiftService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        prepareFlash(request);
        String action = SonPaths.action(request);
        try {
            if ("search".equals(action)) {
                request.setAttribute("listCustomCake", customCakeRepo.search(getStr(request, "keyword"), getStr(request, "category"),
                        getStr(request, "flavor"), getStr(request, "size"), getStr(request, "confirmed")));
                request.setAttribute("isFiltering", true);
            } else if (action.isEmpty() || "hien-thi".equals(action)) {
                request.setAttribute("listCustomCake", customCakeRepo.getAll());
            } else {
                redirectTo(request, response, LIST_URL);
                return;
            }
            request.setAttribute("categories", cakeCataRepo.distinctValues("category"));
            request.setAttribute("flavors", cakeCataRepo.distinctValues("flavor"));
            request.setAttribute("sizes", cakeCataRepo.distinctValues("size"));
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai don banh", ex);
            FlashMessageUtil.setError(request, "Không thể tải đơn bánh: " + SonPaths.rootMessage(ex));
            request.setAttribute("listCustomCake", List.of());
        }
        forwardAdminView(request, response, "/WEB-INF/views/son/Custom_cake_management.jsp", "custom-cakes",
                "Đơn bánh & thiết kế riêng | L'Amour Ops",
                "Đơn bánh kem & bánh thiết kế riêng",
                "Theo dõi đơn bánh của khách, xác nhận mẫu thiết kế và giờ mang bánh (Hibernate)");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String action = SonPaths.action(request);
        int cakeOrderId = getInt(request, "cakeOrderId", 0);
        try {
            switch (action) {
                case "confirm" -> {
                    customCakeRepo.setDesignConfirmed(cakeOrderId, true, getCurrentUserId(request));
                    FlashMessageUtil.setSuccess(request, "Đã xác nhận mẫu bánh của đơn #" + cakeOrderId + ".");
                }
                case "unconfirm" -> {
                    customCakeRepo.setDesignConfirmed(cakeOrderId, false, getCurrentUserId(request));
                    FlashMessageUtil.setSuccess(request, "Đã chuyển đơn bánh #" + cakeOrderId + " về chờ xác nhận.");
                }
                case "update-order" -> {
                    scheduleService.updateCakeOrderSchedule(cakeOrderId, getStr(request, "customWrittenText"),
                            getTime(request, "surpriseServingTime"), getCurrentUserId(request));
                    FlashMessageUtil.setSuccess(request, "Đã cập nhật chữ viết & giờ mang bánh của đơn #" + cakeOrderId + ".");
                }
                default -> { /* khong ro thao tac */ }
            }
        } catch (IllegalArgumentException | com.romanticdining.service.BusinessException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi cap nhat don banh", ex);
            FlashMessageUtil.setError(request, "Lỗi cập nhật đơn bánh: " + SonPaths.rootMessage(ex));
        }
        String back = getStr(request, "back");
        redirectTo(request, response, back != null && back.startsWith("/admin/custom_cake_management/") ? back : LIST_URL);
    }
}
