package com.romanticdining.service;

import com.romanticdining.constant.BookingStatus;
import com.romanticdining.constant.RoleConstants;
import com.romanticdining.dao.RoleDAO;
import com.romanticdining.entity.Role;
import com.romanticdining.dao.StaffAuditLogDAO;
import com.romanticdining.dao.UserDAO;
import com.romanticdining.dao.UserVerificationDAO;
import com.romanticdining.entity.User;
import com.romanticdining.util.PasswordUtil;
import com.romanticdining.util.ValidationUtil;

import java.security.SecureRandom;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * Service handling authentication, customer registration, OTP verification,
 * password recovery, and password change workflows.
 */
public class AuthService {

    private static final org.slf4j.Logger LOGGER = org.slf4j.LoggerFactory.getLogger(AuthService.class);
    private static final SecureRandom RANDOM = new SecureRandom();
    private static final int OTP_EXPIRY_MINUTES = 15;

    private final UserDAO userDAO = new UserDAO();
    private final UserVerificationDAO verificationDAO = new UserVerificationDAO();
    private final ScheduledReportEmailService emailService = new ScheduledReportEmailService();
    private final StaffAuditLogDAO auditLogDAO = new StaffAuditLogDAO();
    private final RoleDAO roleDAO = new RoleDAO();

    public record RegistrationResult(User user, String otpCode) {}

    public record RecoveryOtpResult(int userId, String email, String otpCode) {}

    /**
     * Authenticates a user by email & password. Upgrades legacy seeded hashes to BCrypt on login.
     */
    public User login(String email, String rawPassword) throws SQLException {
        if (ValidationUtil.isBlank(email) || (!"admin@".equalsIgnoreCase(email.trim()) && !ValidationUtil.isValidEmail(email))) {
            throw new BusinessException("Địa chỉ email không hợp lệ (VD: ten@gmail.com).");
        }
        if (ValidationUtil.isBlank(rawPassword)) {
            throw new BusinessException("Vui lòng nhập mật khẩu.");
        }

        User user = userDAO.findByEmail(email.trim().toLowerCase());
        if (user == null || !PasswordUtil.verify(rawPassword, user.getPasswordHash())) {
            throw new BusinessException("Email hoặc mật khẩu không chính xác.");
        }
        if (BookingStatus.USER_LOCKED.equalsIgnoreCase(user.getStatus())) {
            throw new BusinessException("Tài khoản của bạn đã bị khóa. Vui lòng liên hệ quản trị viên.");
        }
        if (!BookingStatus.USER_ACTIVE.equalsIgnoreCase(user.getStatus())) {
            throw new BusinessException("Tài khoản hiện không ở trạng thái hoạt động.");
        }

        // Transparently upgrade non-BCrypt demo password hashes on successful sign-in
        if (PasswordUtil.needsRehash(user.getPasswordHash())) {
            String upgraded = PasswordUtil.hash(rawPassword);
            userDAO.updatePassword(user.getUserId(), upgraded);
            user.setPasswordHash(upgraded);
        }

        // Nhat ky "Dang nhap" chi ghi khi vao trang noi bo thanh cong (logStaffLogin), khong ghi khi email nhan su
        // dang nhap trang khach hang hoac bi tu choi vi chon sai trang.
        return user;
    }

    public void logStaffLogin(User user, String portalLabel) {
        if (user != null && user.isStaff()) {
            try {
                auditLogDAO.recordStandalone(user.getUserId(), "LOGIN", "users", user.getUserId(),
                        "Đăng nhập trang " + portalLabel + ": " + user.getEmail());
            } catch (SQLException ignored) {
                // Khong chan dang nhap neu ghi nhat ky loi tam thoi
            }
        }
    }

    /**
     * Email nhan su (Quan ly / Nhan vien) muon dung them lam tai khoan khach hang: them vai tro CUSTOMER cho chinh
     * tai khoan do (dung chung email va mat khau, ho so nhan su giu nguyen). Tra ve tai khoan da nap lai vai tro.
     */
    public User enableCustomerProfile(User user, String how) throws SQLException {
        if (user == null) throw new BusinessException("Không tìm thấy tài khoản.");
        if (user.isCustomer()) return user;
        Role customerRole = roleDAO.findByCode(RoleConstants.CUSTOMER);
        if (customerRole == null) throw new BusinessException("Hệ thống chưa có vai trò Khách hàng.");
        roleDAO.assignRole(user.getUserId(), customerRole.getRoleId(), user.getUserId(),
                "Mở thêm tài khoản khách hàng cho email " + user.getEmail() + " (" + how + ")");
        if (!verificationDAO.isTypeVerified(user.getUserId(), "EMAIL")) {
            verificationDAO.markTypeVerifiedInstant(user.getUserId(), "EMAIL");
        }
        return userDAO.findById(user.getUserId());
    }

