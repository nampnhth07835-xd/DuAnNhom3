package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.Role;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * DAO for [roles] and [user_roles] supporting RBAC management with atomic transactions and audit logging.
 */
public class RoleDAO extends BaseDAO {

    public List<Role> findAll() throws SQLException {
        String sql = "SELECT [role_id], [role_code], [role_name], [description] FROM [roles] "
                + "WHERE [role_code] IN ('ADMIN', 'STAFF', 'CUSTOMER') ORDER BY [role_id] ASC";
        List<Role> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(mapRole(rs));
            }
        }
        return list;
    }

    public List<Role> findStaffRoles() throws SQLException {
        String sql = """
                SELECT [role_id], [role_code], [role_name], [description]
                FROM [roles]
                WHERE [role_code] IN ('ADMIN', 'STAFF')
                ORDER BY [role_id] ASC
                """;
        List<Role> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(mapRole(rs));
            }
        }
        return list;
    }

    public Role findById(int roleId) throws SQLException {
        String sql = "SELECT [role_id], [role_code], [role_name], [description] FROM [roles] WHERE [role_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, roleId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRole(rs) : null;
            }
        }
    }

    public Role findByCode(String roleCode) throws SQLException {
        String sql = "SELECT [role_id], [role_code], [role_name], [description] FROM [roles] WHERE [role_code] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, roleCode);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRole(rs) : null;
            }
        }
    }

    public List<Role> findRolesByUserId(int userId) throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            return findRolesByUserId(conn, userId);
        }
    }

    public List<Role> findRolesByUserId(Connection conn, int userId) throws SQLException {
        String sql = """
                SELECT r.[role_id], r.[role_code], r.[role_name], r.[description]
                FROM [roles] r
                INNER JOIN [user_roles] ur ON r.[role_id] = ur.[role_id]
                WHERE ur.[user_id] = ?
                ORDER BY r.[role_id] ASC
                """;
        List<Role> roles = new ArrayList<>();
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    roles.add(mapRole(rs));
                }
            }
        }
        return roles;
    }

    /**
     * Returns role_id -> user count map for RBAC overview screen.
     */
    public Map<Integer, Integer> countUsersPerRole() throws SQLException {
        String sql = """
                SELECT r.[role_id], COUNT(ur.[user_id]) AS user_count
                FROM [roles] r
                LEFT JOIN [user_roles] ur ON r.[role_id] = ur.[role_id]
                GROUP BY r.[role_id]
                """;
        Map<Integer, Integer> counts = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                counts.put(rs.getInt("role_id"), rs.getInt("user_count"));
            }
        }
        return counts;
    }

    /**
     * Chuan hoa he thong ve 3 vai tro: ADMIN, STAFF, CUSTOMER.
     * Moi vai tro cu (Le tan, Phuc vu, Trang tri, Dau bep, Thu ngan, Dieu phoi...) duoc gop vao STAFF roi xoa.
     * Chay an toan nhieu lan (idempotent) khi khoi dong ung dung.
     * @return so vai tro cu da xoa
     */
    public int normalizeLegacyRoles() throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            boolean oldAuto = conn.getAutoCommit();
            conn.setAutoCommit(false);
            try {
                int staffRoleId = ensureRoleExists(conn, "STAFF", "Nhân viên",
                        "Nhân viên check-in tại quầy, phục vụ, trang trí và thu ngân");
                ensureRoleExists(conn, "CUSTOMER", "Khách hàng", "Khách hàng đặt bàn và sử dụng dịch vụ");

                String moveSql = """
                        INSERT INTO [user_roles] ([user_id], [role_id])
                        SELECT DISTINCT ur.[user_id], ?
                        FROM [user_roles] ur
                        INNER JOIN [roles] r ON ur.[role_id] = r.[role_id]
                        WHERE r.[role_code] NOT IN ('ADMIN', 'STAFF', 'CUSTOMER')
                          AND NOT EXISTS (
                              SELECT 1 FROM [user_roles] ur2
                              INNER JOIN [roles] r2 ON ur2.[role_id] = r2.[role_id]
                              WHERE ur2.[user_id] = ur.[user_id] AND r2.[role_code] IN ('ADMIN', 'STAFF')
                          )
                        """;
                try (PreparedStatement ps = conn.prepareStatement(moveSql)) {
                    ps.setInt(1, staffRoleId);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement("""
                        DELETE ur FROM [user_roles] ur
                        INNER JOIN [roles] r ON ur.[role_id] = r.[role_id]
                        WHERE r.[role_code] NOT IN ('ADMIN', 'STAFF', 'CUSTOMER')
                        """)) {
                    ps.executeUpdate();
                }
                int deleted;
                try (PreparedStatement ps = conn.prepareStatement(
                        "DELETE FROM [roles] WHERE [role_code] NOT IN ('ADMIN', 'STAFF', 'CUSTOMER')")) {
                    deleted = ps.executeUpdate();
                }
                conn.commit();
                return deleted;
            } catch (SQLException ex) {
                conn.rollback();
                throw ex;
            } finally {
                conn.setAutoCommit(oldAuto);
            }
        }
    }

    /**
     * Guarantees a system role (such as CUSTOMER) exists inside the active transaction,
     * returning its role_id even if the user only executed the base sqlduaan1.sql seed.
     */
    public int ensureRoleExists(Connection conn, String roleCode, String roleName, String description) throws SQLException {
        String selectSql = "SELECT [role_id] FROM [roles] WHERE [role_code] = ?";
        try (PreparedStatement ps = conn.prepareStatement(selectSql)) {
            ps.setString(1, roleCode);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt("role_id");
                }
            }
        }
        String insertSql = "INSERT INTO [roles] ([role_code], [role_name], [description]) VALUES (?, ?, ?)";
        try (PreparedStatement ps = conn.prepareStatement(insertSql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, roleCode);
            ps.setNString(2, roleName);
            ps.setNString(3, description);
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (keys.next()) {
                    return keys.getInt(1);
                }
            }
        }
        throw new SQLException("Failed to create or resolve role: " + roleCode);
    }

    /**
     * Atomically replaces all assigned roles for a target user and records an entry in [staff_audit_logs].
     */
    public void replaceUserRoles(int targetUserId, List<Integer> newRoleIds, int actorStaffId, String summaryNote)
            throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            // Chi thay vai tro noi bo (ADMIN / STAFF). Vai tro CUSTOMER (email nhan su tu mo tai khoan khach) duoc giu nguyen.
            String deleteSql = """
                    DELETE ur FROM [user_roles] ur
                    INNER JOIN [roles] r ON r.[role_id] = ur.[role_id]
                    WHERE ur.[user_id] = ? AND r.[role_code] IN ('ADMIN', 'STAFF')
                    """;
            try (PreparedStatement ps = conn.prepareStatement(deleteSql)) {
                ps.setInt(1, targetUserId);
                ps.executeUpdate();
            }

            String insertSql = "INSERT INTO [user_roles] ([user_id], [role_id]) VALUES (?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(insertSql)) {
                for (Integer roleId : newRoleIds) {
                    ps.setInt(1, targetUserId);
                    ps.setInt(2, roleId);
                    ps.addBatch();
                }
                ps.executeBatch();
            }

            logStaffAudit(conn, actorStaffId, "ROLE_CHANGE", "user_roles", targetUserId, summaryNote);
        });
    }

    /**
     * Assigns a single additional role to a user if not already assigned.
     */
    public void assignRole(int targetUserId, int roleId, int actorStaffId, String description) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String checkSql = "SELECT 1 FROM [user_roles] WHERE [user_id] = ? AND [role_id] = ?";
            try (PreparedStatement ps = conn.prepareStatement(checkSql)) {
                ps.setInt(1, targetUserId);
                ps.setInt(2, roleId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        return;
                    }
                }
            }
            String insertSql = "INSERT INTO [user_roles] ([user_id], [role_id]) VALUES (?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(insertSql)) {
                ps.setInt(1, targetUserId);
                ps.setInt(2, roleId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "ASSIGN_ROLE", "user_roles", targetUserId, description);
        });
    }

    public int countActiveAdmins() throws SQLException {
        String sql = """
                SELECT COUNT(DISTINCT u.[user_id])
                FROM [users] u
                INNER JOIN [user_roles] ur ON u.[user_id] = ur.[user_id]
                INNER JOIN [roles] r ON ur.[role_id] = r.[role_id]
                WHERE r.[role_code] = 'ADMIN' AND u.[status] = 'ACTIVE'
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            return rs.next() ? rs.getInt(1) : 0;
        }
    }

    public static Role mapRole(ResultSet rs) throws SQLException {
        Role role = new Role();
        role.setRoleId(rs.getInt("role_id"));
        role.setRoleCode(rs.getString("role_code"));
        role.setRoleName(rs.getNString("role_name"));
        role.setDescription(rs.getNString("description"));
        return role;
    }
}
