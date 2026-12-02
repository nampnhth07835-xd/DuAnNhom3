package com.romanticdining.controller;

import com.romanticdining.entity.DecorServiceItem;
import com.romanticdining.entity.RomanticTheme;
import com.romanticdining.service.ThemeDecorService;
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
 * Admin Themes, Gallery, Decor Services & Customer Decor Request Approval Controller:
 *   - /admin/themes
 *   - /admin/decor/requests
 */
@WebServlet(name = "AdminThemeDecorServlet", urlPatterns = {"/admin/themes", "/admin/decor/requests"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminThemeDecorServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminThemeDecorServlet.class);
    private final ThemeDecorService service = new ThemeDecorService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);

        if ("/admin/decor/requests".equals(req.getServletPath())) {
            String statusFilter = getStr(req, "status");
            try {
                req.setAttribute("requests", service.findDecorRequests(statusFilter));
            } catch (SQLException ex) {
                LOGGER.error("Error loading decor requests", ex);
                FlashMessageUtil.setError(req, "Không thể tải danh sách yêu cầu trang trí.");
            }
            req.setAttribute("statusFilter", statusFilter);
            forwardAdminView(req, resp, "/WEB-INF/views/admin/decor-requests.jsp", "decor-requests",
                    "Duyệt mẫu Trang trí | L'Amour Ops",
                    "Duyệt Yêu cầu & Mẫu Thiết kế Trang trí",
                    "Gửi ảnh mẫu thiết kế duyệt cuối và cập nhật trạng thái PENDING → APPROVED / REJECTED");
            return;
        }

        String keyword = getStr(req, "keyword");
        try {
            req.setAttribute("themes", service.findThemes(keyword, "id"));
            req.setAttribute("decorServices", service.findDecorServices(null, null, null, "category"));
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin themes", ex);
            FlashMessageUtil.setError(req, "Không thể tải chủ đề và dịch vụ trang trí.");
        }
        req.setAttribute("keyword", keyword);
        forwardAdminView(req, resp, "/WEB-INF/views/admin/themes.jsp", "themes",
                "Quản lý Chủ đề & Trang trí | L'Amour Ops",
                "Quản lý Chủ đề Hẹn hò & Dịch vụ Trang trí",
                "Thiết lập chủ đề, thư viện hình mẫu và đơn giá hạng mục hoa, nến, bóng bay, đèn LED");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");

        try {
            if ("saveTheme".equals(action)) {
                RomanticTheme t = new RomanticTheme();
                t.setThemeId(getInt(req, "themeId", 0));
                t.setThemeCode(req.getParameter("themeCode"));
                t.setThemeName(req.getParameter("themeName"));
                t.setDescription(req.getParameter("description"));
                t.setBasePrice(getDecimal(req, "basePrice"));
                service.saveTheme(t, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu chủ đề hẹn hò thành công.");

            } else if ("deleteTheme".equals(action)) {
                service.deleteTheme(getInt(req, "themeId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa chủ đề hẹn hò.");

            } else if ("addGallery".equals(action)) {
                int themeId = getInt(req, "themeId", 0);
                String imgUrl = uploadImage(req, "imageFile", "themes", "imageUrl");
                service.addGalleryImage(themeId, imgUrl, req.getParameter("colorTone"), actorId);
                FlashMessageUtil.setSuccess(req, "Đã thêm hình ảnh mẫu cho chủ đề.");

            } else if ("deleteGallery".equals(action)) {
                service.deleteGalleryImage(getInt(req, "galleryId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa hình mẫu.");

            } else if ("saveService".equals(action)) {
                DecorServiceItem item = new DecorServiceItem();
                item.setServiceId(getInt(req, "serviceId", 0));
                item.setServiceCode(req.getParameter("serviceCode"));
                item.setServiceName(req.getParameter("serviceName"));
                item.setCategory(req.getParameter("category"));
                item.setUnitPrice(getDecimal(req, "unitPrice"));
                service.saveDecorService(item, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu dịch vụ trang trí.");

            } else if ("deleteService".equals(action)) {
                service.deleteDecorService(getInt(req, "serviceId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa dịch vụ trang trí.");

            } else if ("reviewRequest".equals(action)) {
                int decorReqId = getInt(req, "decorRequestId", 0);
                String status = req.getParameter("status");
                String proofUrl = uploadImage(req, "proofFile", "proofs", "proofUrl");
                service.reviewDecorRequest(decorReqId, status, proofUrl, actorId);
                redirectSuccess(req, resp, "/admin/decor/requests",
                        "Đã cập nhật duyệt yêu cầu trang trí #" + decorReqId + " -> " + status);
                return;
            }
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin theme/decor error", ex,
                    "Lỗi lưu dữ liệu chủ đề/trang trí.");
        }

        if ("/admin/decor/requests".equals(req.getServletPath())) {
            redirectTo(req, resp, "/admin/decor/requests");
        } else {
            redirectTo(req, resp, "/admin/themes");
        }
    }
}
