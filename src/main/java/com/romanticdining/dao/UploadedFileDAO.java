package com.romanticdining.dao;

import com.romanticdining.config.DBContext;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

/** Ban sao anh / video tai len trong CSDL (xem SchemaUpgrader: bang uploaded_files). */
public class UploadedFileDAO extends BaseDAO {

    public record StoredFile(String contentType, byte[] data) {}

    public void save(String filePath, String contentType, byte[] data) throws SQLException {
        String sql = "INSERT INTO [uploaded_files] ([file_path], [content_type], [data]) VALUES (?, ?, ?)";
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, filePath);
            ps.setNString(2, contentType);
            ps.setBytes(3, data);
            ps.executeUpdate();
        }
    }

    public StoredFile find(String filePath) throws SQLException {
        String sql = "SELECT [content_type], [data] FROM [uploaded_files] WHERE [file_path] = ?";
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setNString(1, filePath);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? new StoredFile(rs.getNString(1), rs.getBytes(2)) : null;
            }
        }
    }
}
