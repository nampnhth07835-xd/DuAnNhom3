package com.romanticdining.service;

import com.romanticdining.config.AppConfig;
import com.romanticdining.dao.AnalyticsDAO;
import com.romanticdining.entity.DailyRestaurantAnalytics;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import javax.net.ssl.SSLSocket;
import javax.net.ssl.SSLSocketFactory;
import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.math.BigDecimal;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.text.NumberFormat;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Base64;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * ==============================================================================
 * [VŨ - R280] Dịch vụ tự động gửi Báo cáo Doanh thu định kỳ qua Email SMTP thật cho Quản lý (ADMIN)
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Cách hoạt động:
 *   1. Truy vấn danh sách ADMIN (users + user_roles + roles WHERE role_code='ADMIN' AND status='ACTIVE')
 *      hoặc dùng mail.override.recipient / testEmail nếu Admin chỉ định.
 *   2. Tổng hợp KPI, doanh thu 30 ngày gần nhất, Top Combo & Top Extra Items thành Email HTML tiếng Việt chuẩn UTF-8.
 *   3. Kết nối SMTP thật bằng SSLSocketFactory thuần Java 17 (hỗ trợ STARTTLS 587, SSL 465, PLAIN 25/1025),
 *      xác thực AUTH LOGIN với Gmail App Password và ghi nhận nhật ký gửi vào DISPATCH_HISTORY + staff_audit_logs.
 *   (Ghi chú: hàm sendOtpEmail() bên dưới là của đồng đội huynam tái sử dụng kết nối SMTP để gửi mã OTP.)
 * ==============================================================================
 */
public class ScheduledReportEmailService {

    private static final Logger LOGGER = LoggerFactory.getLogger(ScheduledReportEmailService.class);
    private static final DateTimeFormatter TS_FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final List<Map<String, Object>> DISPATCH_HISTORY = new CopyOnWriteArrayList<>();
    /** Nhat ky tung email gui di (xac nhan dat ban, nhac lich, huy don, OTP...): thoi gian, nguoi nhan, ket qua, loi tu may chu mail. */
    private static final java.util.concurrent.ConcurrentLinkedDeque<Map<String, Object>> DELIVERY_LOG =
            new java.util.concurrent.ConcurrentLinkedDeque<>();
    private static final int DELIVERY_LOG_MAX = 100;

    private final AnalyticsDAO analyticsDAO = new AnalyticsDAO();

    public record DispatchResult(boolean success, int recipientCount, String deliveryMode, String subject, String summaryNote) {}

    public DispatchResult sendPeriodicRevenueReport(Integer actorStaffId, String triggerSource) throws SQLException {
        return sendRevenueReport(actorStaffId, triggerSource, null);
    }

    public DispatchResult sendRevenueReport(Integer actorStaffId, String triggerSource, String explicitRecipient)
            throws SQLException {
        int primaryRestId = AppConfig.getPrimaryRestaurantId();
        List<Map<String, Object>> admins = analyticsDAO.findAdminEmailRecipients();
        Map<String, Object> kpis = analyticsDAO.findLiveExecutiveKpis(primaryRestId);
        List<DailyRestaurantAnalytics> recentDaily = analyticsDAO.findDailyAnalytics(primaryRestId, LocalDate.now().minusDays(30), LocalDate.now());
        List<Map<String, Object>> topCombos = analyticsDAO.findTopCombosLive(primaryRestId, 5);
        List<Map<String, Object>> topExtras = analyticsDAO.findTopExtraItems(primaryRestId, 5);

        String dateLabel = LocalDate.now().toString();
        String subject = "[L'Amour Dining] Báo cáo Doanh thu Định kỳ — " + dateLabel;
        String htmlBody = buildHtmlReportBody(dateLabel, triggerSource, kpis, recentDaily, topCombos, topExtras);

        String smtpHost = AppConfig.getMail("mail.smtp.host", "MAIL_SMTP_HOST", "");
        String security = AppConfig.getMail("mail.smtp.security", "MAIL_SMTP_SECURITY", "STARTTLS").toUpperCase(Locale.ROOT);
        if (smtpHost.contains("@")) {
            smtpHost = "smtp.gmail.com";
        }
        int smtpPort = AppConfig.getMailInt("mail.smtp.port", "MAIL_SMTP_PORT", 587);
        if (smtpPort <= 0 || smtpPort > 65535) {
            smtpPort = "SSL".equalsIgnoreCase(security) ? 465 : 587;
        }
        String smtpUser = AppConfig.getMail("mail.smtp.username", "MAIL_SMTP_USER", "");
        String smtpPass = AppConfig.getMail("mail.smtp.password", "MAIL_SMTP_PASSWORD", "").replaceAll("\\s+", "");
        String fromEmail = AppConfig.getMail("mail.from", "MAIL_FROM", smtpUser);
        if (fromEmail.isBlank()) fromEmail = "noreply@lamourdining.local";
        String fromName = AppConfig.getMail("mail.from.name", "MAIL_FROM_NAME", "L'Amour Dining Reports");
        String overrideRecipient = AppConfig.getMail("mail.override.recipient", "MAIL_OVERRIDE_RECIPIENT", "");

        // Resolve target recipient emails (explicit test email > configured override > all active ADMINs in DB)
        Set<String> targetEmails = new LinkedHashSet<>();
        if (explicitRecipient != null && !explicitRecipient.isBlank()) {
            addCommaEmails(targetEmails, explicitRecipient);
        } else if (!overrideRecipient.isBlank()) {
            addCommaEmails(targetEmails, overrideRecipient);
        } else {
            for (Map<String, Object> admin : admins) {
                String em = (String) admin.get("email");
                if (em != null && !em.isBlank()) targetEmails.add(em.trim());
            }
        }

        boolean smtpReady = !smtpHost.isBlank()
                && ("NONE".equals(security) || (!smtpUser.isBlank() && !smtpPass.isBlank()));

        List<String> sentEmails = new ArrayList<>();
        List<String> failedReasons = new ArrayList<>();
        String deliveryMode;
        String statusNote;
        boolean okOverall;

        if (smtpReady && !targetEmails.isEmpty()) {
            deliveryMode = "SMTP " + security + " (" + smtpHost + ":" + smtpPort + ")";
            for (String toEmail : targetEmails) {
                try {
                    sendSmtpHtmlEmail(smtpHost, smtpPort, security, smtpUser, smtpPass, fromEmail, fromName, toEmail, subject, htmlBody);
                    sentEmails.add(toEmail);
                } catch (IOException ex) {
                    String friendly = humanizeSmtpError(ex.getMessage());
                    LOGGER.warn("SMTP dispatch failed for {}: {}", toEmail, ex.getMessage());
                    failedReasons.add(toEmail + ": " + friendly);
                }
            }
            if (!sentEmails.isEmpty() && failedReasons.isEmpty()) {
                okOverall = true;
                statusNote = "Đã gửi Email HTML thật thành công qua " + deliveryMode + " tới "
                        + sentEmails.size() + " địa chỉ (" + String.join(", ", sentEmails) + ").";
            } else if (!sentEmails.isEmpty()) {
                okOverall = true;
                statusNote = "Đã gửi thành công " + sentEmails.size() + "/" + targetEmails.size()
                        + " email. Lỗi: " + String.join(" | ", failedReasons);
            } else {
                okOverall = false;
                statusNote = "Gửi SMTP thất bại: " + String.join(" | ", failedReasons);
            }
        } else if (targetEmails.isEmpty()) {
            okOverall = false;
            deliveryMode = "NO_RECIPIENT";
            statusNote = "Không tìm thấy địa chỉ email người nhận nào (chưa có tài khoản ADMIN hoặc email nhận thử).";
        } else {
            okOverall = true;
            sentEmails.addAll(targetEmails);
            deliveryMode = "AUDIT_LOG_MODE (Chưa điền Tài khoản/App Password SMTP)";
            statusNote = "Chế độ ghi nhận (chưa nhập mật khẩu SMTP): đã tạo báo cáo cho "
                    + sentEmails.size() + " Quản trị viên (" + String.join(", ", sentEmails)
                    + "). Hãy nhập Gmail & App Password ở khung Cấu hình SMTP để gửi email thật.";
            LOGGER.info("[R280-EMAIL-REPORT] Trigger={} | Mode=AUDIT_LOG | Recipients={} | Subject={}",
                    triggerSource, sentEmails, subject);
        }

        Map<String, Object> logEntry = new LinkedHashMap<>();
        logEntry.put("sentAt", LocalDateTime.now().format(TS_FMT));
        logEntry.put("triggerSource", triggerSource);
        logEntry.put("subject", subject);
        logEntry.put("success", okOverall);
        logEntry.put("recipientCount", sentEmails.size());
        logEntry.put("recipients", String.join(", ", targetEmails));
        logEntry.put("deliveryMode", deliveryMode);
        logEntry.put("statusNote", statusNote);
        DISPATCH_HISTORY.add(0, logEntry);
        while (DISPATCH_HISTORY.size() > 15) {
            DISPATCH_HISTORY.remove(DISPATCH_HISTORY.size() - 1);
        }

        if (actorStaffId != null) {
            analyticsDAO.logEmailReportAudit(actorStaffId,
                    "[" + triggerSource + "] " + deliveryMode + " -> " + String.join(", ", targetEmails)
                            + " | " + (okOverall ? "OK" : "FAILED"));
        }

        return new DispatchResult(okOverall, sentEmails.size(), deliveryMode, subject, statusNote);
    }

