package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.RomanticTheme;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.ThemeDecorService;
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
 * Admin Romantic Themes & Sample Gallery Management (/admin/themes) — Separated from Admin Decor (/admin/decor).
 */
@WebServlet(name = "AdminThemeServlet", urlPatterns = {"/admin/themes"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminThemeServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminThemeServlet.class);
    private final ThemeDecorService service = new ThemeDecorService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("isDashboardLayout", true);

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String themeCategory = ValidationUtil.trimOrNull(req.getParameter("themeCategory"));
        Integer galleryThemeId = ValidationUtil.parseIntOrNull(req.getParameter("galleryThemeId"));

        try {
            req.setAttribute("themes", service.findThemes(keyword, themeCategory, "id"));
            req.setAttribute("allThemes", service.findThemes(null, null, "id"));
            req.setAttribute("galleryImages", service.findGalleryImages(galleryThemeId));
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin themes and gallery", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh mục chủ đề và hình ảnh mẫu.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("themeCategory", themeCategory);
        req.setAttribute("galleryThemeId", galleryThemeId);
        req.setAttribute("activeSidebar", "themes");
        req.setAttribute("pageTitle", "Quản lý Chủ đề & Hình ảnh mẫu | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Chủ đề Hẹn hò & Thư viện Hình ảnh mẫu");
        req.setAttribute("pageSubtitle", "Thiết lập 7 nhóm chủ đề hẹn hò, tông màu chuẩn và quản lý thư viện hình ảnh mẫu");
        req.getRequestDispatcher("/WEB-INF/views/admin/themes.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");

        try {
            if ("saveTheme".equals(action)) {
                RomanticTheme t = new RomanticTheme();
                t.setThemeId(ValidationUtil.parseIntOrDefault(req.getParameter("themeId"), 0));
                t.setThemeCode(req.getParameter("themeCode"));
                t.setThemeName(req.getParameter("themeName"));
                t.setThemeCategory(req.getParameter("themeCategory"));
                t.setDefaultColorTone(req.getParameter("defaultColorTone"));
                t.setDescription(req.getParameter("description"));
                t.setBasePrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("basePrice")));
                service.saveTheme(t, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu chủ đề hẹn hò thành công.");

            } else if ("deleteTheme".equals(action)) {
                service.deleteTheme(ValidationUtil.parseIntOrDefault(req.getParameter("themeId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa chủ đề hẹn hò.");

            } else if ("addGallery".equals(action)) {
                int themeId = ValidationUtil.parseIntOrDefault(req.getParameter("themeId"), 0);
                String imgUrl = ValidationUtil.trimOrNull(req.getParameter("imageUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("imageFile");
                    String uploaded = FileUploadUtil.saveImage(part, getServletContext(), "themes");
                    if (uploaded != null) imgUrl = uploaded;
                }
                boolean isPrimary = "1".equals(req.getParameter("isPrimary")) || "on".equals(req.getParameter("isPrimary"));
                service.addGalleryImage(themeId, imgUrl, req.getParameter("colorTone"), req.getParameter("caption"), isPrimary, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã thêm hình ảnh mẫu cho chủ đề.");

            } else if ("updateGallery".equals(action)) {
                int galleryId = ValidationUtil.parseIntOrDefault(req.getParameter("galleryId"), 0);
                int themeId = ValidationUtil.parseIntOrDefault(req.getParameter("themeId"), 0);
                String imgUrl = ValidationUtil.trimOrNull(req.getParameter("imageUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("imageFile");
                    String uploaded = FileUploadUtil.saveImage(part, getServletContext(), "themes");
                    if (uploaded != null) imgUrl = uploaded;
                }
                boolean isPrimary = "1".equals(req.getParameter("isPrimary")) || "on".equals(req.getParameter("isPrimary"));
                service.updateGalleryImage(galleryId, themeId, imgUrl, req.getParameter("colorTone"), req.getParameter("caption"), isPrimary, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật hình ảnh mẫu.");

            } else if ("deleteGallery".equals(action)) {
                service.deleteGalleryImage(ValidationUtil.parseIntOrDefault(req.getParameter("galleryId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa hình ảnh mẫu.");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin theme error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu dữ liệu chủ đề / hình ảnh mẫu.");
        }

        resp.sendRedirect(req.getContextPath() + "/admin/themes");
    }
}
