package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.DecorServiceItem;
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
 * Admin Themes, Gallery, Decor Services & Customer Decor Request Approval Controller:
 *   - /admin/themes
 *   - /admin/decor/requests
 */
@WebServlet(name = "AdminThemeDecorServlet", urlPatterns = {"/admin/themes", "/admin/decor/requests"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminThemeDecorServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminThemeDecorServlet.class);
    private final ThemeDecorService service = new ThemeDecorService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("isDashboardLayout", true);

        if ("/admin/decor/requests".equals(req.getServletPath())) {
            String statusFilter = ValidationUtil.trimOrNull(req.getParameter("status"));
            try {
                req.setAttribute("requests", service.findDecorRequests(statusFilter));
            } catch (SQLException ex) {
                LOGGER.error("Error loading decor requests", ex);
                FlashMessageUtil.setError(req, "Không thể tải danh sách yêu cầu trang trí.");
            }
            req.setAttribute("statusFilter", statusFilter);
            req.setAttribute("activeSidebar", "decor-requests");
            req.setAttribute("pageTitle", "Duyệt mẫu Trang trí | L'Amour Ops");
            req.setAttribute("pageHeading", "Duyệt Yêu cầu & Mẫu Thiết kế Trang trí");
            req.setAttribute("pageSubtitle", "Gửi ảnh mẫu thiết kế duyệt cuối và cập nhật trạng thái PENDING → APPROVED / REJECTED");
            req.getRequestDispatcher("/WEB-INF/views/admin/decor-requests.jsp").forward(req, resp);
            return;
        }

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        try {
            req.setAttribute("themes", service.findThemes(keyword, "id"));
            req.setAttribute("decorServices", service.findDecorServices(null, null, null, "category"));
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin themes", ex);
            FlashMessageUtil.setError(req, "Không thể tải chủ đề và dịch vụ trang trí.");
        }
        req.setAttribute("keyword", keyword);
        req.setAttribute("activeSidebar", "themes");
        req.setAttribute("pageTitle", "Quản lý Chủ đề & Trang trí | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Chủ đề Hẹn hò & Dịch vụ Trang trí");
        req.setAttribute("pageSubtitle", "Thiết lập chủ đề, thư viện hình mẫu và đơn giá hạng mục hoa, nến, bóng bay, đèn LED");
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
                service.addGalleryImage(themeId, imgUrl, req.getParameter("colorTone"), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã thêm hình ảnh mẫu cho chủ đề.");

            } else if ("deleteGallery".equals(action)) {
                service.deleteGalleryImage(ValidationUtil.parseIntOrDefault(req.getParameter("galleryId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa hình mẫu.");

            } else if ("saveService".equals(action)) {
                DecorServiceItem item = new DecorServiceItem();
                item.setServiceId(ValidationUtil.parseIntOrDefault(req.getParameter("serviceId"), 0));
                item.setServiceCode(req.getParameter("serviceCode"));
                item.setServiceName(req.getParameter("serviceName"));
                item.setCategory(req.getParameter("category"));
                item.setUnitPrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("unitPrice")));
                service.saveDecorService(item, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu dịch vụ trang trí.");

            } else if ("deleteService".equals(action)) {
                service.deleteDecorService(ValidationUtil.parseIntOrDefault(req.getParameter("serviceId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa dịch vụ trang trí.");

            } else if ("reviewRequest".equals(action)) {
                int decorReqId = ValidationUtil.parseIntOrDefault(req.getParameter("decorRequestId"), 0);
                String status = req.getParameter("status");
                String proofUrl = ValidationUtil.trimOrNull(req.getParameter("proofUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("proofFile");
                    String uploaded = FileUploadUtil.saveImage(part, getServletContext(), "proofs");
                    if (uploaded != null) proofUrl = uploaded;
                }
                service.reviewDecorRequest(decorReqId, status, proofUrl, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật duyệt yêu cầu trang trí #" + decorReqId + " -> " + status);
                resp.sendRedirect(req.getContextPath() + "/admin/decor/requests");
                return;
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin theme/decor error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu dữ liệu chủ đề/trang trí.");
        }

        if ("/admin/decor/requests".equals(req.getServletPath())) {
            resp.sendRedirect(req.getContextPath() + "/admin/decor/requests");
        } else {
            resp.sendRedirect(req.getContextPath() + "/admin/themes");
        }
    }
}
