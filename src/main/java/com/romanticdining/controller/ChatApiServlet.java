package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.ChatDAO;
import com.romanticdining.dao.StaffNotificationDAO;
import com.romanticdining.entity.User;
import com.romanticdining.service.ChatBotService;
import com.romanticdining.util.JsonResponseUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.util.ArrayDeque;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;

/**
 * API khung chat noi cua khach (cong khai, khach vang lai dinh danh bang token luu trong session):
 *   GET  /api/chat/messages?conv=&after=   tin moi cua hoi thoai (widget hoi 2-3 giay/lan)
 *   POST /api/chat/send     text           khach gui tin; che do BOT -> tro ly tra loi ngay
 *   POST /api/chat/quick    action=hours|tables|offers|budget|live   nut hoi nhanh
 *   POST /api/chat/live     [name]          chuyen sang nhan vien tu van (LIVE) + bao chuong cho nhan vien
 *   POST /api/chat/end                      khach ket thuc hoi thoai
 */
@WebServlet(name = "ChatApiServlet", urlPatterns = {"/api/chat/*"})
public class ChatApiServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(ChatApiServlet.class);
    private static final String GUEST_TOKEN = "chatGuestToken";
    private static final String RATE_KEY = "chatRateWindow";
    private static final int MAX_LEN = 1000;
    private static final int MAX_PER_MINUTE = 20;

    private final ChatDAO chatDAO = new ChatDAO();
    private final ChatBotService bot = new ChatBotService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        if (!"/messages".equals(req.getPathInfo())) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_NOT_FOUND, "Không tìm thấy API.");
            return;
        }
        try {
            Map<String, Object> conv = resolveConversation(req);
            JsonResponseUtil.sendSuccess(resp, payload(conv, parseLong(req.getParameter("after"))));
        } catch (SQLException ex) {
            LOGGER.error("Chat poll failed", ex);
            JsonResponseUtil.sendError(resp, 500, "Không tải được tin nhắn.");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        req.setCharacterEncoding("UTF-8");
        String path = req.getPathInfo() == null ? "" : req.getPathInfo();
        long after = parseLong(req.getParameter("after"));
        try {
            User customer = SessionKeys.getCustomerUser(req);
            Integer customerId = customer != null ? customer.getUserId() : null;
            switch (path) {
                case "/send" -> {
                    String text = clean(req.getParameter("text"));
                    if (text.isEmpty()) {
                        JsonResponseUtil.sendError(resp, 400, "Vui lòng nhập nội dung tin nhắn.");
                        return;
                    }
                    if (!allow(req.getSession())) {
                        JsonResponseUtil.sendError(resp, 429, "Bạn gửi hơi nhanh, vui lòng chờ một chút rồi gửi tiếp.");
                        return;
                    }
                    Map<String, Object> conv = openOrCreate(req, customer);
                    int convId = (Integer) conv.get("id");
                    chatDAO.addMessage(convId, "CUSTOMER", senderName(customer, conv), text);
                    String intent = ChatBotService.detectIntent(text);
                    if (ChatDAO.MODE_BOT.equals(conv.get("mode"))) {
                        if (ChatBotService.INTENT_LIVE.equals(intent)) {
                            goLive(convId, conv, customer, null);
                        } else if (ChatBotService.INTENT_BOT.equals(intent)) {
                            chatDAO.addMessage(convId, "BOT", "Trợ lý L'Amour", "Mình là trợ lý tự động đây, bạn cứ hỏi nhé! "
                                    + bot.answer(ChatBotService.INTENT_GREETING, text, customerId));
                        } else {
                            // Cau hoi nhieu y duoc tra loi gop (toi da 3 chu de)
                            chatDAO.addMessage(convId, "BOT", "Trợ lý L'Amour", bot.reply(text, customerId));
                        }
                    } else if (ChatBotService.INTENT_BOT.equals(intent)) {
                        // Dang noi chuyen voi nhan vien, khach go "tro ly" / "chat bot" -> quay lai tro ly tu dong
                        backToBot(convId);
                    }
                    JsonResponseUtil.sendSuccess(resp, payload(chatDAO.findById(convId), after));
                }
                case "/quick" -> {
                    String action = Objects.toString(req.getParameter("action"), "");
                    String label = switch (action) {
                        case ChatBotService.INTENT_HOURS -> "Giờ mở cửa & quy định";
                        case ChatBotService.INTENT_TABLES -> "Bàn trống hôm nay";
                        case ChatBotService.INTENT_OFFERS -> "Ưu đãi đang có";
                        case ChatBotService.INTENT_BUDGET -> "Gợi ý gói hẹn hò theo ngân sách";
                        case ChatBotService.INTENT_LIVE -> "Gặp nhân viên tư vấn";
                        default -> null;
                    };
                    if (label == null) {
                        JsonResponseUtil.sendError(resp, 400, "Lựa chọn không hợp lệ.");
                        return;
                    }
                    if (!allow(req.getSession())) {
                        JsonResponseUtil.sendError(resp, 429, "Bạn thao tác hơi nhanh, vui lòng chờ một chút.");
                        return;
                    }
                    Map<String, Object> conv = openOrCreate(req, customer);
                    int convId = (Integer) conv.get("id");
                    String guestName = clean(req.getParameter("name"));
                    if (customer == null && !guestName.isEmpty()) {
                        guestName = guestName.length() > 60 ? guestName.substring(0, 60) : guestName;
                        chatDAO.setGuestName(convId, guestName);
                        conv.put("guestName", guestName);
                    }
                    chatDAO.addMessage(convId, "CUSTOMER", senderName(customer, conv), label);
                    if (ChatBotService.INTENT_LIVE.equals(action)) {
                        goLive(convId, conv, customer, null);
                    } else {
                        // Ca khi dang noi chuyen voi nhan vien, nut hoi nhanh van duoc tro ly tra loi ngay
                        chatDAO.addMessage(convId, "BOT", "Trợ lý L'Amour", bot.answer(action, label, customerId));
                    }
                    JsonResponseUtil.sendSuccess(resp, payload(chatDAO.findById(convId), after));
                }
                case "/live" -> {
                    Map<String, Object> conv = openOrCreate(req, customer);
                    int convId = (Integer) conv.get("id");
                    goLive(convId, conv, customer, clean(req.getParameter("name")));
                    JsonResponseUtil.sendSuccess(resp, payload(chatDAO.findById(convId), after));
                }
                case "/bot" -> {
                    Map<String, Object> conv = resolveConversation(req);
                    if (conv != null && "OPEN".equals(conv.get("status"))) {
                        int convId = (Integer) conv.get("id");
                        backToBot(convId);
                        conv = chatDAO.findById(convId);
                    }
                    JsonResponseUtil.sendSuccess(resp, payload(conv, after));
                }
                case "/end" -> {
                    Map<String, Object> conv = resolveConversation(req);
                    if (conv != null && "OPEN".equals(conv.get("status"))) {
                        int convId = (Integer) conv.get("id");
                        chatDAO.addMessage(convId, "SYSTEM", null, "Khách đã kết thúc cuộc trò chuyện.");
                        chatDAO.close(convId);
                        conv = chatDAO.findById(convId);
                    }
                    JsonResponseUtil.sendSuccess(resp, payload(conv, after));
                }
                default -> JsonResponseUtil.sendError(resp, HttpServletResponse.SC_NOT_FOUND, "Không tìm thấy API.");
            }
        } catch (SQLException ex) {
            LOGGER.error("Chat action {} failed", path, ex);
            JsonResponseUtil.sendError(resp, 500, "Không gửi được tin nhắn, vui lòng thử lại.");
        }
    }

    /** Chuyen hoi thoai sang nhan vien: tin he thong cho khach + thong bao chuong (CHAT) cho nhan vien. */
    private void goLive(int convId, Map<String, Object> conv, User customer, String guestName) throws SQLException {
        if (customer == null && guestName != null && !guestName.isBlank()) {
            String name = guestName.length() > 60 ? guestName.substring(0, 60) : guestName;
            chatDAO.setGuestName(convId, name);
            conv.put("guestName", name);
        }
        if (ChatDAO.MODE_LIVE.equals(conv.get("mode"))) {
            chatDAO.addMessage(convId, "SYSTEM", null, "Bạn đang trò chuyện với nhân viên tư vấn, vui lòng chờ phản hồi.");
            return;
        }
        chatDAO.setMode(convId, ChatDAO.MODE_LIVE);
        chatDAO.addMessage(convId, "SYSTEM", null,
                "Đã chuyển tới nhân viên tư vấn. Nhân viên sẽ trả lời trong giây lát, bạn cứ nhắn nội dung cần hỗ trợ nhé. "
                        + "Muốn hỏi lại trợ lý tự động, bấm \"Quay lại trợ lý tự động\" hoặc gõ \"trợ lý\".");
        // Danh dau 1 tin chua doc de muc "Tin nhan" cua nhan vien sang len ngay ca khi khach chua go gi them
        chatDAO.bumpStaffUnread(convId);
        String who = customer != null ? customer.getFullName()
                : (conv.get("guestName") != null ? conv.get("guestName") + " (khách vãng lai)" : "Khách vãng lai");
        StaffNotificationDAO.notifyQuietly(null, null, StaffNotificationDAO.TYPE_CHAT,
                "Khách cần tư vấn qua chat", who + " muốn trò chuyện với nhân viên.", "/chat?conv=" + convId);
    }

    /** Tro ve tro ly tu dong (nut "Quay lai tro ly" hoac khach go "tro ly"); nhan vien van thay lich su trong hoi thoai. */
    private void backToBot(int convId) throws SQLException {
        chatDAO.setMode(convId, ChatDAO.MODE_BOT);
        chatDAO.addMessage(convId, "SYSTEM", null, "Đã quay lại trợ lý tự động L'Amour. Bạn có thể tiếp tục hỏi hoặc chọn gợi ý bên dưới. "
                + "Cần nhân viên lần nữa thì bấm \"Gặp nhân viên tư vấn\".");
    }

    /** Hoi thoai cua phien hien tai: theo conv= (neu dung chu) hoac hoi thoai dang mo. */
    private Map<String, Object> resolveConversation(HttpServletRequest req) throws SQLException {
        User customer = SessionKeys.getCustomerUser(req);
        Integer customerId = customer != null ? customer.getUserId() : null;
        String token = guestToken(req, false);
        long convParam = parseLong(req.getParameter("conv"));
        if (convParam > 0) {
            Map<String, Object> c = chatDAO.findById((int) convParam);
            if (c != null && owns(c, customerId, token)) return c;
        }
        Map<String, Object> open = chatDAO.findOpen(customerId, customerId == null ? token : null);
        return open != null ? chatDAO.findById((Integer) open.get("id")) : null;
    }

    private Map<String, Object> openOrCreate(HttpServletRequest req, User customer) throws SQLException {
        Integer customerId = customer != null ? customer.getUserId() : null;
        String token = guestToken(req, true);
        Map<String, Object> open = chatDAO.findOpen(customerId, customerId == null ? token : null);
        int id = open != null ? (Integer) open.get("id") : chatDAO.create(customerId, token, null);
        return chatDAO.findById(id);
    }

    private static boolean owns(Map<String, Object> c, Integer customerId, String token) {
        Object cid = c.get("customerId");
        if (cid != null) return cid.equals(customerId);
        return token != null && token.equals(c.get("guestToken"));
    }

    private Map<String, Object> payload(Map<String, Object> conv, long after) throws SQLException {
        Map<String, Object> data = new LinkedHashMap<>();
        if (conv == null) {
            data.put("conversationId", null);
            data.put("mode", ChatDAO.MODE_BOT);
            data.put("status", "NONE");
            data.put("messages", List.of());
            return data;
        }
        int convId = (Integer) conv.get("id");
        data.put("conversationId", convId);
        data.put("mode", conv.get("mode"));
        data.put("status", conv.get("status"));
        data.put("messages", chatDAO.findMessages(convId, after, 100));
        return data;
    }

    private static String senderName(User customer, Map<String, Object> conv) {
        if (customer != null && customer.getFullName() != null) return customer.getFullName();
        Object g = conv.get("guestName");
        return g != null ? String.valueOf(g) : "Khách";
    }

    private static String guestToken(HttpServletRequest req, boolean create) {
        HttpSession s = req.getSession(create);
        if (s == null) return null;
        Object t = s.getAttribute(GUEST_TOKEN);
        if (t == null && create) {
            t = UUID.randomUUID().toString().replace("-", "");
            s.setAttribute(GUEST_TOKEN, t);
        }
        return t != null ? String.valueOf(t) : null;
    }

    /** Gioi han 20 tin / phut / phien de chong spam. */
    @SuppressWarnings("unchecked")
    private static boolean allow(HttpSession s) {
        synchronized (s) {
            ArrayDeque<Long> q = (ArrayDeque<Long>) s.getAttribute(RATE_KEY);
            if (q == null) {
                q = new ArrayDeque<>();
                s.setAttribute(RATE_KEY, q);
            }
            long now = System.currentTimeMillis();
            while (!q.isEmpty() && now - q.peekFirst() > 60_000L) q.pollFirst();
            if (q.size() >= MAX_PER_MINUTE) return false;
            q.addLast(now);
            return true;
        }
    }

    private static String clean(String s) {
        if (s == null) return "";
        String t = s.replace("\r", "").replaceAll("[\\p{Cntrl}&&[^\n]]", "").trim();
        return t.length() > MAX_LEN ? t.substring(0, MAX_LEN) : t;
    }

    private static long parseLong(String s) {
        try {
            return s == null || s.isBlank() ? 0L : Long.parseLong(s.trim());
        } catch (NumberFormatException ex) {
            return 0L;
        }
    }
}
