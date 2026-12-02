package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.AuthService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Controller handling all public authentication routes:
 *   /auth/login, /auth/register, /auth/logout, /auth/verify-otp, /auth/forgot-password
 */
@WebServlet(name = "AuthServlet", urlPatterns = {"/auth/*"})
public class AuthServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AuthServlet.class);
    private static final java.util.concurrent.ConcurrentHashMap<String, HttpSession> ACTIVE_CUSTOMER_SESSIONS_BY_IP = new java.util.concurrent.ConcurrentHashMap<>();
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        String action = normalizePath(req.getPathInfo());

        switch (action) {
            case "/login" -> {
                req.setAttribute("returnUrl", req.getParameter("returnUrl"));
                req.setAttribute("pageTitle", "Đăng nhập | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/auth/login.jsp").forward(req, resp);
            }
            case "/register" -> {
                req.setAttribute("pageTitle", "Đăng ký tài khoản cặp đôi | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/auth/register.jsp").forward(req, resp);
            }
            case "/verify-otp" -> {
                HttpSession session = req.getSession(false);
                User current = (session != null) ? (User) session.getAttribute(SessionKeys.CURRENT_USER) : null;
                if (current == null) {
                    FlashMessageUtil.setWarning(req, "Vui lòng đăng nhập để xác thực mã OTP.");
                    resp.sendRedirect(req.getContextPath() + "/auth/login");
                    return;
                }
                long cooldownSec = 0L;
                Object availObj = session.getAttribute("otpResendAvailableAt");
                if (availObj instanceof Long availAt) {
                    long diff = (availAt - System.currentTimeMillis() + 999L) / 1000L;
                    if (diff > 0) cooldownSec = diff;
                }
                req.setAttribute("otpCooldownSec", cooldownSec);
                req.setAttribute("otpType", ValidationUtil.isBlank(req.getParameter("type")) ? "EMAIL" : req.getParameter("type"));
                req.setAttribute("pageTitle", "Xác thực OTP | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/auth/verify-otp.jsp").forward(req, resp);
            }
            case "/forgot-password" -> {
                req.setAttribute("pageTitle", "Khôi phục mật khẩu | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/auth/forgot-password.jsp").forward(req, resp);
            }
            case "/logout" -> handleLogout(req, resp);
            default -> resp.sendRedirect(req.getContextPath() + "/auth/login");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String action = normalizePath(req.getPathInfo());

        switch (action) {
            case "/login" -> handleLoginPost(req, resp);
            case "/register" -> handleRegisterPost(req, resp);
            case "/verify-otp" -> handleVerifyOtpPost(req, resp);
            case "/forgot-password" -> handleForgotPasswordPost(req, resp);
            case "/logout" -> handleLogout(req, resp);
            default -> resp.sendError(HttpServletResponse.SC_NOT_FOUND);
        }
    }

    private void handleLoginPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String email = req.getParameter("email");
        String password = req.getParameter("password");
        String returnUrl = req.getParameter("returnUrl");

        try {
            User authenticated = authService.login(email, password);
            establishAuthenticatedSession(req, authenticated);

            FlashMessageUtil.setSuccess(req, "Chào mừng " + authenticated.getFullName() + " quay trở lại!");

            if (authenticated.isStaff()) {
                if (isSafeRelativeReturnUrl(returnUrl)
                        && (returnUrl.startsWith("/admin") || returnUrl.startsWith("/staff"))) {
                    resp.sendRedirect(req.getContextPath() + returnUrl);
                } else {
                    resp.sendRedirect(req.getContextPath() + "/admin/dashboard");
                }
            } else if (isSafeRelativeReturnUrl(returnUrl)) {
                resp.sendRedirect(req.getContextPath() + returnUrl);
            } else {
                resp.sendRedirect(req.getContextPath() + "/home");
            }
        } catch (BusinessException ex) {
            req.setAttribute("errorMessage", ex.getMessage());
            req.setAttribute("emailValue", email);
            req.setAttribute("returnUrl", returnUrl);
            req.setAttribute("pageTitle", "Đăng nhập | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/auth/login.jsp").forward(req, resp);
        } catch (SQLException ex) {
            LOGGER.error("Login database error", ex);
            req.setAttribute("errorMessage", "Không thể kết nối cơ sở dữ liệu. Vui lòng thử lại sau.");
            req.setAttribute("emailValue", email);
            req.getRequestDispatcher("/WEB-INF/views/auth/login.jsp").forward(req, resp);
        }
    }

    private void handleRegisterPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String fullName = req.getParameter("fullName");
        String email = req.getParameter("email");
        String phone = req.getParameter("phoneNumber");
        LocalDate dob = ValidationUtil.parseDateOrNull(req.getParameter("dob"));
        String password = req.getParameter("password");
        String confirmPassword = req.getParameter("confirmPassword");

        try {
            enforceSingleCustomerPerDevice(req, null);
            AuthService.RegistrationResult result = authService.registerCustomer(
                    fullName, email, phone, dob, password, confirmPassword
            );

            HttpSession session = req.getSession(true);
            session.setAttribute(SessionKeys.CURRENT_USER, result.user());
            session.setAttribute(SessionKeys.USER_ROLES, result.user().getRoleCodes());
            session.setAttribute("otpResendAvailableAt", System.currentTimeMillis() + 60_000L);
            registerDeviceSession(req, session, result.user());

            FlashMessageUtil.setSuccess(req, "Đăng ký thành công! Vui lòng kiểm tra email để lấy mã OTP xác thực.");
            resp.sendRedirect(req.getContextPath() + "/auth/verify-otp?type=EMAIL");
        } catch (BusinessException ex) {
            req.setAttribute("errorMessage", ex.getMessage());
            req.setAttribute("fullName", fullName);
            req.setAttribute("email", email);
            req.setAttribute("phoneNumber", phone);
            req.setAttribute("dob", req.getParameter("dob"));
            req.setAttribute("pageTitle", "Đăng ký tài khoản cặp đôi | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/auth/register.jsp").forward(req, resp);
        } catch (SQLException ex) {
            LOGGER.error("Register database error", ex);
            req.setAttribute("errorMessage", "Lỗi hệ thống khi tạo tài khoản. Vui lòng kiểm tra lại.");
            req.getRequestDispatcher("/WEB-INF/views/auth/register.jsp").forward(req, resp);
        }
    }

    private void handleVerifyOtpPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        User current = (session != null) ? (User) session.getAttribute(SessionKeys.CURRENT_USER) : null;
        if (current == null) {
            resp.sendRedirect(req.getContextPath() + "/auth/login");
            return;
        }

        String op = req.getParameter("op");
        String type = ValidationUtil.isBlank(req.getParameter("type")) ? "EMAIL" : req.getParameter("type");

        try {
            if ("resend".equalsIgnoreCase(op)) {
                Object availObj = session.getAttribute("otpResendAvailableAt");
                if (availObj instanceof Long availAt && System.currentTimeMillis() < availAt) {
                    long waitSec = Math.max(1L, (availAt - System.currentTimeMillis() + 999L) / 1000L);
                    FlashMessageUtil.setWarning(req, "Vui lòng chờ " + waitSec + " giây trước khi gửi lại mã OTP.");
                    resp.sendRedirect(req.getContextPath() + "/auth/verify-otp?type=" + type);
                    return;
                }
                authService.resendOtp(current.getUserId(), type);
                session.setAttribute("otpResendAvailableAt", System.currentTimeMillis() + 60_000L);
                FlashMessageUtil.setInfo(req, "Đã gửi lại mã OTP mới tới email của bạn (hiệu lực 15 phút).");
                resp.sendRedirect(req.getContextPath() + "/auth/verify-otp?type=" + type);
                return;
            }

            String otpCode = req.getParameter("otpCode");
            authService.verifyOtp(current.getUserId(), type, otpCode);
            session.removeAttribute("otpResendAvailableAt");
            FlashMessageUtil.setSuccess(req, "Xác thực tài khoản thành công!");
            resp.sendRedirect(req.getContextPath() + "/account/profile");
        } catch (BusinessException ex) {
            req.setAttribute("errorMessage", ex.getMessage());
            req.setAttribute("otpType", type);
            req.setAttribute("pageTitle", "Xác thực OTP | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/auth/verify-otp.jsp").forward(req, resp);
        } catch (SQLException ex) {
            LOGGER.error("OTP verification error", ex);
            req.setAttribute("errorMessage", "Lỗi hệ thống khi xác thực OTP.");
            req.setAttribute("otpType", type);
            req.getRequestDispatcher("/WEB-INF/views/auth/verify-otp.jsp").forward(req, resp);
        }
    }

    private void handleForgotPasswordPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        String step = req.getParameter("step");
        String email = req.getParameter("email");

        try {
            if ("reset".equalsIgnoreCase(step)) {
                String otpCode = req.getParameter("otpCode");
                String newPassword = req.getParameter("newPassword");
                String confirmPassword = req.getParameter("confirmPassword");
                authService.resetPassword(email, otpCode, newPassword, confirmPassword);
                FlashMessageUtil.setSuccess(req, "Khôi phục mật khẩu thành công! Bạn có thể đăng nhập bằng mật khẩu mới.");
                resp.sendRedirect(req.getContextPath() + "/auth/login");
                return;
            }

            // Default step: request recovery OTP
            AuthService.RecoveryOtpResult otpResult = authService.requestPasswordRecovery(email);
            req.setAttribute("recoveryStep", "reset");
            req.setAttribute("recoveryEmail", otpResult.email());
            req.setAttribute("demoRecoveryOtp", otpResult.otpCode());
            req.setAttribute("infoMessage", "Đã tạo mã OTP khôi phục (hiệu lực 15 phút). Vui lòng nhập mã và mật khẩu mới.");
            req.setAttribute("pageTitle", "Đặt lại mật khẩu | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/auth/forgot-password.jsp").forward(req, resp);
        } catch (BusinessException ex) {
            req.setAttribute("errorMessage", ex.getMessage());
            req.setAttribute("recoveryStep", "reset".equalsIgnoreCase(step) ? "reset" : "request");
            req.setAttribute("recoveryEmail", email);
            req.setAttribute("pageTitle", "Khôi phục mật khẩu | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/auth/forgot-password.jsp").forward(req, resp);
        } catch (SQLException ex) {
            LOGGER.error("Forgot password error", ex);
            req.setAttribute("errorMessage", "Lỗi kết nối cơ sở dữ liệu khi khôi phục mật khẩu.");
            req.getRequestDispatcher("/WEB-INF/views/auth/forgot-password.jsp").forward(req, resp);
        }
    }

    private void handleLogout(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        HttpSession session = req.getSession(false);
        if (session != null) {
            User user = (User) session.getAttribute(SessionKeys.CURRENT_USER);
            authService.logStaffLogout(user);
            releaseDeviceSession(req, session);
            session.invalidate();
        }
        FlashMessageUtil.setInfo(req, "Bạn đã đăng xuất khỏi hệ thống.");
        resp.sendRedirect(req.getContextPath() + "/home");
    }

    public static HttpSession establishAuthenticatedSession(HttpServletRequest req, User authenticated) {
        enforceSingleCustomerPerDevice(req, authenticated);
        HttpSession oldSession = req.getSession(false);
        if (oldSession != null) {
            releaseDeviceSession(req, oldSession);
            oldSession.invalidate();
        }
        HttpSession newSession = req.getSession(true);
        newSession.setAttribute(SessionKeys.CURRENT_USER, authenticated);
        newSession.setAttribute(SessionKeys.USER_ROLES, authenticated.getRoleCodes());
        registerDeviceSession(req, newSession, authenticated);
        return newSession;
    }

    private static String resolveClientKey(HttpServletRequest req) {
        String ip = req.getRemoteAddr();
        if (ip == null || "127.0.0.1".equals(ip) || "0:0:0:0:0:0:0:1".equals(ip) || "::1".equals(ip)) {
            return "LOCALHOST";
        }
        return ip;
    }

    private static void enforceSingleCustomerPerDevice(HttpServletRequest req, User loggingInUser) {
        if (loggingInUser != null && loggingInUser.isStaff()) {
            return;
        }
        String key = resolveClientKey(req);
        HttpSession existing = ACTIVE_CUSTOMER_SESSIONS_BY_IP.get(key);
        if (existing == null) return;
        HttpSession currentReqSession = req.getSession(false);
        if (currentReqSession != null && existing.getId().equals(currentReqSession.getId())) {
            return;
        }
        try {
            User u = (User) existing.getAttribute(SessionKeys.CURRENT_USER);
            if (u != null && !u.isStaff()) {
                if (loggingInUser == null || u.getUserId() != loggingInUser.getUserId()) {
                    throw new BusinessException("Mỗi máy chỉ được đăng nhập 1 tài khoản khách hàng tại một thời điểm. Vui lòng đăng xuất tài khoản cũ trước.");
                }
            }
        } catch (IllegalStateException expired) {
            ACTIVE_CUSTOMER_SESSIONS_BY_IP.remove(key, existing);
        }
    }

    private static void registerDeviceSession(HttpServletRequest req, HttpSession session, User user) {
        if (user != null && !user.isStaff()) {
            ACTIVE_CUSTOMER_SESSIONS_BY_IP.put(resolveClientKey(req), session);
        }
    }

    private static void releaseDeviceSession(HttpServletRequest req, HttpSession session) {
        if (session != null) {
            ACTIVE_CUSTOMER_SESSIONS_BY_IP.remove(resolveClientKey(req), session);
        }
    }

    private String normalizePath(String pathInfo) {
        return (pathInfo == null || pathInfo.isBlank()) ? "/login" : pathInfo;
    }

    private boolean isSafeRelativeReturnUrl(String returnUrl) {
        return returnUrl != null && returnUrl.startsWith("/") && !returnUrl.startsWith("//");
    }
}
