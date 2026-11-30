package com.romanticdining.dao;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;

public abstract class BaseDAO {

    public static void logStaffAudit(Connection conn, int staffId, String action,
                                     String targetTable, Integer targetId, String description) throws SQLException {
        String sql = """
                INSERT INTO [staff_audit_logs] ([staff_id], [action], [target_table], [target_id], [description])
                VALUES (?, ?, ?, ?, ?)
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, staffId);
            ps.setString(2, action);
            ps.setString(3, targetTable);
            setNullableInt(ps, 4, targetId);
            ps.setNString(5, description);
            ps.executeUpdate();
        }
    }

    protected static Integer getNullableInt(ResultSet rs, String col) throws SQLException {
        int val = rs.getInt(col);
        return rs.wasNull() ? null : val;
    }

    protected static BigDecimal getBigDecimalOrZero(ResultSet rs, String col) throws SQLException {
        BigDecimal val = rs.getBigDecimal(col);
        return val != null ? val : BigDecimal.ZERO;
    }

    protected static LocalDate getLocalDate(ResultSet rs, String col) throws SQLException {
        Date d = rs.getDate(col);
        return d != null ? d.toLocalDate() : null;
    }

    protected static LocalTime getLocalTime(ResultSet rs, String col) throws SQLException {
        Time t = rs.getTime(col);
        return t != null ? t.toLocalTime() : null;
    }

    protected static LocalDateTime getLocalDateTime(ResultSet rs, String col) throws SQLException {
        Timestamp ts = rs.getTimestamp(col);
        return ts != null ? ts.toLocalDateTime() : null;
    }

    protected static void setNullableInt(PreparedStatement ps, int index, Integer value) throws SQLException {
        if (value == null) ps.setNull(index, Types.INTEGER); else ps.setInt(index, value);
    }

    protected static void setNullableBigDecimal(PreparedStatement ps, int index, BigDecimal value) throws SQLException {
        if (value == null) ps.setNull(index, Types.DECIMAL); else ps.setBigDecimal(index, value);
    }

    protected static void setNullableDate(PreparedStatement ps, int index, LocalDate value) throws SQLException {
        if (value == null) ps.setNull(index, Types.DATE); else ps.setDate(index, Date.valueOf(value));
    }

    protected static void setNullableTime(PreparedStatement ps, int index, LocalTime value) throws SQLException {
        if (value == null) ps.setNull(index, Types.TIME); else ps.setTime(index, Time.valueOf(value));
    }

    protected static void setNullableTimestamp(PreparedStatement ps, int index, LocalDateTime value) throws SQLException {
        if (value == null) ps.setNull(index, Types.TIMESTAMP); else ps.setTimestamp(index, Timestamp.valueOf(value));
    }

    protected static void setNullableNString(PreparedStatement ps, int index, String value) throws SQLException {
        if (value == null) ps.setNull(index, Types.NVARCHAR); else ps.setNString(index, value);
    }
}
