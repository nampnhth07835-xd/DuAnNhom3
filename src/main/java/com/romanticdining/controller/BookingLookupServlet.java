package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.BookingLookupDAO;
import com.romanticdining.entity.User;
import com.romanticdining.service.AuthService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.List;
import java.util.Map;

/**
 * Tra cuu don dat ban khong can dang nhap: GET hien form, POST (so dien thoai [+ ma don]) hien ket qua.
 * Dung POST de SDT khong nam tren URL / lich su trinh duyet. Thong tin ca nhan luon duoc che.
 * Gioi han 15 lan tra cuu / 10 phut / phien de tranh do so dien thoai hang loat.
 */
@WebServlet(name = "BookingLookupServlet", urlPatterns = {"/booking/lookup"})
public class BookingLookupServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(BookingLookupServlet.class);
    private static final String THROTTLE_KEY = "bookingLookupTimes";
    private static final int MAX_LOOKUPS = 15;
    private static final long WINDOW_MS = 10 * 60 * 1000L;

    private final BookingLookupDAO lookupDAO = new BookingLookupDAO();
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        render(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String rawPhone = getStr(req, "phone");
        String code = getStr(req, "code");
        if (code != null) code = code.toUpperCase().replaceAll("\\s+", "");
        req.setAttribute("phoneInput", rawPhone);
        req.setAttribute("codeInput", code);
        req.setAttribute("searched", true);

        String phone = BookingLookupDAO.normalizePhone(rawPhone);
        if (phone == null) {
            req.setAttribute("lookupError", "Số điện thoại không hợp lệ. Vui lòng nhập số đã dùng khi đặt bàn (VD: 0901234567).");
            render(req, resp);
            return;
        }
        if (code != null && !code.matches("[A-Z0-9-]{4,30}")) {
            req.setAttribute("lookupError", "Mã đơn không hợp lệ (VD: BK20261208-1234).");
            render(req, resp);
            return;
        }
        if (!allow(req.getSession())) {
            req.setAttribute("lookupError", "Bạn đã tra cứu quá nhiều lần. Vui lòng thử lại sau ít phút.");
            render(req, resp);
            return;
        }
        if ("claim".equals(getStr(req, "action"))) {
            claim(req, resp, phone, code);
            return;
        }
        try {
            List<Map<String, Object>> results = lookupDAO.lookup(phone, code);
            req.setAttribute("results", results);
            if (results.isEmpty()) {
                req.setAttribute("lookupError", code != null
                        ? "Không tìm thấy đơn " + code + " với số điện thoại này."
                        : "Không tìm thấy đơn đặt bàn nào (từ 30 ngày trước) với số điện thoại này.");
            }
        } catch (SQLException ex) {
            LOGGER.error("Booking lookup failed", ex);
            req.setAttribute("lookupError", "Hệ thống đang bận, vui lòng thử lại sau.");
        }
        render(req, resp);
    }

    /**
     * Khach da dang nhap gan don dat tai quay vao tai khoan. Bat buoc: co ma don, don do la don tai quay / dat ho
     * con nam o ho so khach tam, va SDT cua tai khoan trung SDT nguoi dat (kiem tra lai o AuthService).
     */
    private void claim(HttpServletRequest req, HttpServletResponse resp, String phone, String code)
            throws ServletException, IOException {
        User customer = SessionKeys.getCustomerUser(req);
        if (customer == null) {
            FlashMessageUtil.setWarning(req, "Vui lòng đăng nhập để gắn đơn đặt bàn vào tài khoản.");
            resp.sendRedirect(req.getContextPath() + "/auth/login?returnUrl=" + java.net.URLEncoder.encode("/booking/lookup", java.nio.charset.StandardCharsets.UTF_8));
            return;
        }
        if (code == null) {
            req.setAttribute("lookupError", "Vui lòng nhập mã đơn (in trên hóa đơn / phiếu đặt bàn) để gắn đơn vào tài khoản.");
            render(req, resp);
            return;
        }
        try {
            List<Map<String, Object>> results = lookupDAO.lookup(phone, code);
            Map<String, Object> r = results.isEmpty() ? null : results.get(0);
            if (r == null || !Boolean.TRUE.equals(r.get("claimable"))) {
                req.setAttribute("results", results);
                req.setAttribute("lookupError", r == null
                        ? "Không tìm thấy đơn " + code + " với số điện thoại này."
                        : "Đơn này không phải đơn đặt tại quầy chưa có chủ, nên không cần / không thể gắn thêm.");
                render(req, resp);
                return;
            }
            User fresh = new com.romanticdining.dao.UserDAO().findById(customer.getUserId());
            String accountPhone = fresh != null ? fresh.getPhoneNumber() : customer.getPhoneNumber();
            int moved = authService.claimCounterBookings(customer.getUserId(), accountPhone,
                    (String) r.get("bookerPhone"), (Integer) r.get("holderUserId"));
            FlashMessageUtil.setSuccess(req, moved > 0
                    ? "Đã gắn " + moved + " đơn đặt tại quầy vào tài khoản của bạn."
                    : "Không có đơn nào cần gắn thêm.");
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
        } catch (BusinessException ex) {
            req.setAttribute("lookupError", ex.getMessage());
            render(req, resp);
        } catch (SQLException ex) {
            LOGGER.error("Claim counter bookings failed", ex);
            req.setAttribute("lookupError", "Hệ thống đang bận, vui lòng thử lại sau.");
            render(req, resp);
        }
    }

    private void render(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        forwardView(req, resp, "/WEB-INF/views/booking/lookup.jsp", "Tra cứu đơn đặt bàn | L'Amour Dining");
    }

    @SuppressWarnings("unchecked")
    private static synchronized boolean allow(HttpSession session) {
        Object o = session.getAttribute(THROTTLE_KEY);
        Deque<Long> times = o instanceof Deque<?> ? (Deque<Long>) o : new ArrayDeque<>();
        long now = System.currentTimeMillis();
        while (!times.isEmpty() && now - times.peekFirst() > WINDOW_MS) times.pollFirst();
        if (times.size() >= MAX_LOOKUPS) return false;
        times.addLast(now);
        session.setAttribute(THROTTLE_KEY, times);
        return true;
    }
}
