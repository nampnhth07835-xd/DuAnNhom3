package com.romanticdining.config;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.nio.charset.StandardCharsets;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Properties;

public final class AppConfig {
    private static final Properties PROPS = new Properties();
    private static final Properties MAIL_RUNTIME_PROPS = new Properties();
    private static final File MAIL_RUNTIME_FILE = new File(
            System.getProperty("user.home"), ".romantic-dining-mail.properties");

    static {
        try (InputStream is = AppConfig.class.getClassLoader().getResourceAsStream("db.properties")) {
            if (is != null) {
                PROPS.load(new InputStreamReader(is, StandardCharsets.UTF_8));
            }
        } catch (IOException e) {
            throw new ExceptionInInitializerError("Failed to load db.properties: " + e.getMessage());
        }
        reloadRuntimeMailProps();
    }

    private AppConfig() {}

    public static synchronized void reloadRuntimeMailProps() {
        MAIL_RUNTIME_PROPS.clear();
        if (MAIL_RUNTIME_FILE.exists() && MAIL_RUNTIME_FILE.isFile()) {
            try (InputStreamReader reader = new InputStreamReader(
                    new FileInputStream(MAIL_RUNTIME_FILE), StandardCharsets.UTF_8)) {
                MAIL_RUNTIME_PROPS.load(reader);
            } catch (IOException ignored) {
                // Keep defaults if runtime file cannot be read
            }
        }
    }

    public static String get(String propKey, String envKey, String defaultValue) {
        String envVal = System.getenv(envKey);
        if (envVal != null && !envVal.isBlank()) return envVal.trim();
        String propVal = PROPS.getProperty(propKey);
        if (propVal != null && !propVal.isBlank()) return propVal.trim();
        return defaultValue;
    }

    /**
     * Resolves mail settings with priority:
     *   1. Runtime config saved from /admin/analytics (~/.romantic-dining-mail.properties)
     *   2. OS Environment Variables (MAIL_SMTP_*)
     *   3. db.properties
     *   4. defaultValue
     */
    public static synchronized String getMail(String propKey, String envKey, String defaultValue) {
        String rtVal = MAIL_RUNTIME_PROPS.getProperty(propKey);
        if (rtVal != null && !rtVal.isBlank()) return rtVal.trim();
        return get(propKey, envKey, defaultValue);
    }

    public static int getMailInt(String propKey, String envKey, int defaultValue) {
        try {
            return Integer.parseInt(getMail(propKey, envKey, String.valueOf(defaultValue)));
        } catch (NumberFormatException e) {
            return defaultValue;
        }
    }

    public static synchronized void saveRuntimeMailConfig(String host,
                                                          int port,
                                                          String security,
                                                          String username,
                                                          String password,
                                                          String fromEmail,
                                                          String fromName,
                                                          String overrideRecipient) throws IOException {
        if (host != null) MAIL_RUNTIME_PROPS.setProperty("mail.smtp.host", host.trim());
        int safePort = (port > 0 && port <= 65535) ? port : ("SSL".equalsIgnoreCase(security) ? 465 : 587);
        MAIL_RUNTIME_PROPS.setProperty("mail.smtp.port", String.valueOf(safePort));
        if (security != null && !security.isBlank()) {
            MAIL_RUNTIME_PROPS.setProperty("mail.smtp.security", security.trim().toUpperCase());
        }
        if (username != null) MAIL_RUNTIME_PROPS.setProperty("mail.smtp.username", username.trim());
        // Preserve existing password if user leaves password field blank when updating other fields
        if (password != null && !password.isBlank()) {
            MAIL_RUNTIME_PROPS.setProperty("mail.smtp.password", password.replaceAll("\\s+", ""));
        }
        if (fromEmail != null) MAIL_RUNTIME_PROPS.setProperty("mail.from", fromEmail.trim());
        if (fromName != null && !fromName.isBlank()) MAIL_RUNTIME_PROPS.setProperty("mail.from.name", fromName.trim());
        MAIL_RUNTIME_PROPS.setProperty("mail.override.recipient",
                overrideRecipient != null ? overrideRecipient.trim() : "");

        try (OutputStreamWriter writer = new OutputStreamWriter(
                new FileOutputStream(MAIL_RUNTIME_FILE), StandardCharsets.UTF_8)) {
            MAIL_RUNTIME_PROPS.store(writer, "L'Amour Dining Runtime SMTP Configuration (R280)");
        }
    }

