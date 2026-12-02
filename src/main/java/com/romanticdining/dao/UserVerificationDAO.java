package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.UserVerification;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDateTime;

/**
 * DAO for [user_verifications] handling EMAIL, PHONE, and RECOVERY OTP workflows.
 */
public class UserVerificationDAO extends BaseDAO {

    public int createOtp(int userId, String type, String code, LocalDateTime expiresAt) throws SQLException {
        String sql = """
                INSERT INTO [user_verifications] ([user_id], [type], [code], [expires_at], [is_verified])
                VALUES (?, ?, ?, ?, 0)
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setInt(1, userId);
            ps.setNString(2, type);
            ps.setString(3, code);
            setNullableTimestamp(ps, 4, expiresAt);
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                return keys.next() ? keys.getInt(1) : 0;
            }
        }
    }

    public UserVerification findValidOtp(int userId, String type, String code) throws SQLException {
        String sql = """
                SELECT TOP 1 *
                FROM [user_verifications]
                WHERE [user_id] = ?
                  AND [type] = ?
                  AND [code] = ?
                  AND [is_verified] = 0
                  AND [expires_at] > GETDATE()
                ORDER BY [verification_id] DESC
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setNString(2, type);
            ps.setString(3, code);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        }
    }

    public boolean verifyOtp(int userId, String type, String code) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String selectSql = """
                    SELECT TOP 1 [verification_id]
                    FROM [user_verifications]
                    WHERE [user_id] = ? AND [type] = ? AND [code] = ?
                      AND [is_verified] = 0 AND [expires_at] > GETDATE()
                    ORDER BY [verification_id] DESC
                    """;
            Integer verificationId = null;
            try (PreparedStatement ps = conn.prepareStatement(selectSql)) {
                ps.setInt(1, userId);
                ps.setNString(2, type);
                ps.setString(3, code);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        verificationId = rs.getInt("verification_id");
                    }
                }
            }
            if (verificationId == null) {
                return false;
            }
            String updateSql = "UPDATE [user_verifications] SET [is_verified] = 1 WHERE [verification_id] = ?";
            try (PreparedStatement ps = conn.prepareStatement(updateSql)) {
                ps.setInt(1, verificationId);
                ps.executeUpdate();
            }
            return true;
        });
    }

    /**
     * Atomically verifies a RECOVERY OTP and updates the user's password hash in a single transaction.
     */
    public boolean resetPasswordWithOtp(int userId, String code, String newPasswordHash) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String selectSql = """
                    SELECT TOP 1 [verification_id]
                    FROM [user_verifications]
                    WHERE [user_id] = ? AND [type] = 'RECOVERY' AND [code] = ?
                      AND [is_verified] = 0 AND [expires_at] > GETDATE()
                    ORDER BY [verification_id] DESC
                    """;
            Integer verificationId = null;
            try (PreparedStatement ps = conn.prepareStatement(selectSql)) {
                ps.setInt(1, userId);
                ps.setString(2, code);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        verificationId = rs.getInt("verification_id");
                    }
                }
            }
            if (verificationId == null) {
                return false;
            }

            String updatePassSql = "UPDATE [users] SET [password_hash] = ?, [updated_at] = GETDATE() WHERE [user_id] = ?";
            try (PreparedStatement ps = conn.prepareStatement(updatePassSql)) {
                ps.setNString(1, newPasswordHash);
                ps.setInt(2, userId);
                ps.executeUpdate();
            }

            String markSql = "UPDATE [user_verifications] SET [is_verified] = 1 WHERE [verification_id] = ?";
            try (PreparedStatement ps = conn.prepareStatement(markSql)) {
                ps.setInt(1, verificationId);
                ps.executeUpdate();
            }
            return true;
        });
    }

    public boolean isTypeVerified(int userId, String type) throws SQLException {
        String sql = "SELECT TOP 1 1 FROM [user_verifications] WHERE [user_id] = ? AND [type] = ? AND [is_verified] = 1";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setNString(2, type);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    public void markTypeVerifiedInstant(int userId, String type) throws SQLException {
        String sql = """
                INSERT INTO [user_verifications] ([user_id], [type], [code], [is_verified], [expires_at])
                VALUES (?, ?, 'GOOGLE', 1, DATEADD(YEAR, 10, GETDATE()))
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setNString(2, type);
            ps.executeUpdate();
        }
    }

    private static UserVerification mapRow(ResultSet rs) throws SQLException {
        UserVerification v = new UserVerification();
        v.setVerificationId(rs.getInt("verification_id"));
        v.setUserId(rs.getInt("user_id"));
        v.setType(rs.getNString("type"));
        v.setCode(rs.getString("code"));
        v.setExpiresAt(getLocalDateTime(rs, "expires_at"));
        v.setVerified(rs.getBoolean("is_verified"));
        return v;
    }
}