    /**
     * Authenticates or registers a CUSTOMER via Google OAuth 2.0 verified email.
     */
    public User loginOrRegisterWithGoogle(String email, String fullName) throws SQLException {
        if (ValidationUtil.isBlank(email)) {
            throw new BusinessException("Google không trả về địa chỉ email hợp lệ.");
        }
        String normalizedEmail = email.trim().toLowerCase();
        User existing = userDAO.findByEmail(normalizedEmail);
        if (existing != null) {
            if (BookingStatus.USER_LOCKED.equalsIgnoreCase(existing.getStatus())) {
                throw new BusinessException("Tài khoản của bạn đã bị khóa. Vui lòng liên hệ quản trị viên.");
            }
            if (!BookingStatus.USER_ACTIVE.equalsIgnoreCase(existing.getStatus())) {
                throw new BusinessException("Tài khoản hiện không ở trạng thái hoạt động.");
            }
            if (!verificationDAO.isTypeVerified(existing.getUserId(), "EMAIL")) {
                verificationDAO.markTypeVerifiedInstant(existing.getUserId(), "EMAIL");
            }
            // Google la cua trang khach: email nhan su dang nhap Google o day thi mo them ho so khach hang
            // (Google da xac minh chu email), khong de phien khach mang tai khoan chi co quyen noi bo.
            if (existing.isStaff() && !existing.isCustomer()) {
                return enableCustomerProfile(existing, "đăng nhập Google ở trang khách");
            }
            return existing;
        }

        User newUser = new User();
        newUser.setEmail(normalizedEmail);
        newUser.setFullName(ValidationUtil.isBlank(fullName) ? normalizedEmail.split("@")[0] : fullName.trim());
        newUser.setPasswordHash(PasswordUtil.hash(java.util.UUID.randomUUID().toString()));
        int newId = userDAO.registerGoogleCustomer(newUser);
        return userDAO.findById(newId);
    }

    public void logStaffLogout(User user) {
        if (user != null && user.isStaff()) {
            try {
                auditLogDAO.recordStandalone(user.getUserId(), "LOGOUT", "users", user.getUserId(),
                        "Nhân sự đăng xuất hệ thống: " + user.getEmail());
            } catch (SQLException ignored) {
                // Do not block logout if audit logging transiently fails
            }
        }
    }

