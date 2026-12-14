package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.LiveSyncDAO;
import com.romanticdining.dao.StaffNotificationDAO;
import com.romanticdining.entity.User;
import com.romanticdining.util.JsonResponseUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * GET /api/live/version?scope=ops|user -> {version}. Trang Admin / Nhan vien / Khach hoi dinh ky (vai giay),
 * version doi = co du lieu moi -> trang tu cap nhat ma khong can bam tai lai.
 * GET /api/live/version?scope=notif&portal=admin|staff -> chuong thong bao: so chua doc + danh sach moi nhat
 *     (QR tai ban, don moi dat online, tin nhan chat...) kem link mo thang don / hoi thoai theo dung cong.
 * POST /api/live/notifications (id=... | all=1) -> danh dau da doc.
 */
@WebServlet(name = "LiveSyncServlet", urlPatterns = {"/api/live/version", "/api/live/notifications"})
public class LiveSyncServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(LiveSyncServlet.class);

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        resp.setHeader("Cache-Control", "no-store");
        try {
            String scope = req.getParameter("scope");
            if ("ops".equals(scope) || "notif".equals(scope)) {
                if (!isOpsUser(req)) {
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, "Phiên đăng nhập đã hết hạn.");
                    return;
                }
                if ("notif".equals(scope)) {
                    JsonResponseUtil.sendSuccess(resp, notifications(req));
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

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        if (!isOpsUser(req)) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, "Phiên đăng nhập đã hết hạn.");
            return;
        }
        try {
            StaffNotificationDAO dao = new StaffNotificationDAO();
            Integer opsUserId = resolveOpsUserId(req);
            if ("1".equals(req.getParameter("all"))) {
                dao.markAllRead(opsUserId);
            } else {
                String id = req.getParameter("id");
                if (id != null && id.matches("\\d{1,9}")) dao.markRead(Integer.parseInt(id));
            }
            JsonResponseUtil.sendSuccess(resp, Map.of("unread", dao.countUnread(opsUserId)));
        } catch (Exception ex) {
            LOGGER.warn("Mark notification read failed: {}", ex.getMessage());
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_SERVICE_UNAVAILABLE, "Không cập nhật được thông báo.");
        }
    }

    private static boolean isOpsUser(HttpServletRequest req) {
        User admin = SessionKeys.getAdminUser(req);
        User staff = SessionKeys.getStaffUser(req);
        return (admin != null && admin.isActive()) || (staff != null && staff.isActive());
    }

    private static Integer resolveOpsUserId(HttpServletRequest req) {
        boolean staffPortal = !"admin".equals(req.getParameter("portal")) || SessionKeys.getAdminUser(req) == null;
        User u = staffPortal ? SessionKeys.getStaffUser(req) : SessionKeys.getAdminUser(req);
        if (u == null) u = SessionKeys.getAdminUser(req) != null ? SessionKeys.getAdminUser(req) : SessionKeys.getStaffUser(req);
        return u != null && u.isActive() ? u.getUserId() : null;
    }

    private static Map<String, Object> notifications(HttpServletRequest req) throws Exception {
        boolean staffPortal = !"admin".equals(req.getParameter("portal")) || SessionKeys.getAdminUser(req) == null;
        Integer opsUserId = resolveOpsUserId(req);
        String ctx = req.getContextPath();
        String base = ctx + (staffPortal ? "/staff" : "/admin");
        String detail = ctx + (staffPortal ? "/staff/bookings/detail" : "/admin/checkin/detail");
        StaffNotificationDAO dao = new StaffNotificationDAO();
        List<Map<String, Object>> items = dao.findLatest(15, opsUserId);
        for (Map<String, Object> m : items) {
            String link = (String) m.get("linkPath");
            Object bid = m.get("bookingId");
            String type = (String) m.get("type");
            String url;
            if (link != null && !link.isBlank()) {
                url = base + link;
            } else if (bid != null) {
                url = detail + "?id=" + bid + (type != null && type.startsWith("QR_") ? "#qr-requests" : "");
            } else {
                url = base + "/checkin";
            }
            m.put("url", url);
            m.remove("linkPath");
        }
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("unread", dao.countUnread(opsUserId));
        data.put("items", items);
        data.put("chatUnread", com.romanticdining.dao.ChatDAO.countStaffUnreadQuietly());
        return data;
    }
}
