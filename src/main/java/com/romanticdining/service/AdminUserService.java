package com.romanticdining.service;

import com.romanticdining.constant.BookingStatus;
import com.romanticdining.constant.RoleConstants;
import com.romanticdining.dao.CoupleAnniversaryDAO;
import com.romanticdining.dao.PartnerPreferenceDAO;
import com.romanticdining.dao.RoleDAO;
import com.romanticdining.dao.StaffAuditLogDAO;
import com.romanticdining.dao.UserDAO;
import com.romanticdining.entity.CoupleAnniversary;
import com.romanticdining.entity.CustomerHistoryDTO;
import com.romanticdining.entity.PartnerPreference;
import com.romanticdining.entity.Role;
import com.romanticdining.entity.StaffAuditLog;
import com.romanticdining.entity.User;
import com.romanticdining.util.PasswordUtil;
import com.romanticdining.util.ValidationUtil;

import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * Administrative service managing Customers, Restaurant Staff, RBAC Roles,
 * Staff Audit Logs, and Dashboard KPIs.
 */
public class AdminUserService {

    private final UserDAO userDAO = new UserDAO();
    private final RoleDAO roleDAO = new RoleDAO();
    private final CoupleAnniversaryDAO anniversaryDAO = new CoupleAnniversaryDAO();
    private final PartnerPreferenceDAO preferenceDAO = new PartnerPreferenceDAO();
    private final StaffAuditLogDAO auditLogDAO = new StaffAuditLogDAO();

    public record CustomerDetailView(
            User customer,
            List<CoupleAnniversary> anniversaries,
            List<PartnerPreference> preferences,
            List<CustomerHistoryDTO.BookingSummary> bookings,
            List<CustomerHistoryDTO.PaymentSummary> payments
    ) {}

    public record StaffDetailView(
            User staff,
            List<Role> allStaffRoles,
            List<StaffAuditLog> recentLogs,
            StaffAuditLogDAO.ActivitySummary summary
    ) {}

    // ---------- Dashboard ----------

    public Map<String, Object> getDashboardMetrics() throws SQLException {
        return userDAO.getDashboardOverviewCounts();
    }

    public List<StaffAuditLog> getRecentAuditLogs(int limit) throws SQLException {
        return auditLogDAO.searchLogs(null, null, null, null, null, limit);
    }

    // ---------- Customer Management ----------

    public List<User> searchCustomers(String keyword, String status) throws SQLException {
        return userDAO.searchCustomers(keyword, status);
    }

    public CustomerDetailView getCustomerDetail(int customerId) throws SQLException {
        User customer = userDAO.findById(customerId);
        if (customer == null) {
            throw new BusinessException("Không tìm thấy tài khoản khách hàng #" + customerId);
        }
        return new CustomerDetailView(
                customer,
                anniversaryDAO.findByUserId(customerId),
                preferenceDAO.findByUserId(customerId),
                userDAO.findBookingHistoryByUserId(customerId),
                userDAO.findPaymentHistoryByUserId(customerId)
        );
    }

    public void toggleAccountLock(int targetUserId, boolean lock, int actorStaffId) throws SQLException {
        if (targetUserId == actorStaffId && lock) {
            throw new BusinessException("Bạn không thể tự khóa chính tài khoản của mình.");
        }
        User target = userDAO.findById(targetUserId);
        if (target == null) {
            throw new BusinessException("Tài khoản không tồn tại.");
        }
        if (lock && target.isAdmin() && roleDAO.countActiveAdmins() <= 1) {
            throw new BusinessException("Không thể khóa tài khoản Quản trị viên đang hoạt động cuối cùng.");
        }

        String newStatus = lock ? BookingStatus.USER_LOCKED : BookingStatus.USER_ACTIVE;
        String desc = (lock ? "Khóa tài khoản #" : "Mở khóa tài khoản #")
                + target.getUserId() + " (" + target.getFullName() + " - " + target.getEmail() + ")";
        userDAO.updateAccountStatus(targetUserId, newStatus, actorStaffId, desc);
        CustomerEmailService.accountStatusChanged(targetUserId, lock);
    }

