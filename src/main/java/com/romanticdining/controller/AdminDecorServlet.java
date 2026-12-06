package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.DecorServiceItem;
import com.romanticdining.entity.DecorStyle;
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
 * Admin Decor Services, Decor Styles & Customer Decor Request Approval Controller:
 *   - /admin/decor
 *   - /admin/decor/requests
 */
@WebServlet(name = "AdminDecorServlet", urlPatterns = {"/admin/decor", "/admin/decor/requests"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminDecorServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminDecorServlet.class);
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
            req.setAttribute("pageTitle", "Duyệt yêu cầu trang trí | L'Amour Ops");
            req.setAttribute("pageHeading", "Duyệt yêu cầu & mẫu thiết kế trang trí");
            req.setAttribute("pageSubtitle", "Xem yêu cầu chủ đề riêng, ảnh mẫu tham khảo, hạng mục chọn kèm và gửi ảnh duyệt cuối");
            req.getRequestDispatcher("/WEB-INF/views/admin/decor-requests.jsp").forward(req, resp);
            return;
        }

        String category = ValidationUtil.trimOrNull(req.getParameter("category"));
        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        try {
            req.setAttribute("decorServices", service.findDecorServices(category, keyword, null, null, "category"));
            req.setAttribute("decorStyles", service.findDecorStyles(false));
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin decor catalog", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh mục dịch vụ và phong cách trang trí.");
        }

        req.setAttribute("categoryFilter", category);
        req.setAttribute("keyword", keyword);
        req.setAttribute("activeSidebar", "decor");
        req.setAttribute("pageTitle", "Quản lý dịch vụ & phong cách trang trí | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý dịch vụ trang trí & phong cách bày trí");
        req.setAttribute("pageSubtitle", "Quản lý 11 nhóm dịch vụ trang trí (hoa, nến, bóng bay, đèn dây, đèn LED, lối đi, phòng riêng...) và phong cách trang trí bàn");
        req.getRequestDispatcher("/WEB-INF/views/admin/decor.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        User actor = SessionKeys.getAdminUser(req);
        String action = req.getParameter("action");

        try {
            if ("saveService".equals(action)) {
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

            } else if ("saveStyle".equals(action)) {
                DecorStyle style = new DecorStyle();
                style.setStyleId(ValidationUtil.parseIntOrDefault(req.getParameter("styleId"), 0));
                style.setStyleCode(req.getParameter("styleCode"));
                style.setStyleName(req.getParameter("styleName"));
                style.setDescription(req.getParameter("description"));
                style.setDefaultColorTone(req.getParameter("defaultColorTone"));
                style.setSurchargePrice(ValidationUtil.parseBigDecimalOrNull(req.getParameter("surchargePrice")));
                style.setActive(!"0".equals(req.getParameter("isActive")));
                String previewUrl = ValidationUtil.trimOrNull(req.getParameter("previewImageUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("previewImageFile");
                    String uploaded = FileUploadUtil.saveImage(part, getServletContext(), "decor-styles");
                    if (uploaded != null) previewUrl = uploaded;
                }
                style.setPreviewImageUrl(previewUrl);
                service.saveDecorStyle(style, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu phong cách trang trí.");

            } else if ("deleteStyle".equals(action)) {
                service.deleteDecorStyle(ValidationUtil.parseIntOrDefault(req.getParameter("styleId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa phong cách trang trí.");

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
                FlashMessageUtil.setSuccess(req, "APPROVED".equals(status) ? "Đã duyệt mẫu trang trí."
                        : ("REJECTED".equals(status) ? "Đã từ chối mẫu trang trí." : "Đã chuyển mẫu trang trí về chờ duyệt."));
                Integer backToBooking = ValidationUtil.parseIntOrNull(req.getParameter("returnBookingId"));
                resp.sendRedirect(req.getContextPath() + (backToBooking != null
                        ? "/admin/checkin/detail?id=" + backToBooking : "/admin/decor/requests"));
                return;
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin decor error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu dữ liệu dịch vụ / phong cách trang trí.");
        }

        if ("/admin/decor/requests".equals(req.getServletPath())) {
            resp.sendRedirect(req.getContextPath() + "/admin/decor/requests");
        } else {
            resp.sendRedirect(req.getContextPath() + "/admin/decor");
        }
    }
}
