package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.dao.EventOperationsDAO;
import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.dao.StaffNotificationDAO;
import com.romanticdining.dao.TableQrDAO;
import com.romanticdining.entity.Booking;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.util.Map;

/**
 * Phia nhan vien cua QR tai ban (dung chung Admin / Nhan vien):
 *   GET  /admin/table-qr/print?id=  |  /staff/table-qr/print?id=   the QR in / dat tren ban cho don dang ARRIVED
 *   POST /admin/table-qr/handle     |  /staff/table-qr/handle       duyet nhan mon / tu choi (het mon) / da ho tro
 * Duyet nhan mon dung lai luong "Goi them mon" tai ban (MenuComboDAO.addExtraItemByStaff): cong don vao don,
 * tinh lai hoa don, mo lai hang muc thuc don cho bep.
 */
@WebServlet(name = "TableQrAdminServlet", urlPatterns = {
        "/admin/table-qr/print", "/admin/table-qr/handle",
        "/staff/table-qr/print", "/staff/table-qr/handle"
})
public class TableQrAdminServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(TableQrAdminServlet.class);
    private final TableQrDAO tableQrDAO = new TableQrDAO();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        boolean staff = req.getServletPath().startsWith("/staff");
        Integer id = getIntOrNull(req, "id");
        try {
            Booking b = id != null ? new com.romanticdining.dao.BookingDAO().findBookingById(id) : null;
            String token = b != null ? tableQrDAO.findTokenForBooking(id) : null;
            if (b == null || token == null) {
                redirectError(req, resp, (staff ? "/staff/checkin" : "/admin/checkin"),
                        "Chỉ in được mã QR tại bàn cho đơn đang có khách ngồi (đã check-in).");
                return;
            }
            String url = AppConfig.getPublicBaseUrl(req) + "/table-qr?token=" + token;
            req.setAttribute("booking", b);
            req.setAttribute("tableQrUrl", url);
            req.setAttribute("tableQrImage", AppConfig.qrImageUrl(url, 320));
            req.setAttribute("pageTitle", "Mã QR Bàn " + b.getTableNumber());
            forwardView(req, resp, "/WEB-INF/views/admin/table-qr-print.jsp");
        } catch (Exception ex) {
            LOGGER.error("Table QR print failed", ex);
            redirectError(req, resp, (staff ? "/staff/checkin" : "/admin/checkin"), "Không tạo được mã QR tại bàn.");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        boolean staff = req.getServletPath().startsWith("/staff");
        int actorId = getCurrentUserId(req);
        Integer requestId = getIntOrNull(req, "requestId");
        Integer bookingId = getIntOrNull(req, "bookingId");
        String decision = getStr(req, "decision");
        try {
            if ("serveAll".equals(decision) && bookingId != null) {
                // Duyet nhan toan bo mon khach goi qua QR dang cho + len tat ca mon cua ban trong 1 lan bam
                java.util.List<Map<String, Object>> reqs = tableQrDAO.findRequestsByBooking(bookingId, 100);
                MenuComboDAO menuDao = new MenuComboDAO();
                int accepted = 0;
                for (Map<String, Object> qr : reqs) {
                    if (!TableQrDAO.ST_WAIT.equals(qr.get("status"))) continue;
                    if (!TableQrDAO.TYPE_ORDER.equals(qr.get("type"))) continue;
                    if (!Boolean.TRUE.equals(qr.get("itemAvailable"))) continue;
                    int rid = (Integer) qr.get("requestId");
                    if (tableQrDAO.resolveRequest(rid, TableQrDAO.ST_ACCEPTED, actorId)) {
                        try {
                            menuDao.addExtraItemByStaff(bookingId, (Integer) qr.get("itemId"),
                                    (Integer) qr.get("quantity"), (String) qr.get("note"), actorId);
                            accepted++;
                        } catch (Exception addEx) {
                            reopen(rid);
                        }
                    }
                }
                int served = menuDao.markAllMenuItemsServed(bookingId, actorId);
                new EventOperationsDAO().syncMenuChecklist(bookingId, actorId);
                boolean stillWaiting = tableQrDAO.findRequestsByBooking(bookingId, 50).stream()
                        .anyMatch(x -> TableQrDAO.ST_WAIT.equals(x.get("status")));
                if (!stillWaiting) {
                    StaffNotificationDAO dao = new StaffNotificationDAO();
                    dao.markReadForBooking(bookingId, StaffNotificationDAO.TYPE_QR_ORDER);
                }
                if (accepted == 0 && served == 0) {
                    FlashMessageUtil.setInfo(req, "Tất cả món của bàn đều đã được lên rồi.");
                } else {
                    FlashMessageUtil.setSuccess(req, "Đã lên tất cả món nhanh"
                            + (accepted > 0 ? " (duyệt " + accepted + " yêu cầu QR" : "")
                            + (served > 0 ? (accepted > 0 ? ", lên " : " (lên ") + served + " món)" : (accepted > 0 ? ")" : ""))
                            + ". Hóa đơn đã cập nhật.");
                }
            } else {
            Map<String, Object> r = requestId != null ? tableQrDAO.findRequest(requestId) : null;
            if (r == null) throw new BusinessException("Không tìm thấy yêu cầu.");
            bookingId = (Integer) r.get("bookingId");
            String type = (String) r.get("type");
            if (!TableQrDAO.ST_WAIT.equals(r.get("status"))) {
                throw new BusinessException("Yêu cầu này đã được xử lý trước đó (" + r.get("statusLabel") + ").");
            }
            if ("accept".equals(decision) && TableQrDAO.TYPE_ORDER.equals(type)) {
                if (!tableQrDAO.resolveRequest(requestId, TableQrDAO.ST_ACCEPTED, actorId)) {
                    throw new BusinessException("Yêu cầu vừa được nhân viên khác xử lý.");
                }
                try {
                    new MenuComboDAO().addExtraItemByStaff(bookingId, (Integer) r.get("itemId"),
                            (Integer) r.get("quantity"), (String) r.get("note"), actorId);
                    new EventOperationsDAO().syncMenuChecklist(bookingId, actorId);
                } catch (Exception addEx) {
                    reopen(requestId);
                    if (addEx instanceof IllegalArgumentException) throw new BusinessException(addEx.getMessage(), addEx);
                    throw addEx;
                }
                FlashMessageUtil.setSuccess(req, "Đã nhận " + r.get("quantity") + " × " + r.get("itemName")
                        + " vào đơn, hóa đơn đã tính lại. Món chuyển bếp (Đang làm).");
            } else if ("reject".equals(decision) && TableQrDAO.TYPE_ORDER.equals(type)) {
                tableQrDAO.resolveRequest(requestId, TableQrDAO.ST_REJECTED, actorId);
                FlashMessageUtil.setSuccess(req, "Đã báo khách: " + r.get("itemName") + " hết món.");
            } else if ("done".equals(decision)) {
                tableQrDAO.resolveRequest(requestId, TableQrDAO.ST_DONE, actorId);
                FlashMessageUtil.setSuccess(req, "Đã đánh dấu hỗ trợ xong: " + r.get("typeLabel")
                        + (r.get("note") != null ? " (" + r.get("note") + ")" : "") + ".");
            } else {
                throw new BusinessException("Thao tác không hợp lệ.");
            }
            // Het yeu cau dang cho -> tat thong bao QR cua don tren chuong
            boolean stillWaiting = tableQrDAO.findRequestsByBooking(bookingId, 50).stream()
                    .anyMatch(x -> TableQrDAO.ST_WAIT.equals(x.get("status")));
            if (!stillWaiting) {
                StaffNotificationDAO dao = new StaffNotificationDAO();
                dao.markReadForBooking(bookingId, StaffNotificationDAO.TYPE_QR_ORDER);
                dao.markReadForBooking(bookingId, StaffNotificationDAO.TYPE_QR_CALL);
                dao.markReadForBooking(bookingId, StaffNotificationDAO.TYPE_QR_PAYMENT);
            }
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Handle table QR request failed", ex, "Lỗi xử lý yêu cầu từ QR tại bàn.");
        }
        String back = getStr(req, "back");
        if (bookingId == null) {
            redirectTo(req, resp, staff ? "/staff/checkin" : "/admin/checkin");
        } else if ("view".equals(back) && !staff) {
            redirectTo(req, resp, "/admin/bookings/detail?id=" + bookingId + "#qr-requests");
        } else if ("checkout".equals(back)) {
            redirectTo(req, resp, (staff ? "/staff" : "/admin") + "/bookings/checkout?id=" + bookingId);
        } else {
            redirectTo(req, resp, (staff ? "/staff/bookings/detail" : "/admin/checkin/detail") + "?id=" + bookingId + "#qr-requests");
        }
    }

    private static void reopen(int requestId) {
        try (Connection conn = com.romanticdining.config.DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE [table_qr_requests] SET [status] = 'WAIT_CONFIRM', [handled_by] = NULL, [handled_at] = NULL WHERE [request_id] = ?")) {
            ps.setInt(1, requestId);
            ps.executeUpdate();
        } catch (Exception ignored) {
            // giu trang thai cu
        }
    }
}