    public static synchronized Map<String, Object> getMailConfigSnapshot() {
        String host = getMail("mail.smtp.host", "MAIL_SMTP_HOST", "smtp.gmail.com");
        String security = getMail("mail.smtp.security", "MAIL_SMTP_SECURITY", "STARTTLS");
        if (host == null || host.isBlank() || host.contains("@")) {
            host = "smtp.gmail.com";
        }
        int port = getMailInt("mail.smtp.port", "MAIL_SMTP_PORT", 587);
        if (port <= 0 || port > 65535) {
            port = "SSL".equalsIgnoreCase(security) ? 465 : 587;
        }
        String username = getMail("mail.smtp.username", "MAIL_SMTP_USER", "");
        String password = getMail("mail.smtp.password", "MAIL_SMTP_PASSWORD", "");
        String fromEmail = getMail("mail.from", "MAIL_FROM", username);
        String fromName = getMail("mail.from.name", "MAIL_FROM_NAME", "L'Amour Dining Reports");
        String overrideRecipient = getMail("mail.override.recipient", "MAIL_OVERRIDE_RECIPIENT", "");
        boolean ready = !host.isBlank() && !username.isBlank() && !password.isBlank();

        Map<String, Object> m = new LinkedHashMap<>();
        m.put("host", host);
        m.put("port", port);
        m.put("security", security);
        m.put("username", username);
        m.put("hasPassword", !password.isBlank());
        m.put("fromEmail", fromEmail);
        m.put("fromName", fromName);
        m.put("overrideRecipient", overrideRecipient);
        m.put("ready", ready);
        m.put("configPath", MAIL_RUNTIME_FILE.getAbsolutePath());
        return m;
    }

    public static int getInt(String propKey, String envKey, int defaultValue) {
        try {
            return Integer.parseInt(get(propKey, envKey, String.valueOf(defaultValue)));
        } catch (NumberFormatException e) {
            return defaultValue;
        }
    }

    public static String getDbHost() { return get("db.host", "DB_HOST", "localhost"); }
    public static String getDbPort() { return get("db.port", "DB_PORT", "1433"); }
    public static String getDbName() { return get("db.name", "DB_NAME", "RomanticDiningStore"); }
    public static String getDbUsername() { return get("db.username", "DB_USER", "sa"); }
    public static String getDbPassword() { return get("db.password", "DB_PASSWORD", "123456"); }

    public static String getJdbcUrl() {
        String instance = get("db.instanceName", "DB_INSTANCE", "");
        String encrypt = get("db.encrypt", "DB_ENCRYPT", "true");
        String trustCert = get("db.trustServerCertificate", "DB_TRUST_CERT", "true");
        String integrated = get("db.integratedSecurity", "DB_INTEGRATED_SECURITY", "false");
        int loginTimeout = getInt("db.loginTimeout", "DB_LOGIN_TIMEOUT", 5);
        String serverPart = (instance != null && !instance.isBlank())
                ? getDbHost() + "\\" + instance
                : getDbHost() + ":" + getDbPort();
        StringBuilder sb = new StringBuilder();
        sb.append("jdbc:sqlserver://").append(serverPart)
          .append(";databaseName=").append(getDbName())
          .append(";encrypt=").append(encrypt)
          .append(";trustServerCertificate=").append(trustCert)
          .append(";loginTimeout=").append(loginTimeout)
          .append(";sendStringParametersAsUnicode=true");
        if ("true".equalsIgnoreCase(integrated)) {
            sb.append(";integratedSecurity=true");
        }
        return sb.toString();
    }

