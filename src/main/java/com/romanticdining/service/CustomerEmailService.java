package com.romanticdining.service;

import com.romanticdining.config.DBContext;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.PaymentRefundDAO;
import com.romanticdining.dao.SystemParameterDAO;
import com.romanticdining.dao.UserDAO;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingBillSummary;
import com.romanticdining.entity.BookingPayment;
import com.romanticdining.entity.User;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.text.NumberFormat;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/**
 * Email thong bao cho khach phat sinh tu nghiep vu (tat ca gui bat dong bo qua ScheduledReportEmailService, khong bao gio nem loi):
 *  (a) doi ban / doi gio  (b) hoan tien da xu ly  (c) nhac lich truoc gio hen  (d) cam on + tom tat hoa don khi hoan tat
 *  (e) voucher rieng / boi thuong  (f) doi mat khau, khoa / mo khoa tai khoan.
 */
public final class CustomerEmailService {

    private static final Logger LOGGER = LoggerFactory.getLogger(CustomerEmailService.class);
    private static final DateTimeFormatter DMY = DateTimeFormatter.ofPattern("dd/MM/yyyy");
    private static final DateTimeFormatter DMY_HM = DateTimeFormatter.ofPattern("HH:mm dd/MM/yyyy");

    private CustomerEmailService() { }

    private static ScheduledReportEmailService mail() { return new ScheduledReportEmailService(); }

    private static String vnd(BigDecimal v) {
        return NumberFormat.getInstance(new Locale("vi", "VN")).format(v == null ? BigDecimal.ZERO : v) + " đ";
    }

    private static String date(LocalDate d) { return d != null ? d.format(DMY) : ""; }

    private static String time(LocalTime t) { return t != null ? t.toString().substring(0, 5) : ""; }

    private static boolean realEmail(String e) { return e != null && !e.isBlank() && !e.endsWith("@guest.lamour.local"); }

