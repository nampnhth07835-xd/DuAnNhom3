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
public class AdminStaffServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminStaffServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);

        if ("/admin/staff/detail".equals(req.getServletPath())) {
            Integer staffId = getIntOrNull(req, "id");
            if (staffId == null) {
                redirectError(req, resp, "/admin/staff", "Mã nhân sự không hợp lệ.");
                return;
            }
            try {
                AdminUserService.StaffDetailView detail = adminUserService.getStaffDetail(staffId);
                req.setAttribute("staff", detail.staff());
                req.setAttribute("allStaffRoles", detail.allStaffRoles());
                req.setAttribute("recentLogs", detail.recentLogs());
                req.setAttribute("activitySummary", detail.summary());
                req.setAttribute("isSelf", detail.staff().getUserId() == getCurrentUserId(req));
                forwardAdminView(req, resp, "/WEB-INF/views/admin/staff-detail.jsp", "staff",
                        "Chi tiết nhân sự | L'Amour Ops",
                        "Hồ sơ nhân sự #" + staffId,
                        detail.staff().getFullName() + " · Sửa thông tin, phân quyền và lịch sử thao tác");
            } catch (Exception ex) {
                handleWriteError(req, LOGGER, "Failed loading staff detail", ex,
                        "Không thể tải hồ sơ nhân sự.");
                redirectTo(req, resp, "/admin/staff");
            }
            return;
        }

        String keyword = getStr(req, "keyword");
        String roleCode = getStr(req, "roleCode");
        String status = getStr(req, "status");

        try {
            req.setAttribute("staffList", adminUserService.searchStaff(keyword, roleCode, status));
            req.setAttribute("staffRoles", adminUserService.getStaffRoles());
            req.setAttribute("lastActivity", adminUserService.getLastActivityByStaff());
        } catch (SQLException ex) {
            LOGGER.error("Failed listing staff", ex);
            FlashMessageUtil.setError(req, "Lỗi tải danh sách nhân sự nhà hàng.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("roleCodeFilter", roleCode);
        req.setAttribute("statusFilter", status);
        forwardAdminView(req, resp, "/WEB-INF/views/admin/staff.jsp", "staff",
                "Quản lý nhân sự | L'Amour Ops",
                "Quản lý nhân sự nhà hàng",
                "Tạo tài khoản, sửa thông tin và phân quyền, khóa / mở khóa, xem lịch sử thao tác của từng người");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        Integer targetId = getIntOrNull(req, "userId");
        String returnTo = getStr(req, "returnTo");

        try {
            if ("create".equals(action)) {
                List<Integer> roleIds = parseRoleIds(req.getParameterValues("roleIds"));
                LocalDate dob = getDate(req, "dob");
                int newId = adminUserService.createStaff(
                        req.getParameter("fullName"),
                        req.getParameter("email"),
                        req.getParameter("phoneNumber"),
                        dob,
                        req.getParameter("password"),
                        roleIds,
                        actorId
                );
                FlashMessageUtil.setSuccess(req, "Đã tạo tài khoản nhân sự #" + newId + " thành công.");

            } else if ("update".equals(action)) {
                if (targetId == null) throw new BusinessException("Thiếu mã nhân sự.");
                adminUserService.updateStaff(
                        targetId,
                        req.getParameter("fullName"),
                        req.getParameter("email"),
                        req.getParameter("phoneNumber"),
                        getDate(req, "dob"),
                        actorId
                );
                FlashMessageUtil.setSuccess(req, "Cập nhật thông tin nhân sự #" + targetId + " thành công.");

            } else if ("lock".equals(action)) {
                if (targetId == null) throw new BusinessException("Thiếu mã nhân sự.");
                adminUserService.toggleAccountLock(targetId, true, actorId);
                FlashMessageUtil.setSuccess(req, "Đã khóa tài khoản nhân sự #" + targetId + ".");

            } else if ("unlock".equals(action)) {
                if (targetId == null) throw new BusinessException("Thiếu mã nhân sự.");
                adminUserService.toggleAccountLock(targetId, false, actorId);
                FlashMessageUtil.setSuccess(req, "Đã mở khóa tài khoản nhân sự #" + targetId + ".");

            } else {
                FlashMessageUtil.setWarning(req, "Thao tác không được hỗ trợ.");
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Staff management write error", ex,
                    "Lỗi lưu dữ liệu nhân sự vào cơ sở dữ liệu.");
        }

        if ("detail".equals(returnTo) && targetId != null) {
            redirectTo(req, resp, "/admin/staff/detail?id=" + targetId);
        } else {
            redirectTo(req, resp, "/admin/staff");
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