    public boolean sendOtpEmail(String toEmail, String fullName, String otpCode, String purpose) {
        if (toEmail == null || toEmail.isBlank() || otpCode == null || otpCode.isBlank()) {
            return false;
        }
        String host = AppConfig.getMail("mail.smtp.host", "MAIL_SMTP_HOST", "");
        int port = AppConfig.getMailInt("mail.smtp.port", "MAIL_SMTP_PORT", 587);
        String security = AppConfig.getMail("mail.smtp.security", "MAIL_SMTP_SECURITY", "STARTTLS");
        String user = AppConfig.getMail("mail.smtp.username", "MAIL_SMTP_USER", "");
        String pass = AppConfig.getMail("mail.smtp.password", "MAIL_SMTP_PASSWORD", "").replaceAll("\\s+", "");
        String fromEmail = AppConfig.getMail("mail.from", "MAIL_FROM", user);
        String fromName = AppConfig.getMail("mail.from.name", "MAIL_FROM_NAME", "L'Amour Dining");
        if (host.isBlank() || user.isBlank() || pass.isBlank()) {
            recordDelivery(null, "(email chưa gửi)", false, "Chưa cấu hình SMTP (máy chủ / tài khoản / mật khẩu ứng dụng) nên không gửi được.");
            return false;
        }
        String safeName = (fullName != null && !fullName.isBlank()) ? escapeHtml(fullName) : "Quý khách";
        String safePurpose = (purpose != null && !purpose.isBlank()) ? escapeHtml(purpose) : "Xác thực tài khoản";
        String html = "<div style=\"font-family:Arial,sans-serif;max-width:520px;margin:0 auto;padding:24px;border:1px solid #e8ddd6;border-radius:12px;\">"
                + "<h2 style=\"color:#7B1E3B;margin-top:0;\">L'Amour Dining — " + safePurpose + "</h2>"
                + "<p>Xin chào <strong>" + safeName + "</strong>,</p>"
                + "<p>Mã xác thực OTP của bạn (có hiệu lực trong 15 phút) là:</p>"
                + "<div style=\"font-size:28px;font-weight:700;letter-spacing:6px;color:#7B1E3B;background:#FBF4E8;padding:14px 20px;border-radius:8px;text-align:center;margin:16px 0;\">"
                + escapeHtml(otpCode) + "</div>"
                + "<p style=\"color:#665B60;font-size:13px;\">Vui lòng không chia sẻ mã này cho bất kỳ ai.</p>"
                + "</div>";
        try {
            return sendAsync(host, port, security, user, pass, fromEmail, fromName,
                    toEmail.trim(), "[L'Amour Dining] Mã xác thực OTP: " + otpCode, html);
        } catch (Exception ex) {
            LOGGER.warn("Could not send OTP email to {}: {}", toEmail, ex.getMessage());
            return false;
        }
    }

    /**
     * Gui email xac nhan dat ban cho khach (khi Quan ly / Nhan vien dat ho hoac khach dat online thanh cong).
     * Noi dung day du: thong tin khach, ban, ngay gio, so khach, dich vu da chon, chi phi va tien coc.
     */
    @SuppressWarnings("unchecked")
    public boolean sendBookingConfirmationEmail(com.romanticdining.entity.Booking b,
                                                com.romanticdining.entity.BookingBillSummary bill,
                                                Map<String, Object> services) {
        return sendBookingConfirmationEmail(b, bill, services, null);
    }

