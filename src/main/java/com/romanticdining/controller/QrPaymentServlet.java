package com.romanticdining.controller;

import com.romanticdining.entity.BookingPayment;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.JsonResponseUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.net.NetworkInterface;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.util.Enumeration;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Simulated QR Payment & Phone-Camera Confirmation Controller:
 *   - GET  /payments/qr?id=...              (Desktop QR code page with live polling)
 *   - GET  /payments/qr-confirm?code=...    (Mobile page opened when scanning QR with phone camera)
 *   - POST /payments/qr-confirm             (Marks payment PAID and confirms booking)
 *   - GET  /api/payments/qr-status?code=... (JSON polling endpoint for desktop QR page)
 */
@WebServlet(name = "QrPaymentServlet", urlPatterns = {
        "/payments/qr", "/payments/qr-confirm", "/api/payments/qr-status"
})
public class QrPaymentServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(QrPaymentServlet.class);
    private final PaymentCouponService paymentCouponService = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        String path = req.getServletPath();

        if ("/api/payments/qr-status".equals(path)) {
            String code = getStr(req, "code");
            try {
                BookingPayment p = code != null ? paymentCouponService.getPaymentByTransactionCode(code) : null;
                if (p == null) {
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_NOT_FOUND, "Không tìm thấy giao dịch.");
                    return;
                }
                Map<String, Object> data = new LinkedHashMap<>();
                data.put("status", p.getPaymentStatus());
                data.put("bookingId", p.getBookingId());
                JsonResponseUtil.sendSuccess(resp, "OK", data);
            } catch (SQLException ex) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Lỗi kiểm tra trạng thái.");
            }
            return;
        }

        if ("/payments/qr-confirm".equals(path)) {
            String code = getStr(req, "code");
            try {
                BookingPayment p = code != null ? paymentCouponService.getPaymentByTransactionCode(code) : null;
                req.setAttribute("payment", p);
            } catch (SQLException ex) {
                LOGGER.error("Error loading QR confirm page", ex);
                req.setAttribute("errorMessage", "Không thể tải thông tin giao dịch.");
            }
            forwardView(req, resp, "/WEB-INF/views/booking/payment-qr-confirm.jsp", "Xác nhận Thanh toán QR");
            return;
        }

        // /payments/qr?id=...
        Integer paymentId = getIntOrNull(req, "id");
        if (paymentId == null) {
            redirectTo(req, resp, "/booking/my-bookings");
            return;
        }
        try {
            BookingPayment p = paymentCouponService.getPaymentById(paymentId);
            if (p == null) {
                redirectError(req, resp, "/booking/my-bookings", "Không tìm thấy giao dịch thanh toán.");
                return;
            }
            if ("PAID".equalsIgnoreCase(p.getPaymentStatus())) {
                redirectSuccess(req, resp, "/booking/detail?id=" + p.getBookingId(),
                        "Giao dịch " + p.getTransactionCode() + " đã thanh toán thành công!");
                return;
            }
            String confirmUrl = buildLanConfirmUrl(req, p.getTransactionCode());
            String qrImageUrl = "https://api.qrserver.com/v1/create-qr-code/?size=240x240&data="
                    + URLEncoder.encode(confirmUrl, StandardCharsets.UTF_8);

            req.setAttribute("payment", p);
            req.setAttribute("confirmUrl", confirmUrl);
            req.setAttribute("qrImageUrl", qrImageUrl);
            forwardView(req, resp, "/WEB-INF/views/booking/payment-qr.jsp", "Quét mã QR Thanh toán");
        } catch (SQLException ex) {
            LOGGER.error("Error loading QR payment page", ex);
            redirectError(req, resp, "/booking/my-bookings", "Không thể khởi tạo mã QR thanh toán.");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String code = getStr(req, "code");
        String source = getStr(req, "source");
        try {
            BookingPayment p = paymentCouponService.confirmQrPayment(code);
            if ("desktop".equals(source)) {
                redirectSuccess(req, resp, "/booking/detail?id=" + p.getBookingId(),
                        "Thanh toán cọc thành công! Đơn đặt bàn #" + p.getBookingCode() + " đã được xác nhận.");
                return;
            }
            req.setAttribute("payment", p);
            req.setAttribute("confirmedNow", true);
            forwardView(req, resp, "/WEB-INF/views/booking/payment-qr-confirm.jsp", "Thanh toán thành công");
        } catch (BusinessException ex) {
            req.setAttribute("errorMessage", ex.getMessage());
            forwardView(req, resp, "/WEB-INF/views/booking/payment-qr-confirm.jsp", "Lỗi xác nhận thanh toán");
        } catch (SQLException ex) {
            LOGGER.error("QR payment confirm error", ex);
            req.setAttribute("errorMessage", "Lỗi hệ thống khi xác nhận thanh toán.");
            forwardView(req, resp, "/WEB-INF/views/booking/payment-qr-confirm.jsp", "Lỗi xác nhận thanh toán");
        }
    }

    private String buildLanConfirmUrl(HttpServletRequest req, String txnCode) {
        String host = req.getServerName();
        if ("localhost".equalsIgnoreCase(host) || "127.0.0.1".equals(host) || "0:0:0:0:0:0:0:1".equals(host)) {
            String lanIp = detectLanIpv4();
            if (lanIp != null) host = lanIp;
        }
        int port = req.getServerPort();
        boolean isDefaultPort = ("http".equalsIgnoreCase(req.getScheme()) && port == 80)
                || ("https".equalsIgnoreCase(req.getScheme()) && port == 443);
        return req.getScheme() + "://" + host + (isDefaultPort ? "" : ":" + port)
                + req.getContextPath() + "/payments/qr-confirm?code="
                + URLEncoder.encode(txnCode, StandardCharsets.UTF_8);
    }

    private String detectLanIpv4() {
        try {
            Enumeration<NetworkInterface> nics = NetworkInterface.getNetworkInterfaces();
            while (nics.hasMoreElements()) {
                NetworkInterface nic = nics.nextElement();
                if (!nic.isUp() || nic.isLoopback() || nic.isVirtual()) continue;
                Enumeration<InetAddress> addrs = nic.getInetAddresses();
                while (addrs.hasMoreElements()) {
                    InetAddress addr = addrs.nextElement();
                    if (addr instanceof Inet4Address && !addr.isLoopbackAddress() && addr.isSiteLocalAddress()) {
                        return addr.getHostAddress();
                    }
                }
            }
        } catch (Exception ignored) {}
        return null;
    }
}
