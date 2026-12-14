package com.romanticdining.controller;

import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import com.romanticdining.config.AppConfig;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.AuthService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.UUID;

/**
 * Google OAuth 2.0 Sign-In / Sign-Up Controller:
 *   - GET /auth/google
 *   - GET /auth/google/callback
 */
@WebServlet(name = "GoogleAuthServlet", urlPatterns = {"/auth/google", "/auth/google/callback"})
public class GoogleAuthServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(GoogleAuthServlet.class);
    private static final String SESSION_STATE_KEY = "GOOGLE_OAUTH_STATE";

    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        String path = req.getServletPath();
        String clientId = AppConfig.get("google.client.id", "GOOGLE_CLIENT_ID", "");
        String clientSecret = AppConfig.get("google.client.secret", "GOOGLE_CLIENT_SECRET", "");

        if (ValidationUtil.isBlank(clientId) || ValidationUtil.isBlank(clientSecret)) {
            FlashMessageUtil.setWarning(req,
                    "Chức năng Google chưa được cấu hình Client ID / Secret trong db.properties (google.client.id, google.client.secret).");
            redirectTo(req, resp, "/auth/login");
            return;
        }

        String redirectUri = resolveRedirectUri(req);

        if ("/auth/google".equals(path)) {
            String state = UUID.randomUUID().toString();
            req.getSession(true).setAttribute(SESSION_STATE_KEY, state);

            String authUrl = "https://accounts.google.com/o/oauth2/v2/auth"
                    + "?client_id=" + urlEncode(clientId)
                    + "&redirect_uri=" + urlEncode(redirectUri)
                    + "&response_type=code"
                    + "&scope=" + urlEncode("openid email profile")
                    + "&state=" + urlEncode(state)
                    + "&prompt=select_account";
            resp.sendRedirect(authUrl);
            return;
        }

        // /auth/google/callback
        String error = req.getParameter("error");
        if (!ValidationUtil.isBlank(error)) {
            redirectError(req, resp, "/auth/login", "Đăng nhập Google đã bị hủy hoặc từ chối (" + error + ").");
            return;
        }

        String state = req.getParameter("state");
        String expectedState = (String) req.getSession(true).getAttribute(SESSION_STATE_KEY);
        req.getSession().removeAttribute(SESSION_STATE_KEY);
        if (ValidationUtil.isBlank(state) || !state.equals(expectedState)) {
            redirectError(req, resp, "/auth/login", "Phiên xác thực Google không hợp lệ. Vui lòng thử lại.");
            return;
        }

        String code = req.getParameter("code");
        if (ValidationUtil.isBlank(code)) {
            redirectError(req, resp, "/auth/login", "Không nhận được mã xác thực từ Google.");
            return;
        }

        try {
            HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build();

            String tokenBody = "code=" + urlEncode(code)
                    + "&client_id=" + urlEncode(clientId)
                    + "&client_secret=" + urlEncode(clientSecret)
                    + "&redirect_uri=" + urlEncode(redirectUri)
                    + "&grant_type=authorization_code";

            HttpRequest tokenReq = HttpRequest.newBuilder()
                    .uri(URI.create("https://oauth2.googleapis.com/token"))
                    .header("Content-Type", "application/x-www-form-urlencoded")
                    .timeout(Duration.ofSeconds(15))
                    .POST(HttpRequest.BodyPublishers.ofString(tokenBody))
                    .build();

            HttpResponse<String> tokenResp = http.send(tokenReq, HttpResponse.BodyHandlers.ofString());
            if (tokenResp.statusCode() != 200) {
                LOGGER.warn("Google token exchange failed: HTTP {} {}", tokenResp.statusCode(), tokenResp.body());
                redirectError(req, resp, "/auth/login", "Không thể đổi mã xác thực Google. Vui lòng kiểm tra cấu hình OAuth.");
                return;
            }

            JsonObject tokenJson = JsonParser.parseString(tokenResp.body()).getAsJsonObject();
            String accessToken = tokenJson.has("access_token") ? tokenJson.get("access_token").getAsString() : null;
            if (ValidationUtil.isBlank(accessToken)) {
                redirectError(req, resp, "/auth/login", "Google không trả về access_token.");
                return;
            }

            HttpRequest userInfoReq = HttpRequest.newBuilder()
                    .uri(URI.create("https://www.googleapis.com/oauth2/v3/userinfo"))
                    .header("Authorization", "Bearer " + accessToken)
                    .timeout(Duration.ofSeconds(15))
                    .GET()
                    .build();

            HttpResponse<String> userInfoResp = http.send(userInfoReq, HttpResponse.BodyHandlers.ofString());
            if (userInfoResp.statusCode() != 200) {
                redirectError(req, resp, "/auth/login", "Không thể lấy thông tin tài khoản từ Google.");
                return;
            }

            JsonObject profile = JsonParser.parseString(userInfoResp.body()).getAsJsonObject();
            boolean emailVerified = (profile.has("email_verified") && !profile.get("email_verified").isJsonNull()
                    && profile.get("email_verified").getAsBoolean())
                    || (profile.has("verified_email") && !profile.get("verified_email").isJsonNull()
                    && profile.get("verified_email").getAsBoolean());
            String email = profile.has("email") && !profile.get("email").isJsonNull()
                    ? profile.get("email").getAsString() : null;
            String name = profile.has("name") && !profile.get("name").isJsonNull()
                    ? profile.get("name").getAsString() : null;
            if (!emailVerified || ValidationUtil.isBlank(email)) {
                redirectError(req, resp, "/auth/login", "Tài khoản Google chưa xác minh địa chỉ email.");
                return;
            }

            User user = authService.loginOrRegisterWithGoogle(email, name);
            SessionKeys.setCustomerSession(req, user);
            FlashMessageUtil.setSuccess(req, "Đăng nhập Google thành công! Chào mừng " + user.getFullName() + ".");
            redirectTo(req, resp, "/home");
        } catch (BusinessException ex) {
            redirectError(req, resp, "/auth/login", ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Google OAuth callback error", ex);
            redirectError(req, resp, "/auth/login", "Đã xảy ra lỗi khi đăng nhập bằng Google.");
        }
    }

    private String resolveRedirectUri(HttpServletRequest req) {
        String configured = AppConfig.get("google.redirect.uri", "GOOGLE_REDIRECT_URI", "");
        if (!ValidationUtil.isBlank(configured)) return configured;
        int port = req.getServerPort();
        boolean isDefaultPort = ("http".equalsIgnoreCase(req.getScheme()) && port == 80)
                || ("https".equalsIgnoreCase(req.getScheme()) && port == 443);
        return req.getScheme() + "://" + req.getServerName()
                + (isDefaultPort ? "" : ":" + port)
                + req.getContextPath() + "/auth/google/callback";
    }

    private String urlEncode(String val) {
        return URLEncoder.encode(val == null ? "" : val, StandardCharsets.UTF_8);
    }
}