    public boolean sendBookingConfirmationEmail(com.romanticdining.entity.Booking b,
                                                com.romanticdining.entity.BookingBillSummary bill,
                                                Map<String, Object> services,
                                                String depositPaymentLink) {
        if (b == null || b.getCustomerEmail() == null || b.getCustomerEmail().isBlank()
                || b.getCustomerEmail().endsWith("@guest.lamour.local")) {
            if (b != null) {
                recordDelivery("(khách không có email)", "Email đơn " + b.getBookingCode(), false,
                        "Bỏ qua: đơn tại quầy / vãng lai không nhập email khách nên không có địa chỉ để gửi.");
            }
            return false;
        }
        String host = AppConfig.getMail("mail.smtp.host", "MAIL_SMTP_HOST", "");
        int port = AppConfig.getMailInt("mail.smtp.port", "MAIL_SMTP_PORT", 587);
        String security = AppConfig.getMail("mail.smtp.security", "MAIL_SMTP_SECURITY", "STARTTLS");
        String user = AppConfig.getMail("mail.smtp.username", "MAIL_SMTP_USER", "");
        String pass = AppConfig.getMail("mail.smtp.password", "MAIL_SMTP_PASSWORD", "").replaceAll("\\s+", "");
        String fromEmail = AppConfig.getMail("mail.from", "MAIL_FROM", user);
        String fromName = AppConfig.getMail("mail.from.name", "MAIL_FROM_NAME", "L'Amour Dining");
        if (host.isBlank() || user.isBlank() || pass.isBlank()) {
            recordDelivery(null, "(email chưa gửi)", false, "Chưa cấu hình SMTP (máy chủ / tài khoản / mật khẩu ứng dụng) nên không gửi được.");
            LOGGER.warn("Chua cau hinh SMTP, khong gui duoc email xac nhan dat ban {}", b.getBookingCode());
            return false;
        }
        NumberFormat nf = NumberFormat.getInstance(new Locale("vi", "VN"));
        DateTimeFormatter dateFmt = DateTimeFormatter.ofPattern("dd/MM/yyyy");
        String timeLabel = b.getDisplayTime() != null ? b.getDisplayTime().toString() : "";

        StringBuilder rows = new StringBuilder();
        rows.append(row("Mã đơn", b.getBookingCode()));
        rows.append(row("Khách hàng", b.getBookerName()));
        rows.append(row("Số điện thoại", b.getBookerPhone()));
        rows.append(row("Email", b.getCustomerEmail()));
        if (b.getPartnerName() != null && !b.getPartnerName().isBlank()) rows.append(row("Người đi cùng", b.getPartnerName()));
        rows.append(row("Nhà hàng", b.getRestaurantName() + (b.getRestaurantAddress() != null ? " - " + b.getRestaurantAddress() : "")));
        rows.append(row("Bàn", "Bàn " + b.getTableNumber() + (b.getAreaName() != null ? " · " + b.getAreaName() : "")));
        rows.append(row("Ngày", b.getBookingDate() != null ? b.getBookingDate().format(dateFmt) : ""));
        if (b.getDisplayTime() != null && b.getDurationHours() != null && b.getDurationHours().signum() > 0) {
            java.time.LocalTime end = b.getDisplayTime().plusMinutes(b.getDurationHours().multiply(java.math.BigDecimal.valueOf(60)).longValue());
            timeLabel = timeLabel + " - " + end + " (" + b.getDurationHours().stripTrailingZeros().toPlainString() + " giờ)";
        }
        rows.append(row("Thời gian", timeLabel));
        rows.append(row("Số khách", String.valueOf(b.getGuestCount())));
        if (b.getSpecialNotes() != null && !b.getSpecialNotes().isBlank()) rows.append(row("Ghi chú", b.getSpecialNotes()));

        StringBuilder svc = new StringBuilder();
        if (services != null) {
            Map<String, Object> decor = (Map<String, Object>) services.get("decor");
            if (decor != null) svc.append("<li>Trang trí: ").append(escapeHtml(strOr(decor.get("themeName"), "Thiết kế riêng"))).append("</li>");
            Map<String, Object> cake = (Map<String, Object>) services.get("cake");
            if (cake != null) svc.append("<li>Bánh: ").append(escapeHtml(strOr(cake.get("cakeName"), "Bánh kỷ niệm"))).append("</li>");
            Map<String, Object> gift = (Map<String, Object>) services.get("gift");
            if (gift != null) svc.append("<li>Hoa / Quà: ").append(escapeHtml(strOr(gift.get("giftName"), "Quà tặng"))).append("</li>");
            Map<String, Object> menu = (Map<String, Object>) services.get("menu");
            if (menu != null) {
                Object combo = menu.get("comboName");
                svc.append("<li>Thực đơn: ").append(escapeHtml(combo != null ? String.valueOf(combo) : "Món gọi trước")).append("</li>");
            }
            // Chi tiet tung mon: so luong x ten mon = thanh tien
            Object linesObj = services.get("menuLines");
            if (linesObj instanceof java.util.List<?> lines && !lines.isEmpty()) {
                if (menu == null) svc.append("<li>Thực đơn:</li>");
                svc.append("<ul style=\"margin:4px 0 6px 0;\">");
                for (Object o : lines) {
                    if (!(o instanceof Map<?, ?> line)) continue;
                    Object total = line.get("lineTotal");
                    svc.append("<li>").append(escapeHtml(String.valueOf(line.get("quantity")))).append(" × ")
                            .append(escapeHtml(String.valueOf(line.get("itemName"))));
                    if (Boolean.TRUE.equals(line.get("inCombo"))) {
                        svc.append(" (trong combo");
                        if (total instanceof java.math.BigDecimal bd && bd.signum() > 0) {
                            svc.append(", phụ thu đổi món ").append(nf.format(bd)).append(" đ");
                        }
                        svc.append(")");
                    }
                    else if (total instanceof java.math.BigDecimal bd) svc.append(" — ").append(nf.format(bd)).append(" đ");
                    svc.append("</li>");
                }
                svc.append("</ul>");
            }
            Map<String, Object> surprise = (Map<String, Object>) services.get("surprise");
            if (surprise != null) {
                Object title = surprise.get("scriptTitle");
                svc.append("<li>Kịch bản bất ngờ: ").append(escapeHtml(title != null ? String.valueOf(title) : "Theo yêu cầu")).append("</li>");
            }
        }
        if (svc.length() == 0) svc.append("<li>Không chọn dịch vụ đi kèm</li>");

        StringBuilder money = new StringBuilder();
        if (bill != null) {
            money.append(row("Tổng tiền", nf.format(bill.getTotalAmount()) + " đ"));
            if (bill.getDiscountAmount() != null && bill.getDiscountAmount().signum() > 0) {
                money.append(row("Giảm giá", "-" + nf.format(bill.getDiscountAmount()) + " đ"));
            }
            money.append(row("Tiền cọc", nf.format(bill.getDepositAmount()) + " đ"));
            money.append(row("Đã thanh toán", nf.format(b.getTotalPaid()) + " đ"));
            money.append(row("Còn lại", nf.format(bill.getRemainingAmount()) + " đ"));
        }

        String html = "<div style=\"font-family:Arial,sans-serif;max-width:600px;margin:0 auto;padding:24px;border:1px solid #e8ddd6;border-radius:12px;\">"
                + "<h2 style=\"color:#7B1E3B;margin-top:0;\">Đặt bàn thành công</h2>"
                + "<p>Xin chào <strong>" + escapeHtml(b.getBookerName()) + "</strong>, L'Amour Dining đã giữ bàn cho bạn với thông tin sau:</p>"
                + "<table style=\"width:100%;border-collapse:collapse;font-size:14px;\">" + rows + "</table>"
                + "<h3 style=\"color:#7B1E3B;margin-bottom:6px;\">Dịch vụ đã chọn</h3><ul style=\"margin-top:0;\">" + svc + "</ul>"
                + "<h3 style=\"color:#7B1E3B;margin-bottom:6px;\">Chi phí</h3>"
                + "<table style=\"width:100%;border-collapse:collapse;font-size:14px;\">" + money + "</table>"
                + (depositPaymentLink != null && bill != null && bill.getDepositAmount() != null && bill.getDepositAmount().signum() > 0
                    ? "<div style=\"margin-top:16px;padding:14px;border-radius:10px;background:#FFF6E5;border:1px solid #F0D9A8;\">"
                      + "<strong>Vui lòng chuyển khoản tiền cọc " + nf.format(bill.getDepositAmount()) + " đ trong 10 phút</strong>"
                      + " để giữ bàn, quá hạn đơn sẽ tự hủy.<br>"
                      + "<a href=\"" + escapeHtml(depositPaymentLink) + "\" style=\"display:inline-block;margin-top:10px;padding:10px 18px;"
                      + "background:#7B1E3B;color:#fff;border-radius:8px;text-decoration:none;font-weight:700;\">Thanh toán tiền cọc</a></div>"
                    : "")
                + "<p style=\"color:#665B60;font-size:13px;margin-top:18px;\">Vui lòng đọc số điện thoại hoặc mã đơn tại quầy khi đến để check-in.</p>"
                + "</div>";
        try {
            return sendAsync(host, port, security, user, pass, fromEmail, fromName,
                    b.getCustomerEmail().trim(), "[L'Amour Dining] Xác nhận đặt bàn " + b.getBookingCode(), html);
        } catch (Exception ex) {
            LOGGER.warn("Could not send booking email to {}: {}", b.getCustomerEmail(), ex.getMessage());
            return false;
        }
    }