    /**
     * Registers a new CUSTOMER account inside an atomic SQL transaction and generates an EMAIL OTP.
     */
    public RegistrationResult registerCustomer(String fullName,
                                               String email,
                                               String phoneNumber,
                                               LocalDate dob,
                                               String password,
                                               String confirmPassword) throws SQLException {
        if (ValidationUtil.isBlank(fullName) || fullName.trim().length() < 2) {
            throw new BusinessException("Vui lòng nhập họ tên hợp lệ (tối thiểu 2 ký tự).");
        }
        if (!ValidationUtil.isValidEmail(email)) {
            throw new BusinessException("Địa chỉ email không đúng định dạng (VD: ten@gmail.com).");
        }
        if (dob != null && (dob.isAfter(LocalDate.now().minusYears(18)) || dob.isBefore(LocalDate.now().minusYears(120)))) {
            throw new BusinessException("Ngày sinh không hợp lệ (người đặt phải từ 18 đến 120 tuổi).");
        }
        String normalizedEmail = email.trim().toLowerCase();
        String normalizedPhone = ValidationUtil.trimOrNull(phoneNumber);
        if (normalizedPhone != null && !ValidationUtil.isValidPhone(normalizedPhone)) {
            throw new BusinessException("Số điện thoại Việt Nam không hợp lệ (VD: 0901234567).");
        }
        if (!ValidationUtil.isStrongPassword(password)) {
            throw new BusinessException("Mật khẩu phải có từ 6 đến 100 ký tự.");
        }
        if (!password.equals(confirmPassword)) {
            throw new BusinessException("Mật khẩu xác nhận không khớp.");
        }
        if (userDAO.existsByEmail(normalizedEmail, null)) {
            // Email cua Quan ly / Nhan vien muon co them tai khoan khach hang: van tao duoc binh thuong,
            // dung chung email + mat khau hien tai (nhap dung mat khau = chung minh la chu email, khong can OTP).
            User existing = userDAO.findByEmail(normalizedEmail);
            if (existing != null && existing.isStaff() && !existing.isCustomer()) {
                if (!PasswordUtil.verify(password, existing.getPasswordHash())) {
                    throw new BusinessException("Email này đã có tài khoản trên hệ thống. Nếu đây là email của bạn, hãy nhập đúng mật khẩu"
                            + " hiện tại của email này để tạo thêm tài khoản khách hàng (dùng chung mật khẩu).");
                }
                if (BookingStatus.USER_LOCKED.equalsIgnoreCase(existing.getStatus())) {
                    throw new BusinessException("Tài khoản của email này đang bị khóa. Vui lòng liên hệ quản trị viên.");
                }
                return new RegistrationResult(enableCustomerProfile(existing, "khách tự đăng ký bằng email đã có"), null);
            }
            throw new BusinessException("Email này đã được đăng ký trong hệ thống.");
        }
        // SDT dang nam o ho so khach tam (tao khi dat tai quay, email @guest.lamour.local) -> cho phep dang ky:
        // nhuong SDT cho tai khoan moi, cac don tai quay cua SDT nay chuyen sang tai khoan moi.
        Integer guestHolderId = null;
        if (normalizedPhone != null && userDAO.existsByPhone(normalizedPhone, null)) {
            User holder = userDAO.findByPhone(normalizedPhone);
            if (holder != null && holder.getEmail() != null && holder.getEmail().endsWith("@guest.lamour.local")) {
                guestHolderId = holder.getUserId();
            } else {
                throw new BusinessException("Số điện thoại này đã được sử dụng bởi tài khoản khác.");
            }
        }

        User newUser = new User();
        newUser.setFullName(fullName.trim());
        newUser.setEmail(normalizedEmail);
        newUser.setPhoneNumber(normalizedPhone);
        newUser.setDob(dob);
        newUser.setPasswordHash(PasswordUtil.hash(password));

        String otpCode = generateSixDigitOtp();
        LocalDateTime expiresAt = LocalDateTime.now().plusMinutes(OTP_EXPIRY_MINUTES);

        if (guestHolderId != null) userDAO.releaseGuestPhone(guestHolderId);
        int userId = userDAO.registerCustomer(newUser, otpCode, expiresAt);
        // Don dat tai quay cua SDT nay KHONG tu gan vao tai khoan moi (chua chung minh duoc so huu SDT):
        // khach tu gan o /booking/lookup bang SDT + ma don (in tren hoa don / phieu), xem claimCounterBookings().
        User created = userDAO.findById(userId);
        emailService.sendOtpEmail(created.getEmail(), created.getFullName(), otpCode, "Xác thực đăng ký tài khoản");
        return new RegistrationResult(created, otpCode);
    }

    public String resendOtp(int userId, String type) throws SQLException {
        String normalizedType = normalizeOtpType(type);
        User u = userDAO.findById(userId);
        if (u == null) {
            throw new BusinessException("Không tìm thấy tài khoản.");
        }
        String otpCode = generateSixDigitOtp();
        verificationDAO.createOtp(userId, normalizedType, otpCode, LocalDateTime.now().plusMinutes(OTP_EXPIRY_MINUTES));
        emailService.sendOtpEmail(u.getEmail(), u.getFullName(), otpCode,
                "RECOVERY".equals(normalizedType) ? "Khôi phục mật khẩu" : "Xác thực tài khoản");
        return otpCode;
    }

    public void verifyOtp(int userId, String type, String code) throws SQLException {
        String normalizedType = normalizeOtpType(type);
        if (ValidationUtil.isBlank(code)) {
            throw new BusinessException("Vui lòng nhập mã xác thực OTP.");
        }
        boolean ok = verificationDAO.verifyOtp(userId, normalizedType, code.trim());
        if (!ok) {
            throw new BusinessException("Mã OTP không chính xác, đã được sử dụng hoặc đã hết hạn.");
        }
    }

    public RecoveryOtpResult requestPasswordRecovery(String email) throws SQLException {
        if (!ValidationUtil.isValidEmail(email)) {
            throw new BusinessException("Vui lòng nhập địa chỉ email hợp lệ.");
        }
        User user = userDAO.findByEmail(email.trim().toLowerCase());
        if (user == null) {
            throw new BusinessException("Không tìm thấy tài khoản nào gắn với email này.");
        }
        if (BookingStatus.USER_LOCKED.equalsIgnoreCase(user.getStatus())) {
            throw new BusinessException("Tài khoản đang bị khóa, vui lòng liên hệ quản trị viên để hỗ trợ.");
        }

        String otpCode = generateSixDigitOtp();
        verificationDAO.createOtp(user.getUserId(), "RECOVERY", otpCode,
                LocalDateTime.now().plusMinutes(OTP_EXPIRY_MINUTES));
        emailService.sendOtpEmail(user.getEmail(), user.getFullName(), otpCode, "Khôi phục mật khẩu");
        return new RecoveryOtpResult(user.getUserId(), user.getEmail(), otpCode);
    }

