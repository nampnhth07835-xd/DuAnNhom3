package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Locale;

/**
 * Serves persistent user uploads (/uploads/*) and event proof assets (/proof/*).
 * Reads from AppConfig.getPersistentUploadBasePath() (~/.lamour-uploads) first so uploaded
 * images survive Maven cleans, WAR redeploys, and container rebuilds, then falls back to
 * the exploded webapp directory (/uploads/...).
 */
@WebServlet(name = "UploadAssetServlet", urlPatterns = {"/uploads/*", "/proof/*"})
public class UploadAssetServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String pathInfo = req.getPathInfo();
        if (pathInfo == null || pathInfo.isBlank() || pathInfo.contains("..") || pathInfo.contains("\\")) {
            resp.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }
        String rel = pathInfo.startsWith("/") ? pathInfo.substring(1) : pathInfo;
        boolean proofRoute = "/proof".equals(req.getServletPath());

        Path found = resolveAsset(proofRoute, rel, pathInfo);
        if (found != null) {
            String mime = getServletContext().getMimeType(found.getFileName().toString());
            resp.setContentType(mime != null ? mime : "application/octet-stream");
            resp.setHeader("Cache-Control", "public, max-age=86400");
            Files.copy(found, resp.getOutputStream());
            return;
        }

        if (!proofRoute && serveFromDatabase(rel, resp)) return;
        String lower = rel.toLowerCase(Locale.ROOT);
        if (proofRoute && !(lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mov"))) {
            String svg = """
                    <svg xmlns="http://www.w3.org/2000/svg" width="800" height="500" viewBox="0 0 800 500">
                      <defs>
                        <linearGradient id="bg" x1="0%%" y1="0%%" x2="100%%" y2="100%%">
                          <stop offset="0%%" stop-color="#3B1220"/>
                          <stop offset="100%%" stop-color="#7B1E3B"/>
                        </linearGradient>
                      </defs>
                      <rect width="800" height="500" fill="url(#bg)"/>
                      <rect x="48" y="48" width="704" height="404" rx="20" fill="none" stroke="rgba(240,207,160,0.4)" stroke-width="2"/>
                      <text x="400" y="238" text-anchor="middle" font-family="Georgia, serif" font-size="34" font-weight="bold" fill="#FFF7EE">Ảnh nghiệm thu sự kiện</text>
                      <text x="400" y="280" text-anchor="middle" font-family="Arial, sans-serif" font-size="18" fill="#F0CFA0">Không gian bàn hẹn hò đã được chuẩn bị</text>
                    </svg>
                    """;
            resp.setContentType("image/svg+xml; charset=UTF-8");
            resp.setHeader("Cache-Control", "public, max-age=3600");
            resp.getOutputStream().write(svg.getBytes(StandardCharsets.UTF_8));
            return;
        }

        resp.sendError(HttpServletResponse.SC_NOT_FOUND);
    }

    /** File khong co tren o dia may nay (tai len tu may khac / ban deploy cu): lay ban sao trong CSDL, ghi lai ra o dia. */
    private boolean serveFromDatabase(String rel, HttpServletResponse resp) throws IOException {
        com.romanticdining.dao.UploadedFileDAO.StoredFile stored;
        try {
            stored = new com.romanticdining.dao.UploadedFileDAO().find("/" + AppConfig.getUploadDir() + "/" + rel);
        } catch (java.sql.SQLException ex) {
            return false;
        }
        if (stored == null) return false;
        Path base = AppConfig.getPersistentUploadBasePath().normalize();
        Path p = base.resolve(rel).normalize();
        if (p.startsWith(base)) {
            try {
                Files.createDirectories(p.getParent());
                Files.write(p, stored.data());
            } catch (IOException ignored) {
                // Khong ghi duoc ra o dia thi van tra tu CSDL
            }
        }
        String mime = stored.contentType() != null ? stored.contentType() : getServletContext().getMimeType(p.getFileName().toString());
        resp.setContentType(mime != null ? mime : "application/octet-stream");
        resp.setHeader("Cache-Control", "public, max-age=86400");
        resp.getOutputStream().write(stored.data());
        return true;
    }

    private Path resolveAsset(boolean proofRoute, String rel, String pathInfo) {
        Path base = AppConfig.getPersistentUploadBasePath().normalize();
        if (!proofRoute) {
            Path p = base.resolve(rel).normalize();
            if (p.startsWith(base) && Files.isRegularFile(p)) return p;
            String web = getServletContext().getRealPath("/" + AppConfig.getUploadDir() + pathInfo);
            if (web != null) {
                File f = new File(web);
                if (f.isFile()) return f.toPath();
            }
            return null;
        }
        String[] folders = {"proof", "proofs"};
        for (String folder : folders) {
            Path p = base.resolve(folder).resolve(rel).normalize();
            if (p.startsWith(base) && Files.isRegularFile(p)) return p;
        }
        String[] webPrefixes = {"/uploads/proof", "/uploads/proofs", "/proof"};
        for (String pref : webPrefixes) {
            String web = getServletContext().getRealPath(pref + pathInfo);
            if (web != null) {
                File f = new File(web);
                if (f.isFile()) return f.toPath();
            }
        }
        return null;
    }
}
