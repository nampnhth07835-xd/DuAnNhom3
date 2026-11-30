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
import java.util.ArrayList;
import java.util.List;

/**
 * RBAC Role Assignment Controller (ADMIN only via AuthFilter):
 *   - GET  /admin/roles   (lists all system [roles] with user counts + user-role assignment matrix)
 *   - POST /admin/roles   (atomically updates a user's roles in [user_roles] + logs [staff_audit_logs])
 */
@WebServlet(name = "AdminRoleServlet", urlPatterns = {"/admin/roles"})
public class AdminRoleServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminRoleServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));

        try {
            req.setAttribute("roles", adminUserService.getAllRoles());
            req.setAttribute("roleCounts", adminUserService.getUserCountsPerRole());
            req.setAttribute("allUsers", adminUserService.findAllUsersWithRoles(keyword));
        } catch (SQLException ex) {
            LOGGER.error("Failed loading RBAC roles view", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách phân quyền hệ thống.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "roles");
        req.setAttribute("pageTitle", "Phân quyền Hệ thống (RBAC) | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Phân quyền (RBAC)");
        req.setAttribute("pageSubtitle", "Danh sách vai trò hệ thống và gán / thay đổi quyền truy cập cho từng tài khoản");
        req.getRequestDispatcher("/WEB-INF/views/admin/roles.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        Integer targetUserId = ValidationUtil.parseIntOrNull(req.getParameter("userId"));
        String[] roleIdStrings = req.getParameterValues("roleIds");
        String returnTo = req.getParameter("returnTo");

        List<Integer> roleIds = new ArrayList<>();
        if (roleIdStrings != null) {
            for (String s : roleIdStrings) {
                Integer rid = ValidationUtil.parseIntOrNull(s);
                if (rid != null) roleIds.add(rid);
            }
        }

        try {
            if (targetUserId == null) {
                throw new BusinessException("Thiếu mã tài khoản cần phân quyền.");
            }
            adminUserService.updateUserRoles(targetUserId, roleIds, actor.getUserId());
            FlashMessageUtil.setSuccess(req, "Đã cập nhật phân quyền cho tài khoản #" + targetUserId + " và ghi nhận Audit Log.");
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("RBAC role update error", ex);
            FlashMessageUtil.setError(req, "Lỗi cập nhật phân quyền trong cơ sở dữ liệu.");
        }

        if ("staffDetail".equals(returnTo) && targetUserId != null) {
            resp.sendRedirect(req.getContextPath() + "/admin/staff/detail?id=" + targetUserId);
        } else {
            resp.sendRedirect(req.getContextPath() + "/admin/roles");
        }
    }
}
