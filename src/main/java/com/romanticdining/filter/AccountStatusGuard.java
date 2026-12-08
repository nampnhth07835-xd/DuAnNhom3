package com.romanticdining.filter;

import com.romanticdining.config.DBContext;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Doc trang thai tai khoan (status + password_hash) tu DB, cache 5 giay cho moi userId,
 * de AuthFilter dang xuat ngay phien cua tai khoan vua bi khoa hoac vua doi mat khau (o thiet bi khac)
 * ma khong phai truy van DB o moi request.
 */
final class AccountStatusGuard {

    private static final long TTL_MS = 5_000L;
    private static final ConcurrentHashMap<Integer, Entry> CACHE = new ConcurrentHashMap<>();

    record Entry(boolean exists, String status, String passwordHash, long loadedAt) { }

    private AccountStatusGuard() { }

    /** Trang thai hien tai (cache 5 giay); null neu DB loi (khi do khong dang xuat ai). */
    static Entry current(int userId) {
        long now = System.currentTimeMillis();
        Entry e = CACHE.get(userId);
        if (e != null && now - e.loadedAt() < TTL_MS) return e;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT [status], [password_hash] FROM [users] WHERE [user_id] = ?")) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                e = rs.next() ? new Entry(true, rs.getNString("status"), rs.getNString("password_hash"), now)
                        : new Entry(false, null, null, now);
            }
            CACHE.put(userId, e);
            if (CACHE.size() > 5000) CACHE.clear();
            return e;
        } catch (Exception ex) {
            return null;
        }
    }

    /** Bo cache cua 1 tai khoan (VD: vua khoa / doi mat khau) de lan kiem tra sau doc lai ngay. */
    static void invalidate(int userId) {
        CACHE.remove(userId);
    }
}
