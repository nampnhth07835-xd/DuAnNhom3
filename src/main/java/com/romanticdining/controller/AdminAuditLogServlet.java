package com.romanticdining.controller;

import com.romanticdining.service.AdminUserService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Staff Audit Logs Viewer Controller (ADMIN only via AuthFilter):
 *   - GET /admin/audit-logs (filter by staffId, action, targetTable, fromDate, toDate)
 */
@WebServlet(name = "AdminAuditLogServlet", urlPatterns = {"/admin/audit-logs"})
public class AdminAuditLogServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminAuditLogServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);

        Integer staffId = getIntOrNull(req, "staffId");
        String action = getStr(req, "action");
        String targetTable = getStr(req, "targetTable");
        LocalDate fromDate = getDate(req, "fromDate");
        LocalDate toDate = getDate(req, "toDate");

        try {
            req.setAttribute("logs", adminUserService.searchAuditLogs(staffId, action, targetTable, fromDate, toDate));
            req.setAttribute("staffMembers", adminUserService.searchStaff(null, null, null));
            req.setAttribute("targetTables", adminUserService.getAuditTargetTables());
            req.setAttribute("actions", adminUserService.getAuditActions());
        } catch (SQLException ex) {
            LOGGER.error("Failed loading staff audit logs", ex);
            FlashMessageUtil.setError(req, "Không thể tải nhật ký thao tác nhân viên.");
        }

        req.setAttribute("filterStaffId", staffId);
        req.setAttribute("filterAction", action);
        req.setAttribute("filterTargetTable", targetTable);
        req.setAttribute("filterFromDate", req.getParameter("fromDate"));
        req.setAttribute("filterToDate", req.getParameter("toDate"));
        forwardAdminView(req, resp, "/WEB-INF/views/admin/audit-logs.jsp", "audit",
                "Nhật ký Thao tác Nhân viên | L'Amour Ops",
                "Nhật ký Thao tác (Audit Logs)",
                "Truy vết toàn bộ thay đổi quan trọng của nhân sự trên hệ thống RomanticDiningStore");
    }
}
