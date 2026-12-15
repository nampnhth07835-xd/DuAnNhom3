package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.constant.BookingStatus;
import com.romanticdining.constant.RoleConstants;
import com.romanticdining.entity.CustomerHistoryDTO;
import com.romanticdining.entity.Role;
import com.romanticdining.entity.User;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * DAO for [users] + cross-table customer/staff queries, transactional account creation,
 * status lock/unlock with [staff_audit_logs], and customer booking/payment history.
 */
public class UserDAO extends BaseDAO {

    private final RoleDAO roleDAO = new RoleDAO();

    public User findById(int userId) throws SQLException {
        String sql = "SELECT * FROM [users] WHERE [user_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    User user = mapUser(rs);
                    user.setRoles(roleDAO.findRolesByUserId(conn, user.getUserId()));
                    return user;
                }
            }
        }
        return null;
    }

    public User findByEmail(String email) throws SQLException {
        String sql = "SELECT * FROM [users] WHERE [email] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, email);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    User user = mapUser(rs);
                    user.setRoles(roleDAO.findRolesByUserId(conn, user.getUserId()));
                    return user;
                }
            }
        }
        return null;
    }

    public boolean existsByEmail(String email, Integer excludeUserId) throws SQLException {
        String sql = excludeUserId == null
                ? "SELECT 1 FROM [users] WHERE [email] = ?"
                : "SELECT 1 FROM [users] WHERE [email] = ? AND [user_id] <> ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, email);
            if (excludeUserId != null) {
                ps.setInt(2, excludeUserId);
            }
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    public boolean existsByPhone(String phone, Integer excludeUserId) throws SQLException {
        if (phone == null || phone.isBlank()) {
            return false;
        }
        String sql = excludeUserId == null
                ? "SELECT 1 FROM [users] WHERE [phone_number] = ?"
                : "SELECT 1 FROM [users] WHERE [phone_number] = ? AND [user_id] <> ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, phone);
            if (excludeUserId != null) {
                ps.setInt(2, excludeUserId);
            }
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    /**
     * Atomically registers a new CUSTOMER account:
     * 1. INSERT [users]
     * 2. Ensure CUSTOMER role exists & INSERT [user_roles]
     * 3. INSERT initial EMAIL OTP in [user_verifications]
     */
    public int registerCustomer(User user, String otpCode, LocalDateTime otpExpiresAt) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String insertUserSql = """
                    INSERT INTO [users] ([email], [phone_number], [password_hash], [full_name], [dob], [status])
                    VALUES (?, ?, ?, ?, ?, 'ACTIVE')
                    """;
            int newUserId;
            try (PreparedStatement ps = conn.prepareStatement(insertUserSql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setNString(1, user.getEmail());
                setNullableNString(ps, 2, user.getPhoneNumber());
                ps.setNString(3, user.getPasswordHash());
                ps.setNString(4, user.getFullName());
                setNullableDate(ps, 5, user.getDob());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) {
                        throw new SQLException("Failed to retrieve generated user_id.");
                    }
                    newUserId = keys.getInt(1);
                }
            }

            int customerRoleId = roleDAO.ensureRoleExists(
                    conn,
                    RoleConstants.CUSTOMER,
                    "Khách hàng",
                    "Khách hàng đặt bàn và sử dụng dịch vụ hẹn hò"
            );

            String insertRoleSql = "INSERT INTO [user_roles] ([user_id], [role_id]) VALUES (?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(insertRoleSql)) {
                ps.setInt(1, newUserId);
                ps.setInt(2, customerRoleId);
                ps.executeUpdate();
            }

            String insertOtpSql = """
                    INSERT INTO [user_verifications] ([user_id], [type], [code], [expires_at], [is_verified])
                    VALUES (?, 'EMAIL', ?, ?, 0)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(insertOtpSql)) {
                ps.setInt(1, newUserId);
                ps.setString(2, otpCode);
                setNullableTimestamp(ps, 3, otpExpiresAt);
                ps.executeUpdate();
            }

            return newUserId;
        });
    }

    /**
     * Registers a CUSTOMER account signed up via Google OAuth with EMAIL already verified.
     */
    /** Tim tai khoan theo so dien thoai (dung khi dat ban tai quay / check-in). */
    public User findByPhone(String phone) throws SQLException {
        String sql = "SELECT TOP 1 * FROM [users] WHERE [phone_number] = ? ORDER BY [user_id] ASC";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, phone);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    User user = mapUser(rs);
                    user.setRoles(roleDAO.findRolesByUserId(conn, user.getUserId()));
                    return user;
                }
            }
        }
        return null;
    }

    /**
     * Khach vang lai lan truoc khong cho email (ho so mang email tam walkin.*@guest.lamour.local), lan nay cho email that:
     * dien email that vao ho so de khach nhan duoc email xac nhan / cam on / moi danh gia.
     * Chi doi khi email moi chua thuoc tai khoan nao khac. Tra ve true neu da cap nhat.
     */
    public boolean replaceGuestPlaceholderEmail(int userId, String realEmail) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     UPDATE [users] SET [email] = ?
                     WHERE [user_id] = ? AND [email] LIKE N'%@guest.lamour.local'
                       AND NOT EXISTS (SELECT 1 FROM [users] o WHERE o.[email] = ? AND o.[user_id] <> ?)
                     """)) {
            ps.setNString(1, realEmail);
            ps.setInt(2, userId);
            ps.setNString(3, realEmail);
            ps.setInt(4, userId);
            return ps.executeUpdate() > 0;
        }
    }

    /**
     * Tao nhanh tai khoan khach hang khi Quan ly / Nhan vien dat ban ho (khach chua co tai khoan).
     * Email da duoc xac thuc san de khach co the dang nhap bang "Quen mat khau" ve sau.
     */
    public int createQuickCustomer(String fullName, String email, String phone, String passwordHash) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            int newUserId;
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [users] ([email], [phone_number], [password_hash], [full_name], [dob], [status])
                    VALUES (?, ?, ?, ?, NULL, 'ACTIVE')
                    """, Statement.RETURN_GENERATED_KEYS)) {
                ps.setNString(1, email);
                ps.setString(2, phone);
                ps.setNString(3, passwordHash);
                ps.setNString(4, fullName);
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed to retrieve generated user_id.");
                    newUserId = keys.getInt(1);
                }
            }
            int customerRoleId = roleDAO.ensureRoleExists(conn, RoleConstants.CUSTOMER, "Khách hàng",
                    "Khách hàng đặt bàn và sử dụng dịch vụ hẹn hò");
            try (PreparedStatement ps = conn.prepareStatement("INSERT INTO [user_roles] ([user_id], [role_id]) VALUES (?, ?)")) {
                ps.setInt(1, newUserId);
                ps.setInt(2, customerRoleId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [user_verifications] ([user_id], [type], [code], [is_verified], [expires_at])
                    VALUES (?, 'EMAIL', 'COUNTER', 1, DATEADD(YEAR, 10, GETDATE()))
                    """)) {
                ps.setInt(1, newUserId);
                ps.executeUpdate();
            }
            return newUserId;
        });
    }

    public int registerGoogleCustomer(User user) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String insertUserSql = """
                    INSERT INTO [users] ([email], [phone_number], [password_hash], [full_name], [dob], [status])
                    VALUES (?, NULL, ?, ?, NULL, 'ACTIVE')
                    """;
            int newUserId;
            try (PreparedStatement ps = conn.prepareStatement(insertUserSql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setNString(1, user.getEmail());
                ps.setNString(2, user.getPasswordHash());
                ps.setNString(3, user.getFullName());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed to retrieve generated user_id.");
                    newUserId = keys.getInt(1);
                }
            }

            int customerRoleId = roleDAO.ensureRoleExists(
                    conn,
                    RoleConstants.CUSTOMER,
                    "Khách hàng",
                    "Khách hàng đặt bàn và sử dụng dịch vụ hẹn hò"
            );
            try (PreparedStatement ps = conn.prepareStatement("INSERT INTO [user_roles] ([user_id], [role_id]) VALUES (?, ?)")) {
                ps.setInt(1, newUserId);
                ps.setInt(2, customerRoleId);
                ps.executeUpdate();
            }

            String verSql = """
                    INSERT INTO [user_verifications] ([user_id], [type], [code], [is_verified], [expires_at])
                    VALUES (?, 'EMAIL', 'GOOGLE', 1, DATEADD(YEAR, 10, GETDATE()))
                    """;
            try (PreparedStatement ps = conn.prepareStatement(verSql)) {
                ps.setInt(1, newUserId);
                ps.executeUpdate();
            }

            return newUserId;
        });
    }

    /**
     * Atomically creates a new staff account with assigned role(s) and logs to [staff_audit_logs].
     */
    public int createStaffAccount(User staff, List<Integer> roleIds, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String insertUserSql = """
                    INSERT INTO [users] ([email], [phone_number], [password_hash], [full_name], [dob], [status])
                    VALUES (?, ?, ?, ?, ?, 'ACTIVE')
                    """;
            int newStaffId;
            try (PreparedStatement ps = conn.prepareStatement(insertUserSql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setNString(1, staff.getEmail());
                setNullableNString(ps, 2, staff.getPhoneNumber());
                ps.setNString(3, staff.getPasswordHash());
                ps.setNString(4, staff.getFullName());
                setNullableDate(ps, 5, staff.getDob());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) {
                        throw new SQLException("Failed to retrieve generated staff user_id.");
                    }
                    newStaffId = keys.getInt(1);
                }
            }

            String insertRoleSql = "INSERT INTO [user_roles] ([user_id], [role_id]) VALUES (?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(insertRoleSql)) {
                for (Integer roleId : roleIds) {
                    ps.setInt(1, newStaffId);
                    ps.setInt(2, roleId);
                    ps.addBatch();
                }
                ps.executeBatch();
            }

            logStaffAudit(conn, actorStaffId, "CREATE", "users", newStaffId,
                    "Tạo tài khoản nhân sự: " + staff.getFullName() + " (" + staff.getEmail() + ")");
            return newStaffId;
        });
    }

    public void updateProfile(int userId, String fullName, String phoneNumber, LocalDate dob) throws SQLException {
        String sql = """
                UPDATE [users]
                SET [full_name] = ?, [phone_number] = ?, [dob] = ?, [updated_at] = GETDATE()
                WHERE [user_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, fullName);
            setNullableNString(ps, 2, phoneNumber);
            setNullableDate(ps, 3, dob);
            ps.setInt(4, userId);
            ps.executeUpdate();
        }
    }

    public void updateStaffInfo(int targetUserId, String fullName, String email, String phoneNumber,
                                LocalDate dob, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = """
                    UPDATE [users]
                    SET [full_name] = ?, [email] = ?, [phone_number] = ?, [dob] = ?, [updated_at] = GETDATE()
                    WHERE [user_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setNString(1, fullName);
                ps.setNString(2, email);
                setNullableNString(ps, 3, phoneNumber);
                setNullableDate(ps, 4, dob);
                ps.setInt(5, targetUserId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "users", targetUserId,
                    "Cập nhật thông tin nhân sự #" + targetUserId + " (" + fullName + ")");
        });
    }

    public void updateAvatar(int userId, String avatarUrl) throws SQLException {
        String sql = "UPDATE [users] SET [avatar_url] = ?, [updated_at] = GETDATE() WHERE [user_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, avatarUrl);
            ps.setInt(2, userId);
            ps.executeUpdate();
        }
    }

    public void updatePassword(int userId, String newPasswordHash) throws SQLException {
        String sql = "UPDATE [users] SET [password_hash] = ?, [updated_at] = GETDATE() WHERE [user_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, newPasswordHash);
            ps.setInt(2, userId);
            ps.executeUpdate();
        }
    }

    /**
     * Atomically locks or unlocks a user account and logs the action into [staff_audit_logs].
     */
    public void updateAccountStatus(int targetUserId, String newStatus, int actorStaffId, String reason) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = "UPDATE [users] SET [status] = ?, [updated_at] = GETDATE() WHERE [user_id] = ?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setNString(1, newStatus);
                ps.setInt(2, targetUserId);
                ps.executeUpdate();
            }
            String action = BookingStatus.USER_LOCKED.equals(newStatus) ? "LOCK_ACCOUNT" : "UNLOCK_ACCOUNT";
            logStaffAudit(conn, actorStaffId, action, "users", targetUserId, reason);
        });
    }

    /**
     * Searches customers (users holding CUSTOMER role, or all users with bookings if customerOnly is false).
     */
    public List<User> searchCustomers(String keyword, String statusFilter) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT DISTINCT u.*
                FROM [users] u
                INNER JOIN [user_roles] ur ON u.[user_id] = ur.[user_id]
                INNER JOIN [roles] r ON ur.[role_id] = r.[role_id]
                WHERE r.[role_code] = 'CUSTOMER'
                """);
        List<Object> params = new ArrayList<>();
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (u.[full_name] LIKE ? OR u.[email] LIKE ? OR u.[phone_number] LIKE ?) ");
            String pattern = "%" + keyword.trim() + "%";
            params.add(pattern);
            params.add(pattern);
            params.add(pattern);
        }
        if (statusFilter != null && !statusFilter.isBlank()) {
            sql.append(" AND u.[status] = ? ");
            params.add(statusFilter.trim());
        }
        sql.append(" ORDER BY u.[created_at] DESC");

        return executeUserListQuery(sql.toString(), params);
    }

    /**
     * Searches internal staff accounts (any role other than CUSTOMER).
     */
    public List<User> searchStaff(String keyword, String roleCodeFilter, String statusFilter) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT DISTINCT u.*
                FROM [users] u
                INNER JOIN [user_roles] ur ON u.[user_id] = ur.[user_id]
                INNER JOIN [roles] r ON ur.[role_id] = r.[role_id]
                WHERE r.[role_code] <> 'CUSTOMER'
                """);
        List<Object> params = new ArrayList<>();
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (u.[full_name] LIKE ? OR u.[email] LIKE ? OR u.[phone_number] LIKE ?) ");
            String pattern = "%" + keyword.trim() + "%";
            params.add(pattern);
            params.add(pattern);
            params.add(pattern);
        }
        if (roleCodeFilter != null && !roleCodeFilter.isBlank()) {
            sql.append(" AND r.[role_code] = ? ");
            params.add(roleCodeFilter.trim());
        }
        if (statusFilter != null && !statusFilter.isBlank()) {
            sql.append(" AND u.[status] = ? ");
            params.add(statusFilter.trim());
        }
        sql.append(" ORDER BY u.[user_id] ASC");

        return executeUserListQuery(sql.toString(), params);
    }

    public List<User> findAllUsersWithRoles(String keyword) throws SQLException {
        StringBuilder sql = new StringBuilder("SELECT u.* FROM [users] u WHERE 1=1 ");
        List<Object> params = new ArrayList<>();
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (u.[full_name] LIKE ? OR u.[email] LIKE ? OR u.[phone_number] LIKE ?) ");
            String pattern = "%" + keyword.trim() + "%";
            params.add(pattern);
            params.add(pattern);
            params.add(pattern);
        }
        sql.append(" ORDER BY u.[user_id] ASC");
        return executeUserListQuery(sql.toString(), params);
    }

    public List<CustomerHistoryDTO.BookingSummary> findBookingHistoryByUserId(int userId) throws SQLException {
        String sql = """
                SELECT b.[booking_id], b.[booking_code], b.[booking_date], b.[guest_count], b.[booking_status],
                       r.[restaurant_name], t.[table_number], ts.[slot_name],
                       ISNULL(bs.[total_amount], 0) AS total_amount
                FROM [bookings] b
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                LEFT JOIN [booking_bill_summaries] bs ON b.[booking_id] = bs.[booking_id]
                WHERE b.[user_id] = ?
                ORDER BY b.[created_at] DESC
                """;
        List<CustomerHistoryDTO.BookingSummary> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    CustomerHistoryDTO.BookingSummary item = new CustomerHistoryDTO.BookingSummary();
                    item.setBookingId(rs.getInt("booking_id"));
                    item.setBookingCode(rs.getString("booking_code"));
                    item.setBookingDate(getLocalDate(rs, "booking_date"));
                    item.setGuestCount(rs.getInt("guest_count"));
                    item.setBookingStatus(rs.getNString("booking_status"));
                    item.setRestaurantName(rs.getNString("restaurant_name"));
                    item.setTableNumber(rs.getString("table_number"));
                    item.setSlotName(rs.getNString("slot_name"));
                    item.setTotalAmount(getBigDecimalOrZero(rs, "total_amount"));
                    list.add(item);
                }
            }
        }
        return list;
    }

    public List<CustomerHistoryDTO.PaymentSummary> findPaymentHistoryByUserId(int userId) throws SQLException {
        String sql = """
                SELECT bp.[payment_id], bp.[booking_id], b.[booking_code],
                       bp.[payment_type], bp.[payment_method], bp.[transaction_code],
                       bp.[amount], bp.[payment_status], bp.[paid_at]
                FROM [booking_payments] bp
                INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                WHERE b.[user_id] = ?
                ORDER BY bp.[payment_id] DESC
                """;
        List<CustomerHistoryDTO.PaymentSummary> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    CustomerHistoryDTO.PaymentSummary item = new CustomerHistoryDTO.PaymentSummary();
                    item.setPaymentId(rs.getInt("payment_id"));
                    item.setBookingId(rs.getInt("booking_id"));
                    item.setBookingCode(rs.getString("booking_code"));
                    item.setPaymentType(rs.getString("payment_type"));
                    item.setPaymentMethod(rs.getString("payment_method"));
                    item.setTransactionCode(rs.getString("transaction_code"));
                    item.setAmount(getBigDecimalOrZero(rs, "amount"));
                    item.setPaymentStatus(rs.getString("payment_status"));
                    item.setPaidAt(getLocalDateTime(rs, "paid_at"));
                    list.add(item);
                }
            }
        }
        return list;
    }

    /**
     * Live KPI metrics for Admin Dashboard sourced directly from RomanticDiningStore.
     */
    public Map<String, Object> getDashboardOverviewCounts() throws SQLException {
        String sql = """
                SELECT
                    (SELECT COUNT(DISTINCT ur.[user_id]) FROM [user_roles] ur JOIN [roles] r ON ur.[role_id] = r.[role_id] WHERE r.[role_code] = 'CUSTOMER') AS total_customers,
                    (SELECT COUNT(DISTINCT ur.[user_id]) FROM [user_roles] ur JOIN [roles] r ON ur.[role_id] = r.[role_id] WHERE r.[role_code] <> 'CUSTOMER') AS total_staff,
                    (SELECT COUNT(*) FROM [bookings]) AS total_bookings,
                    (SELECT COUNT(*) FROM [bookings] WHERE [booking_status] = 'PENDING') AS pending_bookings,
                    (SELECT COUNT(*) FROM [restaurants] WHERE [status] = 'ACTIVE') AS active_restaurants,
                    (SELECT ISNULL(SUM([amount]), 0) FROM [booking_payments] WHERE [payment_status] = 'PAID') AS paid_revenue,
                    (SELECT COUNT(*) FROM [customer_complaints] WHERE [status] IN ('OPEN', 'INVESTIGATING')) AS open_complaints
                """;
        Map<String, Object> metrics = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                metrics.put("totalCustomers", rs.getInt("total_customers"));
                metrics.put("totalStaff", rs.getInt("total_staff"));
                metrics.put("totalBookings", rs.getInt("total_bookings"));
                metrics.put("pendingBookings", rs.getInt("pending_bookings"));
                metrics.put("activeRestaurants", rs.getInt("active_restaurants"));
                metrics.put("paidRevenue", rs.getBigDecimal("paid_revenue") != null ? rs.getBigDecimal("paid_revenue") : BigDecimal.ZERO);
                metrics.put("openComplaints", rs.getInt("open_complaints"));
            }
        }
        return metrics;
    }

    private List<User> executeUserListQuery(String sql, List<Object> params) throws SQLException {
        List<User> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            for (int i = 0; i < params.size(); i++) {
                ps.setNString(i + 1, String.valueOf(params.get(i)));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    User u = mapUser(rs);
                    list.add(u);
                }
            }
            for (User u : list) {
                List<Role> roles = roleDAO.findRolesByUserId(conn, u.getUserId());
                u.setRoles(roles);
            }
        }
        return list;
    }

    public static User mapUser(ResultSet rs) throws SQLException {
        User u = new User();
        u.setUserId(rs.getInt("user_id"));
        u.setEmail(rs.getNString("email"));
        u.setPhoneNumber(rs.getString("phone_number"));
        u.setPasswordHash(rs.getNString("password_hash"));
        u.setFullName(rs.getNString("full_name"));
        u.setAvatarUrl(rs.getNString("avatar_url"));
        u.setDob(getLocalDate(rs, "dob"));
        u.setStatus(rs.getNString("status"));
        u.setCreatedAt(getLocalDateTime(rs, "created_at"));
        u.setUpdatedAt(getLocalDateTime(rs, "updated_at"));
        return u;
    }

    /**
     * Goi y tai khoan khach (dat ban ho): tim theo mot phan email / so dien thoai / ho ten.
     * Tai khoan chua luu SDT (vd. dang ky bang Google) -> lay SDT cua lan dat ban gan nhat.
     */
    /** Dieu kien "co tai khoan web that": khach dang hoat dong, khong phai ho so vang lai tao tu dong (giong suggestCustomers). */
    private static final String REAL_ACCOUNT_SQL = """
            u.[status] = 'ACTIVE' AND (u.[email] IS NULL OR u.[email] NOT LIKE N'%@guest.lamour.local')
            AND EXISTS (SELECT 1 FROM [user_roles] ur INNER JOIN [roles] r ON r.[role_id] = ur.[role_id]
                        WHERE ur.[user_id] = u.[user_id] AND r.[role_code] = 'CUSTOMER')""";

    /**
     * The khach cho cac danh sach quan tri: tra ve {users: {userId: {...}}, bookings: {bookingId: userId}}.
     * Chi khach co tai khoan web that moi co trong "users" (khach vang lai chi hien ten, khong avatar).
     */
    public Map<String, Object> findCustomerCards(List<Integer> userIds, List<Integer> bookingIds) throws SQLException {
        Map<String, Object> bookings = new LinkedHashMap<>();
        Map<String, Object> users = new LinkedHashMap<>();
        java.util.Set<Integer> ids = new java.util.LinkedHashSet<>(userIds);
        try (Connection conn = DBContext.getConnection()) {
            if (!bookingIds.isEmpty()) {
                String in = String.join(",", java.util.Collections.nCopies(bookingIds.size(), "?"));
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT [booking_id], [user_id] FROM [bookings] WHERE [user_id] IS NOT NULL AND [booking_id] IN (" + in + ")")) {
                    for (int i = 0; i < bookingIds.size(); i++) ps.setInt(i + 1, bookingIds.get(i));
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            bookings.put(String.valueOf(rs.getInt("booking_id")), rs.getInt("user_id"));
                            ids.add(rs.getInt("user_id"));
                        }
                    }
                }
            }
            if (!ids.isEmpty()) {
                List<Integer> list = new ArrayList<>(ids);
                String in = String.join(",", java.util.Collections.nCopies(list.size(), "?"));
                try (PreparedStatement ps = conn.prepareStatement("SELECT u.[user_id], u.[full_name], u.[avatar_url] FROM [users] u WHERE u.[user_id] IN ("
                        + in + ") AND " + REAL_ACCOUNT_SQL)) {
                    for (int i = 0; i < list.size(); i++) ps.setInt(i + 1, list.get(i));
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            Map<String, Object> m = new LinkedHashMap<>();
                            m.put("fullName", rs.getNString("full_name"));
                            m.put("avatarUrl", rs.getNString("avatar_url"));
                            users.put(String.valueOf(rs.getInt("user_id")), m);
                        }
                    }
                }
            }
        }
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("users", users);
        out.put("bookings", bookings);
        return out;
    }

    /** Chi tiet 1 khach co tai khoan (bam vao avatar): null neu khong phai tai khoan web that. */
    public Map<String, Object> findCustomerCardDetail(int userId) throws SQLException {
        String sql = """
                SELECT u.[user_id], u.[full_name], u.[email], u.[phone_number], u.[avatar_url], u.[dob], u.[created_at],
                       (SELECT COUNT(*) FROM [bookings] b WHERE b.[user_id] = u.[user_id]) AS booking_count,
                       (SELECT COUNT(*) FROM [bookings] b WHERE b.[user_id] = u.[user_id] AND b.[booking_status] = 'COMPLETED') AS completed_count,
                       (SELECT MAX(b.[booking_date]) FROM [bookings] b WHERE b.[user_id] = u.[user_id] AND b.[booking_status] = 'COMPLETED') AS last_visit
                FROM [users] u
                WHERE u.[user_id] = ? AND """ + REAL_ACCOUNT_SQL;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("userId", rs.getInt("user_id"));
                m.put("fullName", rs.getNString("full_name"));
                m.put("email", rs.getNString("email"));
                m.put("phone", rs.getString("phone_number"));
                m.put("avatarUrl", rs.getNString("avatar_url"));
                m.put("dob", rs.getDate("dob") != null ? rs.getDate("dob").toLocalDate().toString() : null);
                m.put("createdAt", rs.getTimestamp("created_at") != null ? rs.getTimestamp("created_at").toLocalDateTime().toLocalDate().toString() : null);
                m.put("bookingCount", rs.getInt("booking_count"));
                m.put("completedCount", rs.getInt("completed_count"));
                m.put("lastVisit", rs.getDate("last_visit") != null ? rs.getDate("last_visit").toLocalDate().toString() : null);
                return m;
            }
        }
    }

    public List<java.util.Map<String, Object>> suggestCustomers(String q, int limit) throws SQLException {
        List<java.util.Map<String, Object>> list = new ArrayList<>();
        if (q == null || q.isBlank()) return list;
        String kw = q.trim();
        String digits = kw.replaceAll("[\s.]", "");
        String sql = """
                SELECT TOP (?) u.[user_id], u.[full_name], u.[email], u.[avatar_url],
                       COALESCE(NULLIF(LTRIM(RTRIM(u.[phone_number])), ''),
                                (SELECT TOP 1 b.[booker_phone] FROM [bookings] b
                                 WHERE b.[user_id] = u.[user_id] AND b.[booker_phone] IS NOT NULL
                                 ORDER BY b.[booking_id] DESC)) AS phone
                FROM [users] u
                WHERE u.[status] = 'ACTIVE'
                  AND (u.[email] IS NULL OR u.[email] NOT LIKE N'%@guest.lamour.local')
                  AND EXISTS (SELECT 1 FROM [user_roles] ur INNER JOIN [roles] r ON r.[role_id] = ur.[role_id]
                              WHERE ur.[user_id] = u.[user_id] AND r.[role_code] = 'CUSTOMER')
                  AND (u.[email] LIKE ? OR u.[full_name] LIKE ? OR u.[phone_number] LIKE ?)
                ORDER BY CASE WHEN u.[email] = ? OR u.[phone_number] = ? THEN 0
                              WHEN u.[email] LIKE ? OR u.[phone_number] LIKE ? THEN 1 ELSE 2 END,
                         u.[full_name]
                """;
        String like = "%" + kw.replace("[", "[[]").replace("%", "[%]").replace("_", "[_]") + "%";
        String prefix = kw.replace("[", "[[]").replace("%", "[%]").replace("_", "[_]") + "%";
        // Chi so khop SDT khi tu khoa la day so (tranh "%%" khop moi tai khoan)
        String digitLike = digits.matches("\\d{3,}") ? "%" + digits + "%" : like;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, Math.max(1, Math.min(limit, 20)));
            ps.setNString(2, like);
            ps.setNString(3, like);
            ps.setNString(4, digitLike);
            ps.setNString(5, kw);
            ps.setNString(6, digits);
            ps.setNString(7, prefix);
            ps.setNString(8, prefix);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    java.util.Map<String, Object> m = new java.util.LinkedHashMap<>();
                    m.put("userId", rs.getInt("user_id"));
                    m.put("fullName", rs.getString("full_name"));
                    m.put("email", rs.getString("email"));
                    m.put("phone", rs.getString("phone"));
                    m.put("avatarUrl", rs.getNString("avatar_url"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /**
     * Ho so khach tam (email @guest.lamour.local, tao khi dat ban tai quay) nhuong SDT cho tai khoan khach dang ky that:
     * cot phone_number la UNIQUE (chi cho 1 NULL) -> doi sang ma "G" + user_id khong phai SDT hop le.
     */
    public void releaseGuestPhone(int guestUserId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     UPDATE [users] SET [phone_number] = 'G' + CAST([user_id] AS VARCHAR(12)), [updated_at] = SYSDATETIME()
                     WHERE [user_id] = ? AND [email] LIKE '%@guest.lamour.local'
                     """)) {
            ps.setInt(1, guestUserId);
            ps.executeUpdate();
        }
    }

    /** SDT -> 10 chu so bat dau bang 0 (chap nhan +84 / 84); khong hop le -> null. */
    private static String tenDigits(String phone) {
        String digits = phone == null ? "" : phone.replaceAll("\\D", "");
        if (digits.startsWith("84") && digits.length() == 11) digits = "0" + digits.substring(2);
        return digits.length() == 10 ? digits : null;
    }

    private static final String COUNTER_BOOKING_MATCH = """
            b.[booking_channel] IN ('WALK_IN', 'ADMIN') AND u.[email] LIKE '%@guest.lamour.local'
              AND RIGHT(REPLACE(REPLACE(REPLACE(REPLACE(b.[booker_phone], ' ', ''), '.', ''), '-', ''), '+', ''), 9) = ?
            """;

    /** So don dat tai quay / dat ho (WALK_IN, ADMIN) dang nam o ho so khach tam co SDT nguoi dat trung SDT nay. */
    public int countClaimableCounterBookings(String phone) throws SQLException {
        String digits = tenDigits(phone);
        if (digits == null) return 0;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT COUNT(*) FROM [bookings] b INNER JOIN [users] u ON u.[user_id] = b.[user_id] WHERE " + COUNTER_BOOKING_MATCH)) {
            ps.setString(1, digits.substring(1));
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    /**
     * Khach da chung minh so huu don (biet ma don + SDT tai khoan trung SDT nguoi dat): chuyen cac don dat tai quay / dat ho
     * cua CUNG ho so khach tam do (email @guest.lamour.local) co SDT nguoi dat trung SDT sang tai khoan cua khach.
     * Khong bao gio dong vao don cua tai khoan that.
     * @return so don da chuyen
     */
    public int claimCounterBookings(int newUserId, int guestHolderId, String phone) throws SQLException {
        String digits = tenDigits(phone);
        if (digits == null || newUserId == guestHolderId) return 0;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE b SET b.[user_id] = ? FROM [bookings] b INNER JOIN [users] u ON u.[user_id] = b.[user_id] "
                             + "WHERE b.[user_id] = ? AND " + COUNTER_BOOKING_MATCH)) {
            ps.setInt(1, newUserId);
            ps.setInt(2, guestHolderId);
            ps.setString(3, digits.substring(1));
            return ps.executeUpdate();
        }
    }
}
