package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.AccountService;
import com.romanticdining.service.AuthService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.JsonResponseUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Authenticated customer & staff personal account controller:
 *   - Profile details & Avatar upload
 *   - Password change & Email/Phone OTP status
 *   - Couple Anniversaries CRUD ([couple_anniversaries])
 *   - Partner Preferences CRUD ([partner_preferences])
 *   - Personal Booking & Payment History
 */
@WebServlet(name = "AccountProfileServlet", urlPatterns = {"/account/profile", "/account"})
@MultipartConfig(
        fileSizeThreshold = 1024 * 1024,
        maxFileSize = 10 * 1024 * 1024,
        maxRequestSize = 12 * 1024 * 1024
)
public class AccountProfileServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AccountProfileServlet.class);
    private final AccountService accountService = new AccountService();
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User sessionUser = SessionKeys.getCustomerUser(req);
        String activeTab = ValidationUtil.isBlank(req.getParameter("tab")) ? "info" : req.getParameter("tab");

        try {
            User freshUser = accountService.getFreshUser(sessionUser.getUserId());
            if (freshUser != null) {
                req.getSession().setAttribute(SessionKeys.CUSTOMER_USER, freshUser);
            } else {
                freshUser = sessionUser;
            }

            req.setAttribute("profileUser", freshUser);
            req.setAttribute("emailVerified", authService.isEmailVerified(freshUser.getUserId()));
            req.setAttribute("phoneVerified", authService.isPhoneVerified(freshUser.getUserId()));
            req.setAttribute("anniversaries", accountService.getAnniversaries(freshUser.getUserId()));
            req.setAttribute("preferences", accountService.getPartnerPreferences(freshUser.getUserId()));
            req.setAttribute("bookingHistory", accountService.getBookingHistory(freshUser.getUserId()));
            req.setAttribute("paymentHistory", accountService.getPaymentHistory(freshUser.getUserId()));
            req.setAttribute("activeTab", activeTab);
            req.setAttribute("pageTitle", "Hồ sơ cá nhân & kỷ niệm cặp đôi | L'Amour Dining");

            req.getRequestDispatcher("/WEB-INF/views/account/profile.jsp").forward(req, resp);
        } catch (SQLException ex) {
            LOGGER.error("Failed loading account profile", ex);
            FlashMessageUtil.setError(req, "Không thể tải thông tin hồ sơ từ cơ sở dữ liệu.");
            resp.sendRedirect(req.getContextPath() + "/home");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        HttpSession session = req.getSession();
        User currentUser = SessionKeys.getCustomerUser(req);
        String action = req.getParameter("action");
        String redirectTab = "info";

        try {
            if ("sendProfileOtp".equals(action)) {
                Object availObj = session.getAttribute("otpResendAvailableAt");
                if (availObj instanceof Long availAt && System.currentTimeMillis() < availAt) {
                    long waitSec = Math.max(1L, (availAt - System.currentTimeMillis() + 999L) / 1000L);
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST,
                            "Vui lòng chờ " + waitSec + " giây trước khi gửi lại mã OTP.");
                    return;
                }
                String otpType = "RECOVERY".equalsIgnoreCase(req.getParameter("otpType")) ? "RECOVERY" : "EMAIL";
                authService.resendOtp(currentUser.getUserId(), otpType);
                session.setAttribute("otpResendAvailableAt", System.currentTimeMillis() + 60_000L);
                String msg = "RECOVERY".equalsIgnoreCase(otpType)
                        ? "Đã gửi mã OTP đổi mật khẩu tới email của bạn."
                        : "Đã gửi mã OTP tới email " + currentUser.getEmail() + ".";
                JsonResponseUtil.sendSuccess(resp, msg, java.util.Map.of("cooldownSec", 60));
                return;

            } else if ("updateProfile".equals(action)) {
                String fullName = req.getParameter("fullName");
                String phoneNumber = ValidationUtil.trimOrNull(req.getParameter("phoneNumber"));
                LocalDate dob = ValidationUtil.parseDateOrNull(req.getParameter("dob"));
                String oldPhone = ValidationUtil.trimOrNull(currentUser.getPhoneNumber());
                if (!java.util.Objects.equals(phoneNumber, oldPhone)) {
                    String phoneOtp = req.getParameter("phoneOtp");
                    if (ValidationUtil.isBlank(phoneOtp)) {
                        throw new BusinessException("Vui lòng nhập mã OTP gửi về Email để xác nhận thay đổi số điện thoại.");
                    }
                    authService.verifyOtp(currentUser.getUserId(), "EMAIL", phoneOtp);
                }
                User updated = accountService.updateProfile(currentUser.getUserId(), fullName, phoneNumber, dob);
                session.setAttribute(SessionKeys.CUSTOMER_USER, updated);
                FlashMessageUtil.setSuccess(req, "Cập nhật thông tin cá nhân thành công.");

            } else if ("updateAvatar".equals(action)) {
                Part avatarPart = req.getPart("avatarFile");
                String savedPath = FileUploadUtil.saveImage(avatarPart, getServletContext(), "avatars");
                if (savedPath == null) {
                    throw new BusinessException("Vui lòng chọn tệp ảnh đại diện.");
                }
                User updated = accountService.updateAvatar(currentUser.getUserId(), savedPath);
                session.setAttribute(SessionKeys.CUSTOMER_USER, updated);
                FlashMessageUtil.setSuccess(req, "Cập nhật ảnh đại diện thành công.");

            } else if ("changePassword".equals(action)) {
                redirectTab = "security";
                authService.changePassword(
                        currentUser.getUserId(),
                        req.getParameter("currentPassword"),
                        req.getParameter("newPassword"),
                        req.getParameter("confirmPassword")
                );
                // Bat buoc dang nhap lai bang mat khau moi; phien o thiet bi khac cung tu dang xuat (AuthFilter so mat khau)
                SessionKeys.clearPortalSession(req, "customer");
                FlashMessageUtil.setSuccess(req, "Đổi mật khẩu thành công. Vui lòng đăng nhập lại bằng mật khẩu mới.");
                resp.sendRedirect(req.getContextPath() + "/auth/login");
                return;

            } else if ("requestOtp".equals(action)) {
                redirectTab = "security";
                Object availObj = session.getAttribute("otpResendAvailableAt");
                if (availObj instanceof Long availAt && System.currentTimeMillis() < availAt) {
                    long waitSec = Math.max(1L, (availAt - System.currentTimeMillis() + 999L) / 1000L);
                    FlashMessageUtil.setWarning(req, "Vui lòng chờ " + waitSec + " giây trước khi gửi lại mã OTP.");
                    resp.sendRedirect(req.getContextPath() + "/account/profile?tab=security");
                    return;
                }
                String otpType = ValidationUtil.isBlank(req.getParameter("otpType")) ? "EMAIL" : req.getParameter("otpType");
                authService.resendOtp(currentUser.getUserId(), otpType);
                session.setAttribute("otpResendAvailableAt", System.currentTimeMillis() + 60_000L);
                FlashMessageUtil.setInfo(req, "Đã gửi mã OTP xác thực " + otpType + ".");
                resp.sendRedirect(req.getContextPath() + "/auth/verify-otp?type=" + otpType);
                return;

            } else if ("saveAnniversary".equals(action)) {
                redirectTab = "anniversaries";
                accountService.saveAnniversary(
                        currentUser.getUserId(),
                        ValidationUtil.parseIntOrNull(req.getParameter("anniversaryId")),
                        req.getParameter("partnerName"),
                        ValidationUtil.parseDateOrNull(req.getParameter("partnerDob")),
                        req.getParameter("anniversaryType"),
                        ValidationUtil.parseDateOrNull(req.getParameter("anniversaryDate")),
                        req.getParameter("notes")
                );
                FlashMessageUtil.setSuccess(req, "Đã lưu thông tin ngày kỷ niệm cặp đôi.");

            } else if ("deleteAnniversary".equals(action)) {
                redirectTab = "anniversaries";
                Integer id = ValidationUtil.parseIntOrNull(req.getParameter("anniversaryId"));
                if (id == null) {
                    throw new BusinessException("Mã ngày kỷ niệm không hợp lệ.");
                }
                accountService.deleteAnniversary(currentUser.getUserId(), id);
                FlashMessageUtil.setSuccess(req, "Đã xóa ngày kỷ niệm.");

            } else if ("savePreference".equals(action)) {
                redirectTab = "preferences";
                accountService.savePartnerPreference(
                        currentUser.getUserId(),
                        ValidationUtil.parseIntOrNull(req.getParameter("preferenceId")),
                        req.getParameter("favoriteFlower"),
                        req.getParameter("favoriteColor"),
                        req.getParameter("favoriteMusicGenre"),
                        req.getParameter("favoriteCuisine"),
                        req.getParameter("allergies")
                );
                FlashMessageUtil.setSuccess(req, "Đã lưu sở thích & lưu ý dị ứng của người đi cùng.");

            } else if ("deletePreference".equals(action)) {
                redirectTab = "preferences";
                Integer id = ValidationUtil.parseIntOrNull(req.getParameter("preferenceId"));
                if (id == null) {
                    throw new BusinessException("Mã hồ sơ sở thích không hợp lệ.");
                }
                accountService.deletePartnerPreference(currentUser.getUserId(), id);
                FlashMessageUtil.setSuccess(req, "Đã xóa hồ sơ sở thích.");

            } else {
                FlashMessageUtil.setWarning(req, "Thao tác không được hỗ trợ.");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Account profile update failed", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu dữ liệu vào hệ thống. Vui lòng thử lại.");
        }

        resp.sendRedirect(req.getContextPath() + "/account/profile?tab=" + redirectTab);
    }
}
