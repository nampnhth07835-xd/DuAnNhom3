package com.romanticdining.controller;

import com.romanticdining.service.AdminUserService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

/**
 * Phan quyen tai khoan noi bo (ADMIN only via AuthFilter).
 * Trang phan quyen rieng da gop vao trang Nhan vien: phan quyen ngay trong ho so tung nhan su (/admin/staff/detail).
 *   - GET  /admin/roles   -> chuyen ve trang Nhan vien (giu link cu khong bi loi)
 *   - POST /admin/roles   -> doi vai tro Nhan vien / Quan tri vien cua mot tai khoan + ghi [staff_audit_logs]
 */
@WebServlet(name = "AdminRoleServlet", urlPatterns = {"/admin/roles"})
public class AdminRoleServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminRoleServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        Integer id = getIntOrNull(req, "userId");
        redirectTo(req, resp, id != null ? "/admin/staff/detail?id=" + id : "/admin/staff");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        Integer targetUserId = getIntOrNull(req, "userId");
        String[] roleIdStrings = req.getParameterValues("roleIds");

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
            adminUserService.updateUserRoles(targetUserId, roleIds, actorId);
            FlashMessageUtil.setSuccess(req, "Đã cập nhật phân quyền cho tài khoản #" + targetUserId + ".");
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "RBAC role update error", ex,
                    "Lỗi cập nhật phân quyền trong cơ sở dữ liệu.");
        }

        redirectTo(req, resp, targetUserId != null ? "/admin/staff/detail?id=" + targetUserId : "/admin/staff");
    }
}
