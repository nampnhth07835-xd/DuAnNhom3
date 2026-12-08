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
            com.romanticdining.entity.User customer = com.romanticdining.constant.SessionKeys.getCustomerUser(req);
            com.romanticdining.entity.Booking owner = p != null
                    ? new com.romanticdining.dao.BookingDAO().findBookingById(p.getBookingId()) : null;
            if (p == null || owner == null || customer == null || owner.getUserId() != customer.getUserId()) {
                redirectError(req, resp, "/booking/my-bookings", "Không tìm thấy giao dịch thanh toán.");
                return;
            }
            if ("FAILED".equalsIgnoreCase(p.getPaymentStatus())) {
                redirectError(req, resp, "/booking/detail?id=" + p.getBookingId(),
                        "Mã QR " + p.getTransactionCode() + " đã hết hiệu lực.");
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

            // Han chuyen khoan coc (dem nguoc 10 phut) neu don dang cho coc
            try {
                com.romanticdining.entity.Booking bk = new com.romanticdining.dao.BookingDAO().findBookingById(p.getBookingId());
                if (bk != null && bk.getPaymentDeadline() != null) {
                    req.setAttribute("paymentDeadlineMs", bk.getPaymentDeadlineEpochMs());
                }
            } catch (SQLException ignored) {
                // khong chan trang QR neu khong doc duoc han
            }
            req.setAttribute("payment", p);
            req.setAttribute("bankName", com.romanticdining.config.AppConfig.getBankName());
            req.setAttribute("bankAccount", com.romanticdining.config.AppConfig.getBankAccount());
            req.setAttribute("bankOwner", com.romanticdining.config.AppConfig.getBankOwner());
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

    public static String buildLanConfirmUrl(HttpServletRequest req, String txnCode) {
        return com.romanticdining.config.AppConfig.getPublicBaseUrl(req)
                + "/payments/qr-confirm?code=" + URLEncoder.encode(txnCode, StandardCharsets.UTF_8);
    }

    /**
     * Dia chi web (gom context path, khong co "/" cuoi) ma dien thoai cua khach mo duoc:
     *  1. May dang chay ngrok tro ve chinh web nay -> link ngrok cua CHINH MAY NAY
     *     (tranh truong hop tham so public_base_url con luu link ngrok cua may khac sau khi dong bo database)
     *  2. Tham so public_base_url do Admin dat (VD: http://192.168.1.9:8080/romantic-dining-store)
     *  3. IP Wi-Fi / LAN cua may chu (khi dang mo bang localhost)
     */
    public static String resolvePublicBaseUrl(HttpServletRequest req) {
        String ngrok = detectLocalNgrokUrl(req.getLocalPort());
        if (ngrok != null) {
            return ngrok + req.getContextPath();
        }
        String base = com.romanticdining.dao.SystemParameterDAO.get("public_base_url");
        if (base != null && base.matches("(?i)https?://\\S+")) {
            return base.replaceAll("/+$", "");
        }
        String host = req.getServerName();
        if ("localhost".equalsIgnoreCase(host) || "127.0.0.1".equals(host) || "0:0:0:0:0:0:0:1".equals(host)) {
            String lanIp = detectLanIpv4();
            if (lanIp != null) host = lanIp;
        }
        int port = req.getServerPort();
        boolean isDefaultPort = ("http".equalsIgnoreCase(req.getScheme()) && port == 80)
                || ("https".equalsIgnoreCase(req.getScheme()) && port == 443);
        return req.getScheme() + "://" + host + (isDefaultPort ? "" : ":" + port) + req.getContextPath();
    }

    private static volatile String cachedNgrokUrl;
    private static volatile long cachedNgrokAt;
    private static volatile int cachedNgrokPort = -1;

    /**
     * Hoi ngrok agent dang chay tren may nay (API cuc bo http://127.0.0.1:4040/api/tunnels) xem co duong ham https
     * nao tro ve cong cua web (vd. localhost:8080) khong. Co -> tra ve link cong khai (https://xxx.ngrok-free.dev).
     * Khong chay ngrok / khong tro ve web nay -> null. Ket qua luu tam 15 giay de khong hoi lai moi lan tao QR.
     */
    static String detectLocalNgrokUrl(int localPort) {
        long now = System.currentTimeMillis();
        if (localPort == cachedNgrokPort && now - cachedNgrokAt < 15_000) return cachedNgrokUrl;
        String found = null;
        try {
            java.net.HttpURLConnection con = (java.net.HttpURLConnection)
                    java.net.URI.create("http://127.0.0.1:4040/api/tunnels").toURL().openConnection();
            con.setConnectTimeout(300);
            con.setReadTimeout(800);
            if (con.getResponseCode() == 200) {
                String body = new String(con.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
                com.google.gson.JsonArray tunnels = com.google.gson.JsonParser.parseString(body)
                        .getAsJsonObject().getAsJsonArray("tunnels");
                for (com.google.gson.JsonElement e : tunnels) {
                    com.google.gson.JsonObject t = e.getAsJsonObject();
                    String pub = t.has("public_url") ? t.get("public_url").getAsString() : "";
                    String addr = t.has("config") && t.getAsJsonObject("config").has("addr")
                            ? t.getAsJsonObject("config").get("addr").getAsString() : "";
                    // addr dang "http://localhost:8080" hoac "localhost:8080" hoac "8080"
                    if (pub.startsWith("https://") && addr.matches("(?i)(.*[:/])?" + localPort + "/?")) {
                        found = pub.replaceAll("/+$", "");
                        break;
                    }
                }
            }
            con.disconnect();
        } catch (Exception ignored) {
            // khong chay ngrok -> dung tham so / IP Wi-Fi
        }
        cachedNgrokUrl = found;
        cachedNgrokAt = now;
        cachedNgrokPort = localPort;
        return found;
    }

    /**
     * Chon IP mang LAN that (Wi-Fi / Ethernet) ma dien thoai truy cap duoc.
     * Bo qua card ao (Hyper-V vEthernet, VMware, VirtualBox 192.168.56.x, WSL, Docker, VPN, Bluetooth)
     * vi neu chon nham, ma QR tro toi IP dien thoai khong vao duoc.
     */
    static String detectLanIpv4() {
        String best = null;
        int bestScore = Integer.MIN_VALUE;
        try {
            Enumeration<NetworkInterface> nics = NetworkInterface.getNetworkInterfaces();
            while (nics.hasMoreElements()) {
                NetworkInterface nic = nics.nextElement();
                if (!nic.isUp() || nic.isLoopback() || nic.isVirtual() || nic.isPointToPoint()) continue;
                String name = ((nic.getName() == null ? "" : nic.getName()) + " "
                        + (nic.getDisplayName() == null ? "" : nic.getDisplayName())).toLowerCase();
                if (name.matches(".*(virtual|vmware|vmnet|vbox|hyper-v|vethernet|wsl|docker|bluetooth|tap-|tun|vpn"
                        + "|tailscale|zerotier|hamachi|loopback|pseudo|wan miniport).*")) continue;
                Enumeration<InetAddress> addrs = nic.getInetAddresses();
                while (addrs.hasMoreElements()) {
                    InetAddress addr = addrs.nextElement();
                    if (!(addr instanceof Inet4Address) || addr.isLoopbackAddress() || !addr.isSiteLocalAddress()) continue;
                    String ip = addr.getHostAddress();
                    if (ip.startsWith("192.168.56.")) continue; // mang host-only mac dinh cua VirtualBox
                    int score = 0;
                    if (name.matches(".*(wi-?fi|wireless|wlan|802\\.11).*")) score += 30;
                    else if (name.matches(".*(ethernet|realtek|intel|gbe|lan).*")) score += 20;
                    if (ip.startsWith("192.168.")) score += 10;
                    else if (ip.startsWith("10.")) score += 5;
                    if (score > bestScore) {
                        bestScore = score;
                        best = ip;
                    }
                }
            }
        } catch (Exception ignored) {}
        return best;
    }
}
