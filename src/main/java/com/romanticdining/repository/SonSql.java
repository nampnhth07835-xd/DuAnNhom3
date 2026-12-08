package com.romanticdining.repository;

import org.hibernate.Session;

import java.math.BigDecimal;
import java.sql.Date;
import java.sql.Time;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;

/** Tien ich SQL thuan (native query) dung chung cho cac repository Hibernate cua module son. */
final class SonSql {

    private SonSql() {}

    @SuppressWarnings("unchecked")
    static List<Object[]> rows(Session s, String sql, Object... params) {
        var q = s.createNativeQuery(sql);
        for (int i = 0; i < params.length; i++) q.setParameter(i + 1, params[i]);
        List<?> raw = q.getResultList();
        List<Object[]> out = new java.util.ArrayList<>(raw.size());
        for (Object r : raw) out.add(r instanceof Object[] arr ? arr : new Object[]{r});
        return out;
    }

    static Object one(Session s, String sql, Object... params) {
        List<Object[]> r = rows(s, sql, params);
        return r.isEmpty() ? null : r.get(0)[0];
    }

    static int exec(Session s, String sql, Object... params) {
        var q = s.createNativeMutationQuery(sql);
        for (int i = 0; i < params.length; i++) q.setParameter(i + 1, params[i]);
        return q.executeUpdate();
    }

    static Integer toInt(Object o) { return o instanceof Number n ? n.intValue() : null; }

    static BigDecimal toMoney(Object o) {
        if (o instanceof BigDecimal b) return b;
        if (o instanceof Number n) return new BigDecimal(n.toString());
        return BigDecimal.ZERO;
    }

    static String str(Object o) { return o != null ? o.toString() : null; }

    static LocalDate toDate(Object o) {
        if (o instanceof LocalDate d) return d;
        if (o instanceof Date d) return d.toLocalDate();
        if (o instanceof java.util.Date d) return new Date(d.getTime()).toLocalDate();
        return o != null ? LocalDate.parse(o.toString().substring(0, 10)) : null;
    }

    static LocalTime toTime(Object o) {
        if (o instanceof LocalTime t) return t;
        if (o instanceof Time t) return t.toLocalTime();
        if (o == null) return null;
        String v = o.toString();
        return LocalTime.parse(v.length() > 8 ? v.substring(0, 8) : v);
    }

    static LocalDateTime toDateTime(Object o) {
        if (o instanceof LocalDateTime t) return t;
        if (o instanceof Timestamp t) return t.toLocalDateTime();
        return null;
    }

    /** Ghi nhat ky thao tac nhan su (bang staff_audit_logs) trong cung transaction Hibernate. */
    static void staffAudit(Session s, Integer staffId, String action, String table, Integer targetId, String description) {
        if (staffId == null || staffId <= 0) return;
        exec(s, "INSERT INTO [staff_audit_logs] ([staff_id], [action], [target_table], [target_id], [description]) VALUES (?1, ?2, ?3, ?4, ?5)",
                staffId, action, table, targetId, description);
    }

    /** Dinh dang tien kieu "350.000đ". */
    static String vnd(BigDecimal v) {
        java.text.NumberFormat nf = java.text.NumberFormat.getIntegerInstance(new java.util.Locale("vi", "VN"));
        return nf.format(v != null ? v : BigDecimal.ZERO) + "đ";
    }
}