    // ---------- Staff Management ----------

    public List<User> searchStaff(String keyword, String roleCode, String status) throws SQLException {
        return userDAO.searchStaff(keyword, roleCode, status);
    }

    public StaffDetailView getStaffDetail(int staffId) throws SQLException {
        User staff = userDAO.findById(staffId);
        if (staff == null) {
            throw new BusinessException("Không tìm thấy tài khoản nhân sự #" + staffId);
        }
        return new StaffDetailView(
                staff,
                roleDAO.findStaffRoles(),
                auditLogDAO.findByStaffId(staffId, 100),
                auditLogDAO.summarize(staffId)
        );
    }

    public int createStaff(String fullName,
                           String email,
                           String phoneNumber,
                           LocalDate dob,
                           String password,
                           List<Integer> roleIds,
                           int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(fullName) || fullName.trim().length() < 2) {
            throw new BusinessException("Họ tên nhân viên phải có tối thiểu 2 ký tự.");
        }
        if (!ValidationUtil.isValidEmail(email)) {
            throw new BusinessException("Email nhân viên không đúng định dạng.");
        }
        String normalizedEmail = email.trim().toLowerCase();
        String normalizedPhone = ValidationUtil.trimOrNull(phoneNumber);
        // Cot phone_number co rang buoc UNIQUE: SQL Server chi cho MOT dong de trong, nen nhan su moi phai co SDT.
        if (normalizedPhone == null) {
            throw new BusinessException("Vui lòng nhập số điện thoại của nhân viên.");
        }
        if (!ValidationUtil.isValidPhone(normalizedPhone)) {
            throw new BusinessException("Số điện thoại không hợp lệ.");
        }
        if (!ValidationUtil.isStrongPassword(password)) {
            throw new BusinessException("Mật khẩu khởi tạo phải từ 6 ký tự trở lên.");
        }
        if (roleIds == null || roleIds.isEmpty()) {
            throw new BusinessException("Vui lòng chọn ít nhất một vai trò cho nhân viên.");
        }
        if (userDAO.existsByEmail(normalizedEmail, null)) {
            throw new BusinessException("Email đã tồn tại trong hệ thống.");
        }
        if (normalizedPhone != null && userDAO.existsByPhone(normalizedPhone, null)) {
            throw new BusinessException("Số điện thoại đã tồn tại trong hệ thống.");
        }

        User staff = new User();
        staff.setFullName(fullName.trim());
        staff.setEmail(normalizedEmail);
        staff.setPhoneNumber(normalizedPhone);
        staff.setDob(dob);
        staff.setPasswordHash(PasswordUtil.hash(password));

