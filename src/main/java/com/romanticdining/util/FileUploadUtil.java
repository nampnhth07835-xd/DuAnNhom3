package com.romanticdining.util;

import com.romanticdining.config.AppConfig;
import jakarta.servlet.ServletContext;
import jakarta.servlet.http.Part;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

public final class FileUploadUtil {
    private static final Set<String> ALLOWED_IMAGE_EXT = Set.of(".jpg", ".jpeg", ".png", ".webp", ".gif");
    private static final Set<String> ALLOWED_VIDEO_EXT = Set.of(".mp4", ".webm", ".mov");

    private FileUploadUtil() {}

    public static String saveImage(Part part, ServletContext servletContext, String subFolder) throws IOException {
        return savePart(part, servletContext, subFolder, ALLOWED_IMAGE_EXT);
    }

    public static String saveMedia(Part part, ServletContext servletContext, String subFolder) throws IOException {
        Set<String> allowed = new HashSet<>(ALLOWED_IMAGE_EXT);
        allowed.addAll(ALLOWED_VIDEO_EXT);
        return savePart(part, servletContext, subFolder, allowed);
    }

    private static String savePart(Part part, ServletContext servletContext, String subFolder, Set<String> allowedExt)
            throws IOException {
        if (part == null || part.getSize() == 0) return null;
        long maxBytes = AppConfig.getMaxFileSizeMb() * 1024L * 1024L;
        if (part.getSize() > maxBytes) {
            throw new IllegalArgumentException("Dung lượng tệp vượt quá giới hạn " + AppConfig.getMaxFileSizeMb() + "MB.");
        }
        String ext = extractExtension(part.getSubmittedFileName());
        if (!allowedExt.contains(ext)) {
            throw new IllegalArgumentException("Định dạng tệp không được hỗ trợ: " + ext);
        }
        String safeSubFolder = subFolder.replaceAll("[^a-zA-Z0-9_-]", "");
        Path persistentDir = AppConfig.getPersistentUploadBasePath().resolve(safeSubFolder);
        Files.createDirectories(persistentDir);
        String fileName = UUID.randomUUID().toString().replace("-", "") + ext;
        Path target = persistentDir.resolve(fileName);
        try (InputStream in = part.getInputStream()) {
            Files.copy(in, target, StandardCopyOption.REPLACE_EXISTING);
        }
        String realRoot = servletContext != null ? servletContext.getRealPath("/") : null;
        if (realRoot != null) {
            try {
                Path webMirror = Path.of(realRoot, AppConfig.getUploadDir(), safeSubFolder);
                Files.createDirectories(webMirror);
                Files.copy(target, webMirror.resolve(fileName), StandardCopyOption.REPLACE_EXISTING);
            } catch (IOException ignored) {
                // Best-effort mirror into exploded webapp; persistent storage remains primary
            }
        }
        String url = "/" + AppConfig.getUploadDir() + "/" + safeSubFolder + "/" + fileName;
        try {
            new com.romanticdining.dao.UploadedFileDAO().save(url, part.getContentType(), Files.readAllBytes(target));
        } catch (java.sql.SQLException ex) {
            // Van con ban tren o dia; chi mat kha nang doc lai tu may khac
            org.slf4j.LoggerFactory.getLogger(FileUploadUtil.class).warn("Khong luu duoc ban sao anh vao CSDL: {}", ex.getMessage());
        }
        return url;
    }

    private static String extractExtension(String filename) {
        if (filename == null) return "";
        String base = new File(filename).getName();
        int dot = base.lastIndexOf('.');
        return (dot >= 0) ? base.substring(dot).toLowerCase() : "";
    }
}
