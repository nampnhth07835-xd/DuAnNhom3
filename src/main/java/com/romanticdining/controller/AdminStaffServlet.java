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
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * Admin Staff HR Controller (ADMIN only via AuthFilter):
 *   - GET  /admin/staff          (search staff by keyword, role, status)
 *   - GET  /admin/staff/detail   (staff info, assigned roles, personal staff_audit_logs)
 *   - POST /admin/staff          (create, update, lock, unlock staff + transactional audit log)
 */
@WebServlet(name = "AdminStaffServlet", urlPatterns = {"/admin/staff", "/admin/staff/detail"})
public class AdminStaffServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminStaffServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "staff");

        if ("/admin/staff/detail".equals(req.getServletPath())) {
            Integer staffId = ValidationUtil.parseIntOrNull(req.getParameter("id"));
            if (staffId == null) {
                FlashMessageUtil.setError(req, "Mã nhân sự không hợp lệ.");
                resp.sendRedirect(req.getContextPath() + "/admin/staff");
                return;
            }
            try {
                AdminUserService.StaffDetailView detail = adminUserService.getStaffDetail(staffId);
                req.setAttribute("staff", detail.staff());
                req.setAttribute("allStaffRoles", detail.allStaffRoles());
                req.setAttribute("recentLogs", detail.recentLogs());
                req.setAttribute("pageTitle", "Chi tiết Nhân sự | L'Amour Ops");
                req.setAttribute("pageHeading", "Hồ sơ Nhân sự #" + staffId);
                req.setAttribute("pageSubtitle", detail.staff().getFullName() + " · Lịch sử thao tác và phân quyền");
                req.getRequestDispatcher("/WEB-INF/views/admin/staff-detail.jsp").forward(req, resp);
            } catch (BusinessException ex) {
                FlashMessageUtil.setError(req, ex.getMessage());
                resp.sendRedirect(req.getContextPath() + "/admin/staff");
            } catch (SQLException ex) {
                LOGGER.error("Failed loading staff detail", ex);
                FlashMessageUtil.setError(req, "Không thể tải hồ sơ nhân sự.");
                resp.sendRedirect(req.getContextPath() + "/admin/staff");
            }
            return;
        }

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String roleCode = ValidationUtil.trimOrNull(req.getParameter("roleCode"));
        String status = ValidationUtil.trimOrNull(req.getParameter("status"));

        try {
            req.setAttribute("staffList", adminUserService.searchStaff(keyword, roleCode, status));
            req.setAttribute("staffRoles", adminUserService.getStaffRoles());
        } catch (SQLException ex) {
            LOGGER.error("Failed listing staff", ex);
            FlashMessageUtil.setError(req, "Lỗi tải danh sách nhân sự nhà hàng.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("roleCodeFilter", roleCode);
        req.setAttribute("statusFilter", status);
        req.setAttribute("pageTitle", "Quản lý Nhân sự | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Nhân sự Nhà hàng");
        req.setAttribute("pageSubtitle", "Tạo tài khoản nhân viên, cập nhật thông tin, khóa/mở khóa và theo dõi hoạt động");
        req.getRequestDispatcher("/WEB-INF/views/admin/staff.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        Integer targetId = ValidationUtil.parseIntOrNull(req.getParameter("userId"));
        String returnTo = req.getParameter("returnTo");

        try {
            if ("create".equals(action)) {
                List<Integer> roleIds = parseRoleIds(req.getParameterValues("roleIds"));
                LocalDate dob = ValidationUtil.parseDateOrNull(req.getParameter("dob"));
                int newId = adminUserService.createStaff(
                        req.getParameter("fullName"),
                        req.getParameter("email"),
                        req.getParameter("phoneNumber"),
                        dob,
                        req.getParameter("password"),
                        roleIds,
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã tạo tài khoản nhân sự #" + newId + " thành công.");

            } else if ("update".equals(action)) {
                if (targetId == null) throw new BusinessException("Thiếu mã nhân sự.");
                LocalDate dob = ValidationUtil.parseDateOrNull(req.getParameter("dob"));
                adminUserService.updateStaff(
                        targetId,
                        req.getParameter("fullName"),
                        req.getParameter("email"),
                        req.getParameter("phoneNumber"),
                        dob,
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Cập nhật thông tin nhân sự #" + targetId + " thành công.");

            } else if ("lock".equals(action)) {
                if (targetId == null) throw new BusinessException("Thiếu mã nhân sự.");
                adminUserService.toggleAccountLock(targetId, true, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã khóa tài khoản nhân sự #" + targetId + ".");

            } else if ("unlock".equals(action)) {
                if (targetId == null) throw new BusinessException("Thiếu mã nhân sự.");
                adminUserService.toggleAccountLock(targetId, false, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã mở khóa tài khoản nhân sự #" + targetId + ".");

            } else {
                FlashMessageUtil.setWarning(req, "Thao tác không được hỗ trợ.");
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Staff management write error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu dữ liệu nhân sự vào cơ sở dữ liệu.");
        }

        if ("detail".equals(returnTo) && targetId != null) {
            resp.sendRedirect(req.getContextPath() + "/admin/staff/detail?id=" + targetId);
        } else {
            resp.sendRedirect(req.getContextPath() + "/admin/staff");
        }
    }

    private List<Integer> parseRoleIds(String[] rawValues) {
        List<Integer> ids = new ArrayList<>();
        if (rawValues != null) {
            for (String v : rawValues) {
                Integer id = ValidationUtil.parseIntOrNull(v);
                if (id != null) {
                    ids.add(id);
                }
            }
        }
        return ids;
    }
}
