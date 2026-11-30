package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.AdminUserService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;

/**
 * Admin/Staff Customer Management Controller:
 *   - GET  /admin/customers          (list + search by name/phone/email + status filter)
 *   - GET  /admin/customers/detail   (profile + bookings + payments + anniversaries + partner preferences)
 *   - POST /admin/customers          (lock / unlock customer account with audit log)
 */
@WebServlet(name = "AdminCustomerServlet", urlPatterns = {"/admin/customers", "/admin/customers/detail"})
public class AdminCustomerServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminCustomerServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "customers");

        String servletPath = req.getServletPath();
        if ("/admin/customers/detail".equals(servletPath)) {
            Integer customerId = ValidationUtil.parseIntOrNull(req.getParameter("id"));
            if (customerId == null) {
                FlashMessageUtil.setError(req, "Mã khách hàng không hợp lệ.");
                resp.sendRedirect(req.getContextPath() + "/admin/customers");
                return;
            }
            try {
                AdminUserService.CustomerDetailView detail = adminUserService.getCustomerDetail(customerId);
                req.setAttribute("customer", detail.customer());
                req.setAttribute("anniversaries", detail.anniversaries());
                req.setAttribute("preferences", detail.preferences());
                req.setAttribute("bookings", detail.bookings());
                req.setAttribute("payments", detail.payments());
                req.setAttribute("pageTitle", "Chi tiết Khách hàng | L'Amour Ops");
                req.setAttribute("pageHeading", "Hồ sơ Khách hàng #" + customerId);
                req.setAttribute("pageSubtitle", detail.customer().getFullName() + " · " + detail.customer().getEmail());
                req.getRequestDispatcher("/WEB-INF/views/admin/customer-detail.jsp").forward(req, resp);
            } catch (BusinessException ex) {
                FlashMessageUtil.setError(req, ex.getMessage());
                resp.sendRedirect(req.getContextPath() + "/admin/customers");
            } catch (SQLException ex) {
                LOGGER.error("Error loading customer detail", ex);
                FlashMessageUtil.setError(req, "Lỗi truy vấn thông tin chi tiết khách hàng.");
                resp.sendRedirect(req.getContextPath() + "/admin/customers");
            }
            return;
        }

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String status = ValidationUtil.trimOrNull(req.getParameter("status"));
        try {
            req.setAttribute("customers", adminUserService.searchCustomers(keyword, status));
        } catch (SQLException ex) {
            LOGGER.error("Error listing customers", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách khách hàng.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("statusFilter", status);
        req.setAttribute("pageTitle", "Quản lý Khách hàng | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Tài khoản Khách hàng");
        req.setAttribute("pageSubtitle", "Tra cứu hồ sơ cặp đôi, lịch sử đặt bàn/thanh toán và kiểm soát trạng thái tài khoản");
        req.getRequestDispatcher("/WEB-INF/views/admin/customers.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        Integer targetId = ValidationUtil.parseIntOrNull(req.getParameter("userId"));
        String returnTo = req.getParameter("returnTo");

        try {
            if (targetId == null) {
                throw new BusinessException("Thiếu mã tài khoản khách hàng.");
            }
            if ("lock".equals(action)) {
                adminUserService.toggleAccountLock(targetId, true, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã khóa tài khoản khách hàng #" + targetId + " và ghi nhận Audit Log.");
            } else if ("unlock".equals(action)) {
                adminUserService.toggleAccountLock(targetId, false, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã mở khóa tài khoản khách hàng #" + targetId + " và ghi nhận Audit Log.");
            } else {
                FlashMessageUtil.setWarning(req, "Thao tác không hợp lệ.");
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Customer lock/unlock failed", ex);
            FlashMessageUtil.setError(req, "Lỗi cập nhật trạng thái tài khoản khách hàng.");
        }

        if ("detail".equals(returnTo) && targetId != null) {
            resp.sendRedirect(req.getContextPath() + "/admin/customers/detail?id=" + targetId);
        } else {
            resp.sendRedirect(req.getContextPath() + "/admin/customers");
        }
    }
}
