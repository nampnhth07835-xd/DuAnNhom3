package com.romanticdining.service;

import com.romanticdining.dao.CoupleAnniversaryDAO;
import com.romanticdining.dao.PartnerPreferenceDAO;
import com.romanticdining.dao.UserDAO;
import com.romanticdining.entity.CoupleAnniversary;
import com.romanticdining.entity.CustomerHistoryDTO;
import com.romanticdining.entity.PartnerPreference;
import com.romanticdining.entity.User;
import com.romanticdining.util.ValidationUtil;

import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;

/**
 * Service managing customer personal profile, avatar, couple anniversaries,
 * partner preferences, and self-service booking/payment history.
 */
public class AccountService {

    private final UserDAO userDAO = new UserDAO();
    private final CoupleAnniversaryDAO anniversaryDAO = new CoupleAnniversaryDAO();
    private final PartnerPreferenceDAO preferenceDAO = new PartnerPreferenceDAO();

    public User getFreshUser(int userId) throws SQLException {
        return userDAO.findById(userId);
    }

    public User updateProfile(int userId, String fullName, String phoneNumber, LocalDate dob) throws SQLException {
        if (ValidationUtil.isBlank(fullName) || fullName.trim().length() < 2) {
            throw new BusinessException("Họ tên không được để trống (tối thiểu 2 ký tự).");
        }
        String normalizedPhone = ValidationUtil.trimOrNull(phoneNumber);
        if (normalizedPhone != null && !ValidationUtil.isValidPhone(normalizedPhone)) {
            throw new BusinessException("Số điện thoại không đúng định dạng Việt Nam.");
        }
        if (normalizedPhone != null && userDAO.existsByPhone(normalizedPhone, userId)) {
            throw new BusinessException("Số điện thoại này đã thuộc về tài khoản khác.");
        }

        if (dob != null && (dob.isAfter(LocalDate.now().minusYears(18)) || dob.isBefore(LocalDate.now().minusYears(120)))) {
            throw new BusinessException("Ngày sinh không hợp lệ (người dùng phải từ 18 đến 120 tuổi).");
        }

        userDAO.updateProfile(userId, fullName.trim(), normalizedPhone, dob);
        return userDAO.findById(userId);
    }

    public User updateAvatar(int userId, String avatarUrl) throws SQLException {
        if (ValidationUtil.isBlank(avatarUrl)) {
            throw new BusinessException("Vui lòng chọn tệp ảnh đại diện hợp lệ.");
        }
        userDAO.updateAvatar(userId, avatarUrl);
        return userDAO.findById(userId);
    }

    // ---------- Couple Anniversaries CRUD ----------

    public List<CoupleAnniversary> getAnniversaries(int userId) throws SQLException {
        return anniversaryDAO.findByUserId(userId);
    }

    public void saveAnniversary(int userId,
                                Integer anniversaryId,
                                String partnerName,
                                LocalDate partnerDob,
                                String anniversaryType,
                                LocalDate anniversaryDate,
                                String notes) throws SQLException {
        if (ValidationUtil.isBlank(partnerName)) {
            throw new BusinessException("Vui lòng nhập tên người thương.");
        }
        if (ValidationUtil.isBlank(anniversaryType)) {
            throw new BusinessException("Vui lòng chọn loại dịp kỷ niệm.");
        }
        if (anniversaryDate == null) {
            throw new BusinessException("Vui lòng chọn ngày kỷ niệm.");
        }

        CoupleAnniversary item = new CoupleAnniversary();
        item.setUserId(userId);
        item.setPartnerName(partnerName.trim());
        item.setPartnerDob(partnerDob);
        item.setAnniversaryType(anniversaryType.trim());
        item.setAnniversaryDate(anniversaryDate);
        item.setNotes(ValidationUtil.trimOrNull(notes));

        if (anniversaryId != null && anniversaryId > 0) {
            item.setAnniversaryId(anniversaryId);
            if (!anniversaryDAO.update(item)) {
                throw new BusinessException("Không tìm thấy ngày kỷ niệm cần cập nhật.");
            }
        } else {
            anniversaryDAO.create(item);
        }
    }

    public void deleteAnniversary(int userId, int anniversaryId) throws SQLException {
        if (!anniversaryDAO.delete(anniversaryId, userId)) {
            throw new BusinessException("Không thể xóa ngày kỷ niệm này.");
        }
    }

    // ---------- Partner Preferences CRUD ----------

    public List<PartnerPreference> getPartnerPreferences(int userId) throws SQLException {
        return preferenceDAO.findByUserId(userId);
    }

    public void savePartnerPreference(int userId,
                                      Integer preferenceId,
                                      String favoriteFlower,
                                      String favoriteColor,
                                      String favoriteMusicGenre,
                                      String favoriteCuisine,
                                      String allergies) throws SQLException {
        if (ValidationUtil.isBlank(favoriteFlower) && ValidationUtil.isBlank(favoriteColor)
                && ValidationUtil.isBlank(favoriteMusicGenre) && ValidationUtil.isBlank(favoriteCuisine)
                && ValidationUtil.isBlank(allergies)) {
            throw new BusinessException("Vui lòng nhập ít nhất một thông tin sở thích hoặc dị ứng.");
        }

        PartnerPreference pref = new PartnerPreference();
        pref.setUserId(userId);
        pref.setFavoriteFlower(ValidationUtil.trimOrNull(favoriteFlower));
        pref.setFavoriteColor(ValidationUtil.trimOrNull(favoriteColor));
        pref.setFavoriteMusicGenre(ValidationUtil.trimOrNull(favoriteMusicGenre));
        pref.setFavoriteCuisine(ValidationUtil.trimOrNull(favoriteCuisine));
        pref.setAllergies(ValidationUtil.trimOrNull(allergies));

        if (preferenceId != null && preferenceId > 0) {
            pref.setPreferenceId(preferenceId);
            if (!preferenceDAO.update(pref)) {
                throw new BusinessException("Không tìm thấy hồ sơ sở thích cần cập nhật.");
            }
        } else {
            preferenceDAO.create(pref);
        }
    }

    public void deletePartnerPreference(int userId, int preferenceId) throws SQLException {
        if (!preferenceDAO.delete(preferenceId, userId)) {
            throw new BusinessException("Không thể xóa hồ sơ sở thích này.");
        }
    }

    // ---------- Cross-Module Customer Histories ----------

    public List<CustomerHistoryDTO.BookingSummary> getBookingHistory(int userId) throws SQLException {
        return userDAO.findBookingHistoryByUserId(userId);
    }

    public List<CustomerHistoryDTO.PaymentSummary> getPaymentHistory(int userId) throws SQLException {
        return userDAO.findPaymentHistoryByUserId(userId);
    }
}
