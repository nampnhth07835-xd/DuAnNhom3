package com.romanticdining.controller;

import com.romanticdining.service.AdminUserService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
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
public class AdminCustomerServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminCustomerServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);

        if ("/admin/customers/detail".equals(req.getServletPath())) {
            Integer customerId = getIntOrNull(req, "id");
            if (customerId == null) {
                redirectError(req, resp, "/admin/customers", "Mã khách hàng không hợp lệ.");
                return;
            }
            try {
                AdminUserService.CustomerDetailView detail = adminUserService.getCustomerDetail(customerId);
                req.setAttribute("customer", detail.customer());
                req.setAttribute("anniversaries", detail.anniversaries());
                req.setAttribute("preferences", detail.preferences());
                req.setAttribute("bookings", detail.bookings());
                req.setAttribute("payments", detail.payments());
                forwardAdminView(req, resp, "/WEB-INF/views/admin/customer-detail.jsp", "customers",
                        "Chi tiết khách hàng | L'Amour Ops",
                        "Hồ sơ khách hàng #" + customerId,
                        detail.customer().getFullName() + " · " + detail.customer().getEmail());
            } catch (Exception ex) {
                handleWriteError(req, LOGGER, "Error loading customer detail", ex,
                        "Lỗi truy vấn thông tin chi tiết khách hàng.");
                redirectTo(req, resp, "/admin/customers");
            }
            return;
        }

        String keyword = getStr(req, "keyword");
        String status = getStr(req, "status");
        try {
            req.setAttribute("customers", adminUserService.searchCustomers(keyword, status));
        } catch (SQLException ex) {
            LOGGER.error("Error listing customers", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách khách hàng.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("statusFilter", status);
        forwardAdminView(req, resp, "/WEB-INF/views/admin/customers.jsp", "customers",
                "Quản lý khách hàng | L'Amour Ops",
                "Quản lý tài khoản khách hàng",
                "Tra cứu hồ sơ cặp đôi, lịch sử đặt bàn/thanh toán và kiểm soát trạng thái tài khoản");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        Integer targetId = getIntOrNull(req, "userId");
        String returnTo = getStr(req, "returnTo");

        try {
            if (targetId == null) {
                throw new BusinessException("Thiếu mã tài khoản khách hàng.");
            }
            if ("lock".equals(action)) {
                adminUserService.toggleAccountLock(targetId, true, actorId);
                FlashMessageUtil.setSuccess(req, "Đã khóa tài khoản khách hàng #" + targetId + " và ghi nhận Audit Log.");
            } else if ("unlock".equals(action)) {
                adminUserService.toggleAccountLock(targetId, false, actorId);
                FlashMessageUtil.setSuccess(req, "Đã mở khóa tài khoản khách hàng #" + targetId + " và ghi nhận Audit Log.");
            } else {
                FlashMessageUtil.setWarning(req, "Thao tác không hợp lệ.");
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Customer lock/unlock failed", ex,
                    "Lỗi cập nhật trạng thái tài khoản khách hàng.");
        }

        if ("detail".equals(returnTo) && targetId != null) {
            redirectTo(req, resp, "/admin/customers/detail?id=" + targetId);
        } else {
            redirectTo(req, resp, "/admin/customers");
        }
    }
}
