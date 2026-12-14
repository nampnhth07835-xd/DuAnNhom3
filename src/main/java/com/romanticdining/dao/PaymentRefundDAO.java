package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.constant.BookingStatus;
import com.romanticdining.entity.BookingPayment;
import com.romanticdining.entity.BookingRefund;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO for [booking_payments] and [booking_refunds] with atomic remaining_amount & status sync.
 */
public class PaymentRefundDAO extends BaseDAO {

    /**
     * Don vua duoc tu xac nhan (PENDING -> CONFIRMED vi da tra du coc) trong giao dich dang chay tren luong nay.
     * Email xac nhan chi gui SAU khi giao dich commit (gui ben trong giao dich se doc phai du lieu chua commit / bi khoa).
     */
    private static final ThreadLocal<List<Integer>> JUST_CONFIRMED = ThreadLocal.withInitial(ArrayList::new);

    private static void beginConfirmTracking() { JUST_CONFIRMED.get().clear(); }

    /** Goi sau khi giao dich commit: gui email xac nhan va tao thong bao phan cong nhan vien cho Admin. */
    private static void flushConfirmedEmails(boolean committed) {
        List<Integer> ids = new ArrayList<>(JUST_CONFIRMED.get());
        JUST_CONFIRMED.get().clear();
        if (!committed) return;
        BookingDAO bDao = new BookingDAO();
        for (Integer id : ids) {
            com.romanticdining.service.CustomerEmailService.depositConfirmed(id);
            try {
                com.romanticdining.entity.Booking nb = bDao.findBookingById(id);
                if (nb != null) {
                    StaffNotificationDAO.notifyQuietly(id, nb.getTableNumber(),
                            StaffNotificationDAO.TYPE_ASSIGN_STAFF,
                            "Đơn " + nb.getBookingCode() + " đã nhận cọc — Phân công nhân viên",
                            nb.getBookerName() + " · " + nb.getGuestCount() + " khách · Bàn " + nb.getTableNumber()
                                    + " · Bấm để phân công nhân sự phục vụ",
                            "/bookings/detail?id=" + id + "#staff-assign");
                }
            } catch (SQLException ignored) {
                // Thong bao khong chan giao dich thanh toan
            }
        }
    }

    /**
     * Atomically inserts a payment into [booking_payments], recalculates remaining_amount in
     * [booking_bill_summaries], and auto-confirms a PENDING booking once payment is PAID.
     */
    public int recordPayment(int bookingId,
                             String paymentType,
                             String paymentMethod,
                             String transactionCode,
                             BigDecimal amount,
                             String paymentStatus,
                             Integer actorStaffId) throws SQLException {
        beginConfirmTracking();
        boolean committed = false;
        try {
            int id = recordPaymentTx(bookingId, paymentType, paymentMethod, transactionCode, amount, paymentStatus, actorStaffId);
            committed = true;
            return id;
        } finally {
            flushConfirmedEmails(committed);
        }
    }

