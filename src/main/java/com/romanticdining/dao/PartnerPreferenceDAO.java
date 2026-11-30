package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.PartnerPreference;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO for [partner_preferences] (Full CRUD scoped by user_id).
 * Used directly by Menu & Combo recommendation / allergen warning flows in Phase 4.
 */
public class PartnerPreferenceDAO extends BaseDAO {

    public List<PartnerPreference> findByUserId(int userId) throws SQLException {
        String sql = """
                SELECT [preference_id], [user_id], [favorite_flower], [favorite_color],
                       [favorite_music_genre], [favorite_cuisine], [allergies]
                FROM [partner_preferences]
                WHERE [user_id] = ?
                ORDER BY [preference_id] DESC
                """;
        List<PartnerPreference> list = new ArrayList<>();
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

    public int create(PartnerPreference pref) throws SQLException {
        String sql = """
                INSERT INTO [partner_preferences]
                    ([user_id], [favorite_flower], [favorite_color], [favorite_music_genre], [favorite_cuisine], [allergies])
                VALUES (?, ?, ?, ?, ?, ?)
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setInt(1, pref.getUserId());
            setNullableNString(ps, 2, pref.getFavoriteFlower());
            setNullableNString(ps, 3, pref.getFavoriteColor());
            setNullableNString(ps, 4, pref.getFavoriteMusicGenre());
            setNullableNString(ps, 5, pref.getFavoriteCuisine());
            setNullableNString(ps, 6, pref.getAllergies());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                return keys.next() ? keys.getInt(1) : 0;
            }
        }
    }

    public boolean update(PartnerPreference pref) throws SQLException {
        String sql = """
                UPDATE [partner_preferences]
                SET [favorite_flower] = ?, [favorite_color] = ?, [favorite_music_genre] = ?,
                    [favorite_cuisine] = ?, [allergies] = ?
                WHERE [preference_id] = ? AND [user_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            setNullableNString(ps, 1, pref.getFavoriteFlower());
            setNullableNString(ps, 2, pref.getFavoriteColor());
            setNullableNString(ps, 3, pref.getFavoriteMusicGenre());
            setNullableNString(ps, 4, pref.getFavoriteCuisine());
            setNullableNString(ps, 5, pref.getAllergies());
            ps.setInt(6, pref.getPreferenceId());
            ps.setInt(7, pref.getUserId());
            return ps.executeUpdate() > 0;
        }
    }

    public boolean delete(int preferenceId, int userId) throws SQLException {
        String sql = "DELETE FROM [partner_preferences] WHERE [preference_id] = ? AND [user_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, preferenceId);
            ps.setInt(2, userId);
            return ps.executeUpdate() > 0;
        }
    }

    private static PartnerPreference mapRow(ResultSet rs) throws SQLException {
        PartnerPreference p = new PartnerPreference();
        p.setPreferenceId(rs.getInt("preference_id"));
        p.setUserId(rs.getInt("user_id"));
        p.setFavoriteFlower(rs.getNString("favorite_flower"));
        p.setFavoriteColor(rs.getNString("favorite_color"));
        p.setFavoriteMusicGenre(rs.getNString("favorite_music_genre"));
        p.setFavoriteCuisine(rs.getNString("favorite_cuisine"));
        p.setAllergies(rs.getNString("allergies"));
        return p;
    }
}
