package com.romanticdining.entity;

import com.romanticdining.constant.BookingStatus;
import com.romanticdining.constant.RoleConstants;

import java.io.Serializable;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

public class User implements Serializable {
    private static final long serialVersionUID = 1L;

    private int userId;
    private String email;
    private String phoneNumber;
    private String passwordHash;
    private String fullName;
    private String avatarUrl;
    private LocalDate dob;
    private String status;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;

    private List<Role> roles = new ArrayList<>();
    private Set<String> roleCodes = new LinkedHashSet<>();

    public User() { this.status = BookingStatus.USER_ACTIVE; }

    public int getUserId() { return userId; }
    public void setUserId(int userId) { this.userId = userId; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getPhoneNumber() { return phoneNumber; }
    public void setPhoneNumber(String phoneNumber) { this.phoneNumber = phoneNumber; }
    public String getPasswordHash() { return passwordHash; }
    public void setPasswordHash(String passwordHash) { this.passwordHash = passwordHash; }
    public String getFullName() { return fullName; }
    public void setFullName(String fullName) { this.fullName = fullName; }
    public String getAvatarUrl() { return avatarUrl; }
    public void setAvatarUrl(String avatarUrl) { this.avatarUrl = avatarUrl; }
    public LocalDate getDob() { return dob; }
    public void setDob(LocalDate dob) { this.dob = dob; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
    public LocalDateTime getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(LocalDateTime updatedAt) { this.updatedAt = updatedAt; }

    public List<Role> getRoles() { return roles; }
    public void setRoles(List<Role> roles) {
        this.roles = (roles != null) ? new ArrayList<>(roles) : new ArrayList<>();
        this.roleCodes = new LinkedHashSet<>();
        for (Role r : this.roles) {
            if (r.getRoleCode() != null) this.roleCodes.add(r.getRoleCode().toUpperCase());
        }
    }

    public Set<String> getRoleCodes() { return Collections.unmodifiableSet(roleCodes); }
    public void addRole(Role role) {
        if (role != null) {
            this.roles.add(role);
            if (role.getRoleCode() != null) this.roleCodes.add(role.getRoleCode().toUpperCase());
        }
    }

    public boolean isActive() { return BookingStatus.USER_ACTIVE.equalsIgnoreCase(this.status); }
    public boolean hasRole(String roleCode) { return roleCode != null && this.roleCodes.contains(roleCode.toUpperCase()); }
    public boolean hasAnyRole(Collection<String> allowedRoles) {
        if (allowedRoles == null || allowedRoles.isEmpty()) return false;
        for (String role : allowedRoles) if (hasRole(role)) return true;
        return false;
    }
    public boolean isAdmin() { return hasRole(RoleConstants.ADMIN); }
    public boolean isStaff() { return hasAnyRole(RoleConstants.ALL_STAFF_ROLES); }
    public boolean isCustomer() { return hasRole(RoleConstants.CUSTOMER); }
    public String getPrimaryRoleName() {
        return (roles != null && !roles.isEmpty()) ? roles.get(0).getRoleName() : "Khách hàng";
    }
    /** Vai tro noi bo de hien o cong Quan ly / Nhan vien (bo qua vai tro Khach hang neu email nay co ca ho so khach). */
    public String getStaffRoleName() {
        if (isAdmin()) return "Quản trị viên";
        if (hasRole(RoleConstants.STAFF)) return "Nhân viên";
        return getPrimaryRoleName();
    }
    /** Ho so khach vang lai tao tu dong khi dat tai quay (khong co tai khoan web that). */
    public boolean isGuestPlaceholder() {
        return email != null && email.endsWith("@guest.lamour.local");
    }

    public String getInitials() {
        if (fullName == null || fullName.isBlank()) return "U";
        String[] parts = fullName.trim().split("\\s+");
        if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
        return (parts[0].substring(0, 1) + parts[parts.length - 1].substring(0, 1)).toUpperCase();
    }
}
