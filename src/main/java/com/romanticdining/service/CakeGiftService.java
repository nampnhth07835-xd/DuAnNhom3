package com.romanticdining.service;

import com.romanticdining.dao.CakeGiftDAO;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.CakeItem;
import com.romanticdining.entity.GiftItem;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalTime;
import java.util.List;
import java.util.Map;

/**
 * Business service for Cake Catalog, Gift/Flower Catalog, Customer BookingDraft attachments,
 * and Admin Cake/Gift Schedule Management.
 */
public class CakeGiftService {

    private final CakeGiftDAO dao = new CakeGiftDAO();

    public List<CakeItem> findCakes(String category, String size, String flavor,
                                    BigDecimal minPrice, BigDecimal maxPrice, String sortBy) throws SQLException {
        return dao.findCakes(category, size, flavor, minPrice, maxPrice, sortBy);
    }

    public List<GiftItem> findGifts(String category, BigDecimal minPrice, BigDecimal maxPrice, String sortBy)
            throws SQLException {
        return dao.findGifts(category, minPrice, maxPrice, sortBy);
    }

    public void applyCakeToDraft(BookingDraft draft,
                                 Integer cakeId,
                                 String writtenText,
                                 String refImageUrl,
                                 String candleType,
                                 LocalTime surpriseServingTime) throws SQLException {
        if (cakeId == null || cakeId <= 0) {
            clearCakeFromDraft(draft);
            return;
        }
        CakeItem cake = dao.findCakeById(cakeId);
        if (cake == null) {
            throw new BusinessException("Mẫu bánh đã chọn không tồn tại.");
        }
        draft.setCakeId(cake.getCakeId());
        draft.setCakeName(cake.getCakeName() + " (" + cake.getSize() + " - " + cake.getFlavor() + ")");
        draft.setCakePrice(cake.getBasePrice());
        draft.setCakeWrittenText(ValidationUtil.trimOrNull(writtenText));
        if (refImageUrl != null && !refImageUrl.isBlank()) {
            draft.setCakeReferenceImageUrl(refImageUrl);
        }
        draft.setCandleType(ValidationUtil.trimOrNull(candleType));
        draft.setCakeSurpriseServingTime(surpriseServingTime);
    }

    public void clearCakeFromDraft(BookingDraft draft) {
        draft.setCakeId(null);
        draft.setCakeName(null);
        draft.setCakePrice(BigDecimal.ZERO);
        draft.setCakeWrittenText(null);
        draft.setCakeReferenceImageUrl(null);
        draft.setCandleType(null);
        draft.setCakeSurpriseServingTime(null);
    }

    public void applyGiftToDraft(BookingDraft draft,
                                 Integer giftId,
                                 String cardMessage,
                                 LocalTime deliveryTime) throws SQLException {
        if (giftId == null || giftId <= 0) {
            clearGiftFromDraft(draft);
            return;
        }
        GiftItem gift = dao.findGiftById(giftId);
        if (gift == null) {
            throw new BusinessException("Mẫu hoa/quà tặng đã chọn không tồn tại.");
        }
        draft.setGiftId(gift.getGiftId());
        draft.setGiftName(gift.getGiftName());
        draft.setGiftPrice(gift.getPrice());
        draft.setGiftCardMessage(ValidationUtil.trimOrNull(cardMessage));
        draft.setGiftDeliveryTimeSpot(deliveryTime);
    }

    public void clearGiftFromDraft(BookingDraft draft) {
        draft.setGiftId(null);
        draft.setGiftName(null);
        draft.setGiftPrice(BigDecimal.ZERO);
        draft.setGiftCardMessage(null);
        draft.setGiftDeliveryTimeSpot(null);
    }

    // ---------- Admin CRUD & Scheduled Orders ----------

    public void saveCake(CakeItem cake, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(cake.getCakeName()) || ValidationUtil.isBlank(cake.getFlavor())
                || ValidationUtil.isBlank(cake.getSize())) {
            throw new BusinessException("Vui lòng nhập đầy đủ tên bánh, hương vị và kích thước.");
        }
        if (!ValidationUtil.isPositive(cake.getBasePrice())) {
            throw new BusinessException("Giá bánh phải lớn hơn 0.");
        }
        cake.setCakeName(cake.getCakeName().trim());
        cake.setCategory(ValidationUtil.isBlank(cake.getCategory()) ? "CUSTOM" : cake.getCategory().trim().toUpperCase());
        cake.setFlavor(cake.getFlavor().trim());
        cake.setSize(cake.getSize().trim());
        dao.saveCake(cake, actorStaffId);
    }

    public void deleteCake(int cakeId, int actorStaffId) throws SQLException {
        if (!dao.deleteCake(cakeId, actorStaffId)) {
            throw new BusinessException("Không thể xóa mẫu bánh đã có đơn đặt.");
        }
    }

    public void saveGift(GiftItem gift, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(gift.getGiftName())) {
            throw new BusinessException("Tên hoa/quà tặng không được để trống.");
        }
        if (!ValidationUtil.isPositive(gift.getPrice())) {
            throw new BusinessException("Giá hoa/quà tặng phải lớn hơn 0.");
        }
        gift.setGiftName(gift.getGiftName().trim());
        gift.setCategory(ValidationUtil.isBlank(gift.getCategory()) ? "GIFT_BOX" : gift.getCategory().trim().toUpperCase());
        dao.saveGift(gift, actorStaffId);
    }

    public void deleteGift(int giftId, int actorStaffId) throws SQLException {
        if (!dao.deleteGift(giftId, actorStaffId)) {
            throw new BusinessException("Không thể xóa hoa/quà đã có đơn đặt.");
        }
    }

    public List<Map<String, Object>> getScheduledCakeOrders() throws SQLException {
        return dao.findScheduledCakeOrders();
    }

    public List<Map<String, Object>> getScheduledGiftOrders() throws SQLException {
        return dao.findScheduledGiftOrders();
    }

    public void updateCakeOrderSchedule(int cakeOrderId, String customText, LocalTime servingTime, int actorStaffId)
            throws SQLException {
        dao.updateCakeOrderSchedule(cakeOrderId, ValidationUtil.trimOrNull(customText), servingTime, actorStaffId);
    }

    public void updateGiftOrderSchedule(int giftOrderId, String cardMessage, LocalTime deliveryTime, int actorStaffId)
            throws SQLException {
        dao.updateGiftOrderSchedule(giftOrderId, ValidationUtil.trimOrNull(cardMessage), deliveryTime, actorStaffId);
    }
}
