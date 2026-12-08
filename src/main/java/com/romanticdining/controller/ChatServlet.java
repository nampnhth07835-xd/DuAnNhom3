package com.romanticdining.controller;

import com.romanticdining.dao.ChatDAO;
import com.romanticdining.entity.User;
import com.romanticdining.util.JsonResponseUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Hop thu chat cua nhan vien / admin (tra loi khach dang o che do LIVE):
 *   GET  /staff/chat | /admin/chat [?conv=]            trang hop thu
 *   GET  /staff/chat/poll?conv=&after=                  JSON: danh sach hoi thoai + tin moi cua hoi thoai dang mo (hoi 2-3 giay/lan)
 *   POST /staff/chat/send   conv, text                  nhan vien tra loi (hoi thoai dang BOT se chuyen sang LIVE)
 *   POST /staff/chat/close  conv                        ket thuc hoi thoai
 */
@WebServlet(name = "ChatServlet", urlPatterns = {
        "/staff/chat", "/admin/chat", "/staff/chat/poll", "/admin/chat/poll",
        "/staff/chat/send", "/admin/chat/send", "/staff/chat/close", "/admin/chat/close"
})
public class ChatServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(ChatServlet.class);
    private final ChatDAO chatDAO = new ChatDAO();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String path = req.getServletPath();
        boolean staff = path.startsWith("/staff");
        try {
            if (path.endsWith("/poll")) {
                JsonResponseUtil.sendSuccess(resp, poll(getIntOrNull(req, "conv"), parseLong(req.getParameter("after"))));
                return;
            }
            prepareFlash(req);
            req.setAttribute("initialConv", getIntOrNull(req, "conv"));
            forwardAdminView(req, resp, "/WEB-INF/views/admin/chat.jsp", "chat",
                    "Tin nhắn khách hàng" + (staff ? " | L'Amour Staff" : " | L'Amour Ops"),
                    "Tin nhắn khách hàng", "Trả lời khách đang cần tư vấn qua khung chat trên website");
        } catch (SQLException ex) {
            LOGGER.error("Chat inbox failed", ex);
            if (path.endsWith("/poll")) {
                JsonResponseUtil.sendError(resp, 500, "Không tải được tin nhắn.");
            } else {
                redirectError(req, resp, staff ? "/staff/checkin" : "/admin/dashboard", "Không tải được hộp thư chat.");
            }
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        req.setCharacterEncoding("UTF-8");
        String path = req.getServletPath();
        Integer convId = getIntOrNull(req, "conv");
        long after = parseLong(req.getParameter("after"));
        try {
            Map<String, Object> conv = convId != null ? chatDAO.findById(convId) : null;
            if (conv == null) {
                JsonResponseUtil.sendError(resp, 404, "Không tìm thấy cuộc trò chuyện.");
                return;
            }
            if (path.endsWith("/send")) {
                String text = req.getParameter("text") == null ? "" : req.getParameter("text").replace("\r", "").trim();
                if (text.isEmpty()) {
                    JsonResponseUtil.sendError(resp, 400, "Vui lòng nhập nội dung trả lời.");
                    return;
                }
                if (text.length() > 2000) text = text.substring(0, 2000);
                if (!"OPEN".equals(conv.get("status"))) {
                    JsonResponseUtil.sendError(resp, 409, "Cuộc trò chuyện đã kết thúc, khách cần mở cuộc trò chuyện mới.");
                    return;
                }
                if (!ChatDAO.MODE_LIVE.equals(conv.get("mode"))) {
                    chatDAO.setMode(convId, ChatDAO.MODE_LIVE);
                }
                User u = getCurrentUser(req);
                String name = u != null && u.getFullName() != null ? u.getFullName() : "Nhân viên";
                chatDAO.addMessage(convId, "STAFF", name, text);
                chatDAO.markStaffRead(convId);
            } else if (path.endsWith("/close")) {
                if ("OPEN".equals(conv.get("status"))) {
                    chatDAO.addMessage(convId, "SYSTEM", null,
                            "Nhân viên đã kết thúc cuộc trò chuyện. Cảm ơn bạn đã liên hệ L'Amour!");
                    chatDAO.close(convId);
                }
            } else {
                JsonResponseUtil.sendError(resp, 404, "Không tìm thấy API.");
                return;
            }
            JsonResponseUtil.sendSuccess(resp, poll(convId, after));
        } catch (SQLException ex) {
            LOGGER.error("Chat staff action {} failed", path, ex);
            JsonResponseUtil.sendError(resp, 500, "Không thực hiện được, vui lòng thử lại.");
        }
    }

    private Map<String, Object> poll(Integer convId, long after) throws SQLException {
        Map<String, Object> data = new LinkedHashMap<>();
        List<Map<String, Object>> list = chatDAO.listForStaff(60);
        list.forEach(c -> c.remove("guestToken"));
        data.put("conversations", list);
        if (convId != null) {
            Map<String, Object> conv = chatDAO.findById(convId);
            if (conv != null) {
                conv.remove("guestToken");
                // Nhan vien dang mo hoi thoai nay -> tin khach coi nhu da doc
                if (((Integer) conv.get("staffUnread")) > 0) {
                    chatDAO.markStaffRead(convId);
                    conv.put("staffUnread", 0);
                    for (Map<String, Object> c : list) {
                        if (convId.equals(c.get("id"))) c.put("staffUnread", 0);
                    }
                }
                data.put("conversation", conv);
                data.put("messages", chatDAO.findMessages(convId, after, 200));
            }
        }
        data.put("totalUnread", list.stream().mapToInt(c -> (Integer) c.get("staffUnread")).sum());
        return data;
    }

    private static long parseLong(String s) {
        try {
            return s == null || s.isBlank() ? 0L : Long.parseLong(s.trim());
        } catch (NumberFormatException ex) {
            return 0L;
        }
    }
}