    private int recordPaymentTx(int bookingId, String paymentType, String paymentMethod, String transactionCode,
                                BigDecimal amount, String paymentStatus, Integer actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String chkSql = """
                    SELECT b.[booking_status], ISNULL(bs.[remaining_amount], 0) AS remaining_amount
                    FROM [bookings] b WITH (UPDLOCK, HOLDLOCK)
                    LEFT JOIN [booking_bill_summaries] bs WITH (UPDLOCK, HOLDLOCK) ON bs.[booking_id] = b.[booking_id]
                    WHERE b.[booking_id] = ?
                    """;
            String bStatus = null;
            BigDecimal remaining = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement(chkSql)) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        bStatus = rs.getNString("booking_status");
                        remaining = getBigDecimalOrZero(rs, "remaining_amount");
                    }
                }
            }
            if (bStatus == null) {
                throw new IllegalArgumentException("Đơn đặt bàn không tồn tại.");
            }
            if (BookingStatus.CANCELLED.equalsIgnoreCase(bStatus)) {
                throw new IllegalArgumentException("Đơn đã hủy, không thể ghi nhận thanh toán.");
            }
            if (remaining.compareTo(BigDecimal.ZERO) <= 0) {
                throw new IllegalArgumentException("Đơn đặt bàn này đã được thanh toán đủ.");
            }
            if (amount == null || amount.compareTo(BigDecimal.ZERO) <= 0) {
                throw new IllegalArgumentException("Số tiền thanh toán phải lớn hơn 0.");
            }
            if (amount.compareTo(remaining) > 0) {
                throw new IllegalArgumentException("Số tiền thanh toán (" + amount.longValue()
                        + "đ) vượt quá số tiền còn phải trả (" + remaining.longValue() + "đ).");
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_payments] SET [payment_status] = 'FAILED' WHERE [booking_id] = ? AND [payment_status] = 'PENDING'")) {
                ps.setInt(1, bookingId);
                ps.executeUpdate();
            }

            String insSql = """
                    INSERT INTO [booking_payments]
                        ([booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [collected_by_staff_id])
                    VALUES (?, ?, ?, ?, ?, ?, CASE WHEN ? = 'PAID' THEN GETDATE() ELSE NULL END, ?)
                    """;
            int paymentId;
            try (PreparedStatement ps = conn.prepareStatement(insSql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setInt(1, bookingId);
                ps.setString(2, paymentType);
                ps.setString(3, paymentMethod);
                setNullableNString(ps, 4, transactionCode);
                ps.setBigDecimal(5, amount);
                ps.setString(6, paymentStatus);
                ps.setString(7, paymentStatus);
                if (actorStaffId != null) ps.setInt(8, actorStaffId); else ps.setNull(8, java.sql.Types.INTEGER);
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed creating payment record.");
                    paymentId = keys.getInt(1);
                }
            }

            if (BookingStatus.PAYMENT_PAID.equalsIgnoreCase(paymentStatus)) {
                syncBillAndConfirmBooking(conn, bookingId);
            }

            if (actorStaffId != null) {
                logStaffAudit(conn, actorStaffId, "CREATE_PAYMENT", "booking_payments", paymentId,
                        "Ghi nhận thanh toán " + paymentType + " (" + paymentMethod + ") " + amount + "đ cho booking #" + bookingId);
            }
            return paymentId;
        });
    }

    /**
     * Thanh toan hon hop (MIXED) nguyen tu trong 1 transaction: ghi phan tien mat PAID + tao giao dich QR PENDING cho phan con lai.
     */
    public int recordCounterMixedPayment(int bookingId, String cashTxnCode, BigDecimal cashPart,
                                         String qrTxnCode, int actorStaffId) throws SQLException {
        beginConfirmTracking();
        boolean committed = false;
        try {
            int qrPaymentId = DBContext.executeInTransaction(conn -> {
                String chkSql = """
                        SELECT b.[booking_status], ISNULL(bs.[remaining_amount], 0) AS remaining_amount
                        FROM [bookings] b WITH (UPDLOCK, HOLDLOCK)
                        LEFT JOIN [booking_bill_summaries] bs WITH (UPDLOCK, HOLDLOCK) ON bs.[booking_id] = b.[booking_id]
                        WHERE b.[booking_id] = ?
                        """;
                String bStatus = null;
                BigDecimal due = BigDecimal.ZERO;
                try (PreparedStatement ps = conn.prepareStatement(chkSql)) {
                    ps.setInt(1, bookingId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            bStatus = rs.getNString("booking_status");
                            due = getBigDecimalOrZero(rs, "remaining_amount");
                        }
                    }
                }
                if (bStatus == null) throw new IllegalArgumentException("Đơn đặt bàn không tồn tại.");
                if (BookingStatus.CANCELLED.equalsIgnoreCase(bStatus)) {
                    throw new IllegalArgumentException("Đơn đã hủy, không thể thanh toán.");
                }
                if (BookingStatus.PENDING.equalsIgnoreCase(bStatus)) {
                    throw new IllegalArgumentException("Đơn chưa được xác nhận / chưa thanh toán cọc, không thể thu tiền tại quầy.");
                }
                if (due.compareTo(BigDecimal.ZERO) <= 0) {
                    throw new IllegalArgumentException("Đơn đã được thanh toán đủ.");
                }
                if (cashPart == null || cashPart.signum() <= 0 || cashPart.compareTo(due) >= 0) {
                    throw new IllegalArgumentException("Phần tiền mặt phải lớn hơn 0 và nhỏ hơn số tiền cần thu.");
                }
                BigDecimal qrAmount = due.subtract(cashPart);

                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [booking_payments] SET [payment_status] = 'FAILED' WHERE [booking_id] = ? AND [payment_status] = 'PENDING'")) {
                    ps.setInt(1, bookingId);
                    ps.executeUpdate();
                }

                String insCash = """
                        INSERT INTO [booking_payments]
                            ([booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [collected_by_staff_id], [cash_received], [change_amount])
                        VALUES (?, 'REMAINING_AT_STORE', 'CASH', ?, ?, 'PAID', GETDATE(), ?, ?, 0)
                        """;
                int cashId;
                try (PreparedStatement ps = conn.prepareStatement(insCash, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setInt(1, bookingId);
                    setNullableNString(ps, 2, cashTxnCode);
                    ps.setBigDecimal(3, cashPart);
                    ps.setInt(4, actorStaffId);
                    ps.setBigDecimal(5, cashPart);
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        if (!keys.next()) throw new SQLException("Failed creating cash payment part.");
                        cashId = keys.getInt(1);
                    }
                }
                syncBillAndConfirmBooking(conn, bookingId);

                String insQr = """
                        INSERT INTO [booking_payments]
                            ([booking_id], [payment_type], [payment_method], [transaction_code], [amount], [payment_status], [paid_at], [collected_by_staff_id])
                        VALUES (?, 'REMAINING_AT_STORE', 'QR', ?, ?, 'PENDING', NULL, ?)
                        """;
                int qrId;
                try (PreparedStatement ps = conn.prepareStatement(insQr, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setInt(1, bookingId);
                    setNullableNString(ps, 2, qrTxnCode);
                    ps.setBigDecimal(3, qrAmount);
                    ps.setInt(4, actorStaffId);
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        if (!keys.next()) throw new SQLException("Failed creating QR payment part.");
                        qrId = keys.getInt(1);
                    }
                }

                logStaffAudit(conn, actorStaffId, "CREATE_PAYMENT", "booking_payments", cashId,
                        "Thanh toán hỗn hợp: tiền mặt " + cashPart + "đ + chờ QR " + qrAmount + "đ cho booking #" + bookingId);
                return qrId;
            });
            committed = true;
            return qrPaymentId;
        } finally {
            flushConfirmedEmails(committed);
        }
    }

    /**
     * Huy cac giao dich dang cho (PENDING) cua don, vi du ma QR cu khi thu ngan doi sang tien mat
     * hoac tao ma QR moi; tranh truong hop khach quet ma cu sau do va bi thu tien 2 lan.
     */
    public int failPendingPayments(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE [booking_payments] SET [payment_status] = 'FAILED' WHERE [booking_id] = ? AND [payment_status] = 'PENDING'")) {
            ps.setInt(1, bookingId);
            return ps.executeUpdate();
        }
    }

    /** Luu so tien khach dua & tien thoi (thanh toan tien mat tai quay). */
    public void saveCashDetails(int paymentId, BigDecimal cashReceived, BigDecimal changeAmount) {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE [booking_payments] SET [cash_received] = ?, [change_amount] = ? WHERE [payment_id] = ?")) {
            ps.setBigDecimal(1, cashReceived);
            ps.setBigDecimal(2, changeAmount);
            ps.setInt(3, paymentId);
            ps.executeUpdate();
        } catch (SQLException ignored) {
            // CSDL chua co cot -> bo qua, khong anh huong giao dich
        }
    }

    /**
     * Updates an existing payment's status (PENDING -> PAID / FAILED) and syncs bill + booking status.
     */
    public void updatePaymentStatus(int paymentId, String newStatus, int actorStaffId) throws SQLException {
        beginConfirmTracking();
        boolean committed = false;
        try {
            updatePaymentStatusTx(paymentId, newStatus, actorStaffId);
            committed = true;
        } finally {
            flushConfirmedEmails(committed);
        }
    }

    private void updatePaymentStatusTx(int paymentId, String newStatus, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer bookingId = null;
            String oldStatus = null;
            String bookingStatus = null;
            BigDecimal amount = BigDecimal.ZERO;
            BigDecimal remaining = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT bp.[booking_id], bp.[payment_status], bp.[amount], b.[booking_status],
                           ISNULL(bs.[remaining_amount], 0) AS remaining_amount
                    FROM [booking_payments] bp WITH (UPDLOCK, ROWLOCK)
                    INNER JOIN [bookings] b ON b.[booking_id] = bp.[booking_id]
                    LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = bp.[booking_id]
                    WHERE bp.[payment_id] = ?
                    """)) {
                ps.setInt(1, paymentId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        bookingId = rs.getInt("booking_id");
                        oldStatus = rs.getString("payment_status");
                        bookingStatus = rs.getNString("booking_status");
                        amount = getBigDecimalOrZero(rs, "amount");
                        remaining = getBigDecimalOrZero(rs, "remaining_amount");
                    }
                }
            }
            if (bookingId == null) throw new IllegalArgumentException("Không tìm thấy giao dịch thanh toán #" + paymentId);
            if (newStatus.equalsIgnoreCase(oldStatus)) return;
            if (BookingStatus.PAYMENT_PAID.equalsIgnoreCase(oldStatus)) {
                throw new IllegalArgumentException("Giao dịch đã thu tiền, không thể đổi trạng thái trực tiếp. Hãy lập phiếu hoàn tiền nếu cần hoàn trả.");
            }
            if (BookingStatus.CANCELLED.equalsIgnoreCase(bookingStatus)) {
                throw new IllegalArgumentException("Đơn đã hủy, không thể đổi trạng thái giao dịch. Hãy xử lý qua phiếu hoàn tiền.");
            }
            if (BookingStatus.COMPLETED.equalsIgnoreCase(bookingStatus)) {
                throw new IllegalArgumentException("Đơn đã hoàn tất, không thể sửa trạng thái giao dịch.");
            }
            if (BookingStatus.PAYMENT_PAID.equalsIgnoreCase(newStatus) && amount.compareTo(remaining) > 0) {
                throw new IllegalArgumentException("Giao dịch " + amount.longValue() + "đ lớn hơn số tiền đơn còn phải trả ("
                        + remaining.longValue() + "đ), không thể xác nhận đã thu.");
            }

            String updSql = """
                    UPDATE [booking_payments]
                    SET [payment_status] = ?,
                        [paid_at] = CASE WHEN ? = 'PAID' THEN GETDATE() ELSE NULL END
                    WHERE [payment_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(updSql)) {
                ps.setString(1, newStatus);
                ps.setString(2, newStatus);
                ps.setInt(3, paymentId);
                ps.executeUpdate();
            }

            syncBillAndConfirmBooking(conn, bookingId);
            logStaffAudit(conn, actorStaffId, "UPDATE_PAYMENT", "booking_payments", paymentId,
                    "Cập nhật trạng thái thanh toán #" + paymentId + " -> " + newStatus);
        });
    }

    public BookingPayment findPaymentById(int paymentId) throws SQLException {
        String sql = """
                SELECT bp.*, b.[booking_code], u.[full_name] AS customer_name, r.[restaurant_name]
                FROM [booking_payments] bp
                INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                INNER JOIN [users] u ON b.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                WHERE bp.[payment_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, paymentId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapPayment(rs) : null;
            }
        }
    }

    /**
     * Cac giao dich cua mot lan thu tien gop nhom ban: ma chinh (QRG-...) va cac ma con (QRG-...-bookingId).
     */
    public List<BookingPayment> findPaymentsByCodeBase(String baseCode) throws SQLException {
        String sql = """
                SELECT bp.*, b.[booking_code], u.[full_name] AS customer_name, r.[restaurant_name]
                FROM [booking_payments] bp
                INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                INNER JOIN [users] u ON b.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                WHERE bp.[transaction_code] = ? OR bp.[transaction_code] LIKE ?
                ORDER BY bp.[payment_id]
                """;
        List<BookingPayment> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, baseCode);
            ps.setNString(2, baseCode + "-%");
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapPayment(rs));
            }
        }
        return list;
    }

    public BookingPayment findPaymentByTransactionCode(String txnCode) throws SQLException {
        String sql = """
                SELECT bp.*, b.[booking_code], u.[full_name] AS customer_name, r.[restaurant_name]
                FROM [booking_payments] bp
                INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                INNER JOIN [users] u ON b.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                WHERE bp.[transaction_code] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, txnCode);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapPayment(rs) : null;
            }
        }
    }

    public BookingPayment confirmQrPaymentByCode(String txnCode) throws SQLException {
        beginConfirmTracking();
        boolean committed = false;
        Integer confirmedId;
        try {
            confirmedId = confirmQrPaymentTx(txnCode);
            committed = true;
        } finally {
            flushConfirmedEmails(committed);
        }
        // Doc lai sau khi commit (doc bang ket noi khac ben trong giao dich se bi khoa cho)
        return confirmedId != null ? findPaymentById(confirmedId) : null;
    }

    private Integer confirmQrPaymentTx(String txnCode) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            Integer paymentId = null;
            Integer bookingId = null;
            String currentStatus = null;
            String bookingStatus = null;
            java.sql.Timestamp deadline = null;
            BigDecimal remaining = BigDecimal.ZERO;
            BigDecimal payAmount = BigDecimal.ZERO;
            // Khoa dong giao dich + don de tranh xac nhan trung / dua voi job tu huy don qua han
            String sel = """
                    SELECT bp.[payment_id], bp.[booking_id], bp.[payment_status], bp.[amount],
                           b.[booking_status], b.[payment_deadline], ISNULL(bs.[remaining_amount], 0) AS remaining_amount
                    FROM [booking_payments] bp WITH (UPDLOCK, ROWLOCK)
                    INNER JOIN [bookings] b WITH (UPDLOCK) ON b.[booking_id] = bp.[booking_id]
                    LEFT JOIN [booking_bill_summaries] bs WITH (UPDLOCK, HOLDLOCK) ON bs.[booking_id] = bp.[booking_id]
                    WHERE bp.[transaction_code] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sel)) {
                ps.setNString(1, txnCode);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        paymentId = rs.getInt("payment_id");
                        bookingId = rs.getInt("booking_id");
                        currentStatus = rs.getString("payment_status");
                        payAmount = getBigDecimalOrZero(rs, "amount");
                        bookingStatus = rs.getNString("booking_status");
                        deadline = rs.getTimestamp("payment_deadline");
                        remaining = getBigDecimalOrZero(rs, "remaining_amount");
                    }
                }
            }
            if (paymentId == null || bookingId == null) return null;
            if (BookingStatus.PAYMENT_FAILED.equalsIgnoreCase(currentStatus)) {
                throw new IllegalArgumentException("Giao dịch đã hết hạn hoặc đã bị hủy, không thể xác nhận.");
            }
            if (!BookingStatus.PAYMENT_PAID.equalsIgnoreCase(currentStatus)) {
                if (BookingStatus.CANCELLED.equalsIgnoreCase(bookingStatus)) {
                    throw new IllegalArgumentException("Đơn đặt bàn đã bị hủy nên không thể xác nhận thanh toán.");
                }
                if (BookingStatus.PENDING.equalsIgnoreCase(bookingStatus) && deadline != null
                        && deadline.toLocalDateTime().isBefore(java.time.LocalDateTime.now())) {
                    throw new IllegalArgumentException("Đã quá hạn chuyển khoản tiền cọc. Đơn sẽ tự hủy, vui lòng đặt bàn lại.");
                }
                if (remaining.signum() <= 0) {
                    throw new IllegalArgumentException("Đơn đã được thanh toán đủ bằng hình thức khác, giao dịch QR này không còn hiệu lực.");
                }
                if (payAmount.compareTo(remaining) > 0) {
                    throw new IllegalArgumentException("Số tiền QR (" + payAmount.longValue() + "đ) vượt quá số tiền còn phải trả ("
                            + remaining.longValue() + "đ). Vui lòng tạo lại mã QR mới.");
                }
                String upd = "UPDATE [booking_payments] SET [payment_status] = 'PAID', [paid_at] = GETDATE() WHERE [payment_id] = ?";
                try (PreparedStatement ps = conn.prepareStatement(upd)) {
                    ps.setInt(1, paymentId);
                    ps.executeUpdate();
                }
                syncBillAndConfirmBooking(conn, bookingId);
            }
            return paymentId;
        });
    }

    public List<BookingPayment> findPaymentsByBookingId(int bookingId) throws SQLException {
        String sql = """
                SELECT bp.*, b.[booking_code], u.[full_name] AS customer_name, r.[restaurant_name],
                       staff.[full_name] AS collected_by_name
                FROM [booking_payments] bp
                INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                INNER JOIN [users] u ON b.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                LEFT JOIN [users] staff ON bp.[collected_by_staff_id] = staff.[user_id]
                WHERE bp.[booking_id] = ?
                ORDER BY bp.[payment_id] DESC
                """;
        List<BookingPayment> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapPayment(rs));
            }
        }
        return list;
    }

    public List<BookingPayment> searchPayments(String keyword, String status, LocalDate fromDate, LocalDate toDate)
            throws SQLException {
        return searchPayments(keyword, status, fromDate, toDate, null, null);
    }

    /**
     * Nhu tren + loc phuong thuc (CASH = tien mat; QR = moi hinh thuc chuyen khoan / khong phai tien mat)
     * va loai thanh toan (DEPOSIT / REMAINING_AT_STORE / FULL_PREPAY).
     */
    public List<BookingPayment> searchPayments(String keyword, String status, LocalDate fromDate, LocalDate toDate,
                                               String method, String type) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT bp.*, b.[booking_code], u.[full_name] AS customer_name, r.[restaurant_name]
                FROM [booking_payments] bp
                INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                INNER JOIN [users] u ON b.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (b.[booking_code] LIKE ? OR u.[full_name] LIKE ? OR bp.[transaction_code] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw);
        }
        if (status != null && !status.isBlank()) {
            sql.append(" AND bp.[payment_status] = ? ");
            params.add(status.trim());
        }
        if (fromDate != null) {
            sql.append(" AND bp.[paid_at] >= ? ");
            params.add(Date.valueOf(fromDate));
        }
        if (toDate != null) {
            sql.append(" AND bp.[paid_at] < DATEADD(DAY, 1, ?) ");
            params.add(Date.valueOf(toDate));
        }
        if ("CASH".equals(method)) {
            sql.append(" AND bp.[payment_method] = 'CASH' ");
        } else if ("QR".equals(method)) {
            sql.append(" AND bp.[payment_method] <> 'CASH' ");
        }
        if (type != null && !type.isBlank()) {
            sql.append(" AND bp.[payment_type] = ? ");
            params.add(type.trim());
        }
        sql.append(" ORDER BY bp.[payment_id] DESC");

        List<BookingPayment> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof Date d) ps.setDate(i + 1, d);
                else ps.setNString(i + 1, String.valueOf(p));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapPayment(rs));
            }
        }
        return list;
    }

    // ---------- Refunds ----------

    public List<BookingRefund> findRefunds(String statusFilter) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT rf.*, b.[booking_code], b.[booker_name], b.[booker_phone], r.[restaurant_name]
                FROM [booking_refunds] rf
                INNER JOIN [bookings] b ON rf.[booking_id] = b.[booking_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                WHERE 1=1
                """);
        if (statusFilter != null && !statusFilter.isBlank()) {
            sql.append(" AND rf.[refund_status] = ? ");
        }
        sql.append(" ORDER BY rf.[refund_id] DESC");

        List<BookingRefund> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            if (statusFilter != null && !statusFilter.isBlank()) {
                ps.setNString(1, statusFilter.trim());
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapRefund(rs));
            }
        }
        return list;
    }

    public List<BookingRefund> findRefundsByBookingId(int bookingId) throws SQLException {
        String sql = """
                SELECT rf.*, b.[booking_code], b.[booker_name], b.[booker_phone], r.[restaurant_name]
                FROM [booking_refunds] rf
                INNER JOIN [bookings] b ON rf.[booking_id] = b.[booking_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                WHERE rf.[booking_id] = ?
                ORDER BY rf.[refund_id] DESC
                """;
        List<BookingRefund> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapRefund(rs));
            }
        }
        return list;
    }

    public void updateRefundStatus(int refundId, String newStatus, int actorStaffId) throws SQLException {
        if (BookingStatus.REFUND_PENDING.equalsIgnoreCase(newStatus)) {
            throw new IllegalArgumentException("Chỉ có thể chuyển phiếu hoàn tiền sang Đã hoàn hoặc Từ chối.");
        }
        DBContext.executeInTransactionVoid(conn -> {
            // Chi xu ly phieu dang cho: tranh doi phieu da hoan tien sang tu choi (lam sai so lieu thuc thu)
            String sql = """
                    UPDATE [booking_refunds]
                    SET [refund_status] = ?, [processed_at] = GETDATE()
                    WHERE [refund_id] = ? AND [refund_status] = 'PENDING'
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setNString(1, newStatus);
                ps.setInt(2, refundId);
                if (ps.executeUpdate() == 0) {
                    throw new IllegalArgumentException("Phiếu hoàn tiền #" + refundId + " không tồn tại hoặc đã được xử lý trước đó.");
                }
            }
            logStaffAudit(conn, actorStaffId, "UPDATE_REFUND", "booking_refunds", refundId,
                    "Xử lý yêu cầu hoàn tiền cọc #" + refundId + " -> " + newStatus);
        });
    }

    private void syncBillAndConfirmBooking(Connection conn, int bookingId) throws SQLException {
        BigDecimal totalPaid = BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT ISNULL(SUM([amount]), 0) FROM [booking_payments] WHERE [booking_id] = ? AND [payment_status] = 'PAID'")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) totalPaid = rs.getBigDecimal(1);
            }
        }

        BigDecimal totalAmount = BigDecimal.ZERO;
        BigDecimal depositRequired = BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [total_amount], [deposit_amount] FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    totalAmount = getBigDecimalOrZero(rs, "total_amount");
                    depositRequired = getBigDecimalOrZero(rs, "deposit_amount");
                }
            }
        }

        BigDecimal remaining = totalAmount.subtract(totalPaid).max(BigDecimal.ZERO);
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_bill_summaries] SET [remaining_amount] = ? WHERE [booking_id] = ?")) {
            ps.setBigDecimal(1, remaining);
            ps.setInt(2, bookingId);
            ps.executeUpdate();
        }

        // Automatically promote PENDING booking to CONFIRMED once deposit is covered
        if (totalPaid.compareTo(depositRequired) >= 0 && totalPaid.compareTo(BigDecimal.ZERO) > 0) {
            int updated;
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [bookings] SET [booking_status] = 'CONFIRMED' WHERE [booking_id] = ? AND [booking_status] = 'PENDING'")) {
                ps.setInt(1, bookingId);
                updated = ps.executeUpdate();
            }
            if (updated > 0) {
                JUST_CONFIRMED.get().add(bookingId);
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'DEPOSIT_PAID_CONFIRMED', N'Đã thanh toán đủ tiền cọc — Đơn tự động xác nhận.')")) {
                    ps.setInt(1, bookingId);
                    ps.executeUpdate();
                }
            }
        }
    }

    private static BookingPayment mapPayment(ResultSet rs) throws SQLException {
        BookingPayment p = new BookingPayment();
        p.setPaymentId(rs.getInt("payment_id"));
        p.setBookingId(rs.getInt("booking_id"));
        p.setPaymentType(rs.getString("payment_type"));
        p.setPaymentMethod(rs.getString("payment_method"));
        p.setTransactionCode(rs.getString("transaction_code"));
        p.setAmount(getBigDecimalOrZero(rs, "amount"));
        p.setPaymentStatus(rs.getString("payment_status"));
        p.setPaidAt(getLocalDateTime(rs, "paid_at"));
        try {
            p.setCashReceived(rs.getBigDecimal("cash_received"));
            p.setChangeAmount(rs.getBigDecimal("change_amount"));
            int staffId = rs.getInt("collected_by_staff_id");
            if (!rs.wasNull()) p.setCollectedByStaffId(staffId);
            p.setCollectedByName(rs.getNString("collected_by_name"));
        } catch (SQLException ignored) {
            // cot chua ton tai hoac query khong chon cot nay
        }
        p.setBookingCode(rs.getString("booking_code"));
        p.setCustomerName(rs.getNString("customer_name"));
        p.setRestaurantName(rs.getNString("restaurant_name"));
        return p;
    }

    private static BookingRefund mapRefund(ResultSet rs) throws SQLException {
        BookingRefund r = new BookingRefund();
        r.setRefundId(rs.getInt("refund_id"));
        r.setBookingId(rs.getInt("booking_id"));
        r.setCancellationReason(rs.getNString("cancellation_reason"));
        r.setCancellationFee(getBigDecimalOrZero(rs, "cancellation_fee"));
        r.setRefundAmount(getBigDecimalOrZero(rs, "refund_amount"));
        r.setRefundStatus(rs.getNString("refund_status"));
        r.setProcessedAt(getLocalDateTime(rs, "processed_at"));
        r.setBookingCode(rs.getString("booking_code"));
        r.setBookerName(rs.getNString("booker_name"));
        r.setBookerPhone(rs.getString("booker_phone"));
        r.setRestaurantName(rs.getNString("restaurant_name"));
        return r;
    }
}
