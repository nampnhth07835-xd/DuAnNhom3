package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.config.DBContext;
import com.romanticdining.util.JsonResponseUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.Map;

@WebServlet(name = "HealthCheckServlet", urlPatterns = {"/api/health"})
public class HealthCheckServlet extends HttpServlet {
    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        Map<String, Object> status = new LinkedHashMap<>();
        status.put("application", "RomanticDiningStore");
        status.put("database", AppConfig.getDbName());
        status.put("timestamp", LocalDateTime.now());
        try {
            int tableCount = DBContext.countDatabaseTables();
            status.put("dbConnected", true);
            status.put("tableCount", tableCount);
            status.put("expectedTables", 54);
            JsonResponseUtil.sendSuccess(resp, "Kết nối SQL Server thành công.", status);
        } catch (SQLException e) {
            status.put("dbConnected", false);
            status.put("host", AppConfig.getDbHost());
            status.put("port", AppConfig.getDbPort());
            status.put("username", AppConfig.getDbUsername());
            status.put("errorDetail", e.getMessage());
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_SERVICE_UNAVAILABLE,
                    "Không thể kết nối đến RomanticDiningStore: " + e.getMessage(), status);
        }
    }
}
