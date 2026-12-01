package com.romanticdining.util;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeParseException;
import java.util.regex.Pattern;

public final class ValidationUtil {
    private static final Pattern EMAIL_PATTERN = Pattern.compile("^(?!.*@(.)\\1{2,}\\.)[A-Za-z0-9+_.-]{2,}@[A-Za-z0-9.-]{2,}\\.[A-Za-z]{2,}$");
    private static final Pattern VN_PHONE_PATTERN = Pattern.compile("^(0|\\+84)(3|5|7|8|9)[0-9]{8}$|^0[2][0-9]{8,9}$");
    private ValidationUtil() {}

    public static boolean isBlank(String value) { return value == null || value.trim().isEmpty(); }
    public static String trimOrNull(String value) {
        if (value == null) return null;
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
    public static boolean isValidEmail(String email) { return !isBlank(email) && EMAIL_PATTERN.matcher(email.trim()).matches(); }
    public static boolean isValidPhone(String phone) { return !isBlank(phone) && VN_PHONE_PATTERN.matcher(phone.trim().replaceAll("\\s+", "")).matches(); }
    public static boolean isStrongPassword(String password) { return password != null && password.length() >= 6 && password.length() <= 100; }

    public static Integer parseIntOrNull(String value) {
        if (isBlank(value)) return null;
        try { return Integer.parseInt(value.trim()); } catch (NumberFormatException e) { return null; }
    }
    public static int parseIntOrDefault(String value, int defaultVal) {
        Integer parsed = parseIntOrNull(value);
        return parsed != null ? parsed : defaultVal;
    }
    public static BigDecimal parseBigDecimalOrNull(String value) {
        if (isBlank(value)) return null;
        try { return new BigDecimal(value.trim().replace(",", "")); } catch (NumberFormatException e) { return null; }
    }
    public static LocalDate parseDateOrNull(String value) {
        if (isBlank(value)) return null;
        try { return LocalDate.parse(value.trim()); } catch (DateTimeParseException e) { return null; }
    }
    public static LocalTime parseTimeOrNull(String value) {
        if (isBlank(value)) return null;
        try { return LocalTime.parse(value.trim()); } catch (DateTimeParseException e) { return null; }
    }
    public static boolean isPositive(BigDecimal value) { return value != null && value.compareTo(BigDecimal.ZERO) > 0; }
    public static boolean isNonNegative(BigDecimal value) { return value != null && value.compareTo(BigDecimal.ZERO) >= 0; }
}
