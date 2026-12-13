package com.romanticdining.controller;

import com.romanticdining.entity.User;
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
 * "Lich su thao tac cua toi": tai khoan dang dang nhap (Quan ly hoac Nhan vien) tu xem nhat ky thao tac cua chinh minh.
 *   - GET /admin/my-activity  (cong Quan ly)
 *   - GET /staff/my-activity  (cong Nhan vien)
 * Chi doc nhat ky cua chinh tai khoan dang dung, khong xem duoc cua nguoi khac.
 */
@WebServlet(name = "MyActivityServlet", urlPatterns = {"/admin/my-activity", "/staff/my-activity"})
public class MyActivityServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(MyActivityServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        User me = getCurrentUser(req);
        if (me == null) {
            redirectTo(req, resp, "/admin/login");
            return;
        }
        String action = getStr(req, "action");
        LocalDate fromDate = getDate(req, "fromDate");
        LocalDate toDate = getDate(req, "toDate");
        try {
            req.setAttribute("me", me);
            req.setAttribute("summary", adminUserService.getActivitySummary(me.getUserId()));
            req.setAttribute("logs", adminUserService.searchAuditLogs(me.getUserId(), action, null, fromDate, toDate));
            req.setAttribute("actions", adminUserService.getAuditActionsByStaff(me.getUserId()));
        } catch (SQLException ex) {
            LOGGER.error("Failed loading my activity", ex);
            FlashMessageUtil.setError(req, "Không thể tải lịch sử thao tác.");
        }
        req.setAttribute("filterAction", action);
        req.setAttribute("filterFromDate", req.getParameter("fromDate"));
        req.setAttribute("filterToDate", req.getParameter("toDate"));
        boolean staffPortal = req.getServletPath().startsWith("/staff/");
        req.setAttribute("activityBase", staffPortal ? "/staff/my-activity" : "/admin/my-activity");
        forwardAdminView(req, resp, "/WEB-INF/views/admin/my-activity.jsp", "my-activity",
                "Lịch sử thao tác của tôi | " + (staffPortal ? "L'Amour Staff" : "L'Amour Ops"),
                "Lịch sử thao tác của tôi",
                "Mọi thao tác bạn đã làm trên hệ thống bằng tài khoản đang đăng nhập");
    }
}
