package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.SurpriseScript;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.SurpriseService;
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
 * Admin Surprise Scripts & Booking Surprise Executions Approval Controller (/admin/surprises).
 */
@WebServlet(name = "AdminSurpriseServlet", urlPatterns = {"/admin/surprises"})
public class AdminSurpriseServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminSurpriseServlet.class);
    private final SurpriseService service = new SurpriseService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        try {
            req.setAttribute("scripts", service.findScripts(null));
            req.setAttribute("executions", service.findAllExecutions());
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin surprises", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách kịch bản bất ngờ.");
        }

        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "surprises");
        req.setAttribute("pageTitle", "Quản lý Kịch bản Bất ngờ | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Kịch bản Bất ngờ, Nhạc/Video & Chụp ảnh");
        req.setAttribute("pageSubtitle", "Xây dựng mẫu kịch bản cầu hôn/tỏ tình và phê duyệt kế hoạch bất ngờ của khách");
        req.getRequestDispatcher("/WEB-INF/views/admin/surprises.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");

        try {
            if ("saveScript".equals(action)) {
                SurpriseScript sc = new SurpriseScript();
                sc.setScriptId(ValidationUtil.parseIntOrDefault(req.getParameter("scriptId"), 0));
                sc.setScriptTitle(req.getParameter("scriptTitle"));
                sc.setScriptType(req.getParameter("scriptType"));
                sc.setStepByStepInstructions(req.getParameter("stepByStepInstructions"));
                sc.setStaffCoordinationNote(req.getParameter("staffCoordinationNote"));
                service.saveScript(sc, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu mẫu kịch bản bất ngờ.");

            } else if ("deleteScript".equals(action)) {
                service.deleteScript(ValidationUtil.parseIntOrDefault(req.getParameter("scriptId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa mẫu kịch bản.");

            } else if ("approveExecution".equals(action)) {
                int execId = ValidationUtil.parseIntOrDefault(req.getParameter("executionId"), 0);
                boolean approved = "1".equals(req.getParameter("approved"));
                service.approveExecution(execId, approved, actor.getUserId());
                FlashMessageUtil.setSuccess(req, (approved ? "Đã phê duyệt" : "Đã chuyển chờ duyệt") + " kịch bản bất ngờ #" + execId);
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin surprise action error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu dữ liệu kịch bản bất ngờ.");
        }

        resp.sendRedirect(req.getContextPath() + "/admin/surprises");
    }
}
