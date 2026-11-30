package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.StaffAuditLog;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO for [staff_audit_logs] enabling full operational auditing across all staff actions.
 */
public class StaffAuditLogDAO extends BaseDAO {

    public void recordStandalone(int staffId, String action, String targetTable, Integer targetId, String description)
            throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            logStaffAudit(conn, staffId, action, targetTable, targetId, description);
        }
    }

    public List<StaffAuditLog> searchLogs(Integer staffId,
                                          String action,
                                          String targetTable,
                                          LocalDate fromDate,
                                          LocalDate toDate,
                                          int limit) throws SQLException {
        int safeLimit = Math.max(1, Math.min(limit, 500));
        StringBuilder sql = new StringBuilder("SELECT TOP " + safeLimit + """
                 l.[log_id], l.[staff_id], l.[action], l.[target_table], l.[target_id],
                 l.[description], l.[created_at], u.[full_name] AS staff_name, u.[email] AS staff_email
                FROM [staff_audit_logs] l
                INNER JOIN [users] u ON l.[staff_id] = u.[user_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();

        if (staffId != null) {
            sql.append(" AND l.[staff_id] = ? ");
            params.add(staffId);
        }
        if (action != null && !action.isBlank()) {
            sql.append(" AND l.[action] = ? ");
            params.add(action.trim());
        }
        if (targetTable != null && !targetTable.isBlank()) {
            sql.append(" AND l.[target_table] = ? ");
            params.add(targetTable.trim());
        }
        if (fromDate != null) {
            sql.append(" AND l.[created_at] >= ? ");
            params.add(Date.valueOf(fromDate));
        }
        if (toDate != null) {
            sql.append(" AND l.[created_at] < DATEADD(DAY, 1, ?) ");
            params.add(Date.valueOf(toDate));
        }
        sql.append(" ORDER BY l.[created_at] DESC, l.[log_id] DESC");

        List<StaffAuditLog> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof Integer iv) {
                    ps.setInt(i + 1, iv);
                } else if (p instanceof Date dv) {
                    ps.setDate(i + 1, dv);
                } else {
                    ps.setString(i + 1, String.valueOf(p));
                }
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRow(rs));
                }
            }
        }
        return list;
    }

    public List<StaffAuditLog> findByStaffId(int staffId, int limit) throws SQLException {
        return searchLogs(staffId, null, null, null, null, limit);
    }

    public List<String> findDistinctTargetTables() throws SQLException {
        String sql = "SELECT DISTINCT [target_table] FROM [staff_audit_logs] ORDER BY [target_table] ASC";
        List<String> tables = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                tables.add(rs.getString("target_table"));
            }
        }
        return tables;
    }

    public List<String> findDistinctActions() throws SQLException {
        String sql = "SELECT DISTINCT [action] FROM [staff_audit_logs] ORDER BY [action] ASC";
        List<String> actions = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                actions.add(rs.getString("action"));
            }
        }
        return actions;
    }

    private static StaffAuditLog mapRow(ResultSet rs) throws SQLException {
        StaffAuditLog log = new StaffAuditLog();
        log.setLogId(rs.getInt("log_id"));
        log.setStaffId(rs.getInt("staff_id"));
        log.setAction(rs.getString("action"));
        log.setTargetTable(rs.getString("target_table"));
        log.setTargetId(getNullableInt(rs, "target_id"));
        log.setDescription(rs.getNString("description"));
        log.setCreatedAt(getLocalDateTime(rs, "created_at"));
        log.setStaffName(rs.getNString("staff_name"));
        log.setStaffEmail(rs.getNString("staff_email"));
        return log;
    }
}
