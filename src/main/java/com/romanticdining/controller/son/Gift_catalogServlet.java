package com.romanticdining.controller.son;

import com.romanticdining.controller.BaseAdminServlet;
import com.romanticdining.entity.cakes_gift.Gift_catalog;
import com.romanticdining.repository.Booking_gift_ordersResponsitory;
import com.romanticdining.repository.Gift_catalogRepository;
import com.romanticdining.service.CakeGiftService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.List;

/**
 * Quan ly hoa tuoi &amp; qua tang (module son, Hibernate). Thay cho tab "Hoa &amp; qua" cua trang /admin/cakes cu.
 * <ul>
 *   <li>GET  /admin/gifts, /admin/gift_catalog/hien-thi : danh sach + don hoa/qua da dat</li>
 *   <li>GET  /admin/gift_catalog/search : loc theo tu khoa, nhom, khoang gia</li>
 *   <li>GET  /admin/gift_catalog/phan-trang?page= , detail?giftId= , view-update?giftId=</li>
 *   <li>POST /admin/gift_catalog/add | update | delete</li>
 * </ul>
 */
@WebServlet(name = "Gift_catalogServlet", urlPatterns = {"/admin/gifts", "/admin/gift_catalog/*"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class Gift_catalogServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(Gift_catalogServlet.class);
    private static final String LIST_URL = "/admin/gift_catalog/hien-thi";
    private static final int PAGE_SIZE = 10;

    private final Gift_catalogRepository giftCataRepo = new Gift_catalogRepository();
    private final Booking_gift_ordersResponsitory giftOrderRepo = new Booking_gift_ordersResponsitory();
    /** Ket noi JDBC (du an nhom) cho thao tac sua lich trao qua. */
    private final CakeGiftService scheduleService = new CakeGiftService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        prepareFlash(request);
        String action = SonPaths.action(request);
        try {
            switch (action) {
                case "search" -> {
                    request.setAttribute("listGiftCata", giftCataRepo.search(
                            getStr(request, "keyword"), getStr(request, "category"), getStr(request, "priceRange")));
                    request.setAttribute("isFiltering", true);
                    forwardList(request, response);
                }
                case "phan-trang" -> {
                    long total = giftCataRepo.count();
                    int totalPages = (int) Math.max(1, (total + PAGE_SIZE - 1) / PAGE_SIZE);
                    int page = Math.min(Math.max(getInt(request, "page", 0), 0), totalPages - 1);
                    request.setAttribute("listGiftCata", giftCataRepo.phanTrang(page, PAGE_SIZE));
                    request.setAttribute("page", page);
                    request.setAttribute("totalPages", totalPages);
                    request.setAttribute("totalCount", total);
                    forwardList(request, response);
                }
                case "detail" -> {
                    Gift_catalog g = giftCataRepo.getOne(getIntOrNull(request, "giftId"));
                    if (g == null) {
                        FlashMessageUtil.setError(request, "Không tìm thấy hoa / quà.");
                        redirectTo(request, response, LIST_URL);
                        return;
                    }
                    request.setAttribute("gift_cata", g);
                    request.setAttribute("listGiftCata", giftCataRepo.getAll());
                    forwardList(request, response);
                }
                case "view-update" -> {
                    Gift_catalog g = giftCataRepo.getOne(getIntOrNull(request, "giftId"));
                    if (g == null) {
                        FlashMessageUtil.setError(request, "Không tìm thấy hoa / quà.");
                        redirectTo(request, response, LIST_URL);
                        return;
                    }
                    request.setAttribute("gift_cata", g);
                    forwardAdminView(request, response, "/WEB-INF/views/son/Update_GiftCataLog.jsp", "gifts",
                            "Cập nhật hoa & quà tặng | L'Amour Ops",
                            "Cập nhật hoa & quà tặng",
                            "Chỉnh sửa thông tin, giá và ảnh của hoa / quà tặng");
                }
                case "", "hien-thi" -> {
                    request.setAttribute("listGiftCata", giftCataRepo.getAll());
                    forwardList(request, response);
                }
                default -> redirectTo(request, response, LIST_URL);
            }
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai danh muc hoa & qua", ex);
            FlashMessageUtil.setError(request, "Không thể tải danh mục hoa & quà: " + SonPaths.rootMessage(ex));
            request.setAttribute("listGiftCata", List.of());
            forwardList(request, response);
        }
    }

    private void forwardList(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        try {
            request.setAttribute("listGiftOrders", giftOrderRepo.getAll());
        } catch (RuntimeException ex) {
            LOGGER.warn("Khong tai duoc don hoa & qua", ex);
        }
        forwardAdminView(request, response, "/WEB-INF/views/son/Gift_catalog.jsp", "gifts",
                "Quản lý hoa & quà tặng | L'Amour Ops",
                "Quản lý hoa tươi & quà tặng",
                "Danh mục hoa, quà và lịch trao quà theo đơn đặt bàn (Hibernate)");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String action = SonPaths.action(request);
        String back = LIST_URL;
        try {
            switch (action) {
                case "add" -> {
                    Gift_catalog g = readForm(request, new Gift_catalog());
                    giftCataRepo.add(g);
                    FlashMessageUtil.setSuccess(request, "Đã thêm \"" + g.getGiftName() + "\".");
                }
                case "update" -> {
                    Integer id = getIntOrNull(request, "giftId");
                    back = "/admin/gift_catalog/view-update?giftId=" + id;
                    Gift_catalog g = giftCataRepo.getOne(id);
                    if (g == null) throw new IllegalArgumentException("Không tìm thấy hoa / quà cần cập nhật.");
                    giftCataRepo.update(readForm(request, g));
                    FlashMessageUtil.setSuccess(request, "Đã cập nhật \"" + g.getGiftName() + "\".");
                    back = LIST_URL;
                }
                case "delete" -> {
                    giftCataRepo.delete(getIntOrNull(request, "giftId"));
                    FlashMessageUtil.setSuccess(request, "Đã xóa hoa / quà.");
                }
                case "update-order" -> {
                    // Sua thiep & gio trao qua cua 1 don (dung lai service JDBC co san)
                    int giftOrderId = getInt(request, "giftOrderId", 0);
                    scheduleService.updateGiftOrderSchedule(giftOrderId, getStr(request, "cardMessageContent"),
                            getTime(request, "deliveryTimeSpot"), getCurrentUserId(request));
                    FlashMessageUtil.setSuccess(request, "Đã cập nhật lịch trao hoa / quà của đơn #" + giftOrderId + ".");
                    back = LIST_URL + "#giftOrders";
                }
                default -> { /* khong ro thao tac */ }
            }
        } catch (IllegalArgumentException | com.romanticdining.service.BusinessException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi luu hoa & qua", ex);
            FlashMessageUtil.setError(request, "Lỗi lưu hoa / quà: " + SonPaths.rootMessage(ex));
        }
        redirectTo(request, response, back);
    }

    private Gift_catalog readForm(HttpServletRequest request, Gift_catalog g) throws IOException, ServletException {
        g.setGiftName(getStr(request, "giftName"));
        g.setCategory(getStr(request, "category"));
        g.setDescription(getStr(request, "description"));
        g.setPrice(getDecimal(request, "price"));
        g.setImageUrl(uploadImage(request, "imageFile", "cakes", "imageUrl"));
        return g;
    }
}