    // ------------------------------------------------------------------ (a) doi ban / doi gio
    /** Goi sau khi doi lich thanh cong; {@code before} la don truoc khi doi. */
    public static void bookingRescheduled(Booking before, int bookingId, String changedBy) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                Booking after = new BookingDAO().findBookingById(bookingId);
                if (after == null || !realEmail(after.getCustomerEmail())) return;
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Mã đơn", after.getBookingCode()});
                if (before != null) {
                    rows.add(new String[]{"Lịch cũ", time(before.getDisplayTime()) + " · " + date(before.getBookingDate())
                            + " · Bàn " + before.getTableNumber() + " · " + before.getGuestCount() + " khách"});
                }
                rows.add(new String[]{"Lịch mới", time(after.getDisplayTime()) + " · " + date(after.getBookingDate())
                        + " · Bàn " + after.getTableNumber() + " · " + after.getGuestCount() + " khách"});
                if (after.getAreaName() != null) rows.add(new String[]{"Khu vực", after.getAreaName()});
                rows.add(new String[]{"Người thay đổi", changedBy});
                rows.add(new String[]{"Còn phải thanh toán", vnd(after.getRemainingAmount())});
                mail().sendNotificationEmail(after.getCustomerEmail(), after.getBookerName(),
                        "Đã đổi lịch / bàn cho đơn " + after.getBookingCode(), "Lịch hẹn của bạn đã được cập nhật",
                        "Đơn đặt bàn của bạn vừa được đổi lịch hoặc đổi bàn. Thông tin mới như sau:", rows,
                        "<p>Hóa đơn đã được tính lại theo bàn / khung giờ mới. Nếu bạn không yêu cầu thay đổi này, vui lòng liên hệ nhà hàng.</p>");
            } catch (Exception ex) {
                LOGGER.warn("Reschedule email failed for booking {}: {}", bookingId, ex.getMessage());
            }
        });
    }

    // ------------------------------------------------------------------ (b) hoan tien da xu ly
    /** Phieu hoan coc vua duoc Quan ly xac nhan da chuyen (PROCESSED) hoac tu choi (REJECTED). */
    public static void refundProcessed(int refundId, String status) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                Integer bookingId = null;
                BigDecimal amount = BigDecimal.ZERO;
                String reason = null;
                try (Connection conn = DBContext.getConnection();
                     PreparedStatement ps = conn.prepareStatement(
                             "SELECT * FROM [booking_refunds] WHERE [refund_id] = ?")) {
                    ps.setInt(1, refundId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            bookingId = rs.getInt("booking_id");
                            amount = rs.getBigDecimal("refund_amount");
                            try { reason = rs.getNString("cancellation_reason"); } catch (Exception ignored) { /* cot co the khac ten */ }
                        }
                    }
                }
                if (bookingId == null) return;
                Booking b = new BookingDAO().findBookingById(bookingId);
                if (b == null || !realEmail(b.getCustomerEmail())) return;
                boolean done = "PROCESSED".equalsIgnoreCase(status);
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Mã đơn", b.getBookingCode()});
                rows.add(new String[]{"Ngày hẹn", time(b.getDisplayTime()) + " · " + date(b.getBookingDate())});
                rows.add(new String[]{"Số tiền hoàn", vnd(amount)});
                rows.add(new String[]{"Trạng thái", done ? "Đã chuyển hoàn" : "Không được duyệt"});
                if (reason != null && !reason.isBlank()) rows.add(new String[]{"Lý do hủy", reason});
                mail().sendNotificationEmail(b.getCustomerEmail(), b.getBookerName(),
                        (done ? "Đã hoàn tiền cho đơn " : "Phiếu hoàn tiền đơn ") + b.getBookingCode() + (done ? "" : " không được duyệt"),
                        done ? "Nhà hàng đã hoàn tiền cho bạn" : "Yêu cầu hoàn tiền chưa được duyệt",
                        done ? "Khoản hoàn cho đơn đặt bàn đã hủy của bạn đã được nhà hàng chuyển lại:"
                                : "Phiếu hoàn tiền cho đơn đặt bàn của bạn không được duyệt. Vui lòng liên hệ nhà hàng nếu cần hỗ trợ.",
                        rows, done ? "<p>Tùy ngân hàng, tiền có thể về tài khoản sau 1–3 ngày làm việc.</p>" : null);
            } catch (Exception ex) {
                LOGGER.warn("Refund email failed for refund {}: {}", refundId, ex.getMessage());
            }
        });
    }

    // ------------------------------------------------------------------ (c) nhac lich truoc gio hen
    /** Phut nhac truoc gio hen (Admin > Tham so: remind_before_minutes, 0 = tat). */
    public static int remindBeforeMinutes() {
        return Math.max(0, Math.min(1440, SystemParameterDAO.getInt("remind_before_minutes", 60)));
    }

    /**
     * Job 10 phut / lan: don da xac nhan, gio hen trong [bay gio, bay gio + remind_before_minutes], chua nhac
     * -> danh dau reminder_sent_at (nguyen tu, khong gui trung) roi gui email nhac lich. Tra ve so don da nhac.
     */
    public static int sendDueReminders() {
        int minutes = remindBeforeMinutes();
        if (minutes <= 0) return 0;
        List<Integer> due = new ArrayList<>();
        String sql = """
                UPDATE b SET b.[reminder_sent_at] = SYSDATETIME()
                OUTPUT INSERTED.[booking_id]
                FROM [bookings] b
                LEFT JOIN [time_slots] ts ON ts.[slot_id] = b.[slot_id]
                INNER JOIN [users] u ON u.[user_id] = b.[user_id]
                WHERE b.[booking_status] = 'CONFIRMED' AND b.[reminder_sent_at] IS NULL
                  AND b.[booking_date] BETWEEN CAST(GETDATE() AS DATE) AND DATEADD(DAY, 1, CAST(GETDATE() AS DATE))
                  AND COALESCE(b.[start_time], ts.[start_time]) IS NOT NULL
                  AND u.[email] NOT LIKE '%@guest.lamour.local'
                  AND ISNULL(b.[created_at], '1900-01-01') < DATEADD(MINUTE, -15, SYSDATETIME())
                  AND DATEADD(SECOND, DATEDIFF(SECOND, 0, CAST(COALESCE(b.[start_time], ts.[start_time]) AS DATETIME)),
                              CAST(b.[booking_date] AS DATETIME2))
                      BETWEEN SYSDATETIME() AND DATEADD(MINUTE, ?, SYSDATETIME())
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, minutes);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) due.add(rs.getInt(1));
            }
        } catch (Exception ex) {
            LOGGER.warn("Reminder scan failed: {}", ex.getMessage());
            return 0;
        }
        for (Integer id : due) {
            try {
                Booking b = new BookingDAO().findBookingById(id);
                if (b == null || !realEmail(b.getCustomerEmail())) continue;
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Mã đơn", b.getBookingCode()});
                rows.add(new String[]{"Giờ hẹn", time(b.getDisplayTime()) + " · " + date(b.getBookingDate())});
                rows.add(new String[]{"Nhà hàng", b.getRestaurantName()});
                rows.add(new String[]{"Bàn", "Bàn " + b.getTableNumber() + (b.getAreaName() != null ? " · " + b.getAreaName() : "")});
                rows.add(new String[]{"Số khách", String.valueOf(b.getGuestCount())});
                if (b.getRemainingAmount() != null && b.getRemainingAmount().signum() > 0) {
                    rows.add(new String[]{"Còn thanh toán tại quán", vnd(b.getRemainingAmount())});
                }
                mail().sendNotificationEmail(b.getCustomerEmail(), b.getBookerName(),
                        "Nhắc lịch hẹn " + time(b.getDisplayTime()) + " - đơn " + b.getBookingCode(),
                        "Sắp đến giờ hẹn của bạn",
                        "L'Amour Dining nhắc bạn lịch hẹn sắp tới. Bàn của bạn đang được chuẩn bị:", rows,
                        "<p>Vui lòng đến đúng giờ; nhà hàng giữ bàn trong thời gian quy định. Cần đổi lịch, bạn có thể thao tác trong mục <strong>Đơn đặt bàn của tôi</strong>.</p>");
            } catch (Exception ex) {
                LOGGER.warn("Reminder email failed for booking {}: {}", id, ex.getMessage());
            }
        }
        return due.size();
    }

    // ------------------------------------------------------------------ (d) cam on khi hoan tat
    public static void thankYou(int bookingId) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                com.romanticdining.service.BookingService bs = new com.romanticdining.service.BookingService();
                com.romanticdining.service.BookingService.BookingDetailBundle bundle = bs.getBookingDetail(bookingId, null);
                Booking b = bundle.booking();
                if (b == null || !realEmail(b.getCustomerEmail())) return;
                BigDecimal cash = BigDecimal.ZERO, transfer = BigDecimal.ZERO;
                if (bundle.payments() != null) {
                    for (BookingPayment p : bundle.payments()) {
                        if (p.getAmount() == null || !"PAID".equalsIgnoreCase(p.getPaymentStatus())) continue;
                        if ("CASH".equalsIgnoreCase(p.getPaymentMethod())) cash = cash.add(p.getAmount());
                        else transfer = transfer.add(p.getAmount());
                    }
                }
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Mã đơn", b.getBookingCode()});
                rows.add(new String[]{"Buổi hẹn", time(b.getDisplayTime()) + " · " + date(b.getBookingDate()) + " · Bàn " + b.getTableNumber()
                        + (b.getRestaurantName() != null ? " · " + b.getRestaurantName() : "")});
                rows.add(new String[]{"Hình thức thanh toán", cash.signum() > 0 && transfer.signum() > 0
                        ? "Tiền mặt " + vnd(cash) + " + chuyển khoản " + vnd(transfer)
                        : (cash.signum() > 0 ? "Tiền mặt" : "Chuyển khoản")});

                // Nut danh gia: khach dat tai quay / khong co tai khoan van danh gia duoc (xac minh ma don + SDT)
                StringBuilder note = new StringBuilder();
                String base = com.romanticdining.config.AppConfig.getPublicBaseUrl();
                note.append(EmailLayout.sectionTitle("Hai bạn thấy buổi hẹn thế nào?"));
                if (base != null) {
                    String link = base + "/review?code=" + b.getBookingCode();
                    note.append(EmailLayout.para("Chỉ mất 1 phút: chấm sao 5 tiêu chí và để lại vài dòng cảm nhận. "
                            + "<strong>Không cần tài khoản</strong>, chỉ cần nhập số điện thoại đã dùng khi đặt bàn để xác minh."));
                    note.append(EmailLayout.button(link, "★ Đánh giá bữa ăn"));
                    note.append(EmailLayout.smallNote("Nếu nút không mở được, sao chép đường dẫn: " + EmailLayout.esc(link)));
                } else {
                    note.append(EmailLayout.para("Vào trang <strong>Đánh giá bữa ăn</strong> trên website L'Amour, nhập mã đơn <strong>"
                            + EmailLayout.esc(b.getBookingCode()) + "</strong> và số điện thoại đã dùng khi đặt bàn."));
                }
                // Hoa don day du (tung hang muc, tung mon, lich su thanh toan)
                note.append(EmailLayout.invoice(b, bundle.bill(), bs.buildEmailServices(bookingId, bundle)));
                note.append(EmailLayout.para("<br>Hẹn gặp lại hai bạn ở những dịp đặc biệt tiếp theo!"));
                mail().sendNotificationEmail(b.getCustomerEmail(), b.getBookerName(),
                        "Cảm ơn bạn đã dùng bữa - đơn " + b.getBookingCode(), "Cảm ơn hai bạn đã đến L'Amour",
                        "Hy vọng hai bạn đã có một buổi hẹn thật đáng nhớ. Hóa đơn cuối của bạn ở bên dưới.", rows, note.toString());
            } catch (Exception ex) {
                LOGGER.warn("Thank-you email failed for booking {}: {}", bookingId, ex.getMessage());
            }
        });
    }

    // ------------------------------------------------------------------ (e) voucher rieng / boi thuong
    /** Voucher rieng (boi thuong khieu nai) vua duoc cap cho khach. */
    public static void voucherGranted(int userId, String code, BigDecimal value, String reasonNote) {
        voucherGranted(userId, code, value, reasonNote, false);
    }

    /** decorOnly: voucher "Mien phi trang tri lan sau" - chi tru vao tien trang tri cua don sau. */
    public static void voucherGranted(int userId, String code, BigDecimal value, String reasonNote, boolean decorOnly) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                User u = new UserDAO().findById(userId);
                if (u == null || !realEmail(u.getEmail())) return;
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Mã voucher", code});
                rows.add(new String[]{"Giá trị", vnd(value)});
                rows.add(new String[]{"Hạn dùng", "90 ngày kể từ hôm nay"});
                rows.add(new String[]{"Điều kiện", decorOnly
                        ? "Miễn phí trang trí: chỉ trừ vào tiền chủ đề / trang trí của đơn tiếp theo (tối đa " + vnd(value) + "), không trừ tiền bàn, món, bánh, quà"
                        : "Voucher riêng của bạn, dùng 1 lần cho đơn đặt bàn tiếp theo"});
                if (reasonNote != null && !reasonNote.isBlank()) rows.add(new String[]{"Ghi chú", reasonNote});
                mail().sendNotificationEmail(u.getEmail(), u.getFullName(), "Bạn nhận được voucher " + code,
                        "Voucher dành riêng cho bạn",
                        "L'Amour Dining gửi tặng bạn một voucher riêng (đền bù / tri ân). Nhập mã khi đặt bàn hoặc khi thanh toán:", rows,
                        "<p>Voucher cũng hiển thị trong mục <strong>Phiếu giảm giá của tôi</strong> trên website.</p>");
            } catch (Exception ex) {
                LOGGER.warn("Voucher email failed for user {}: {}", userId, ex.getMessage());
            }
        });
    }

    /** Nha hang vua phan hoi danh gia cua khach: gui noi dung phan hoi + link xem lai (khach tai quan dung link /review). */
    public static void reviewResponded(int bookingId, String responseText, String viewLink) {
        if (responseText == null || responseText.isBlank()) return;
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                Booking b = new BookingDAO().findBookingById(bookingId);
                if (b == null || !realEmail(b.getCustomerEmail())) return;
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Mã đơn", b.getBookingCode()});
                rows.add(new String[]{"Buổi hẹn", time(b.getDisplayTime()) + " · " + date(b.getBookingDate())});
                rows.add(new String[]{"Phản hồi của nhà hàng", responseText.trim()});
                mail().sendNotificationEmail(b.getCustomerEmail(), b.getBookerName(),
                        "Nhà hàng đã phản hồi đánh giá của bạn - đơn " + b.getBookingCode(), "Cảm ơn bạn đã đánh giá",
                        "L'Amour Dining đã đọc và phản hồi đánh giá của bạn:", rows,
                        viewLink != null ? EmailLayout.button(viewLink, "Xem đánh giá & phản hồi") : null);
            } catch (Exception ex) {
                LOGGER.warn("Review response email failed for booking {}: {}", bookingId, ex.getMessage());
            }
        });
    }

    /** Phuong an boi thuong khac (khong phai voucher) - bao cho khach biet khieu nai da duoc xu ly. */
    public static void complaintResolved(int userId, String compensationLabel, BigDecimal amount, String note) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                User u = new UserDAO().findById(userId);
                if (u == null || !realEmail(u.getEmail())) return;
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Phương án", compensationLabel});
                if (amount != null && amount.signum() > 0) rows.add(new String[]{"Giá trị", vnd(amount)});
                if (note != null && !note.isBlank()) rows.add(new String[]{"Nội dung xử lý", note});
                mail().sendNotificationEmail(u.getEmail(), u.getFullName(), "Phản hồi khiếu nại của bạn",
                        "Khiếu nại của bạn đã được xử lý", "Cảm ơn bạn đã phản hồi. Nhà hàng đã xử lý khiếu nại như sau:", rows, null);
            } catch (Exception ex) {
                LOGGER.warn("Complaint email failed for user {}: {}", userId, ex.getMessage());
            }
        });
    }

    // ------------------------------------------------------------------ (f) tai khoan
    public static void passwordChanged(int userId, boolean viaRecovery) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                User u = new UserDAO().findById(userId);
                if (u == null || !realEmail(u.getEmail())) return;
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Tài khoản", u.getEmail()});
                rows.add(new String[]{"Thời điểm", java.time.LocalDateTime.now().format(DMY_HM)});
                rows.add(new String[]{"Cách thực hiện", viaRecovery ? "Khôi phục mật khẩu bằng mã OTP" : "Đổi mật khẩu trong trang tài khoản"});
                mail().sendNotificationEmail(u.getEmail(), u.getFullName(), "Mật khẩu tài khoản đã được thay đổi",
                        "Mật khẩu của bạn vừa được thay đổi",
                        "Mật khẩu đăng nhập tài khoản L'Amour Dining của bạn đã được đổi. Các phiên đăng nhập cũ đã được đăng xuất.", rows,
                        "<p style=\"color:#B91C1C;\"><strong>Nếu không phải bạn thực hiện</strong>, hãy dùng chức năng Quên mật khẩu ngay và liên hệ nhà hàng.</p>");
            } catch (Exception ex) {
                LOGGER.warn("Password email failed for user {}: {}", userId, ex.getMessage());
            }
        });
    }

    public static void accountStatusChanged(int userId, boolean locked) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                User u = new UserDAO().findById(userId);
                if (u == null || !realEmail(u.getEmail())) return;
                boolean staff = u.isStaff();
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Tài khoản", u.getEmail()});
                if (staff) rows.add(new String[]{"Vai trò", u.getStaffRoleName()});
                rows.add(new String[]{"Trạng thái mới", locked ? "Đã bị khóa" : "Đã mở khóa - đăng nhập bình thường"});
                rows.add(new String[]{"Thời điểm", java.time.LocalDateTime.now().format(DMY_HM)});
                String intro;
                String note;
                if (staff) {
                    intro = locked
                            ? "Quản trị viên đã khóa tài khoản nội bộ L'Amour Dining của bạn. Bạn sẽ không đăng nhập được cổng Nhân viên / Quản lý cho tới khi được mở khóa."
                            : "Tài khoản nội bộ L'Amour Dining của bạn đã được mở khóa, bạn có thể đăng nhập cổng Nhân viên / Quản lý và làm việc như bình thường.";
                    note = locked ? "<p>Nếu cho rằng đây là nhầm lẫn, vui lòng liên hệ quản lý nhà hàng.</p>" : null;
                } else {
                    intro = locked
                            ? "Quản trị viên đã khóa tài khoản L'Amour Dining của bạn. Bạn sẽ không đăng nhập được cho tới khi được mở khóa."
                            : "Tài khoản L'Amour Dining của bạn đã được mở khóa, bạn có thể đăng nhập và đặt bàn như bình thường.";
                    note = locked ? "<p>Nếu cho rằng đây là nhầm lẫn, vui lòng liên hệ nhà hàng để được hỗ trợ.</p>" : null;
                }
                mail().sendNotificationEmail(u.getEmail(), u.getFullName(),
                        locked ? "Tài khoản của bạn đã bị khóa" : "Tài khoản của bạn đã được mở khóa",
                        locked ? "Tài khoản tạm thời bị khóa" : "Tài khoản đã được mở khóa",
                        intro, rows, note);
            } catch (Exception ex) {
                LOGGER.warn("Account status email failed for user {}: {}", userId, ex.getMessage());
            }
        });
    }

    // ------------------------------------------------------------------ (g) da nhan coc -> don duoc xac nhan
    /**
     * Khach chuyen khoan / thu ngan thu du tien coc -> don tu PENDING thanh CONFIRMED.
     * Goi SAU khi giao dich commit (xem PaymentRefundDAO); gui lai email xac nhan dat ban day du (da thanh toan, con lai).
     */
    public static void depositConfirmed(int bookingId) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                new BookingService().sendConfirmationEmailQuietly(bookingId);
            } catch (Exception ex) {
                LOGGER.warn("Deposit confirmed email failed for booking {}: {}", bookingId, ex.getMessage());
            }
        });
    }

    // ------------------------------------------------------------------ (h) he thong tu huy don
    /**
     * Don bi he thong tu huy (qua han chuyen khoan coc, hoac khach khong den - no-show).
     * @param paid  so tien khach da tra (no-show: nha hang giu lai toan bo), null / 0 neu chua tra gi
     */
    public static void autoCancelled(int bookingId, String reason, BigDecimal paid) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                Booking b = new BookingDAO().findBookingById(bookingId);
                if (b == null || !realEmail(b.getCustomerEmail())) return;
                BigDecimal p = paid != null ? paid : BigDecimal.ZERO;
                mail().sendBookingCancellationEmail(b, reason, "Hệ thống tự động (L'Amour Dining)", p, BigDecimal.ZERO, p);
            } catch (Exception ex) {
                LOGGER.warn("Auto-cancel email failed for booking {}: {}", bookingId, ex.getMessage());
            }
        });
    }

    // ------------------------------------------------------------------ (i) bao cho quan tri vien
    /** Email tat ca ADMIN dang hoat dong (hoac dia chi mail.override.recipient neu da cau hinh). */
    private static void notifyAdmins(String subject, String heading, String intro, List<String[]> rows, String link, String linkLabel) {
        ScheduledReportEmailService.runInBackground(() -> {
            try {
                java.util.Map<String, String> to = new java.util.LinkedHashMap<>();
                String override = com.romanticdining.config.AppConfig.getMail("mail.override.recipient", "MAIL_OVERRIDE_RECIPIENT", "");
                if (!override.isBlank()) {
                    for (String part : override.split("[,;\\s]+")) {
                        if (part.contains("@") && part.contains(".")) to.put(part.trim(), "Quản trị viên");
                    }
                } else {
                    for (java.util.Map<String, Object> a : new com.romanticdining.dao.AnalyticsDAO().findAdminEmailRecipients()) {
                        String em = (String) a.get("email");
                        if (realEmail(em)) to.putIfAbsent(em.trim(), (String) a.get("fullName"));
                    }
                }
                String note = link != null ? EmailLayout.button(link, linkLabel) : null;
                for (java.util.Map.Entry<String, String> e : to.entrySet()) {
                    mail().sendNotificationEmail(e.getKey(), e.getValue(), subject, heading, intro, rows, note);
                }
            } catch (Exception ex) {
                LOGGER.warn("Admin notification email failed ({}): {}", subject, ex.getMessage());
            }
        });
    }

    private static String complaintTypeLabel(String type) {
        if (type == null) return "Khác";
        return switch (type) {
            case "WRONG_DECOR" -> "Trang trí không đúng mẫu đã duyệt";
            case "LATE_CAKE" -> "Bánh / hoa / quà mang ra trễ giờ";
            case "NO_PRIVACY" -> "Không đảm bảo riêng tư / ồn ào";
            case "BAD_SERVICE" -> "Chất lượng phục vụ / món ăn kém";
            default -> "Sự cố khác";
        };
    }

    private static String shorten(String s, int max) {
        if (s == null) return "";
        String t = s.trim().replaceAll("\\s+", " ");
        return t.length() > max ? t.substring(0, max - 1) + "…" : t;
    }

    /** Khach vua gui khieu nai moi -> bao quan tri vien vao xu ly. */
    public static void newComplaintToAdmins(int complaintId, int bookingId, String type, String content, String adminLink) {
        try {
            Booking b = new BookingDAO().findBookingById(bookingId);
            List<String[]> rows = new ArrayList<>();
            rows.add(new String[]{"Mã khiếu nại", "#" + complaintId});
            if (b != null) {
                rows.add(new String[]{"Đơn đặt bàn", b.getBookingCode()});
                rows.add(new String[]{"Khách hàng", b.getBookerName() + (b.getBookerPhone() != null ? " · " + b.getBookerPhone() : "")});
                rows.add(new String[]{"Ngày dùng bữa", date(b.getBookingDate()) + (b.getTableNumber() != null ? " · Bàn " + b.getTableNumber() : "")});
            }
            rows.add(new String[]{"Loại sự cố", complaintTypeLabel(type)});
            rows.add(new String[]{"Nội dung", shorten(content, 400)});
            notifyAdmins("Khiếu nại mới #" + complaintId + (b != null ? " · " + b.getBookingCode() : ""),
                    "Có khiếu nại mới cần xử lý",
                    "Khách hàng vừa gửi khiếu nại. Vui lòng xác minh và phản hồi sớm để giữ trải nghiệm của khách.",
                    rows, adminLink, "Mở trang Khiếu nại & bồi hoàn");
        } catch (Exception ex) {
            LOGGER.warn("New complaint email failed for complaint {}: {}", complaintId, ex.getMessage());
        }
    }

    /** Khach vua gui danh gia (co tai khoan hoac khach an tai quan) -> bao quan tri vien de phan hoi. */
    public static void newReviewToAdmins(int bookingId, Integer overall, Integer privacy, Integer food, Integer decor,
                                         Integer service, String comment, boolean guest, String adminLink) {
        try {
            Booking b = new BookingDAO().findBookingById(bookingId);
            int[] all = {n(overall), n(privacy), n(food), n(decor), n(service)};
            int min = 5;
            for (int v : all) if (v > 0) min = Math.min(min, v);
            boolean low = min <= 3;
            List<String[]> rows = new ArrayList<>();
            if (b != null) {
                rows.add(new String[]{"Đơn đặt bàn", b.getBookingCode()});
                rows.add(new String[]{"Khách hàng", b.getBookerName() + (guest ? " (khách ăn tại quán, không tài khoản)" : "")});
                rows.add(new String[]{"Ngày dùng bữa", date(b.getBookingDate()) + (b.getTableNumber() != null ? " · Bàn " + b.getTableNumber() : "")});
            }
            rows.add(new String[]{"Điểm", "Tổng thể " + n(overall) + " · Riêng tư " + n(privacy) + " · Món ăn " + n(food)
                    + " · Trang trí " + n(decor) + " · Phục vụ " + n(service)});
            if (comment != null && !comment.isBlank()) rows.add(new String[]{"Nhận xét", shorten(comment, 400)});
            notifyAdmins((low ? "⚠ Đánh giá thấp" : "Đánh giá mới") + (b != null ? " · " + b.getBookingCode() : ""),
                    low ? "Có đánh giá thấp cần chú ý" : "Khách vừa gửi đánh giá mới",
                    low ? "Khách chấm từ 3 sao trở xuống ở ít nhất một tiêu chí. Nên phản hồi và liên hệ khách sớm."
                        : "Khách vừa đánh giá buổi hẹn. Phản hồi của nhà hàng sẽ được gửi email lại cho khách.",
                    rows, adminLink, "Mở trang Đánh giá");
        } catch (Exception ex) {
            LOGGER.warn("New review email failed for booking {}: {}", bookingId, ex.getMessage());
        }
    }

    private static int n(Integer v) { return v != null ? v : 0; }
}
