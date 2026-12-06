package com.romanticdining.controller;

import com.romanticdining.entity.CakeItem;
import com.romanticdining.entity.GiftItem;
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
import java.sql.SQLException;

/**
 * Admin Cake Catalog, Gift Catalog & Scheduled Cake/Gift Order Management (/admin/cakes, /admin/gifts).
 */
@WebServlet(name = "AdminCakeGiftServlet", urlPatterns = {"/admin/cakes", "/admin/gifts"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminCakeGiftServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminCakeGiftServlet.class);
    private final CakeGiftService service = new CakeGiftService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        try {
            req.setAttribute("cakes", service.findCakes(null, null, null, null, null, "price_asc"));
            req.setAttribute("gifts", service.findGifts(null, null, null, "price_asc"));
            req.setAttribute("cakeOrders", service.getScheduledCakeOrders());
            req.setAttribute("giftOrders", service.getScheduledGiftOrders());
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin cakes and gifts", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh mục bánh, hoa và quà tặng.");
        }

        forwardAdminView(req, resp, "/WEB-INF/views/admin/cakes-gifts.jsp", "cakes",
                "Quản lý bánh, hoa & quà tặng | L'Amour Ops",
                "Quản lý bánh sự kiện, hoa & quà tặng",
                "Danh mục bánh kem, bó hoa/quà tặng và lịch phục vụ bất ngờ theo đơn đặt bàn");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");

        try {
            if ("saveCake".equals(action)) {
                CakeItem c = new CakeItem();
                c.setCakeId(getInt(req, "cakeId", 0));
                c.setCakeName(req.getParameter("cakeName"));
                c.setCategory(req.getParameter("category"));
                c.setFlavor(req.getParameter("flavor"));
                c.setSize(req.getParameter("size"));
                c.setBasePrice(getDecimal(req, "basePrice"));
                c.setImageUrl(uploadImage(req, "imageFile", "cakes", "imageUrl"));
                service.saveCake(c, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu mẫu bánh kem.");

            } else if ("deleteCake".equals(action)) {
                service.deleteCake(getInt(req, "cakeId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa mẫu bánh kem.");

            } else if ("saveGift".equals(action)) {
                GiftItem g = new GiftItem();
                g.setGiftId(getInt(req, "giftId", 0));
                g.setGiftName(req.getParameter("giftName"));
                g.setCategory(req.getParameter("category"));
                g.setDescription(req.getParameter("description"));
                g.setPrice(getDecimal(req, "price"));
                g.setImageUrl(uploadImage(req, "imageFile", "cakes", "imageUrl"));
                service.saveGift(g, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu mẫu hoa/quà tặng.");

            } else if ("deleteGift".equals(action)) {
                service.deleteGift(getInt(req, "giftId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa hoa/quà tặng.");

            } else if ("updateCakeOrder".equals(action)) {
                service.updateCakeOrderSchedule(
                        getInt(req, "cakeOrderId", 0),
                        req.getParameter("customWrittenText"),
                        getTime(req, "surpriseServingTime"),
                        actorId
                );
                FlashMessageUtil.setSuccess(req, "Đã cập nhật lịch mang bánh bất ngờ.");

            } else if ("updateGiftOrder".equals(action)) {
                service.updateGiftOrderSchedule(
                        getInt(req, "giftOrderId", 0),
                        req.getParameter("cardMessageContent"),
                        getTime(req, "deliveryTimeSpot"),
                        actorId
                );
                FlashMessageUtil.setSuccess(req, "Đã cập nhật lịch trao hoa/quà.");
            }
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin cake/gift write error", ex,
                    "Lỗi lưu dữ liệu bánh/quà tặng.");
        }

        redirectTo(req, resp, "/admin/cakes");
    }
}
