package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.BookingDecorRequest;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.DecorServiceItem;
import com.romanticdining.entity.RomanticTheme;
import com.romanticdining.entity.ThemeGallery;

import java.math.BigDecimal;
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
 * DAO for Phân hệ 4: [romantic_themes], [theme_gallery], [decor_services],
 * [booking_decor_requests], and [booking_decor_details].
 */
public class ThemeDecorDAO extends BaseDAO {

    // ---------- Romantic Themes & Gallery ----------

    public List<RomanticTheme> findAllThemes(String keyword, String sortBy) throws SQLException {
        StringBuilder sql = new StringBuilder("SELECT * FROM [romantic_themes] WHERE 1=1 ");
        List<Object> params = new ArrayList<>();
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND ([theme_code] LIKE ? OR [theme_name] LIKE ? OR [description] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw);
        }
        if ("price_desc".equals(sortBy)) {
            sql.append(" ORDER BY [base_price] DESC, [theme_id] DESC");
        } else if ("price_asc".equals(sortBy)) {
            sql.append(" ORDER BY [base_price] ASC, [theme_id] ASC");
        } else {
            sql.append(" ORDER BY [theme_id] ASC");
        }

        List<RomanticTheme> themes = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                ps.setNString(i + 1, String.valueOf(params.get(i)));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    RomanticTheme t = new RomanticTheme();
                    t.setThemeId(rs.getInt("theme_id"));
                    t.setThemeCode(rs.getString("theme_code"));
                    t.setThemeName(rs.getNString("theme_name"));
                    t.setDescription(rs.getNString("description"));
                    t.setBasePrice(getBigDecimalOrZero(rs, "base_price"));
                    themes.add(t);
                }
            }
            attachGalleries(conn, themes);
        }
        return themes;
    }

    public RomanticTheme findThemeById(int themeId) throws SQLException {
        String sql = "SELECT * FROM [romantic_themes] WHERE [theme_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, themeId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    RomanticTheme t = new RomanticTheme();
                    t.setThemeId(rs.getInt("theme_id"));
                    t.setThemeCode(rs.getString("theme_code"));
                    t.setThemeName(rs.getNString("theme_name"));
                    t.setDescription(rs.getNString("description"));
                    t.setBasePrice(getBigDecimalOrZero(rs, "base_price"));
                    attachGalleries(conn, List.of(t));
                    return t;
                }
            }
        }
        return null;
    }

    public List<String> findDistinctColorTones() throws SQLException {
        String sql = "SELECT DISTINCT [color_tone] FROM [theme_gallery] WHERE [color_tone] IS NOT NULL ORDER BY [color_tone]";
        List<String> tones = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) tones.add(rs.getNString(1));
        }
        return tones;
    }

    public int saveTheme(RomanticTheme theme, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            if (theme.getThemeId() > 0) {
                String sql = """
                        UPDATE [romantic_themes]
                        SET [theme_code] = ?, [theme_name] = ?, [description] = ?, [base_price] = ?
                        WHERE [theme_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, theme.getThemeCode());
                    ps.setNString(2, theme.getThemeName());
                    setNullableNString(ps, 3, theme.getDescription());
                    ps.setBigDecimal(4, theme.getBasePrice());
                    ps.setInt(5, theme.getThemeId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "romantic_themes", theme.getThemeId(),
                        "Cập nhật chủ đề #" + theme.getThemeId() + " (" + theme.getThemeName() + ")");
                return theme.getThemeId();
            } else {
                String sql = """
                        INSERT INTO [romantic_themes] ([theme_code], [theme_name], [description], [base_price])
                        VALUES (?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setString(1, theme.getThemeCode());
                    ps.setNString(2, theme.getThemeName());
                    setNullableNString(ps, 3, theme.getDescription());
                    ps.setBigDecimal(4, theme.getBasePrice());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        if (!keys.next()) throw new SQLException("Failed creating romantic theme.");
                        newId = keys.getInt(1);
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "romantic_themes", newId,
                        "Thêm chủ đề hẹn hò: " + theme.getThemeName());
                return newId;
            }
        });
    }

    public boolean deleteTheme(int themeId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 1 FROM [booking_decor_requests] WHERE [theme_id] = ?")) {
                ps.setInt(1, themeId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [romantic_themes] WHERE [theme_id] = ?")) {
                ps.setInt(1, themeId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "romantic_themes", themeId, "Xóa chủ đề #" + themeId);
            return true;
        });
    }

    public void addGalleryImage(int themeId, String imageUrl, String colorTone, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = "INSERT INTO [theme_gallery] ([theme_id], [image_url], [color_tone]) VALUES (?, ?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, themeId);
                ps.setNString(2, imageUrl);
                setNullableNString(ps, 3, colorTone);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "theme_gallery", themeId,
                    "Thêm ảnh mẫu cho chủ đề #" + themeId);
        });
    }

    public void deleteGalleryImage(int galleryId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [theme_gallery] WHERE [gallery_id] = ?")) {
                ps.setInt(1, galleryId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "theme_gallery", galleryId, "Xóa ảnh mẫu #" + galleryId);
        });
    }

    // ---------- Decor Services ----------

    public List<DecorServiceItem> findDecorServices(String category, BigDecimal minPrice, BigDecimal maxPrice, String sortBy)
            throws SQLException {
        StringBuilder sql = new StringBuilder("SELECT * FROM [decor_services] WHERE 1=1 ");
        List<Object> params = new ArrayList<>();
        if (category != null && !category.isBlank()) {
            sql.append(" AND [category] = ? ");
            params.add(category.trim());
        }
        if (minPrice != null) {
            sql.append(" AND [unit_price] >= ? ");
            params.add(minPrice);
        }
        if (maxPrice != null) {
            sql.append(" AND [unit_price] <= ? ");
            params.add(maxPrice);
        }
        if ("price_desc".equals(sortBy)) {
            sql.append(" ORDER BY [unit_price] DESC");
        } else if ("price_asc".equals(sortBy)) {
            sql.append(" ORDER BY [unit_price] ASC");
        } else {
            sql.append(" ORDER BY [category] ASC, [unit_price] ASC");
        }

        List<DecorServiceItem> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof BigDecimal bd) ps.setBigDecimal(i + 1, bd);
                else ps.setNString(i + 1, String.valueOf(p));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    DecorServiceItem s = new DecorServiceItem();
                    s.setServiceId(rs.getInt("service_id"));
                    s.setServiceCode(rs.getString("service_code"));
                    s.setServiceName(rs.getNString("service_name"));
                    s.setCategory(rs.getNString("category"));
                    s.setUnitPrice(getBigDecimalOrZero(rs, "unit_price"));
                    list.add(s);
                }
            }
        }
        return list;
    }

    public Map<Integer, DecorServiceItem> findDecorServiceMap() throws SQLException {
        Map<Integer, DecorServiceItem> map = new LinkedHashMap<>();
        for (DecorServiceItem item : findDecorServices(null, null, null, "price_asc")) {
            map.put(item.getServiceId(), item);
        }
        return map;
    }

    public void saveDecorService(DecorServiceItem item, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            if (item.getServiceId() > 0) {
                String sql = """
                        UPDATE [decor_services]
                        SET [service_code] = ?, [service_name] = ?, [category] = ?, [unit_price] = ?
                        WHERE [service_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, item.getServiceCode());
                    ps.setNString(2, item.getServiceName());
                    ps.setNString(3, item.getCategory());
                    ps.setBigDecimal(4, item.getUnitPrice());
                    ps.setInt(5, item.getServiceId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "decor_services", item.getServiceId(),
                        "Cập nhật dịch vụ trang trí #" + item.getServiceId() + " (" + item.getServiceName() + ")");
            } else {
                String sql = """
                        INSERT INTO [decor_services] ([service_code], [service_name], [category], [unit_price])
                        VALUES (?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setString(1, item.getServiceCode());
                    ps.setNString(2, item.getServiceName());
                    ps.setNString(3, item.getCategory());
                    ps.setBigDecimal(4, item.getUnitPrice());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        newId = keys.next() ? keys.getInt(1) : 0;
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "decor_services", newId,
                        "Thêm dịch vụ trang trí: " + item.getServiceName());
            }
        });
    }

    public boolean deleteDecorService(int serviceId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 1 FROM [booking_decor_details] WHERE [service_id] = ?")) {
                ps.setInt(1, serviceId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [decor_services] WHERE [service_id] = ?")) {
                ps.setInt(1, serviceId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "decor_services", serviceId, "Xóa dịch vụ trang trí #" + serviceId);
            return true;
        });
    }

    // ---------- Booking Decor Requests (Staff Approval & Master Booking Persistence) ----------

    public List<BookingDecorRequest> findAllDecorRequests(String statusFilter) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT r.*,
                       ISNULL(t.[theme_name], N'Thiết kế riêng theo yêu cầu') AS theme_name,
                       ISNULL(t.[base_price], 0) AS theme_base_price,
                       ISNULL((SELECT SUM(d.[quantity] * d.[unit_price])
                               FROM [booking_decor_details] d
                               WHERE d.[decor_request_id] = r.[decor_request_id]), 0) AS services_total,
                       b.[booking_code], b.[booking_date], b.[booker_name]
                FROM [booking_decor_requests] r
                LEFT JOIN [romantic_themes] t ON r.[theme_id] = t.[theme_id]
                LEFT JOIN [booking_service_links] l ON r.[decor_request_id] = l.[decor_request_id]
                LEFT JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                WHERE 1=1
                """);
        if (statusFilter != null && !statusFilter.isBlank()) {
            sql.append(" AND r.[status] = ? ");
        }
        sql.append(" ORDER BY r.[decor_request_id] DESC");

        List<BookingDecorRequest> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            if (statusFilter != null && !statusFilter.isBlank()) {
                ps.setNString(1, statusFilter.trim());
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    BookingDecorRequest req = new BookingDecorRequest();
                    req.setDecorRequestId(rs.getInt("decor_request_id"));
                    req.setThemeId(getNullableInt(rs, "theme_id"));
                    req.setColorTone(rs.getNString("color_tone"));
                    req.setTableStyle(rs.getNString("table_style"));
                    req.setCustomTextContent(rs.getNString("custom_text_content"));
                    req.setCustomUploadedPhotoUrl(rs.getNString("custom_uploaded_photo_url"));
                    req.setKeepSecret(rs.getBoolean("keep_secret"));
                    req.setSetupDeadlineTime(getLocalTime(rs, "setup_deadline_time"));
                    req.setCustomDesignProofUrl(rs.getNString("custom_design_proof_url"));
                    req.setStatus(rs.getNString("status"));
                    req.setThemeName(rs.getNString("theme_name"));
                    req.setThemeBasePrice(getBigDecimalOrZero(rs, "theme_base_price"));
                    req.setServicesTotalCost(getBigDecimalOrZero(rs, "services_total"));
                    req.setBookingCode(rs.getString("booking_code"));
                    req.setBookingDate(getLocalDate(rs, "booking_date"));
                    req.setBookerName(rs.getNString("booker_name"));
                    list.add(req);
                }
            }
        }
        return list;
    }

    public void updateDecorRequestReview(int decorRequestId, String status, String proofUrl, int actorStaffId)
            throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = proofUrl != null && !proofUrl.isBlank()
                    ? "UPDATE [booking_decor_requests] SET [status] = ?, [custom_design_proof_url] = ? WHERE [decor_request_id] = ?"
                    : "UPDATE [booking_decor_requests] SET [status] = ? WHERE [decor_request_id] = ?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setNString(1, status);
                if (proofUrl != null && !proofUrl.isBlank()) {
                    ps.setNString(2, proofUrl);
                    ps.setInt(3, decorRequestId);
                } else {
                    ps.setInt(2, decorRequestId);
                }
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "booking_decor_requests", decorRequestId,
                    "Duyệt yêu cầu trang trí #" + decorRequestId + " -> " + status);
        });
    }

    /**
     * Participates in the Master Booking Transaction (Phase 5) to persist
     * [booking_decor_requests] and [booking_decor_details], returning decor_request_id & exact computed cost.
     */
    public record PersistedDecor(int decorRequestId, BigDecimal totalDecorCost) {}

    public PersistedDecor insertDecorForBooking(Connection conn, BookingDraft draft) throws SQLException {
        BigDecimal totalCost = BigDecimal.ZERO;

        if (draft.getThemeId() != null) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [base_price] FROM [romantic_themes] WHERE [theme_id] = ?")) {
                ps.setInt(1, draft.getThemeId());
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) totalCost = totalCost.add(getBigDecimalOrZero(rs, "base_price"));
                }
            }
        }

        String insertReqSql = """
                INSERT INTO [booking_decor_requests]
                    ([theme_id], [color_tone], [table_style], [custom_text_content],
                     [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [status])
                VALUES (?, ?, ?, ?, ?, ?, ?, 'PENDING')
                """;
        int decorRequestId;
        try (PreparedStatement ps = conn.prepareStatement(insertReqSql, Statement.RETURN_GENERATED_KEYS)) {
            setNullableInt(ps, 1, draft.getThemeId());
            setNullableNString(ps, 2, draft.getColorTone());
            setNullableNString(ps, 3, draft.getTableStyle());
            setNullableNString(ps, 4, draft.getCustomTextContent());
            setNullableNString(ps, 5, draft.getCustomUploadedPhotoUrl());
            ps.setBoolean(6, draft.isKeepSecret());
            setNullableTime(ps, 7, draft.getSetupDeadlineTime());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Failed creating booking_decor_requests.");
                decorRequestId = keys.getInt(1);
            }
        }

        if (draft.getDecorServiceQuantities() != null && !draft.getDecorServiceQuantities().isEmpty()) {
            String priceSql = "SELECT [unit_price] FROM [decor_services] WHERE [service_id] = ?";
            String detailSql = """
                    INSERT INTO [booking_decor_details] ([decor_request_id], [service_id], [quantity], [unit_price])
                    VALUES (?, ?, ?, ?)
                    """;
            for (Map.Entry<Integer, Integer> entry : draft.getDecorServiceQuantities().entrySet()) {
                int serviceId = entry.getKey();
                int qty = entry.getValue() != null ? entry.getValue() : 0;
                if (qty <= 0) continue;

                BigDecimal unitPrice = BigDecimal.ZERO;
                try (PreparedStatement ps = conn.prepareStatement(priceSql)) {
                    ps.setInt(1, serviceId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) continue;
                        unitPrice = getBigDecimalOrZero(rs, "unit_price");
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(detailSql)) {
                    ps.setInt(1, decorRequestId);
                    ps.setInt(2, serviceId);
                    ps.setInt(3, qty);
                    ps.setBigDecimal(4, unitPrice);
                    ps.executeUpdate();
                }
                totalCost = totalCost.add(unitPrice.multiply(BigDecimal.valueOf(qty)));
            }
        }

        return new PersistedDecor(decorRequestId, totalCost);
    }

    private void attachGalleries(Connection conn, List<RomanticTheme> themes) throws SQLException {
        if (themes == null || themes.isEmpty()) return;
        Map<Integer, RomanticTheme> map = new LinkedHashMap<>();
        StringBuilder in = new StringBuilder();
        for (int i = 0; i < themes.size(); i++) {
            map.put(themes.get(i).getThemeId(), themes.get(i));
            if (i > 0) in.append(",");
            in.append("?");
        }
        String sql = "SELECT * FROM [theme_gallery] WHERE [theme_id] IN (" + in + ") ORDER BY [gallery_id] ASC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            int idx = 1;
            for (Integer id : map.keySet()) ps.setInt(idx++, id);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ThemeGallery g = new ThemeGallery();
                    g.setGalleryId(rs.getInt("gallery_id"));
                    g.setThemeId(rs.getInt("theme_id"));
                    g.setImageUrl(rs.getNString("image_url"));
                    g.setColorTone(rs.getNString("color_tone"));
                    RomanticTheme owner = map.get(g.getThemeId());
                    if (owner != null) owner.getGallery().add(g);
                }
            }
        }
    }
}
