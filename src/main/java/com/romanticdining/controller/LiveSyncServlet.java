package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.LiveSyncDAO;
import com.romanticdining.entity.User;
import com.romanticdining.util.JsonResponseUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.Map;

/**
 * GET /api/live/version?scope=ops|user -> {version}. Trang Admin / Nhan vien / Khach hoi dinh ky (vai giay),
 * version doi = co du lieu moi -> trang tu cap nhat ma khong can bam tai lai.
 */
@WebServlet(name = "LiveSyncServlet", urlPatterns = {"/api/live/version"})
public class LiveSyncServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(LiveSyncServlet.class);

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        resp.setHeader("Cache-Control", "no-store");
        try {
            String scope = req.getParameter("scope");
            if ("ops".equals(scope)) {
                User admin = SessionKeys.getAdminUser(req);
                User staff = SessionKeys.getStaffUser(req);
                if ((admin == null || !admin.isActive()) && (staff == null || !staff.isActive())) {
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, "Phiên đăng nhập đã hết hạn.");
                    return;
                }
                JsonResponseUtil.sendSuccess(resp, Map.of("version", LiveSyncDAO.opsVersion()));
                return;
            }
            User customer = SessionKeys.getCustomerUser(req);
            if (customer == null) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, "Vui lòng đăng nhập.");
                return;
            }
            JsonResponseUtil.sendSuccess(resp, Map.of("version", LiveSyncDAO.customerVersion(customer.getUserId())));
        } catch (Exception ex) {
            LOGGER.warn("Live sync version failed: {}", ex.getMessage());
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_SERVICE_UNAVAILABLE, "Không lấy được trạng thái dữ liệu.");
        }
    }
}