        return userDAO.createStaffAccount(staff, roleIds, actorStaffId);
    }

    public void updateStaff(int targetUserId,
                            String fullName,
                            String email,
                            String phoneNumber,
                            LocalDate dob,
                            int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(fullName) || fullName.trim().length() < 2) {
            throw new BusinessException("Họ tên nhân viên không hợp lệ.");
        }
        if (!ValidationUtil.isValidEmail(email)) {
            throw new BusinessException("Email không đúng định dạng.");
        }
        String normalizedEmail = email.trim().toLowerCase();
        String normalizedPhone = ValidationUtil.trimOrNull(phoneNumber);
        if (normalizedPhone != null && !ValidationUtil.isValidPhone(normalizedPhone)) {
            throw new BusinessException("Số điện thoại không đúng định dạng Việt Nam.");
        }
        if (userDAO.existsByEmail(normalizedEmail, targetUserId)) {
            throw new BusinessException("Email đã được sử dụng bởi tài khoản khác.");
        }
        if (normalizedPhone != null && userDAO.existsByPhone(normalizedPhone, targetUserId)) {
            throw new BusinessException("Số điện thoại đã được sử dụng bởi tài khoản khác.");
        }

        userDAO.updateStaffInfo(targetUserId, fullName.trim(), normalizedEmail, normalizedPhone, dob, actorStaffId);
    }

    // ---------- RBAC Roles Management ----------

    public List<Role> getAllRoles() throws SQLException {
        return roleDAO.findAll();
    }

    public List<Role> getStaffRoles() throws SQLException {
        return roleDAO.findStaffRoles();
    }

    public Map<Integer, Integer> getUserCountsPerRole() throws SQLException {
        return roleDAO.countUsersPerRole();
    }

    public List<User> findAllUsersWithRoles(String keyword) throws SQLException {
        return userDAO.findAllUsersWithRoles(keyword);
    }

    public void updateUserRoles(int targetUserId, List<Integer> newRoleIds, int actorStaffId) throws SQLException {
        if (newRoleIds == null || newRoleIds.isEmpty()) {
            throw new BusinessException("Mỗi tài khoản phải giữ ít nhất một vai trò.");
        }
        User target = userDAO.findById(targetUserId);
        if (target == null) {
            throw new BusinessException("Không tìm thấy tài khoản #" + targetUserId);
        }
        if (!target.isStaff()) {
            throw new BusinessException("Không thể phân quyền quản trị cho tài khoản khách hàng.");
        }

        List<Role> resolvedRoles = new ArrayList<>();
        boolean willHaveAdmin = false;
        for (Integer rid : newRoleIds) {
            Role role = roleDAO.findById(rid);
            if (role != null) {
                if (!RoleConstants.ADMIN.equalsIgnoreCase(role.getRoleCode())
                        && !RoleConstants.STAFF.equalsIgnoreCase(role.getRoleCode())) {
                    throw new BusinessException("Chỉ được phép gán vai trò nội bộ (ADMIN, STAFF) trong màn hình phân quyền.");
                }
                resolvedRoles.add(role);
                if (RoleConstants.ADMIN.equalsIgnoreCase(role.getRoleCode())) {
                    willHaveAdmin = true;
                }
            }
        }
        if (resolvedRoles.isEmpty()) {
            throw new BusinessException("Danh sách vai trò được chọn không hợp lệ.");
        }

        if (targetUserId == actorStaffId && target.isAdmin() && !willHaveAdmin) {
            throw new BusinessException("Bạn không thể tự gỡ vai trò Quản trị viên của chính mình.");
        }
        if (target.isAdmin() && !willHaveAdmin && roleDAO.countActiveAdmins() <= 1) {
            throw new BusinessException("Hệ thống cần duy trì ít nhất một Quản trị viên đang hoạt động.");
        }

        String roleNames = resolvedRoles.stream()
                .map(Role::getRoleCode)
                .collect(Collectors.joining(", "));
        String summary = "Cập nhật vai trò cho tài khoản #" + targetUserId + " (" + target.getFullName() + ") -> [" + roleNames + "]";

        List<Integer> cleanIds = resolvedRoles.stream().map(Role::getRoleId).distinct().toList();
        roleDAO.replaceUserRoles(targetUserId, cleanIds, actorStaffId, summary);
    }

    // ---------- Staff Audit Logs ----------

    public List<StaffAuditLog> searchAuditLogs(Integer staffId,
                                               String action,
                                               String targetTable,
                                               LocalDate fromDate,
                                               LocalDate toDate) throws SQLException {
        return auditLogDAO.searchLogs(staffId, action, targetTable, fromDate, toDate, 200);
    }

    public StaffAuditLogDAO.ActivitySummary getActivitySummary(int staffId) throws SQLException {
        return auditLogDAO.summarize(staffId);
    }

    public List<String> getAuditActionsByStaff(int staffId) throws SQLException {
        return auditLogDAO.findDistinctActionsByStaff(staffId);
    }

    /** key = staff_id, value = [lan dang nhap gan nhat, thao tac gan nhat]. */
    public Map<Integer, java.time.LocalDateTime[]> getLastActivityByStaff() throws SQLException {
        return auditLogDAO.lastActivityByStaff();
    }

    public List<String> getAuditTargetTables() throws SQLException {
        return auditLogDAO.findDistinctTargetTables();
    }

    public List<String> getAuditActions() throws SQLException {
        return auditLogDAO.findDistinctActions();
    }
}