    /** Email bao huy don dat ban cho khach (ly do, ai huy, so tien hoan / phi huy). Loi SMTP tra false. */
    public boolean sendBookingCancellationEmail(com.romanticdining.entity.Booking b, String reason, String cancelledBy,
                                                java.math.BigDecimal paid, java.math.BigDecimal refund, java.math.BigDecimal fee) {
        if (b == null || b.getCustomerEmail() == null || b.getCustomerEmail().isBlank()
                || b.getCustomerEmail().endsWith("@guest.lamour.local")) {
            if (b != null) {
                recordDelivery("(khách không có email)", "Email đơn " + b.getBookingCode(), false,
                        "Bỏ qua: đơn tại quầy / vãng lai không nhập email khách nên không có địa chỉ để gửi.");
            }
            return false;
        }
        String host = AppConfig.getMail("mail.smtp.host", "MAIL_SMTP_HOST", "");
        int port = AppConfig.getMailInt("mail.smtp.port", "MAIL_SMTP_PORT", 587);
        String security = AppConfig.getMail("mail.smtp.security", "MAIL_SMTP_SECURITY", "STARTTLS");
        String user = AppConfig.getMail("mail.smtp.username", "MAIL_SMTP_USER", "");
        String pass = AppConfig.getMail("mail.smtp.password", "MAIL_SMTP_PASSWORD", "").replaceAll("\\s+", "");
        String fromEmail = AppConfig.getMail("mail.from", "MAIL_FROM", user);
        String fromName = AppConfig.getMail("mail.from.name", "MAIL_FROM_NAME", "L'Amour Dining");
        if (host.isBlank() || user.isBlank() || pass.isBlank()) {
            recordDelivery(null, "(email chưa gửi)", false, "Chưa cấu hình SMTP (máy chủ / tài khoản / mật khẩu ứng dụng) nên không gửi được.");
            LOGGER.warn("Chua cau hinh SMTP, khong gui duoc email huy don {}", b.getBookingCode());
            return false;
        }
        NumberFormat nf = NumberFormat.getInstance(new Locale("vi", "VN"));
        DateTimeFormatter dateFmt = DateTimeFormatter.ofPattern("dd/MM/yyyy");
        StringBuilder rows = new StringBuilder();
        rows.append(row("Mã đơn", b.getBookingCode()));
        rows.append(row("Khách hàng", b.getBookerName()));
        rows.append(row("Bàn", "Bàn " + b.getTableNumber()));
        rows.append(row("Ngày", b.getBookingDate() != null ? b.getBookingDate().format(dateFmt) : ""));
        rows.append(row("Giờ", b.getDisplayTime() != null ? b.getDisplayTime().toString() : ""));
        rows.append(row("Người hủy", cancelledBy));
        rows.append(row("Lý do", reason));
        if (paid != null && paid.signum() > 0) {
            rows.append(row("Đã thanh toán", nf.format(paid) + " đ"));
            rows.append(row("Phí hủy", nf.format(fee != null ? fee : java.math.BigDecimal.ZERO) + " đ"));
            rows.append(row("Số tiền hoàn", nf.format(refund != null ? refund : java.math.BigDecimal.ZERO) + " đ"));
        }
        String html = "<div style=\"font-family:Arial,sans-serif;max-width:600px;margin:0 auto;padding:24px;border:1px solid #e8ddd6;border-radius:12px;\">"
                + "<h2 style=\"color:#7B1E3B;margin-top:0;\">Đơn đặt bàn đã bị hủy</h2>"
                + "<p>Xin chào <strong>" + escapeHtml(b.getBookerName()) + "</strong>, đơn đặt bàn của bạn tại L'Amour Dining đã được hủy:</p>"
                + "<table style=\"width:100%;border-collapse:collapse;font-size:14px;\">" + rows + "</table>"
                + (refund != null && refund.signum() > 0
                    ? "<p style=\"margin-top:14px;\">Khoản hoàn <strong>" + nf.format(refund) + " đ</strong> sẽ được nhà hàng chuyển lại cho bạn theo chính sách hoàn cọc.</p>"
                    : "")
                + "<p style=\"color:#665B60;font-size:13px;margin-top:18px;\">Nếu bạn không yêu cầu hủy hoặc cần hỗ trợ, vui lòng liên hệ nhà hàng. Rất mong được đón tiếp bạn lần sau.</p>"
                + "</div>";
        try {
            return sendAsync(host, port, security, user, pass, fromEmail, fromName,
                    b.getCustomerEmail().trim(), "[L'Amour Dining] Hủy đơn đặt bàn " + b.getBookingCode(), html);
        } catch (Exception ex) {
            LOGGER.warn("Could not send cancellation email to {}: {}", b.getCustomerEmail(), ex.getMessage());
            return false;
        }
    }

