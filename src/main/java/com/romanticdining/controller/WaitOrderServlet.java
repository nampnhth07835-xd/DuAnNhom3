package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.dao.StaffNotificationDAO;
import com.romanticdining.dao.WaitlistDAO;
import com.romanticdining.entity.MenuItem;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.util.Enumeration;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Khach dang cho ban quet ma QR tren phieu cho (khong can dang nhap):
 *   GET  /wait-order?t=...   xem so thu tu, thuc don, cac mon da goi truoc
 *   POST /wait-order         t, qty_{itemId}: ghi lai danh sach goi truoc (thay danh sach cu)
 * Mon goi truoc duoc chuyen vao don khi nhan vien xep khach vao ban (WaitlistServlet.seat) va tinh vao hoa don.
 * Ma chi dung duoc khi phieu con dang cho / qua luot.
 */
@WebServlet(name = "WaitOrderServlet", urlPatterns = {"/wait-order"})
public class WaitOrderServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(WaitOrderServlet.class);
    private final WaitlistDAO waitlistDAO = new WaitlistDAO();
    private final MenuComboDAO menuComboDAO = new MenuComboDAO();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        String token = req.getParameter("t");
        try {
            waitlistDAO.syncPriorityTickets();
            Map<String, Object> t = waitlistDAO.findByToken(token);
            if (t == null) {
                req.setAttribute("invalidToken", true);
            } else {
                String st = (String) t.get("status");
                boolean open = WaitlistDAO.ST_WAITING.equals(st) || WaitlistDAO.ST_SKIPPED.equals(st);
                req.setAttribute("ticket", t);
                req.setAttribute("token", token);
                req.setAttribute("open", open);
                req.setAttribute("aheadCount", countAhead(t));
                List<Map<String, Object>> pre = waitlistDAO.findPreorder((Integer) t.get("id"));
                Map<Integer, Integer> qtyById = new HashMap<>();
                BigDecimal total = BigDecimal.ZERO;
                for (Map<String, Object> p : pre) {
                    qtyById.put((Integer) p.get("itemId"), (Integer) p.get("quantity"));
                    total = total.add(((BigDecimal) p.get("unitPrice")).multiply(BigDecimal.valueOf((Integer) p.get("quantity"))));
                }
                req.setAttribute("preorder", pre);
                req.setAttribute("preorderQty", qtyById);
                req.setAttribute("preorderTotal", total);
                if (open) {
                    List<MenuItem> items = menuComboDAO.findMenuItems(AppConfig.getPrimaryRestaurantId(),
                            null, null, null, null, "name", true, null);
                    req.setAttribute("menuItems", items);
                }
                // Da vao ban: don co ma QR tai ban -> dua khach sang trang goi mon tai ban
                Integer seatedBookingId = (Integer) t.get("seatedBookingId");
                if (seatedBookingId != null) {
                    String tableToken = new com.romanticdining.dao.TableQrDAO().findTokenForBooking(seatedBookingId);
                    if (tableToken != null) req.setAttribute("tableQrUrl", req.getContextPath() + "/table-qr?token=" + tableToken);
                }
            }
            req.setAttribute("pageTitle", "Gọi món trong lúc chờ bàn");
            forwardView(req, resp, "/WEB-INF/views/table-qr/wait-order.jsp");
        } catch (SQLException ex) {
            LOGGER.error("Cannot load wait order page", ex);
            resp.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không tải được trang, vui lòng thử lại.");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        String token = req.getParameter("t");
        String back = "/wait-order?t=" + URLEncoder.encode(token == null ? "" : token, StandardCharsets.UTF_8);
        try {
            Map<String, Object> t = waitlistDAO.findByToken(token);
            if (t == null) {
                redirectTo(req, resp, back);
                return;
            }
            Map<Integer, Integer> qty = new LinkedHashMap<>();
            Enumeration<String> names = req.getParameterNames();
            while (names.hasMoreElements()) {
                String n = names.nextElement();
                if (!n.startsWith("qty_")) continue;
                try {
                    int itemId = Integer.parseInt(n.substring(4));
                    int q = Integer.parseInt(req.getParameter(n).trim());
                    if (q > 0) qty.put(itemId, Math.min(q, 20));
                } catch (NumberFormatException ignored) {
                    // bo qua o nhap sai
                }
            }
            if (qty.size() > 40) {
                FlashMessageUtil.setError(req, "Danh sách quá dài, vui lòng gọi tối đa 40 món khác nhau.");
                redirectTo(req, resp, back);
                return;
            }
            if (!waitlistDAO.replacePreorder((Integer) t.get("id"), qty)) {
                FlashMessageUtil.setError(req, "Phiếu chờ đã được xử lý (đã vào bàn hoặc đã hủy), không gọi trước được nữa.");
            } else {
                int total = qty.values().stream().mapToInt(Integer::intValue).sum();
                FlashMessageUtil.setSuccess(req, total > 0
                        ? "Đã gửi " + total + " món gọi trước. Nhà hàng sẽ chuẩn bị khi quý khách vào bàn, tính chung hóa đơn."
                        : "Đã bỏ toàn bộ món gọi trước.");
                StaffNotificationDAO.notifyQuietly(null, null, StaffNotificationDAO.TYPE_WAITLIST,
                        "Khách chờ bàn gọi món trước",
                        "Số " + t.get("ticketCode") + " (" + t.get("customerName") + ") "
                                + (total > 0 ? "gọi trước " + total + " món." : "bỏ các món gọi trước."),
                        "/waitlist");
            }
        } catch (SQLException ex) {
            LOGGER.error("Cannot save wait preorder", ex);
            FlashMessageUtil.setError(req, "Không lưu được món gọi trước, vui lòng thử lại.");
        }
        redirectTo(req, resp, back);
    }

    private int countAhead(Map<String, Object> t) throws SQLException {
        if (!WaitlistDAO.ST_WAITING.equals(t.get("status"))) return 0;
        int ahead = 0;
        for (Map<String, Object> e : waitlistDAO.findToday()) {
            if (e.get("id").equals(t.get("id"))) break;
            if (WaitlistDAO.ST_WAITING.equals(e.get("status"))) ahead++;
        }
        return ahead;
    }
}
