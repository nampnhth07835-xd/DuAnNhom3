package com.romanticdining.util;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.google.gson.JsonPrimitive;
import com.google.gson.JsonSerializer;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.io.PrintWriter;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.Map;

public final class JsonResponseUtil {
    private static final Gson GSON = new GsonBuilder()
            .registerTypeAdapter(LocalDate.class,
                    (JsonSerializer<LocalDate>) (src, type, ctx) -> new JsonPrimitive(src.format(DateTimeFormatter.ISO_LOCAL_DATE)))
            .registerTypeAdapter(LocalTime.class,
                    (JsonSerializer<LocalTime>) (src, type, ctx) -> new JsonPrimitive(src.format(DateTimeFormatter.ofPattern("HH:mm"))))
            .registerTypeAdapter(LocalDateTime.class,
                    (JsonSerializer<LocalDateTime>) (src, type, ctx) -> new JsonPrimitive(src.format(DateTimeFormatter.ISO_LOCAL_DATE_TIME)))
            .serializeNulls()
            .create();

    private JsonResponseUtil() {}
    public static Gson getGson() { return GSON; }

    public static void sendSuccess(HttpServletResponse resp, String message, Object data) throws IOException {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("success", true);
        body.put("message", message);
        body.put("data", data);
        writeJson(resp, HttpServletResponse.SC_OK, body);
    }

    public static void sendSuccess(HttpServletResponse resp, Object data) throws IOException {
        sendSuccess(resp, "OK", data);
    }

    public static void sendError(HttpServletResponse resp, int statusCode, String message) throws IOException {
        sendError(resp, statusCode, message, null);
    }

    public static void sendError(HttpServletResponse resp, int statusCode, String message, Object data) throws IOException {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("success", false);
        body.put("message", message);
        body.put("data", data);
        writeJson(resp, statusCode, body);
    }

    private static void writeJson(HttpServletResponse resp, int statusCode, Object payload) throws IOException {
        resp.setStatus(statusCode);
        resp.setContentType("application/json; charset=UTF-8");
        resp.setCharacterEncoding(StandardCharsets.UTF_8.name());
        try (PrintWriter out = resp.getWriter()) {
            out.print(GSON.toJson(payload));
            out.flush();
        }
    }
}