    private static String strOr(Object v, String fallback) {
        return (v == null || String.valueOf(v).isBlank()) ? fallback : String.valueOf(v);
    }

    private static String row(String label, String value) {
        return "<tr><td style=\"padding:6px 8px;border-bottom:1px solid #f0e6e0;color:#665B60;width:38%;\">" + escapeHtml(label)
                + "</td><td style=\"padding:6px 8px;border-bottom:1px solid #f0e6e0;font-weight:600;\">" + escapeHtml(value) + "</td></tr>";
    }

    private static String escapeHtml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    // ------------------------------------------------------------------ Gui email bat dong bo
    /**
     * Email phat sinh tu thao tac tren giao dien (OTP, xac nhan / huy don, doi lich, nhac lich, cam on, voucher, tai khoan...)
     * duoc gui tren 2 luong nen (daemon) de trang web khong phai cho may chu SMTP (co the mat 5-15 giay).
     * Gia tri tra ve cua cac ham gui = da dua vao hang doi; loi SMTP ghi vao log.
     */
    private static final java.util.concurrent.ThreadPoolExecutor MAIL_POOL = new java.util.concurrent.ThreadPoolExecutor(
            2, 2, 60L, java.util.concurrent.TimeUnit.SECONDS, new java.util.concurrent.LinkedBlockingQueue<>(1000),
            new java.util.concurrent.ThreadFactory() {
                private final java.util.concurrent.atomic.AtomicInteger seq = new java.util.concurrent.atomic.AtomicInteger();
                @Override
                public Thread newThread(Runnable r) {
                    Thread t = new Thread(r, "lamour-mail-" + seq.incrementAndGet());
                    t.setDaemon(true);
                    return t;
                }
            });

    private boolean sendAsync(String host, int port, String security, String user, String pass,
                              String fromEmail, String fromName, String toEmail, String subject, String htmlBody) {
        try {
            MAIL_POOL.execute(() -> {
                try {
                    sendSmtpHtmlEmail(host, port, security, user, pass, fromEmail, fromName, toEmail, subject, htmlBody);
                    LOGGER.info("Email sent: {} -> {}", subject, toEmail);
                    recordDelivery(toEmail, subject, true, null);
                } catch (Exception ex) {
                    LOGGER.warn("Could not send email '{}' to {}: {}", subject, toEmail, ex.getMessage());
                    recordDelivery(toEmail, subject, false, ex.getMessage());
                }
            });
            return true;
        } catch (java.util.concurrent.RejectedExecutionException ex) {
            LOGGER.warn("Mail queue full / stopped, drop email '{}' to {}", subject, toEmail);
            return false;
        }
    }

    /** Chay mot viec nen (VD: doc DB roi soan email) tren luong gui mail, khong chan request. */
    public static void runInBackground(Runnable task) {
        try {
            MAIL_POOL.execute(() -> {
                try {
                    task.run();
                } catch (Exception ex) {
                    LOGGER.warn("Background mail task failed: {}", ex.getMessage());
                }
            });
        } catch (java.util.concurrent.RejectedExecutionException ex) {
            LOGGER.warn("Mail queue full / stopped, skip background mail task");
        }
    }

    /** Goi khi ung dung dung (AppContextListener): cho toi da 10 giay de gui not email trong hang doi. */
    public static void shutdownMailPool() {
        MAIL_POOL.shutdown();
        try {
            if (!MAIL_POOL.awaitTermination(10, java.util.concurrent.TimeUnit.SECONDS)) MAIL_POOL.shutdownNow();
        } catch (InterruptedException ex) {
            MAIL_POOL.shutdownNow();
            Thread.currentThread().interrupt();
        }
    }

