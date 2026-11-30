package com.romanticdining.controller;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.Locale;

/**
 * Serves files under /media/* if present on disk, and falls back to a lightweight
 * themed SVG placeholder when referenced DB media files are missing locally.
 */
@WebServlet(name = "MediaAssetServlet", urlPatterns = {"/media/*"})
public class MediaAssetServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String pathInfo = req.getPathInfo();
        if (pathInfo == null || pathInfo.isBlank() || pathInfo.contains("..")) {
            resp.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        String realPath = getServletContext().getRealPath("/media" + pathInfo);
        if (realPath != null) {
            File file = new File(realPath);
            if (file.exists() && file.isFile()) {
                String mime = getServletContext().getMimeType(file.getName());
                resp.setContentType(mime != null ? mime : "application/octet-stream");
                resp.setHeader("Cache-Control", "public, max-age=86400");
                Files.copy(file.toPath(), resp.getOutputStream());
                return;
            }
        }

        String lower = pathInfo.toLowerCase(Locale.ROOT);
        if (lower.endsWith(".mp4") || lower.endsWith(".webm")) {
            resp.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        String label = resolveLabel(lower);
        String subtitle = resolveSubtitle(lower);
        String svg = """
                <svg xmlns="http://www.w3.org/2000/svg" width="800" height="500" viewBox="0 0 800 500">
                  <defs>
                    <linearGradient id="bg" x1="0%%" y1="0%%" x2="100%%" y2="100%%">
                      <stop offset="0%%" stop-color="#4B1225"/>
                      <stop offset="55%%" stop-color="#8E2546"/>
                      <stop offset="100%%" stop-color="#C8A26A"/>
                    </linearGradient>
                  </defs>
                  <rect width="800" height="500" fill="url(#bg)"/>
                  <circle cx="670" cy="110" r="95" fill="rgba(255,255,255,0.06)"/>
                  <circle cx="130" cy="400" r="120" fill="rgba(240,207,160,0.08)"/>
                  <rect x="48" y="48" width="704" height="404" rx="20" fill="none" stroke="rgba(240,207,160,0.35)" stroke-width="2"/>
                  <text x="400" y="232" text-anchor="middle" font-family="Georgia, serif" font-size="38" font-weight="bold" fill="#FFF7EE">%s</text>
                  <text x="400" y="278" text-anchor="middle" font-family="Arial, sans-serif" font-size="20" fill="#F0CFA0">%s</text>
                </svg>
                """.formatted(escapeXml(label), escapeXml(subtitle));

        resp.setContentType("image/svg+xml; charset=UTF-8");
        resp.setHeader("Cache-Control", "public, max-age=86400");
        resp.getOutputStream().write(svg.getBytes(StandardCharsets.UTF_8));
    }

    private static String resolveLabel(String lower) {
        if (lower.contains("table")) return "L'Amour Dining · Bàn Riêng Tư";
        if (lower.contains("menu") || lower.contains("combo") || lower.contains("juice")) return "L'Amour Dining · Thực Đơn";
        if (lower.contains("cake")) return "L'Amour Dining · Bánh Sự Kiện";
        if (lower.contains("gift")) return "L'Amour Dining · Quà Tặng";
        if (lower.contains("theme") || lower.contains("decor")) return "L'Amour Dining · Trang Trí";
        return "L'Amour Dining";
    }

    private static String resolveSubtitle(String lower) {
        if (lower.contains("table")) return "Không gian hẹn hò lãng mạn cho hai người";
        if (lower.contains("menu") || lower.contains("combo") || lower.contains("juice")) return "Ẩm thực tinh tế &amp; Combo cặp đôi";
        if (lower.contains("cake")) return "Bánh kem thiết kế riêng theo yêu cầu";
        if (lower.contains("gift")) return "Hoa tươi &amp; Quà tặng kỷ niệm";
        if (lower.contains("theme") || lower.contains("decor")) return "Chủ đề ánh nến &amp; hoa tươi";
        return "Không gian ẩm thực lãng mạn dành riêng cho cặp đôi";
    }

    private static String escapeXml(String s) {
        return s.replace("<", "&lt;").replace(">", "&gt;");
    }
}
