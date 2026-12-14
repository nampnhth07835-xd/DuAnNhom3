package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.dao.StaffNotificationDAO;
import com.romanticdining.dao.TableQrDAO;
import com.romanticdining.entity.MenuItem;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.JsonResponseUtil;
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
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * QR tai ban (cong khai, khong can dang nhap - mo trong AuthFilter):
 *   GET  /table-qr?token=...          trang cua khach: ban, mon / dich vu + tien do, goi them mon, goi nhan vien, thanh toan
 *   GET  /table-qr/status?token=...   JSON "dau van tay" de trang tu cap nhat khi bep len mon / nhan vien xu ly
 *   POST /table-qr                    action = order | call | pay
 * Ma chi hop le khi don dang ARRIVED; moi yeu cau tao 1 ban ghi [staff_notifications] (chuong cua nhan vien).
 */
@WebServlet(name = "TableQrServlet", urlPatterns = {"/table-qr", "/table-qr/status"})
public class TableQrServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(TableQrServlet.class);
    /** Ly do goi nhan vien nhanh. */
    public static final List<String> CALL_REASONS = List.of("Thêm nước/đá", "Chụp ảnh giúp", "Hỗ trợ nến/trang trí", "Khác");
    private static final Set<String> PAY_METHODS = Set.of("CASH", "QR");

    private final TableQrDAO tableQrDAO = new TableQrDAO();
    private final MenuComboDAO menuComboDAO = new MenuComboDAO();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        resp.setHeader("Cache-Control", "no-store");
        String token = getStr(req, "token");
        if ("/table-qr/status".equals(req.getServletPath())) {
            sendStatus(resp, token);
            return;
        }
        prepareFlash(req);
        try {
            Map<String, Object> booking = tableQrDAO.findArrivedBookingByToken(token);
            if (booking == null) {
                req.setAttribute("invalidToken", true);
                // Bua an da xong: moi khach danh gia (khong can tai khoan)
                try { req.setAttribute("reviewCode", tableQrDAO.findCompletedBookingCodeByToken(token)); } catch (SQLException ignored) { }
                forwardView(req, resp, "/WEB-INF/views/table-qr/index.jsp", "Mã QR tại bàn | L'Amour");
                return;
            }
            int bookingId = (Integer) booking.get("bookingId");
            req.setAttribute("qrBooking", booking);
            req.setAttribute("menuLines", menuComboDAO.findBookingMenuLines(bookingId));
            req.setAttribute("services", tableQrDAO.findServiceProgress(bookingId));
            req.setAttribute("requests", tableQrDAO.findRequestsByBooking(bookingId, 20));
            List<MenuItem> items = menuComboDAO.findMenuItems(AppConfig.getPrimaryRestaurantId(),
                    null, null, null, null, "name", true, null);
            req.setAttribute("menuItems", items);
            req.setAttribute("callReasons", CALL_REASONS);
            req.setAttribute("statusVersion", statusVersion(bookingId));
            forwardView(req, resp, "/WEB-INF/views/table-qr/index.jsp", "Bàn " + booking.get("tableNumber") + " | L'Amour");
        } catch (SQLException ex) {
            LOGGER.error("Table QR page error", ex);
            req.setAttribute("invalidToken", true);
            forwardView(req, resp, "/WEB-INF/views/table-qr/index.jsp", "Mã QR tại bàn | L'Amour");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        String token = getStr(req, "token");
        String back = "/table-qr?token=" + URLEncoder.encode(token == null ? "" : token, StandardCharsets.UTF_8);
        try {
            Map<String, Object> b = tableQrDAO.findArrivedBookingByToken(token);
            if (b == null) {
                FlashMessageUtil.setError(req, "Mã QR đã hết hiệu lực (bàn đã thanh toán xong hoặc chưa check-in).");
                redirectTo(req, resp, back);
                return;
            }
            int bookingId = (Integer) b.get("bookingId");
            Integer tableId = (Integer) b.get("tableId");
            String table = (String) b.get("tableNumber");
            String action = getStr(req, "action");
            if ("orderBatch".equals(action)) {
                String[] itemIds = req.getParameterValues("itemId");
                String[] qtys = req.getParameterValues("quantity");
                String note = cut(getStr(req, "note"), 200);
                if (itemIds == null || qtys == null || itemIds.length == 0) {
                    FlashMessageUtil.setError(req, "Vui lòng chọn ít nhất 1 món để gọi.");
                } else {
                    int existingWait = tableQrDAO.countWaiting(bookingId, TableQrDAO.TYPE_ORDER);
                    java.util.List<String> orderedLabels = new java.util.ArrayList<>();
                    java.util.List<String> skippedLabels = new java.util.ArrayList<>();
                    int addedCount = 0;
                    for (int i = 0; i < itemIds.length && i < qtys.length; i++) {
                        int iid, q;
                        try {
                            iid = Integer.parseInt(itemIds[i].trim());
                            q = Integer.parseInt(qtys[i].trim());
                        } catch (NumberFormatException ex) {
                            continue;
                        }
                        if (q <= 0) continue;
                        if (q > 20) q = 20;
                        if (existingWait + addedCount >= 30) {
                            skippedLabels.add("vượt giới hạn số món chờ xác nhận");
                            break;
                        }
                        MenuItem mi = menuComboDAO.findMenuItemById(iid);
                        if (mi == null || !"AVAILABLE".equalsIgnoreCase(mi.getStatus())) {
                            if (mi != null) skippedLabels.add(mi.getItemName() + " (hết món)");
                            continue;
                        }
                        tableQrDAO.createRequest(bookingId, tableId, TableQrDAO.TYPE_ORDER, iid, q, note);
                        orderedLabels.add(q + " × " + mi.getItemName());
                        addedCount++;
                    }
                    if (addedCount == 0) {
                        FlashMessageUtil.setError(req, skippedLabels.isEmpty()
                                ? "Vui lòng chọn số lượng ít nhất 1 món để gọi."
                                : "Không gọi được món đã chọn: " + String.join(", ", skippedLabels) + ".");
                    } else {
                        String summary = String.join(", ", orderedLabels);
                        StaffNotificationDAO.notifyQuietly(bookingId, table, StaffNotificationDAO.TYPE_QR_ORDER,
                                "Bàn " + table + " gọi thêm " + addedCount + " món",
                                summary + (note != null ? " (" + note + ")" : "") + " · chờ xác nhận", null);
                        FlashMessageUtil.setSuccess(req, "Đã gửi gọi " + addedCount + " món (" + summary
                                + "). Nhân viên sẽ xác nhận trong giây lát.");
                        if (!skippedLabels.isEmpty()) {
                            FlashMessageUtil.setWarning(req, "Một số món không gửi được: " + String.join(", ", skippedLabels) + ".");
                        }
                    }
                }
            } else if ("order".equals(action)) {
                Integer itemId = getIntOrNull(req, "itemId");
                int qty = getInt(req, "quantity", 1);
                String note = cut(getStr(req, "note"), 200);
                if (itemId == null || qty < 1 || qty > 20) {
                    FlashMessageUtil.setError(req, "Vui lòng chọn món và số lượng từ 1 đến 20.");
                } else if (tableQrDAO.countWaiting(bookingId, TableQrDAO.TYPE_ORDER) >= 15) {
                    FlashMessageUtil.setWarning(req, "Bàn đang có nhiều món chờ nhân viên xác nhận, vui lòng đợi trong giây lát.");
                } else {
                    MenuItem mi = menuComboDAO.findMenuItemById(itemId);
                    if (mi == null || !"AVAILABLE".equalsIgnoreCase(mi.getStatus())) {
                        FlashMessageUtil.setError(req, "Món này hiện đã hết, quý khách vui lòng chọn món khác.");
                    } else {
                        tableQrDAO.createRequest(bookingId, tableId, TableQrDAO.TYPE_ORDER, itemId, qty, note);
                        StaffNotificationDAO.notifyQuietly(bookingId, table, StaffNotificationDAO.TYPE_QR_ORDER,
                                "Bàn " + table + " gọi thêm món",
                                qty + " × " + mi.getItemName() + (note != null ? " (" + note + ")" : "") + " · chờ xác nhận", null);
                        FlashMessageUtil.setSuccess(req, "Đã gửi gọi " + qty + " × " + mi.getItemName()
                                + ". Nhân viên sẽ xác nhận trong giây lát.");
                    }
                }
            } else if ("call".equals(action)) {
                String reason = getStr(req, "reason");
                if (reason == null || !CALL_REASONS.contains(reason)) reason = "Khác";
                String note = cut(getStr(req, "note"), 200);
                String full = reason + (note != null ? ": " + note : "");
                if (tableQrDAO.countRecent(bookingId, TableQrDAO.TYPE_CALL, full, 45) > 0) {
                    FlashMessageUtil.setInfo(req, "Nhân viên đã nhận yêu cầu \"" + reason + "\" và đang tới bàn của quý khách.");
                } else {
                    tableQrDAO.createRequest(bookingId, tableId, TableQrDAO.TYPE_CALL, null, null, full);
                    StaffNotificationDAO.notifyQuietly(bookingId, table, StaffNotificationDAO.TYPE_QR_CALL,
                            "Bàn " + table + " gọi nhân viên", full, null);
                    FlashMessageUtil.setSuccess(req, "Đã gọi nhân viên (" + reason + "). Vui lòng đợi trong giây lát.");
                }
            } else if ("pay".equals(action)) {
                String method = getStr(req, "method");
                if (method == null || !PAY_METHODS.contains(method.toUpperCase())) method = "CASH";
                method = method.toUpperCase();
                String label = "QR".equals(method) ? "Chuyển khoản QR" : "Tiền mặt";
                if (tableQrDAO.countWaiting(bookingId, TableQrDAO.TYPE_PAYMENT) > 0) {
                    FlashMessageUtil.setInfo(req, "Nhân viên đã nhận yêu cầu thanh toán và sẽ mang hóa đơn tới bàn.");
                } else {
                    BigDecimal remain = (BigDecimal) b.get("remainingAmount");
                    tableQrDAO.createRequest(bookingId, tableId, TableQrDAO.TYPE_PAYMENT, null, null, label);
                    StaffNotificationDAO.notifyQuietly(bookingId, table, StaffNotificationDAO.TYPE_QR_PAYMENT,
                            "Bàn " + table + " yêu cầu thanh toán",
                            label + " · còn " + String.format("%,d", remain.longValue()).replace(',', '.') + " đ", null);
                    FlashMessageUtil.setSuccess(req, "Đã gửi yêu cầu thanh toán (" + label + "). Nhân viên sẽ mang hóa đơn tới bàn.");
                }
            } else {
                FlashMessageUtil.setError(req, "Thao tác không hợp lệ.");
            }
        } catch (SQLException ex) {
            LOGGER.error("Table QR request failed", ex);
            FlashMessageUtil.setError(req, "Không gửi được yêu cầu, vui lòng thử lại hoặc gọi trực tiếp nhân viên.");
        }
        redirectTo(req, resp, back);
    }

    private void sendStatus(HttpServletResponse resp, String token) throws IOException {
        try {
            Map<String, Object> b = tableQrDAO.findArrivedBookingByToken(token);
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("valid", b != null);
            data.put("version", b != null ? statusVersion((Integer) b.get("bookingId")) : "closed");
            JsonResponseUtil.sendSuccess(resp, data);
        } catch (SQLException ex) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_SERVICE_UNAVAILABLE, "Không lấy được trạng thái.");
        }
    }

    /** "Dau van tay" mon / dich vu / yeu cau / hoa don cua don: doi la trang khach tu tai lai. */
    private String statusVersion(int bookingId) throws SQLException {
        StringBuilder sb = new StringBuilder();
        for (Map<String, Object> m : menuComboDAO.findBookingMenuLines(bookingId)) {
            sb.append(m.get("detailId")).append(':').append(m.get("quantity")).append(':').append(m.get("prepStatus")).append(';');
        }
        for (Map<String, Object> m : tableQrDAO.findServiceProgress(bookingId)) {
            sb.append(m.get("completed")).append(';');
        }
        for (Map<String, Object> m : tableQrDAO.findRequestsByBooking(bookingId, 20)) {
            sb.append(m.get("requestId")).append(':').append(m.get("status")).append(';');
        }
        com.romanticdining.entity.BookingBillSummary bill = new com.romanticdining.dao.BookingDAO().findBillByBookingId(bookingId);
        if (bill != null) sb.append(bill.getTotalAmount()).append('/').append(bill.getRemainingAmount());
        return Integer.toHexString(sb.toString().hashCode());
    }

    private static String cut(String s, int max) {
        if (s == null) return null;
        return s.length() <= max ? s : s.substring(0, max);
    }
}