    /**
     * Email thong bao chung theo mau L'Amour (tieu de, loi chao, bang thong tin, doan ket), gui bat dong bo.
     * Bo qua email khach tam (@guest.lamour.local) va khi chua cau hinh SMTP.
     *
     * @param rows     cac cap [nhan, gia tri] (co the null)
     * @param noteHtml doan HTML them cuoi thu (da escape san, co the null)
     */
    public boolean sendNotificationEmail(String toEmail, String fullName, String subject, String heading,
                                         String introText, List<String[]> rows, String noteHtml) {
        if (toEmail == null || toEmail.isBlank() || toEmail.endsWith("@guest.lamour.local")) return false;
        String host = AppConfig.getMail("mail.smtp.host", "MAIL_SMTP_HOST", "");
        int port = AppConfig.getMailInt("mail.smtp.port", "MAIL_SMTP_PORT", 587);
        String security = AppConfig.getMail("mail.smtp.security", "MAIL_SMTP_SECURITY", "STARTTLS");
        String user = AppConfig.getMail("mail.smtp.username", "MAIL_SMTP_USER", "");
        String pass = AppConfig.getMail("mail.smtp.password", "MAIL_SMTP_PASSWORD", "").replaceAll("\\s+", "");
        String fromEmail = AppConfig.getMail("mail.from", "MAIL_FROM", user);
        String fromName = AppConfig.getMail("mail.from.name", "MAIL_FROM_NAME", "L'Amour Dining");
        if (host.isBlank() || user.isBlank() || pass.isBlank()) {
            recordDelivery(null, "(email chưa gửi)", false, "Chưa cấu hình SMTP (máy chủ / tài khoản / mật khẩu ứng dụng) nên không gửi được.");
            LOGGER.warn("Chua cau hinh SMTP, bo qua email: {}", subject);
            return false;
        }
        StringBuilder table = new StringBuilder();
        if (rows != null && !rows.isEmpty()) {
            table.append("<table style=\"width:100%;border-collapse:collapse;font-size:14px;margin-top:8px;\">");
            for (String[] r : rows) table.append(row(r[0], r.length > 1 ? r[1] : ""));
            table.append("</table>");
        }
        String html = "<div style=\"font-family:Arial,sans-serif;max-width:600px;margin:0 auto;padding:24px;border:1px solid #e8ddd6;border-radius:12px;\">"
                + "<h2 style=\"color:#7B1E3B;margin-top:0;\">" + escapeHtml(heading) + "</h2>"
                + "<p>Xin chào <strong>" + escapeHtml(fullName != null && !fullName.isBlank() ? fullName : "Quý khách") + "</strong>,</p>"
                + (introText != null ? "<p>" + escapeHtml(introText) + "</p>" : "")
                + table
                + (noteHtml != null ? "<div style=\"margin-top:14px;\">" + noteHtml + "</div>" : "")
                + "<p style=\"color:#665B60;font-size:13px;margin-top:18px;\">Email được gửi tự động từ L'Amour Dining. Cần hỗ trợ, vui lòng liên hệ nhà hàng.</p>"
                + "</div>";
        return sendAsync(host, port, security, user, pass, fromEmail, fromName, toEmail.trim(),
                "[L'Amour Dining] " + subject, html);
    }

    /** Escape HTML cho noi dung tu tao (dung o cac service khac khi dung noteHtml). */
    public static String esc(String s) {
        return escapeHtml(s);
    }

