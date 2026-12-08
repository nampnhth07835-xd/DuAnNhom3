package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.SurpriseExecutionView;
import com.romanticdining.entity.SurpriseScript;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO for Phân hệ 7: [surprise_scripts], [booking_media_requests],
 * [booking_photography_services], and [booking_surprise_executions].
 */
public class SurpriseDAO extends BaseDAO {

    public List<SurpriseScript> findAllScripts(String scriptType) throws SQLException {
        StringBuilder sql = new StringBuilder("SELECT * FROM [surprise_scripts] WHERE 1=1 ");
        if (scriptType != null && !scriptType.isBlank()) {
            sql.append(" AND [script_type] = ? ");
        }
        sql.append(" ORDER BY [script_id] ASC");

        List<SurpriseScript> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            if (scriptType != null && !scriptType.isBlank()) {
                ps.setNString(1, scriptType.trim());
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapScript(rs));
            }
        }
        return list;
    }

    public SurpriseScript findScriptById(int scriptId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT * FROM [surprise_scripts] WHERE [script_id] = ?")) {
            ps.setInt(1, scriptId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapScript(rs) : null;
            }
        }
    }

    public void saveScript(SurpriseScript s, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            if (s.getScriptId() > 0) {
                String sql = """
                        UPDATE [surprise_scripts]
                        SET [script_title] = ?, [script_type] = ?, [step_by_step_instructions] = ?, [staff_coordination_note] = ?
                        WHERE [script_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setNString(1, s.getScriptTitle());
                    ps.setNString(2, s.getScriptType());
                    ps.setNString(3, s.getStepByStepInstructions());
                    setNullableNString(ps, 4, s.getStaffCoordinationNote());
                    ps.setInt(5, s.getScriptId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "surprise_scripts", s.getScriptId(),
                        "Cập nhật kịch bản bất ngờ #" + s.getScriptId() + " (" + s.getScriptTitle() + ")");
            } else {
                String sql = """
                        INSERT INTO [surprise_scripts]
                            ([script_title], [script_type], [step_by_step_instructions], [staff_coordination_note])
                        VALUES (?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setNString(1, s.getScriptTitle());
                    ps.setNString(2, s.getScriptType());
                    ps.setNString(3, s.getStepByStepInstructions());
                    setNullableNString(ps, 4, s.getStaffCoordinationNote());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        newId = keys.next() ? keys.getInt(1) : 0;
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "surprise_scripts", newId,
                        "Tạo kịch bản bất ngờ mới: " + s.getScriptTitle());
            }
        });
    }

    public boolean deleteScript(int scriptId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 1 FROM [booking_surprise_executions] WHERE [script_id] = ?")) {
                ps.setInt(1, scriptId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [surprise_scripts] WHERE [script_id] = ?")) {
                ps.setInt(1, scriptId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "surprise_scripts", scriptId, "Xóa kịch bản #" + scriptId);
            return true;
        });
    }

    public List<SurpriseExecutionView> findAllExecutions() throws SQLException {
        String sql = """
                SELECT e.*,
                       sc.[script_title], sc.[script_type],
                       mr.[song_title], mr.[artist_name], mr.[custom_video_url], mr.[play_time_spot], mr.[use_projector],
                       ph.[service_type] AS photo_service_type, ph.[duration_minutes] AS photo_duration, ph.[fee] AS photo_fee,
                       b.[booking_code], b.[booking_date], b.[booker_name],
                       """ + EventOperationsDAO.progressSql("b", EventOperationsDAO.SVC_SURPRISE) + """
                 AS [progress_status]
                FROM [booking_surprise_executions] e
                LEFT JOIN [surprise_scripts] sc ON e.[script_id] = sc.[script_id]
                LEFT JOIN [booking_media_requests] mr ON e.[media_req_id] = mr.[media_req_id]
                LEFT JOIN [booking_photography_services] ph ON e.[photo_service_id] = ph.[photo_service_id]
                LEFT JOIN [booking_service_links] l ON e.[execution_id] = l.[surprise_execution_id]
                LEFT JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                ORDER BY e.[execution_id] DESC
                """;
        List<SurpriseExecutionView> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                SurpriseExecutionView v = new SurpriseExecutionView();
                v.setExecutionId(rs.getInt("execution_id"));
                v.setScriptId(getNullableInt(rs, "script_id"));
                v.setScriptTitle(rs.getNString("script_title"));
                v.setScriptType(rs.getNString("script_type"));
                v.setSongTitle(rs.getNString("song_title"));
                v.setArtistName(rs.getNString("artist_name"));
                v.setCustomVideoUrl(rs.getNString("custom_video_url"));
                v.setPlayTimeSpot(getLocalTime(rs, "play_time_spot"));
                v.setUseProjector(rs.getBoolean("use_projector"));
                v.setPhotoServiceType(rs.getNString("photo_service_type"));
                v.setPhotoDurationMinutes(getNullableInt(rs, "photo_duration"));
                v.setPhotographyFee(getBigDecimalOrZero(rs, "photo_fee"));
                v.setSecretPasscode(rs.getString("secret_passcode"));
                v.setApprovedByRestaurant(rs.getBoolean("is_approved_by_restaurant"));
                v.setBookingCode(rs.getString("booking_code"));
                v.setBookingDate(getLocalDate(rs, "booking_date"));
                v.setBookerName(rs.getNString("booker_name"));
                v.setProgressStatus(rs.getString("progress_status"));
                list.add(v);
            }
        }
        return list;
    }

    public void updateExecutionApproval(int executionId, boolean approved, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_surprise_executions] SET [is_approved_by_restaurant] = ? WHERE [execution_id] = ?")) {
                ps.setBoolean(1, approved);
                ps.setInt(2, executionId);
                ps.executeUpdate();
            }
            // Dong bo voi Quan ly dat ban: duyet -> hang muc "Kich ban bat ngo" xong; huy duyet -> mo lai
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [booking_id] FROM [booking_service_links] WHERE [surprise_execution_id] = ?")) {
                ps.setInt(1, executionId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        EventOperationsDAO.setServiceChecklist(conn, rs.getInt(1), EventOperationsDAO.SVC_SURPRISE,
                                approved, actorStaffId);
                    }
                }
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "booking_surprise_executions", executionId,
                    (approved ? "Phê duyệt" : "Hủy duyệt") + " kịch bản bất ngờ #" + executionId);
        });
    }

    // ---------- Master Booking Transaction Helper (Phase 5) ----------

    public record PersistedSurprise(int executionId, BigDecimal photographyFee) {}

    public PersistedSurprise insertSurpriseForBooking(Connection conn, BookingDraft draft) throws SQLException {
        Integer mediaReqId = null;
        boolean hasMedia = (draft.getSongTitle() != null && !draft.getSongTitle().isBlank())
                || (draft.getCustomVideoUrl() != null && !draft.getCustomVideoUrl().isBlank())
                || draft.getPlayTimeSpot() != null || draft.isUseProjector();
        if (hasMedia) {
            String mediaSql = """
                    INSERT INTO [booking_media_requests]
                        ([song_title], [artist_name], [custom_video_url], [play_time_spot], [use_projector])
                    VALUES (?, ?, ?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(mediaSql, Statement.RETURN_GENERATED_KEYS)) {
                setNullableNString(ps, 1, draft.getSongTitle());
                setNullableNString(ps, 2, draft.getArtistName());
                setNullableNString(ps, 3, draft.getCustomVideoUrl());
                setNullableTime(ps, 4, draft.getPlayTimeSpot());
                ps.setBoolean(5, draft.isUseProjector());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (keys.next()) mediaReqId = keys.getInt(1);
                }
            }
        }

        Integer photoServiceId = null;
        BigDecimal photoFee = BigDecimal.ZERO;
        if (draft.getPhotoServiceType() != null && !draft.getPhotoServiceType().isBlank()) {
            photoFee = resolvePhotoServiceFee(draft.getPhotoServiceType(), draft.getPhotoDurationMinutes());
            int duration = (draft.getPhotoDurationMinutes() != null && draft.getPhotoDurationMinutes() > 0)
                    ? draft.getPhotoDurationMinutes() : 30;
            String photoSql = """
                    INSERT INTO [booking_photography_services] ([service_type], [duration_minutes], [fee])
                    VALUES (?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(photoSql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setNString(1, draft.getPhotoServiceType());
                ps.setInt(2, duration);
                ps.setBigDecimal(3, photoFee);
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (keys.next()) photoServiceId = keys.getInt(1);
                }
            }
        }

        String execSql = """
                INSERT INTO [booking_surprise_executions]
                    ([script_id], [media_req_id], [photo_service_id], [secret_passcode], [is_approved_by_restaurant])
                VALUES (?, ?, ?, ?, 0)
                """;
        try (PreparedStatement ps = conn.prepareStatement(execSql, Statement.RETURN_GENERATED_KEYS)) {
            setNullableInt(ps, 1, draft.getScriptId());
            setNullableInt(ps, 2, mediaReqId);
            setNullableInt(ps, 3, photoServiceId);
            setNullableNString(ps, 4, draft.getSecretPasscode());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Failed creating booking_surprise_executions.");
                return new PersistedSurprise(keys.getInt(1), photoFee);
            }
        }
    }

    /**
     * Bang gia chup / quay theo thoi luong (tham so he thong nhom "Chup anh &amp; quay phim"):
     * moi goi co gia co ban cho so phut dau, sau do moi block 30 phut cong them 1 muc phi (le phut lam tron len 1 block).
     * @return map loai goi -> {base, included, extraPer30}
     */
    public static java.util.Map<String, java.util.Map<String, Integer>> photoPricing() {
        java.util.Map<String, java.util.Map<String, Integer>> m = new java.util.LinkedHashMap<>();
        m.put("STAFF_TAKE_PHOTO", java.util.Map.of("base", 0,
                "included", SystemParameterDAO.getInt("photo_staff_free_minutes", 30),
                "extraPer30", SystemParameterDAO.getInt("photo_staff_extra_per_30", 100000)));
        m.put("PRO_PHOTOGRAPHER", java.util.Map.of("base", SystemParameterDAO.getInt("photo_pro_base_fee", 500000),
                "included", 30,
                "extraPer30", SystemParameterDAO.getInt("photo_pro_extra_per_30", 300000)));
        m.put("PRO_VIDEOGRAPHER", java.util.Map.of("base", SystemParameterDAO.getInt("video_pro_base_fee", 1000000),
                "included", 60,
                "extraPer30", SystemParameterDAO.getInt("video_pro_extra_per_30", 500000)));
        return m;
    }

    public static int photoMaxMinutes() {
        return Math.max(30, SystemParameterDAO.getInt("photo_max_minutes", 180));
    }

    public static BigDecimal resolvePhotoServiceFee(String serviceType, Integer durationMinutes) {
        if (serviceType == null || serviceType.isBlank()) return BigDecimal.ZERO;
        int dur = (durationMinutes != null && durationMinutes > 0) ? durationMinutes : 30;
        java.util.Map<String, Integer> p = photoPricing().get(serviceType.toUpperCase());
        if (p == null) return BigDecimal.ZERO;
        int extraMinutes = Math.max(0, dur - p.get("included"));
        int blocks = (extraMinutes + 29) / 30;
        return BigDecimal.valueOf((long) p.get("base") + (long) blocks * p.get("extraPer30"));
    }

    private static SurpriseScript mapScript(ResultSet rs) throws SQLException {
        SurpriseScript s = new SurpriseScript();
        s.setScriptId(rs.getInt("script_id"));
        s.setScriptTitle(rs.getNString("script_title"));
        s.setScriptType(rs.getNString("script_type"));
        s.setStepByStepInstructions(rs.getNString("step_by_step_instructions"));
        s.setStaffCoordinationNote(rs.getNString("staff_coordination_note"));
        return s;
    }
}
