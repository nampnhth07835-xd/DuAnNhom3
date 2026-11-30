package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.CoupleAnniversary;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO for [couple_anniversaries] (Full CRUD scoped by user_id).
 */
public class CoupleAnniversaryDAO extends BaseDAO {

    public List<CoupleAnniversary> findByUserId(int userId) throws SQLException {
        String sql = """
                SELECT [anniversary_id], [user_id], [partner_name], [partner_dob],
                       [anniversary_type], [anniversary_date], [notes]
                FROM [couple_anniversaries]
                WHERE [user_id] = ?
                ORDER BY [anniversary_date] ASC
                """;
        List<CoupleAnniversary> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRow(rs));
                }
            }
        }
        return list;
    }

    public CoupleAnniversary findByIdAndUserId(int anniversaryId, int userId) throws SQLException {
        String sql = "SELECT * FROM [couple_anniversaries] WHERE [anniversary_id] = ? AND [user_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, anniversaryId);
            ps.setInt(2, userId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        }
    }

    public int create(CoupleAnniversary item) throws SQLException {
        String sql = """
                INSERT INTO [couple_anniversaries]
                    ([user_id], [partner_name], [partner_dob], [anniversary_type], [anniversary_date], [notes])
                VALUES (?, ?, ?, ?, ?, ?)
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setInt(1, item.getUserId());
            ps.setNString(2, item.getPartnerName());
            setNullableDate(ps, 3, item.getPartnerDob());
            ps.setNString(4, item.getAnniversaryType());
            setNullableDate(ps, 5, item.getAnniversaryDate());
            setNullableNString(ps, 6, item.getNotes());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                return keys.next() ? keys.getInt(1) : 0;
            }
        }
    }

    public boolean update(CoupleAnniversary item) throws SQLException {
        String sql = """
                UPDATE [couple_anniversaries]
                SET [partner_name] = ?, [partner_dob] = ?, [anniversary_type] = ?,
                    [anniversary_date] = ?, [notes] = ?
                WHERE [anniversary_id] = ? AND [user_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, item.getPartnerName());
            setNullableDate(ps, 2, item.getPartnerDob());
            ps.setNString(3, item.getAnniversaryType());
            setNullableDate(ps, 4, item.getAnniversaryDate());
            setNullableNString(ps, 5, item.getNotes());
            ps.setInt(6, item.getAnniversaryId());
            ps.setInt(7, item.getUserId());
            return ps.executeUpdate() > 0;
        }
    }

    public boolean delete(int anniversaryId, int userId) throws SQLException {
        String sql = "DELETE FROM [couple_anniversaries] WHERE [anniversary_id] = ? AND [user_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, anniversaryId);
            ps.setInt(2, userId);
            return ps.executeUpdate() > 0;
        }
    }

    private static CoupleAnniversary mapRow(ResultSet rs) throws SQLException {
        CoupleAnniversary item = new CoupleAnniversary();
        item.setAnniversaryId(rs.getInt("anniversary_id"));
        item.setUserId(rs.getInt("user_id"));
        item.setPartnerName(rs.getNString("partner_name"));
        item.setPartnerDob(getLocalDate(rs, "partner_dob"));
        item.setAnniversaryType(rs.getNString("anniversary_type"));
        item.setAnniversaryDate(getLocalDate(rs, "anniversary_date"));
        item.setNotes(rs.getNString("notes"));
        return item;
    }
}