    /** Ghi 1 dong nhat ky gui email (moi nhat o dau, giu toi da 100 dong). */
    public static void recordDelivery(String toEmail, String subject, boolean ok, String error) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("sentAt", LocalDateTime.now().format(TS_FMT));
        m.put("to", toEmail);
        m.put("subject", subject);
        m.put("success", ok);
        m.put("error", error == null ? null : (error.length() > 300 ? error.substring(0, 300) + "..." : error));
        DELIVERY_LOG.addFirst(m);
        while (DELIVERY_LOG.size() > DELIVERY_LOG_MAX) DELIVERY_LOG.pollLast();
    }

    /** Ban chu thuong rut tu HTML email (bo the, giu xuong dong theo khoi, giu duong link). */
    static String htmlToPlainText(String html) {
        if (html == null) return "";
        String t = html.replaceAll("(?is)<(style|script)[^>]*>.*?</\\1>", " ")
                .replaceAll("(?i)<br\\s*/?>", "\n")
                .replaceAll("(?i)</(p|div|tr|h[1-6]|li|table)>", "\n")
                .replaceAll("(?is)<a\\s[^>]*href=\"([^\"]+)\"[^>]*>(.*?)</a>", "$2 ($1)")
                .replaceAll("<[^>]+>", " ")
                .replace("&nbsp;", " ").replace("&lt;", "<").replace("&gt;", ">")
                .replace("&quot;", "\"").replace("&#39;", "'").replace("&amp;", "&");
        StringBuilder sb = new StringBuilder();
        for (String line : t.split("\n")) {
            String s = line.replaceAll("[ \\t\\x0B\\f\\r]+", " ").trim();
            if (!s.isEmpty()) sb.append(s).append("\r\n");
        }
        return sb.toString();
    }

    public static List<Map<String, Object>> getDeliveryLog() {
        return new ArrayList<>(DELIVERY_LOG);
    }

    public static List<Map<String, Object>> getDispatchHistory() {
        return Collections.unmodifiableList(new ArrayList<>(DISPATCH_HISTORY));
    }

    /**
     * Full RFC 5321 + RFC 3207 (STARTTLS) + SMTPS (SSL) client using Java 17 stdlib SSLSocketFactory.
     */
    private void sendSmtpHtmlEmail(String host, int port, String security,
                                   String user, String pass,
                                   String fromEmail, String fromName,
                                   String toEmail, String subject, String htmlBody) throws IOException {
        Socket socket = null;
        try {
            if ("SSL".equalsIgnoreCase(security) || "SMTPS".equalsIgnoreCase(security) || port == 465) {
                SSLSocketFactory sslFactory = (SSLSocketFactory) SSLSocketFactory.getDefault();
                SSLSocket sslSock = (SSLSocket) sslFactory.createSocket();
                sslSock.connect(new InetSocketAddress(host, port), 15000);
                sslSock.setSoTimeout(15000);
                sslSock.startHandshake();
                socket = sslSock;
            } else {
                socket = new Socket();
                socket.connect(new InetSocketAddress(host, port), 15000);
                socket.setSoTimeout(15000);
            }

            BufferedReader in = new BufferedReader(new InputStreamReader(socket.getInputStream(), StandardCharsets.UTF_8));
            BufferedWriter out = new BufferedWriter(new OutputStreamWriter(socket.getOutputStream(), StandardCharsets.UTF_8));

            expectSmtpCode(in, "220");
            sendSmtpCmd(out, in, "EHLO lamourdining.local", "250");

            // Upgrade to TLS via STARTTLS when using port 587 / STARTTLS mode
            if ("STARTTLS".equalsIgnoreCase(security) && !(socket instanceof SSLSocket)) {
                sendSmtpCmd(out, in, "STARTTLS", "220");
                SSLSocketFactory sslFactory = (SSLSocketFactory) SSLSocketFactory.getDefault();
                SSLSocket tlsSock = (SSLSocket) sslFactory.createSocket(socket, host, port, true);
                tlsSock.setSoTimeout(15000);
                tlsSock.startHandshake();
                socket = tlsSock;
                in = new BufferedReader(new InputStreamReader(socket.getInputStream(), StandardCharsets.UTF_8));
                out = new BufferedWriter(new OutputStreamWriter(socket.getOutputStream(), StandardCharsets.UTF_8));
                sendSmtpCmd(out, in, "EHLO lamourdining.local", "250");
            }

            if (user != null && !user.isBlank()) {
                sendSmtpCmd(out, in, "AUTH LOGIN", "334");
                sendSmtpCmd(out, in, Base64.getEncoder().encodeToString(user.getBytes(StandardCharsets.UTF_8)), "334");
                sendSmtpCmd(out, in, Base64.getEncoder().encodeToString(pass.getBytes(StandardCharsets.UTF_8)), "235");
            }

            sendSmtpCmd(out, in, "MAIL FROM:<" + fromEmail + ">", "250");
            sendSmtpCmd(out, in, "RCPT TO:<" + toEmail + ">", "250");
            sendSmtpCmd(out, in, "DATA", "354");

            String encodedSubject = "=?UTF-8?B?" + Base64.getEncoder().encodeToString(subject.getBytes(StandardCharsets.UTF_8)) + "?=";
            String encodedFromName = "=?UTF-8?B?" + Base64.getEncoder().encodeToString(fromName.getBytes(StandardCharsets.UTF_8)) + "?=";
            String dateHeader = DateTimeFormatter.RFC_1123_DATE_TIME.format(ZonedDateTime.now());
            String msgId = "<" + UUID.randomUUID() + "@lamourdining.local>";
            String base64Body = Base64.getMimeEncoder(76, "\r\n".getBytes(StandardCharsets.US_ASCII))
                    .encodeToString(htmlBody.getBytes(StandardCharsets.UTF_8));

            out.write("Date: " + dateHeader + "\r\n");
            out.write("Message-ID: " + msgId + "\r\n");
            out.write("From: " + encodedFromName + " <" + fromEmail + ">\r\n");
            out.write("To: <" + toEmail + ">\r\n");
            out.write("Subject: " + encodedSubject + "\r\n");
            out.write("MIME-Version: 1.0\r\n");
            // Gui kem ban chu thuong (multipart/alternative): email chi co HTML de bi Gmail xep vao Spam hon
            String boundary = "=_lamour_" + UUID.randomUUID().toString().replace("-", "");
            String base64Text = Base64.getMimeEncoder(76, "\r\n".getBytes(StandardCharsets.US_ASCII))
                    .encodeToString(htmlToPlainText(htmlBody).getBytes(StandardCharsets.UTF_8));
            out.write("Content-Type: multipart/alternative; boundary=\"" + boundary + "\"\r\n");
            out.write("\r\n");
            out.write("--" + boundary + "\r\n");
            out.write("Content-Type: text/plain; charset=UTF-8\r\n");
            out.write("Content-Transfer-Encoding: base64\r\n\r\n");
            out.write(base64Text);
            out.write("\r\n--" + boundary + "\r\n");
            out.write("Content-Type: text/html; charset=UTF-8\r\n");
            out.write("Content-Transfer-Encoding: base64\r\n\r\n");
            out.write(base64Body);
            out.write("\r\n--" + boundary + "--\r\n");
            out.write("\r\n.\r\n");
            out.flush();
            expectSmtpCode(in, "250");

            try {
                sendSmtpCmd(out, in, "QUIT", "221");
            } catch (IOException ignored) {
                // Server already accepted the message (250 OK)
            }
        } finally {
            if (socket != null) {
                try { socket.close(); } catch (IOException ignored) {}
            }
        }
    }

    private String buildHtmlReportBody(String dateLabel,
                                       String triggerSource,
                                       Map<String, Object> kpis,
                                       List<DailyRestaurantAnalytics> recentDaily,
                                       List<Map<String, Object>> topCombos,
                                       List<Map<String, Object>> topExtras) {
        NumberFormat nf = NumberFormat.getIntegerInstance(Locale.US);
        BigDecimal gross = (BigDecimal) kpis.getOrDefault("grossBookedRevenue", BigDecimal.ZERO);
        BigDecimal collected = (BigDecimal) kpis.getOrDefault("collectedRevenue", BigDecimal.ZERO);
        BigDecimal avgSpend = (BigDecimal) kpis.getOrDefault("avgSpendingPerCouple", BigDecimal.ZERO);

        StringBuilder sb = new StringBuilder();
        sb.append("<!DOCTYPE html><html lang=\"vi\"><head><meta charset=\"UTF-8\"></head>");
        sb.append("<body style=\"margin:0;padding:20px;background:#FAF6F7;font-family:'Segoe UI',Arial,sans-serif;color:#261C20;\">");
        sb.append("<div style=\"max-width:720px;margin:0 auto;background:#FFFFFF;border-radius:14px;overflow:hidden;border:1px solid #E8DCE0;\">");

        // Header
        sb.append("<div style=\"background:#7B1E3B;color:#FFFFFF;padding:24px 28px;\">");
        sb.append("<div style=\"font-size:12px;letter-spacing:1.2px;color:#F3D9B1;text-transform:uppercase;\">L'AMOUR DINING · AUTOMATED BI DIGEST (R280)</div>");
        sb.append("<h1 style=\"margin:6px 0 4px 0;font-size:22px;\">Báo cáo Doanh thu &amp; Xu hướng Định kỳ</h1>");
        sb.append("<div style=\"font-size:13px;color:#F8E7EC;\">Ngày tổng hợp: ").append(escHtml(dateLabel))
                .append(" · Nguồn kích hoạt: ").append(escHtml(triggerSource)).append("</div>");
        sb.append("</div>");

        // KPI Grid
        sb.append("<div style=\"padding:22px 28px;\">");
        sb.append("<table width=\"100%\" cellpadding=\"8\" cellspacing=\"0\" style=\"border-collapse:separate;border-spacing:8px;\"><tr>");
        sb.append(kpiCell("Tổng doanh thu đặt bàn", nf.format(gross) + " đ", "#7B1E3B"));
        sb.append(kpiCell("Đã thực thu", nf.format(collected) + " đ", "#1E7E4C"));
        sb.append("</tr><tr>");
        sb.append(kpiCell("Tổng đơn / Tỷ lệ hủy",
                kpis.getOrDefault("totalBookings", 0) + " đơn · " + kpis.getOrDefault("cancellationRate", 0) + "% hủy", "#B92B38"));
        sb.append(kpiCell("Chi tiêu TB/Cặp &amp; Đánh giá",
                nf.format(avgSpend) + " đ · " + kpis.getOrDefault("avgRating", 0) + "/5 ★", "#8A6228"));
        sb.append("</tr></table>");

        // Daily Revenue Table
        sb.append("<h3 style=\"color:#7B1E3B;border-bottom:2px solid #C8A26A;padding-bottom:6px;margin:20px 0 10px 0;\">1. Doanh thu gần nhất theo Ngày &amp; Nhà hàng</h3>");
        sb.append("<table width=\"100%\" cellpadding=\"7\" cellspacing=\"0\" style=\"border-collapse:collapse;font-size:13px;\">");
        sb.append("<thead><tr style=\"background:#3A222B;color:#FFFFFF;text-align:left;\">");
        sb.append("<th>Ngày</th><th>Nhà hàng</th><th>Đơn (T/HT/H)</th><th style=\"text-align:right;\">DT Combo</th><th style=\"text-align:right;\">Tổng DT</th>");
        sb.append("</tr></thead><tbody>");
        int count = 0;
        for (DailyRestaurantAnalytics d : recentDaily) {
            if (count++ >= 8) break;
            String bg = (count % 2 == 0) ? "#FAF7F8" : "#FFFFFF";
            sb.append("<tr style=\"background:").append(bg).append(";border-bottom:1px solid #EFE5E8;\">");
            sb.append("<td>").append(d.getStatDate()).append("</td>");
            sb.append("<td><strong>").append(escHtml(d.getRestaurantName())).append("</strong></td>");
            sb.append("<td>").append(d.getTotalBookings()).append("/").append(d.getCompletedBookings()).append("/").append(d.getCancelledBookings()).append("</td>");
            sb.append("<td style=\"text-align:right;\">").append(nf.format(d.getTotalComboRevenue())).append(" đ</td>");
            sb.append("<td style=\"text-align:right;font-weight:700;color:#7B1E3B;\">").append(nf.format(d.getTotalGrossRevenue())).append(" đ</td>");
            sb.append("</tr>");
        }
        if (count == 0) {
            sb.append("<tr><td colspan=\"5\" style=\"text-align:center;color:#777;padding:12px;\">Chưa có dòng thống kê ngày trong 30 ngày qua.</td></tr>");
        }
        sb.append("</tbody></table>");

        // Top Combos & Extra Items
        sb.append("<h3 style=\"color:#7B1E3B;border-bottom:2px solid #C8A26A;padding-bottom:6px;margin:22px 0 10px 0;\">2. Top Combo bán chạy &amp; Món gọi thêm</h3>");
        sb.append("<table width=\"100%\" cellpadding=\"7\" cellspacing=\"0\" style=\"border-collapse:collapse;font-size:13px;\">");
        sb.append("<thead><tr style=\"background:#3A222B;color:#FFFFFF;text-align:left;\">");
        sb.append("<th>Combo Cặp đôi</th><th>Nhà hàng</th><th>Lượt đặt</th><th style=\"text-align:right;\">Doanh thu</th>");
        sb.append("</tr></thead><tbody>");
        for (Map<String, Object> c : topCombos) {
            sb.append("<tr style=\"border-bottom:1px solid #EFE5E8;\">");
            sb.append("<td><strong>").append(escHtml(String.valueOf(c.get("comboName")))).append("</strong></td>");
            sb.append("<td>").append(escHtml(String.valueOf(c.get("restaurantName")))).append("</td>");
            sb.append("<td>").append(c.get("usageCount")).append(" lượt</td>");
            sb.append("<td style=\"text-align:right;font-weight:600;\">").append(nf.format(c.get("revenue"))).append(" đ</td>");
            sb.append("</tr>");
        }
        sb.append("</tbody></table>");

        if (!topExtras.isEmpty()) {
            sb.append("<p style=\"font-size:12.5px;margin-top:12px;color:#4B3E43;\"><strong>Món gọi thêm phổ biến:</strong> ");
            for (int i = 0; i < topExtras.size(); i++) {
                Map<String, Object> ex = topExtras.get(i);
                if (i > 0) sb.append(" · ");
                sb.append(escHtml(String.valueOf(ex.get("itemName")))).append(" (").append(ex.get("extraQuantity")).append(" phần)");
            }
            sb.append("</p>");
        }

        sb.append("<div style=\"margin-top:24px;padding-top:14px;border-top:1px solid #EFE5E8;font-size:12px;color:#7B6C71;\">");
        sb.append("Email được gửi tự động từ hệ thống <strong>L'Amour Dining Management Portal</strong> (Job R280).<br>");
        sb.append("Thời điểm gửi: ").append(LocalDateTime.now().format(TS_FMT));
        sb.append("</div></div></div></body></html>");
        return sb.toString();
    }

    private String kpiCell(String label, String value, String color) {
        return "<td width=\"50%\" style=\"background:#FAF7F8;border:1px solid #EDE2E6;border-radius:10px;padding:12px 14px;\">"
                + "<div style=\"font-size:11px;color:#6E5F65;text-transform:uppercase;\">" + label + "</div>"
                + "<div style=\"font-size:17px;font-weight:700;color:" + color + ";margin-top:4px;\">" + value + "</div>"
                + "</td>";
    }

    private void addCommaEmails(Set<String> set, String raw) {
        for (String part : raw.split("[,;\\s]+")) {
            String em = part.trim();
            if (em.contains("@") && em.contains(".")) set.add(em);
        }
    }

    private String humanizeSmtpError(String raw) {
        if (raw == null) return "Lỗi kết nối SMTP không xác định.";
        if (raw.contains("535") || raw.contains("534")) {
            return "Xác thực SMTP bị từ chối (535). Với Gmail hãy bật xác minh 2 bước và dùng App Password 16 ký tự (không dùng mật khẩu Gmail thường).";
        }
        if (raw.contains("530")) {
            return "Máy chủ yêu cầu bảo mật STARTTLS/SSL (530). Hãy chọn Security = STARTTLS (cổng 587) hoặc SSL (cổng 465).";
        }
        if (raw.contains("timed out") || raw.contains("Connection refused")) {
            return "Không kết nối được tới máy chủ SMTP (" + raw + "). Kiểm tra Host/Port hoặc tường lửa mạng.";
        }
        return raw;
    }

    private String escHtml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    private void sendSmtpCmd(BufferedWriter out, BufferedReader in, String cmd, String expectedPrefix) throws IOException {
        out.write(cmd + "\r\n");
        out.flush();
        expectSmtpCode(in, expectedPrefix);
    }

    private void expectSmtpCode(BufferedReader in, String prefix) throws IOException {
        String line;
        String last = null;
        while ((line = in.readLine()) != null) {
            last = line;
            if (line.length() < 4 || line.charAt(3) != '-') break;
        }
        if (last == null || !last.startsWith(prefix)) {
            throw new IOException("SMTP response error (expected " + prefix + "): " + last);
        }
    }
}