    public static int getPoolMaxSize() { return getInt("db.pool.maxSize", "DB_POOL_MAX_SIZE", 15); }
    public static int getPoolMinIdle() { return getInt("db.pool.minIdle", "DB_POOL_MIN_IDLE", 1); }
    public static long getPoolConnectionTimeoutMs() { return getInt("db.pool.connectionTimeoutMs", "DB_POOL_CONN_TIMEOUT_MS", 5000); }
    public static long getPoolIdleTimeoutMs() { return getInt("db.pool.idleTimeoutMs", "DB_POOL_IDLE_TIMEOUT_MS", 300000); }
    public static long getPoolMaxLifetimeMs() { return getInt("db.pool.maxLifetimeMs", "DB_POOL_MAX_LIFETIME_MS", 1800000); }
    public static String getUploadDir() { return get("app.upload.dir", "APP_UPLOAD_DIR", "uploads"); }
    public static java.nio.file.Path getPersistentUploadBasePath() {
        String custom = get("app.upload.storage.dir", "APP_UPLOAD_STORAGE_DIR", "");
        if (!custom.isBlank()) return java.nio.file.Path.of(custom);
        return java.nio.file.Path.of(System.getProperty("user.home"), ".lamour-uploads");
    }
    public static int getMaxFileSizeMb() { return getInt("app.upload.maxFileSizeMb", "APP_UPLOAD_MAX_MB", 10); }
    public static int getPrimaryRestaurantId() { return getInt("app.primaryRestaurantId", "APP_PRIMARY_RESTAURANT_ID", 1); }

    // Tai khoan nhan chuyen khoan cua quan (hien duoi ma QR). Cau hinh trong db.properties hoac bien moi truong.
    // Admin co the ghi de tai Quan ly tham so (nhom Thanh toan QR)
    public static String getBankName() { return paramOr("bank_name", get("app.bank.name", "APP_BANK_NAME", "Vietcombank")); }
    public static String getBankAccount() { return paramOr("bank_account", get("app.bank.account", "APP_BANK_ACCOUNT", "0123456789")); }
    public static String getBankOwner() { return paramOr("bank_owner", get("app.bank.owner", "APP_BANK_OWNER", "NHA HANG L'AMOUR DINING")); }

    /**
     * Dia chi web cong khai (ngrok cua may nay / tham so public_base_url / IP Wi-Fi), da gom context path,
     * khong co "/" o cuoi. Dung cho moi ma QR khach quet bang dien thoai (thanh toan, QR tai ban, ve cho).
     */
    public static String getPublicBaseUrl(jakarta.servlet.http.HttpServletRequest req) {
        String base = com.romanticdining.controller.QrPaymentServlet.resolvePublicBaseUrl(req);
        if (base != null) lastPublicBaseUrl = base;
        return base;
    }

    private static volatile String lastPublicBaseUrl;

    /**
     * Dia chi web cong khai khi khong co request (email gui nen, vd email cam on sau khi thanh toan):
     * tham so public_base_url neu Admin da dat, khong thi dia chi lan gan nhat da tinh tu mot request. Co the null.
     */
    public static String getPublicBaseUrl() {
        try {
            String base = com.romanticdining.dao.SystemParameterDAO.get("public_base_url");
            if (base != null && base.matches("(?i)https?://\\S+")) return base.replaceAll("/+$", "");
        } catch (RuntimeException ignored) {
            // CSDL chua san sang -> dung dia chi da nho
        }
        return lastPublicBaseUrl;
    }

    /** Anh ma QR (dich vu tao anh QR cong khai, giong trang thanh toan QR hien co). */
    public static String qrImageUrl(String data, int size) {
        return "https://api.qrserver.com/v1/create-qr-code/?size=" + size + "x" + size + "&data="
                + java.net.URLEncoder.encode(data == null ? "" : data, StandardCharsets.UTF_8);
    }

    private static String paramOr(String key, String fallback) {
        try {
            String v = com.romanticdining.dao.SystemParameterDAO.get(key);
            return v != null ? v : fallback;
        } catch (RuntimeException ex) {
            return fallback;
        }
    }
}
