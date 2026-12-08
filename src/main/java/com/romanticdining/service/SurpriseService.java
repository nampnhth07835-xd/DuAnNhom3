package com.romanticdining.service;

import com.romanticdining.dao.SurpriseDAO;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.SurpriseExecutionView;
import com.romanticdining.entity.SurpriseScript;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalTime;
import java.util.List;
import java.util.Set;

/**
 * Business service for Surprise Scripts, Anniversary Music/Video Media Requests,
 * Photography Services, Secret Passcode coordination, and Admin Approval.
 */
public class SurpriseService {

    private static final Set<String> VALID_PHOTO_TYPES = Set.of("STAFF_TAKE_PHOTO", "PRO_PHOTOGRAPHER", "PRO_VIDEOGRAPHER");
    private final SurpriseDAO dao = new SurpriseDAO();

    public List<SurpriseScript> findScripts(String scriptType) throws SQLException {
        return dao.findAllScripts(scriptType);
    }

    public void applySurpriseToDraft(BookingDraft draft,
                                     Integer scriptId,
                                     String songTitle,
                                     String artistName,
                                     String customVideoUrl,
                                     LocalTime playTimeSpot,
                                     boolean useProjector,
                                     String photoServiceType,
                                     Integer photoDurationMinutes,
                                     String secretPasscode) throws SQLException {
        if (scriptId != null && scriptId > 0) {
            SurpriseScript sc = dao.findScriptById(scriptId);
            if (sc == null) throw new BusinessException("Kịch bản bất ngờ đã chọn không tồn tại.");
            draft.setScriptId(sc.getScriptId());
            draft.setScriptTitle(sc.getScriptTitle());
        } else {
            draft.setScriptId(null);
            draft.setScriptTitle(null);
        }

        draft.setSongTitle(ValidationUtil.trimOrNull(songTitle));
        draft.setArtistName(ValidationUtil.trimOrNull(artistName));
        if (customVideoUrl != null && !customVideoUrl.isBlank()) {
            draft.setCustomVideoUrl(customVideoUrl.trim());
        }
        com.romanticdining.util.StayWindow.require(draft, playTimeSpot, "Giờ phát nhạc / video");
        draft.setPlayTimeSpot(playTimeSpot);
        draft.setUseProjector(useProjector);

        if (photoServiceType != null && !photoServiceType.isBlank()) {
            String normalizedType = photoServiceType.trim().toUpperCase();
            if (!VALID_PHOTO_TYPES.contains(normalizedType)) {
                throw new BusinessException("Gói dịch vụ chụp ảnh/quay phim không hợp lệ.");
            }
            int duration = (photoDurationMinutes != null && photoDurationMinutes > 0) ? photoDurationMinutes : 30;
            if (duration % 30 != 0 || duration > SurpriseDAO.photoMaxMinutes()) {
                throw new BusinessException("Thời lượng chụp / quay phải theo bước 30 phút, tối đa " + SurpriseDAO.photoMaxMinutes() + " phút.");
            }
            BigDecimal fee = SurpriseDAO.resolvePhotoServiceFee(normalizedType, duration);
            draft.setPhotoServiceType(normalizedType);
            draft.setPhotoDurationMinutes(duration);
            draft.setPhotographyFee(fee);
        } else {
            draft.setPhotoServiceType(null);
            draft.setPhotoDurationMinutes(null);
            draft.setPhotographyFee(BigDecimal.ZERO);
        }

        String pass = ValidationUtil.trimOrNull(secretPasscode);
        if (pass != null && pass.length() > 20) {
            throw new BusinessException("Mã bảo mật kịch bản (passcode) tối đa 20 ký tự.");
        }
        draft.setSecretPasscode(pass);
    }

    public void clearSurpriseFromDraft(BookingDraft draft) {
        draft.setScriptId(null);
        draft.setScriptTitle(null);
        draft.setSongTitle(null);
        draft.setArtistName(null);
        draft.setCustomVideoUrl(null);
        draft.setPlayTimeSpot(null);
        draft.setUseProjector(false);
        draft.setPhotoServiceType(null);
        draft.setPhotoDurationMinutes(null);
        draft.setPhotographyFee(BigDecimal.ZERO);
        draft.setSecretPasscode(null);
    }

    // ---------- Admin Operations ----------

    public void saveScript(SurpriseScript script, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(script.getScriptTitle()) || ValidationUtil.isBlank(script.getStepByStepInstructions())) {
            throw new BusinessException("Tên kịch bản và hướng dẫn thực hiện từng bước không được để trống.");
        }
        script.setScriptTitle(script.getScriptTitle().trim());
        script.setScriptType(ValidationUtil.isBlank(script.getScriptType()) ? "SURPRISE_PARTY" : script.getScriptType().trim().toUpperCase());
        dao.saveScript(script, actorStaffId);
    }

    public void deleteScript(int scriptId, int actorStaffId) throws SQLException {
        if (!dao.deleteScript(scriptId, actorStaffId)) {
            throw new BusinessException("Không thể xóa kịch bản đang gắn với đơn đặt bàn.");
        }
    }

    public List<SurpriseExecutionView> findAllExecutions() throws SQLException {
        return dao.findAllExecutions();
    }

    public void approveExecution(int executionId, boolean approved, int actorStaffId) throws SQLException {
        dao.updateExecutionApproval(executionId, approved, actorStaffId);
    }
}
