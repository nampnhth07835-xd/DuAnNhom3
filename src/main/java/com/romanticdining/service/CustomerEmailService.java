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
                BookingDAO dao = new BookingDAO();
                Booking b = dao.findBookingById(bookingId);
                if (b == null || !realEmail(b.getCustomerEmail())) return;
                BookingBillSummary bill = dao.findBillByBookingId(bookingId);
                List<BookingPayment> payments = new PaymentRefundDAO().findPaymentsByBookingId(bookingId);
                BigDecimal cash = BigDecimal.ZERO, transfer = BigDecimal.ZERO;
                for (BookingPayment p : payments) {
                    if (p.getAmount() == null || !"PAID".equalsIgnoreCase(p.getPaymentStatus())) continue;
                    if ("CASH".equalsIgnoreCase(p.getPaymentMethod())) cash = cash.add(p.getAmount());
                    else transfer = transfer.add(p.getAmount());
                }
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Mã đơn", b.getBookingCode()});
                rows.add(new String[]{"Buổi hẹn", time(b.getDisplayTime()) + " · " + date(b.getBookingDate()) + " · Bàn " + b.getTableNumber()});
                if (bill != null) {
                    rows.add(new String[]{"Tạm tính", vnd(bill.getSubtotalBeforeDiscount())});
                    if (bill.getDiscountAmount() != null && bill.getDiscountAmount().signum() > 0) {
                        rows.add(new String[]{"Giảm giá", "-" + vnd(bill.getDiscountAmount())});
                    }
                    rows.add(new String[]{"Tổng thanh toán", vnd(bill.getTotalAmount())});
                }
                rows.add(new String[]{"Đã thanh toán", vnd(cash.add(transfer))
                        + (cash.signum() > 0 && transfer.signum() > 0 ? " (tiền mặt " + vnd(cash) + " · chuyển khoản " + vnd(transfer) + ")"
                        : (cash.signum() > 0 ? " (tiền mặt)" : " (chuyển khoản)"))});
                mail().sendNotificationEmail(b.getCustomerEmail(), b.getBookerName(),
                        "Cảm ơn bạn đã dùng bữa - đơn " + b.getBookingCode(), "Cảm ơn bạn đã chọn L'Amour Dining",
                        "Hy vọng hai bạn đã có một buổi hẹn thật đáng nhớ. Tóm tắt hóa đơn của bạn:", rows,
                        "<p>Bạn có thể xem / tải hóa đơn chi tiết và để lại đánh giá trong mục <strong>Đơn đặt bàn của tôi</strong>. Hẹn gặp lại!</p>");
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
                        viewLink != null ? "<p>Xem lại đánh giá và phản hồi tại: <a href=\"" + viewLink + "\">" + viewLink + "</a></p>" : null);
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
                List<String[]> rows = new ArrayList<>();
                rows.add(new String[]{"Tài khoản", u.getEmail()});
                rows.add(new String[]{"Trạng thái mới", locked ? "Đã bị khóa" : "Đã mở khóa - đăng nhập bình thường"});
                rows.add(new String[]{"Thời điểm", java.time.LocalDateTime.now().format(DMY_HM)});
                mail().sendNotificationEmail(u.getEmail(), u.getFullName(),
                        locked ? "Tài khoản của bạn đã bị khóa" : "Tài khoản của bạn đã được mở khóa",
                        locked ? "Tài khoản tạm thời bị khóa" : "Tài khoản đã được mở khóa",
                        locked ? "Quản trị viên đã khóa tài khoản L'Amour Dining của bạn. Bạn sẽ không đăng nhập được cho tới khi được mở khóa."
                                : "Tài khoản L'Amour Dining của bạn đã được mở khóa, bạn có thể đăng nhập và đặt bàn như bình thường.",
                        rows, locked ? "<p>Nếu cho rằng đây là nhầm lẫn, vui lòng liên hệ nhà hàng để được hỗ trợ.</p>" : null);
            } catch (Exception ex) {
                LOGGER.warn("Account status email failed for user {}: {}", userId, ex.getMessage());
            }
        });
    }
}
