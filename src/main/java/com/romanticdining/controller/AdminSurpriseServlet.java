package com.romanticdining.controller;

import com.romanticdining.entity.SurpriseScript;
import com.romanticdining.service.SurpriseService;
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
 * Admin Surprise Scripts & Booking Surprise Executions Approval Controller (/admin/surprises).
 */
@WebServlet(name = "AdminSurpriseServlet", urlPatterns = {"/admin/surprises"})
public class AdminSurpriseServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminSurpriseServlet.class);
    private final SurpriseService service = new SurpriseService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        try {
            req.setAttribute("scripts", service.findScripts(null));
            req.setAttribute("executions", service.findAllExecutions());
        } catch (SQLException ex) {
            LOGGER.error("Error loading admin surprises", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách kịch bản bất ngờ.");
        }

        forwardAdminView(req, resp, "/WEB-INF/views/admin/surprises.jsp", "surprises",
                "Quản lý kịch bản bất ngờ | L'Amour Ops",
                "Quản lý kịch bản bất ngờ, nhạc/video & chụp ảnh",
                "Xây dựng mẫu kịch bản cầu hôn/tỏ tình và phê duyệt kế hoạch bất ngờ của khách");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");

        try {
            if ("saveScript".equals(action)) {
                SurpriseScript sc = new SurpriseScript();
                sc.setScriptId(getInt(req, "scriptId", 0));
                sc.setScriptTitle(req.getParameter("scriptTitle"));
                sc.setScriptType(req.getParameter("scriptType"));
                sc.setStepByStepInstructions(req.getParameter("stepByStepInstructions"));
                sc.setStaffCoordinationNote(req.getParameter("staffCoordinationNote"));
                service.saveScript(sc, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu mẫu kịch bản bất ngờ.");

            } else if ("deleteScript".equals(action)) {
                service.deleteScript(getInt(req, "scriptId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa mẫu kịch bản.");

            } else if ("approveExecution".equals(action)) {
                int execId = getInt(req, "executionId", 0);
                boolean approved = "1".equals(req.getParameter("approved"));
                service.approveExecution(execId, approved, actorId);
                FlashMessageUtil.setSuccess(req, (approved ? "Đã phê duyệt" : "Đã chuyển chờ duyệt") + " kịch bản bất ngờ #" + execId);
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin surprise action error", ex,
                    "Lỗi lưu dữ liệu kịch bản bất ngờ.");
        }

        redirectTo(req, resp, "/admin/surprises");
    }
}
