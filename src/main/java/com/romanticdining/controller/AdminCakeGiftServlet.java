package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.CakeItem;
import com.romanticdining.entity.GiftItem;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.CakeGiftService;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.Part;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;

/**
 * Admin Cake Catalog, Gift Catalog & Scheduled Cake/Gift Order Management (/admin/cakes, /admin/gifts).
 */
@WebServlet(name = "AdminCakeGiftServlet", urlPatterns = {"/admin/cakes", "/admin/gifts"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminCakeGiftServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminCakeGiftServlet.class);
    private final CakeGiftService service = new CakeGiftService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        try {
            req.setAttribute("cakes", service.findCakes(null, null, null, null, null, "price_asc"));
            req.setAttribute("gifts", service.findGifts(null, null, null, "price_asc"));
            req.setAttribute("cakeOrders", service.getScheduledCakeOrders());
            req.setAttribute("giftOrders", service.getScheduledGiftOrders());
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin cakes and gifts", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh mục bánh, hoa và quà tặng.");
        }

        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "cakes");
        req.setAttribute("pageTitle", "Quản lý Bánh, Hoa & Quà tặng | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Bánh sự kiện, Hoa & Quà tặng");
        req.setAttribute("pageSubtitle", "Danh mục bánh kem, bó hoa/quà tặng và lịch phục vụ bất ngờ theo đơn đặt bàn");
        req.getRequestDispatcher("/WEB-INF/views/admin/cakes-gifts.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");

        try {
            if ("saveCake".equals(action)) {
                CakeItem c = new CakeItem();
                c.setCakeId(ValidationUtil.parseIntOrDefault(req.getParameter("cakeId"), 0));
                c.setCakeName(req.getParameter("cakeName"));
                c.setCategory(req.getParameter("category"));
                c.setFlavor(req.getParameter("flavor"));
                c.setSize(req.getParameter("size"));
                c.setBasePrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("basePrice")));
                String imgUrl = ValidationUtil.trimOrNull(req.getParameter("imageUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("imageFile");
                    String uploaded = FileUploadUtil.saveImage(part, getServletContext(), "cakes");
                    if (uploaded != null) imgUrl = uploaded;
                }
                c.setImageUrl(imgUrl);
                service.saveCake(c, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu mẫu bánh kem.");

            } else if ("deleteCake".equals(action)) {
                service.deleteCake(ValidationUtil.parseIntOrDefault(req.getParameter("cakeId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa mẫu bánh kem.");

            } else if ("saveGift".equals(action)) {
                GiftItem g = new GiftItem();
                g.setGiftId(ValidationUtil.parseIntOrDefault(req.getParameter("giftId"), 0));
                g.setGiftName(req.getParameter("giftName"));
                g.setCategory(req.getParameter("category"));
                g.setDescription(req.getParameter("description"));
                g.setPrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("price")));
                String imgUrl = ValidationUtil.trimOrNull(req.getParameter("imageUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("imageFile");
                    String uploaded = FileUploadUtil.saveImage(part, getServletContext(), "cakes");
                    if (uploaded != null) imgUrl = uploaded;
                }
                g.setImageUrl(imgUrl);
                service.saveGift(g, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu mẫu hoa/quà tặng.");

            } else if ("deleteGift".equals(action)) {
                service.deleteGift(ValidationUtil.parseIntOrDefault(req.getParameter("giftId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa hoa/quà tặng.");

            } else if ("updateCakeOrder".equals(action)) {
                service.updateCakeOrderSchedule(
                        ValidationUtil.parseIntOrDefault(req.getParameter("cakeOrderId"), 0),
                        req.getParameter("customWrittenText"),
                        ValidationUtil.parseTimeOrNull(req.getParameter("surpriseServingTime")),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã cập nhật lịch mang bánh bất ngờ.");

            } else if ("updateGiftOrder".equals(action)) {
                service.updateGiftOrderSchedule(
                        ValidationUtil.parseIntOrDefault(req.getParameter("giftOrderId"), 0),
                        req.getParameter("cardMessageContent"),
                        ValidationUtil.parseTimeOrNull(req.getParameter("deliveryTimeSpot")),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã cập nhật lịch trao hoa/quà.");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin cake/gift write error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu dữ liệu bánh/quà tặng.");
        }

        resp.sendRedirect(req.getContextPath() + "/admin/cakes");
    }
}
