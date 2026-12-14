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
 * Customer Portal Authentication Servlet:
 *   /auth/login, /auth/register, /auth/logout, /auth/verify-otp, /auth/forgot-password
 * Stores session exclusively in SessionKeys.CUSTOMER_USER so it never conflicts with Admin/Staff tabs.
 */
@WebServlet(name = "AuthServlet", urlPatterns = {"/auth/*"})
public class AuthServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AuthServlet.class);
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        String action = normalizePath(req.getPathInfo());

        switch (action) {
            case "/login" -> {
                req.setAttribute("returnUrl", req.getParameter("returnUrl"));
                req.setAttribute("pageTitle", "Đăng nhập khách hàng | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/auth/login.jsp").forward(req, resp);
            }
            case "/register" -> {
                req.setAttribute("pageTitle", "Đăng ký tài khoản cặp đôi | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/auth/register.jsp").forward(req, resp);
            }
            case "/verify-otp" -> {
                HttpSession session = req.getSession(false);
                User current = SessionKeys.getCustomerUser(req);
                if (current == null) {
                    FlashMessageUtil.setWarning(req, "Vui lòng đăng nhập tài khoản khách hàng để xác thực mã OTP.");
                    resp.sendRedirect(req.getContextPath() + "/auth/login");
                    return;
                }
                long cooldownSec = 0L;
                Object availObj = session != null ? session.getAttribute("otpResendAvailableAt") : null;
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
            // Khong cho phep dang xuat qua GET (chong CSRF qua the img/link); luon dung form POST
            case "/logout" -> {
                String portal = req.getParameter("portal");
                String dest = "admin".equalsIgnoreCase(portal) ? "/admin/login"
                        : ("staff".equalsIgnoreCase(portal) ? "/admin/login?portal=staff" : "/home");
                resp.sendRedirect(req.getContextPath() + dest);
            }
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
            boolean justEnabled = false;
            if (!authenticated.isCustomer() && authenticated.isStaff()) {
                // Email nay dang la tai khoan noi bo, chua co ho so khach hang: hoi truoc, khach dong y thi mo them
                // tai khoan khach (dung chung email + mat khau). Khong nhac gi toi trang quan ly / nhan vien o trang khach.
                if (!"1".equals(req.getParameter("enableCustomer"))) {
                    req.setAttribute("offerCustomerProfile", true);
                    req.setAttribute("emailValue", email);
                    req.setAttribute("returnUrl", returnUrl);
                    req.setAttribute("pageTitle", "Đăng nhập khách hàng | L'Amour Dining");
                    req.getRequestDispatcher("/WEB-INF/views/auth/login.jsp").forward(req, resp);
                    return;
                }
                authenticated = authService.enableCustomerProfile(authenticated, "khách tự mở khi đăng nhập trang khách");
                justEnabled = true;
            }
            SessionKeys.setCustomerSession(req, authenticated);

            FlashMessageUtil.setSuccess(req, justEnabled
                    ? "Đã tạo tài khoản khách hàng cho email này. Chào mừng " + authenticated.getFullName() + "!"
                    : "Chào mừng " + authenticated.getFullName() + " quay trở lại!");
            if (isSafeRelativeReturnUrl(returnUrl) && !returnUrl.startsWith("/admin") && !returnUrl.startsWith("/staff")) {
                resp.sendRedirect(req.getContextPath() + returnUrl);
            } else {
                resp.sendRedirect(req.getContextPath() + "/home");
            }
        } catch (BusinessException ex) {
            req.setAttribute("errorMessage", ex.getMessage());
            req.setAttribute("emailValue", email);
            req.setAttribute("returnUrl", returnUrl);
            req.setAttribute("pageTitle", "Đăng nhập khách hàng | L'Amour Dining");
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
            AuthService.RegistrationResult result = authService.registerCustomer(
                    fullName, email, phone, dob, password, confirmPassword
            );

            if (result.otpCode() == null) {
                // Email nhan su da co tai khoan: nhap dung mat khau cua email do -> mo them tai khoan khach, khong can OTP
                SessionKeys.setCustomerSession(req, result.user());
                FlashMessageUtil.setSuccess(req, "Đã tạo tài khoản khách hàng cho email này (dùng chung mật khẩu hiện tại). Chào mừng "
                        + result.user().getFullName() + "!");
                resp.sendRedirect(req.getContextPath() + "/home");
                return;
            }
            SessionKeys.setCustomerSession(req, result.user());
            HttpSession session = req.getSession(true);
            session.setAttribute("otpResendAvailableAt", System.currentTimeMillis() + 60_000L);

            int counterBookings = authService.countClaimableCounterBookings(phone);
            FlashMessageUtil.setSuccess(req, "Đăng ký thành công! Vui lòng kiểm tra email để lấy mã OTP xác thực."
                    + (counterBookings > 0
                    ? " Có " + counterBookings + " đơn đặt tại quầy dùng số điện thoại này: vào \"Tra cứu đơn\", nhập số điện thoại"
                    + " + mã đơn (in trên hóa đơn / phiếu) để gắn đơn vào tài khoản."
                    : ""));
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
        User current = SessionKeys.getCustomerUser(req);
        if (current == null) {
            resp.sendRedirect(req.getContextPath() + "/auth/login");
            return;
        }

        String op = req.getParameter("op");
        String type = ValidationUtil.isBlank(req.getParameter("type")) ? "EMAIL" : req.getParameter("type");

        try {
            if ("resend".equals(op)) {
                Object availObj = session.getAttribute("otpResendAvailableAt");
                if (availObj instanceof Long availAt && System.currentTimeMillis() < availAt) {
                    long waitSec = Math.max(1L, (availAt - System.currentTimeMillis() + 999L) / 1000L);
                    req.setAttribute("errorMessage", "Vui lòng chờ " + waitSec + " giây trước khi yêu cầu gửi lại OTP.");
                } else {
                    authService.resendOtp(current.getUserId(), type);
                    session.setAttribute("otpResendAvailableAt", System.currentTimeMillis() + 60_000L);
                    req.setAttribute("otpCooldownSec", 60L);
                    req.setAttribute("infoMessage", "Đã gửi lại mã OTP tới " + current.getEmail() + ". Vui lòng kiểm tra hộp thư.");
                }
                req.setAttribute("otpType", type);
                req.setAttribute("pageTitle", "Xác thực OTP | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/auth/verify-otp.jsp").forward(req, resp);
                return;
            }

            String otpCode = req.getParameter("otpCode");
            authService.verifyOtp(current.getUserId(), type, otpCode);
            FlashMessageUtil.setSuccess(req, "Xác thực OTP (" + type + ") thành công!");
            resp.sendRedirect(req.getContextPath() + "/account/profile");
        } catch (BusinessException ex) {
            req.setAttribute("errorMessage", ex.getMessage());
            req.setAttribute("otpType", type);
            req.setAttribute("pageTitle", "Xác thực OTP | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/auth/verify-otp.jsp").forward(req, resp);
        } catch (SQLException ex) {
            LOGGER.error("OTP verification DB error", ex);
            req.setAttribute("errorMessage", "Lỗi hệ thống khi xác thực OTP.");
            req.getRequestDispatcher("/WEB-INF/views/auth/verify-otp.jsp").forward(req, resp);
        }
    }

    private void handleForgotPasswordPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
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
        String portal = req.getParameter("portal");
        if ("admin".equalsIgnoreCase(portal)) {
            User u = SessionKeys.getAdminUser(req);
            authService.logStaffLogout(u);
            SessionKeys.clearPortalSession(req, "admin");
            FlashMessageUtil.setInfo(req, "Đã đăng xuất khỏi trang Quản lý.");
            resp.sendRedirect(req.getContextPath() + "/admin/login");
            return;
        }
        if ("staff".equalsIgnoreCase(portal)) {
            User u = SessionKeys.getStaffUser(req);
            authService.logStaffLogout(u);
            SessionKeys.clearPortalSession(req, "staff");
            FlashMessageUtil.setInfo(req, "Đã đăng xuất khỏi trang Nhân viên.");
            resp.sendRedirect(req.getContextPath() + "/admin/login?portal=staff");
            return;
        }
        SessionKeys.clearPortalSession(req, "customer");
        FlashMessageUtil.setInfo(req, "Bạn đã đăng xuất tài khoản khách hàng.");
        resp.sendRedirect(req.getContextPath() + "/home");
    }

    public static HttpSession establishAuthenticatedSession(HttpServletRequest req, User authenticated) {
        if (authenticated != null && authenticated.isCustomer()) {
            SessionKeys.setCustomerSession(req, authenticated);
        } else if (authenticated != null && authenticated.isAdmin()) {
            SessionKeys.setAdminSession(req, authenticated);
        } else if (authenticated != null && authenticated.isStaff()) {
            SessionKeys.setStaffSession(req, authenticated);
        }
        return req.getSession(true);
    }

    private String normalizePath(String pathInfo) {
        return (pathInfo == null || pathInfo.isBlank()) ? "/login" : pathInfo;
    }

    private boolean isSafeRelativeReturnUrl(String returnUrl) {
        return returnUrl != null && returnUrl.startsWith("/") && !returnUrl.startsWith("//");
    }
}