    public void resetPassword(String email, String otpCode, String newPassword, String confirmPassword)
            throws SQLException {
        if (!ValidationUtil.isValidEmail(email)) {
            throw new BusinessException("Email không hợp lệ.");
        }
        if (ValidationUtil.isBlank(otpCode)) {
            throw new BusinessException("Vui lòng nhập mã OTP khôi phục.");
        }
        if (!ValidationUtil.isStrongPassword(newPassword)) {
            throw new BusinessException("Mật khẩu mới phải có từ 6 đến 100 ký tự.");
        }
        if (!newPassword.equals(confirmPassword)) {
            throw new BusinessException("Mật khẩu xác nhận không khớp.");
        }

        User user = userDAO.findByEmail(email.trim().toLowerCase());
        if (user == null) {
            throw new BusinessException("Tài khoản không tồn tại.");
        }

        String hashed = PasswordUtil.hash(newPassword);
        boolean success = verificationDAO.resetPasswordWithOtp(user.getUserId(), otpCode.trim(), hashed);
        if (!success) {
            throw new BusinessException("Mã OTP khôi phục không đúng hoặc đã hết hạn.");
        }
        CustomerEmailService.passwordChanged(user.getUserId(), true);
    }

    public void changePassword(int userId, String currentPassword, String newPassword, String confirmPassword)
            throws SQLException {
        if (ValidationUtil.isBlank(currentPassword)) {
            throw new BusinessException("Vui lòng nhập mật khẩu hiện tại.");
        }
        if (!ValidationUtil.isStrongPassword(newPassword)) {
            throw new BusinessException("Mật khẩu mới phải có từ 6 đến 100 ký tự.");
        }
        if (!newPassword.equals(confirmPassword)) {
            throw new BusinessException("Mật khẩu xác nhận không khớp.");
        }

        User user = userDAO.findById(userId);
        if (user == null) {
            throw new BusinessException("Không tìm thấy tài khoản.");
        }
        if (!PasswordUtil.verify(currentPassword, user.getPasswordHash())) {
            throw new BusinessException("Mật khẩu hiện tại không chính xác.");
        }
        if (currentPassword.equals(newPassword)) {
            throw new BusinessException("Mật khẩu mới phải khác mật khẩu hiện tại.");
        }

        userDAO.updatePassword(userId, PasswordUtil.hash(newPassword));
        CustomerEmailService.passwordChanged(userId, false);
    }

    public boolean isEmailVerified(int userId) throws SQLException {
        return verificationDAO.isTypeVerified(userId, "EMAIL");
    }

    /** So don dat tai quay cua SDT nay co the gan vao tai khoan (de nhac khach sau khi dang ky). Loi -> 0. */
    public int countClaimableCounterBookings(String phone) {
        try {
            return userDAO.countClaimableCounterBookings(phone);
        } catch (SQLException ex) {
            LOGGER.warn("Cannot count claimable counter bookings: {}", ex.getMessage());
            return 0;
        }
    }

    /**
     * Gan don dat tai quay vao tai khoan khach. Dieu kien chung minh so huu:
     * SDT cua tai khoan trung SDT nguoi dat, va khach nhap dung ma don cua mot don dat tai quay thuoc ho so khach tam.
     * Chuyen cac don tai quay cua cung ho so khach tam do co cung SDT. @return so don da gan
     */
    public int claimCounterBookings(int userId, String accountPhone, String bookingPhone, int guestHolderId) throws SQLException {
        String acc = com.romanticdining.dao.BookingLookupDAO.normalizePhone(accountPhone);
        String bk = com.romanticdining.dao.BookingLookupDAO.normalizePhone(bookingPhone);
        if (acc == null) {
            throw new BusinessException("Tài khoản của bạn chưa có số điện thoại. Vui lòng cập nhật số điện thoại trong Hồ sơ cá nhân trước.");
        }
        if (!acc.equals(bk)) {
            throw new BusinessException("Số điện thoại của tài khoản không trùng với số điện thoại đã dùng khi đặt bàn, nên không thể gắn đơn này.");
        }
        int moved = userDAO.claimCounterBookings(userId, guestHolderId, bk);
        if (moved > 0) LOGGER.info("Customer #{} claimed {} counter bookings of guest holder #{}", userId, moved, guestHolderId);
        return moved;
    }

    public boolean isPhoneVerified(int userId) throws SQLException {
        return verificationDAO.isTypeVerified(userId, "PHONE");
    }

    private String normalizeOtpType(String type) {
        if ("PHONE".equalsIgnoreCase(type)) return "PHONE";
        if ("RECOVERY".equalsIgnoreCase(type)) return "RECOVERY";
        return "EMAIL";
    }

    private String generateSixDigitOtp() {
        return String.format("%06d", RANDOM.nextInt(1_000_000));
    }
}
