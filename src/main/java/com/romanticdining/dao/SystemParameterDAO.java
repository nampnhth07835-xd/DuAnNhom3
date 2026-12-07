package com.romanticdining.dao;

import com.romanticdining.config.DBContext;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Tham so he thong ([system_parameters]) do Admin chinh tai /admin/parameters.
 * Danh sach tham so duoc khai bao o {@link #DEFINITIONS} (moi tham so deu dang duoc code su dung);
 * gia tri doc tu CSDL co cache 30 giay de khong truy van moi request.
 */
public class SystemParameterDAO extends BaseDAO {

    public record ParamDef(String key, String group, String label, String type, String defaultValue,
                           Integer min, Integer max, String hint) {}

    public static final List<ParamDef> DEFINITIONS = List.of(
            new ParamDef("deposit_payment_minutes", "Đặt bàn & Thời gian", "Thời hạn chuyển khoản tiền cọc (phút)",
                    "NUMBER", "10", 3, 120, "Quá hạn chưa cọc, đơn có dịch vụ sẽ tự hủy và trả bàn."),
            new ParamDef("min_lead_minutes", "Đặt bàn & Thời gian", "Khách đặt online phải đặt trước giờ đến ít nhất (phút)",
                    "NUMBER", "30", 0, 1440, "Giờ đến sớm nhất khách chọn được = bây giờ + số phút này (để bếp, trang trí kịp chuẩn bị). "
                    + "0 = chỉ cần sau giờ hiện tại. Không áp dụng cho đặt nhanh tại quầy."),
            new ParamDef("max_advance_days", "Đặt bàn & Thời gian", "Số ngày tối đa khách được đặt trước",
                    "NUMBER", "10", 1, 365, "Giới hạn ngày xa nhất trên lịch đặt bàn."),
            new ParamDef("default_stay_hours", "Đặt bàn & Thời gian", "Thời lượng ngồi mặc định khi đặt tại quầy (giờ)",
                    "NUMBER", "2", 1, 8, "Dùng cho Đặt bàn nhanh / Đặt bàn cho khách khi không chọn thời lượng."),
            new ParamDef("free_stay_hours", "Đặt bàn & Thời gian", "Thời gian dùng bữa miễn phí bàn (giờ)",
                    "NUMBER", "2", 1, 12, "Ngồi trong thời gian này không thu phụ phí giờ và không bắt buộc cọc. Ngồi lâu hơn sẽ thu phụ phí và bắt buộc đặt cọc."),
            new ParamDef("extra_hour_fee", "Đặt bàn & Thời gian", "Phụ phí mỗi giờ ngồi thêm (đ)",
                    "NUMBER", "100000", 0, 10000000, "Tính theo từng 30 phút vượt quá thời gian miễn phí (nửa giờ = một nửa mức phí)."),
            new ParamDef("overtime_grace_minutes", "Đặt bàn & Thời gian", "Thời gian ân hạn trước khi tính phí ngồi quá giờ (phút)",
                    "NUMBER", "10", 0, 120, "Khách ngồi quá giờ đã đặt trong số phút này thì chưa tính phí. Quá mức này tính phụ phí theo từng 30 phút (theo Phụ phí mỗi giờ ngồi thêm)."),
            new ParamDef("max_stay_hours", "Đặt bàn & Thời gian", "Thời lượng dùng bữa tối đa (giờ)",
                    "NUMBER", "4", 1, 12, "Khách không được chọn thời gian ngồi dài hơn mức này."),
            new ParamDef("checkin_early_minutes", "Đặt bàn & Thời gian", "Cho phép check-in sớm trước giờ hẹn tối đa (phút)",
                    "NUMBER", "15", 0, 240, "VD: hẹn 19:00, đặt 15 thì từ 18:45 mới check-in được; đến sớm hơn hệ thống sẽ chặn."),
            new ParamDef("buffer_minutes", "Đặt bàn & Thời gian", "Thời gian dọn bàn giữa 2 lượt khách (phút)",
                    "NUMBER", "15", 0, 120, "Sau giờ kết thúc của đơn trước, bàn được giữ thêm số phút này để dọn dẹp rồi mới nhận đơn kế tiếp. 0 = cho đặt sát nút."),
            new ParamDef("bank_name", "Thanh toán QR", "Tên ngân hàng nhận tiền", "STRING", null, null, null,
                    "Hiển thị trên trang quét mã QR."),
            new ParamDef("bank_account", "Thanh toán QR", "Số tài khoản nhận tiền", "STRING", null, null, null, null),
            new ParamDef("bank_owner", "Thanh toán QR", "Chủ tài khoản", "STRING", null, null, null, null),
            new ParamDef("public_base_url", "Thanh toán QR", "Địa chỉ web cho điện thoại quét QR", "STRING", null, null, null,
                    "Để trống để tự dò IP Wi-Fi. Ví dụ: http://192.168.1.9:8080/romantic-dining-store hoặc link ngrok.")
    );

    /**
     * Key cu khong con dung trong code (da thay bang: deposit_payment_minutes, max_stay_hours, bank_name/bank_account/bank_owner).
     * Xoa khi khoi dong de trang Tham so khong con 2 key trung nghia. Ngan hang tren ma QR van lay tu bank_* hoac app.bank.* (db.properties).
     */
    static final List<String> LEGACY_KEYS = List.of(
            "deposit_timeout_minutes", "max_stay_minutes", "qr_bank_code", "qr_account_number", "qr_account_name");

    private static final long CACHE_TTL_MS = 30_000L;
    private static final Map<String, String> CACHE = new ConcurrentHashMap<>();
    private static volatile long cacheLoadedAt = 0L;

    /** Tao cac tham so con thieu voi gia tri mac dinh (chay khi khoi dong). */
    public void ensureDefaults() {
        String sql = """
                IF NOT EXISTS (SELECT 1 FROM [system_parameters] WHERE [param_key] = ?)
                    INSERT INTO [system_parameters] ([param_key], [param_value], [param_group], [label], [value_type], [updated_at])
                    VALUES (?, ?, ?, ?, ?, SYSDATETIME())
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            for (ParamDef d : DEFINITIONS) {
                if (d.defaultValue() == null) continue; // tham so ngan hang: de trong -> dung cau hinh app.properties
                ps.setString(1, d.key());
                ps.setString(2, d.key());
                ps.setNString(3, d.defaultValue());
                ps.setNString(4, d.group());
                ps.setNString(5, d.label());
                ps.setString(6, d.type());
                ps.executeUpdate();
            }
            removeLegacyKeys(conn);
        } catch (SQLException ignored) {
            // bang chua tao duoc -> dung gia tri mac dinh trong code
        }
        invalidate();
    }

    /** Xoa cac key cu trung nghia (idempotent - chay nhieu lan khong sao). */
    static int removeLegacyKeys(Connection conn) throws SQLException {
        String marks = String.join(", ", java.util.Collections.nCopies(LEGACY_KEYS.size(), "?"));
        try (PreparedStatement ps = conn.prepareStatement(
                "DELETE FROM [system_parameters] WHERE [param_key] IN (" + marks + ")")) {
            for (int i = 0; i < LEGACY_KEYS.size(); i++) ps.setString(i + 1, LEGACY_KEYS.get(i));
            return ps.executeUpdate();
        }
    }

    public Map<String, String> findAllValues() throws SQLException {
        Map<String, String> map = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT [param_key], [param_value] FROM [system_parameters]");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) map.put(rs.getString(1), rs.getNString(2));
        }
        return map;
    }

    /** Danh sach hien thi tren trang quan ly: dinh nghia + gia tri hien tai. */
    public List<Map<String, Object>> findForAdmin() throws SQLException {
        Map<String, String> values = findAllValues();
        List<Map<String, Object>> list = new ArrayList<>();
        for (ParamDef d : DEFINITIONS) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("key", d.key());
            m.put("group", d.group());
            m.put("label", d.label());
            m.put("type", d.type());
            m.put("min", d.min());
            m.put("max", d.max());
            m.put("hint", d.hint());
            m.put("defaultValue", d.defaultValue());
            m.put("value", values.getOrDefault(d.key(), d.defaultValue()));
            list.add(m);
        }
        return list;
    }

    /** Luu nhieu tham so; kiem tra kieu & khoang gia tri. */
    public void saveAll(Map<String, String> input, int actorStaffId) throws SQLException {
        Map<String, String> clean = new LinkedHashMap<>();
        for (ParamDef d : DEFINITIONS) {
            if (!input.containsKey(d.key())) continue;
            String raw = input.get(d.key());
            String v = raw == null ? "" : raw.trim();
            if ("NUMBER".equals(d.type())) {
                int n;
                try {
                    n = Integer.parseInt(v);
                } catch (NumberFormatException ex) {
                    throw new IllegalArgumentException("\"" + d.label() + "\" phải là số nguyên.");
                }
                if ((d.min() != null && n < d.min()) || (d.max() != null && n > d.max())) {
                    throw new IllegalArgumentException("\"" + d.label() + "\" phải trong khoảng " + d.min() + " – " + d.max() + ".");
                }
                v = String.valueOf(n);
            } else if (v.length() > 200) {
                throw new IllegalArgumentException("\"" + d.label() + "\" quá dài (tối đa 200 ký tự).");
            }
            clean.put(d.key(), v);
        }
        DBContext.executeInTransactionVoid(conn -> {
            String upsert = """
                    MERGE [system_parameters] AS t
                    USING (SELECT ? AS k) AS s ON t.[param_key] = s.k
                    WHEN MATCHED THEN UPDATE SET [param_value] = ?, [updated_at] = SYSDATETIME()
                    WHEN NOT MATCHED THEN INSERT ([param_key], [param_value], [param_group], [label], [value_type], [updated_at])
                         VALUES (?, ?, ?, ?, ?, SYSDATETIME());
                    """;
            try (PreparedStatement ps = conn.prepareStatement(upsert)) {
                for (Map.Entry<String, String> e : clean.entrySet()) {
                    ParamDef d = DEFINITIONS.stream().filter(x -> x.key().equals(e.getKey())).findFirst().orElseThrow();
                    ps.setString(1, d.key());
                    ps.setNString(2, e.getValue());
                    ps.setString(3, d.key());
                    ps.setNString(4, e.getValue());
                    ps.setNString(5, d.group());
                    ps.setNString(6, d.label());
                    ps.setString(7, d.type());
                    ps.executeUpdate();
                }
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "system_parameters", 0,
                    "Cập nhật tham số hệ thống: " + String.join(", ", clean.keySet()));
        });
        invalidate();
    }

    // ------------------------------------------------------------------ Doc nhanh co cache

    public static void invalidate() {
        cacheLoadedAt = 0L;
    }

    public static String get(String key) {
        long now = System.currentTimeMillis();
        if (now - cacheLoadedAt > CACHE_TTL_MS) {
            synchronized (CACHE) {
                if (now - cacheLoadedAt > CACHE_TTL_MS) {
                    try {
                        Map<String, String> fresh = new SystemParameterDAO().findAllValues();
                        // Khong clear() truoc: luong khac dang doc se khong thay map rong
                        fresh.forEach((k, v) -> { if (v != null) CACHE.put(k, v); });
                        CACHE.keySet().removeIf(k -> fresh.get(k) == null);
                    } catch (SQLException | RuntimeException ignored) {
                        // giu cache cu / mac dinh
                    }
                    cacheLoadedAt = now;
                }
            }
        }
        String v = CACHE.get(key);
        return v != null && !v.isBlank() ? v.trim() : null;
    }

    public static int getInt(String key, int defaultValue) {
        String v = get(key);
        if (v == null) return defaultValue;
        try {
            return Integer.parseInt(v);
        } catch (NumberFormatException ex) {
            return defaultValue;
        }
    }
}
