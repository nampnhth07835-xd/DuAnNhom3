package com.romanticdining.entity;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Entity mapped 1:1 to table [user_verifications].
 */
public class UserVerification implements Serializable {

    private static final long serialVersionUID = 1L;

    private int verificationId;
    private int userId;
    private String type; // EMAIL, PHONE, RECOVERY
    private String code;
    private LocalDateTime expiresAt;
    private boolean verified;

    public UserVerification() {
    }

    public int getVerificationId() {
        return verificationId;
    }

    public void setVerificationId(int verificationId) {
        this.verificationId = verificationId;
    }

    public int getUserId() {
        return userId;
    }

    public void setUserId(int userId) {
        this.userId = userId;
    }

    public String getType() {
        return type;
    }

    public void setType(String type) {
        this.type = type;
    }

    public String getCode() {
        return code;
    }

    public void setCode(String code) {
        this.code = code;
    }

    public LocalDateTime getExpiresAt() {
        return expiresAt;
    }

    public void setExpiresAt(LocalDateTime expiresAt) {
        this.expiresAt = expiresAt;
    }

    public boolean isVerified() {
        return verified;
    }

    public void setVerified(boolean verified) {
        this.verified = verified;
    }
}
