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
        applyCakeToDraft(draft, cakeId, writtenText, refImageUrl, candleType, surpriseServingTime, null, null, null, null);
    }

    /**
     * Chon banh co san va tuy chinh (luong dat ban kem dich vu): doi co (chenh lech theo bang phu thu co, toi thieu 50% gia mau),
     * doi vi / mau kem / yeu cau them (mien phi). Gia luon tinh lai o server tu danh muc (+ phu thu nen).
     */
    public void applyCakeToDraft(BookingDraft draft, Integer cakeId, String writtenText, String refImageUrl, String candleType,
                                 LocalTime surpriseServingTime, String newSize, String newFlavor, String cakeColor,
                                 String specialRequest) throws SQLException {
        if (cakeId == null || cakeId <= 0) {
            clearCakeFromDraft(draft);
            return;
        }
        CakeItem cake = dao.findCakeById(cakeId);
        if (cake == null) {
            throw new BusinessException("Mẫu bánh đã chọn không tồn tại.");
        }
        String size = ValidationUtil.trimOrNull(newSize);
        if (size != null && size.equals(CakeGiftOptions.cakeSizeKey(cake.getSize()))) size = null;
        if (size != null && !CakeGiftOptions.CAKE_SIZE_FEE.containsKey(size)) throw new BusinessException("Kích cỡ bánh không hợp lệ.");
        String flavor = ValidationUtil.trimOrNull(newFlavor);
        if (flavor != null && flavor.equalsIgnoreCase(cake.getFlavor())) flavor = null;
        if (flavor != null && !CakeGiftOptions.CAKE_FLAVORS.contains(flavor)) throw new BusinessException("Vị bánh không hợp lệ.");
        String color = ValidationUtil.trimOrNull(cakeColor);
        if (color != null && color.length() > 50) throw new BusinessException("Màu kem tối đa 50 ký tự.");
        String req = ValidationUtil.trimOrNull(specialRequest);
        if (req != null && req.length() > 300) throw new BusinessException("Yêu cầu thêm tối đa 300 ký tự.");
        String text = ValidationUtil.trimOrNull(writtenText);
        if (text != null && text.length() > 40) throw new BusinessException("Chữ trên bánh tối đa 40 ký tự.");
        String candle = ValidationUtil.trimOrNull(candleType);
        if ("Không dùng nến".equals(candle)) candle = null;
        BigDecimal price;
        try {
            price = CakeGiftOptions.catalogCakePriceLenient(cake.getBasePrice(), cake.getSize(), size, candle);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        boolean customized = size != null || flavor != null || color != null || req != null;
        boolean customDesign = "CUSTOM".equalsIgnoreCase(cake.getCategory());
        int needHours = customDesign ? BookingService.cakeCustomLeadHours()
                : (customized ? BookingService.cakeModifyLeadHours() : 0);
        if (needHours > 0 && draft.getBookingDate() != null && draft.getArrivalTime() != null) {
            String err = BookingService.arrivalLeadError(draft.getBookingDate(), draft.getArrivalTime(), 5,
                    new BookingService.LeadRequirement(needHours * 60,
                            customDesign ? "Bánh thiết kế riêng" : "Bánh có chỉnh sửa (cỡ / vị / màu kem / yêu cầu riêng)"));
            if (err != null) throw new BusinessException(err);
        }
        com.romanticdining.util.StayWindow.require(draft, surpriseServingTime, "Giờ mang bánh bất ngờ");
        draft.setCakeId(cake.getCakeId());
        draft.setCakeCategory(cake.getCategory());
        draft.setCakeName(cake.getCakeName() + " (" + (size != null ? size : cake.getSize()) + " - "
                + (flavor != null ? CakeGiftOptions.CAKE_FLAVOR_LABEL.getOrDefault(flavor, flavor) : cake.getFlavor()) + ")"
                + (customized ? " · đã chỉnh theo yêu cầu" : ""));
        draft.setCakePrice(price);
        draft.setCakeSize(size);
        draft.setCakeFlavor(flavor);
        draft.setCakeColor(color);
        draft.setCakeSpecialRequest(req);
        draft.setCakeWrittenText(text);
        if (refImageUrl != null && !refImageUrl.isBlank()) {
            draft.setCakeReferenceImageUrl(refImageUrl);
        }
        draft.setCandleType(candle);
        draft.setCakeSurpriseServingTime(surpriseServingTime);
        // Banh co san: 1 moc gio (mang ra); applyCustomCakeToDraft ghi de 2 truong nay sau khi goi ham nay
        draft.setCakeServingTime(null);
        draft.setCakeDesignConfirmed(false);
    }

    /**
     * Form "Dat Banh Thiet Ke Rieng" (/cakes-gifts): dung mau CUSTOM trong danh muc lam goc, bat buoc huong vi, co, mau,
     * 2 moc gio (bep xong banh / mang ra bat ngo) va xac nhan thong so. Don nhap chi giu 1 banh: luu lai se thay banh cu.
     */
    public void applyCustomCakeToDraft(BookingDraft draft, String flavor, String size, String color, String writtenText,
                                       String refImageUrl, String candleType, LocalTime servingTime,
                                       LocalTime surpriseServingTime, boolean designConfirmed) throws SQLException {
        if (!designConfirmed) throw new BusinessException("Vui lòng xác nhận đã kiểm tra kỹ thông số bánh, lời chúc và thời điểm phục vụ.");
        if (ValidationUtil.isBlank(flavor) || !CakeGiftOptions.CAKE_FLAVORS.contains(flavor.trim())) throw new BusinessException("Vui lòng chọn hương vị bánh.");
        if (ValidationUtil.isBlank(size) || !CakeGiftOptions.CAKE_SIZE_FEE.containsKey(size.trim())) throw new BusinessException("Vui lòng chọn kích thước bánh.");
        if (ValidationUtil.isBlank(color)) throw new BusinessException("Vui lòng nhập màu sắc bánh.");
        if (servingTime == null) throw new BusinessException("Vui lòng chọn thời gian dự kiến phục vụ bánh.");
        if (surpriseServingTime == null) throw new BusinessException("Vui lòng chọn thời điểm mang bánh ra bất ngờ.");
        String ref = ValidationUtil.trimOrNull(refImageUrl);
        if (ref != null && (ref.length() > 500 || !ref.matches("(?i)https?://\\S+"))) {
            throw new BusinessException("Link hình ảnh mẫu phải bắt đầu bằng http:// hoặc https:// (tối đa 500 ký tự).");
        }
        List<CakeItem> templates = dao.findCakes("CUSTOM", null, null, null, null, "price_asc");
        if (templates.isEmpty()) throw new BusinessException("Hiện chưa nhận đặt bánh thiết kế riêng.");
        com.romanticdining.util.StayWindow.require(draft, servingTime, "Thời gian dự kiến phục vụ bánh");
        applyCakeToDraft(draft, templates.get(0).getCakeId(), writtenText, ref, candleType, surpriseServingTime,
                size.trim(), flavor.trim(), color, null);
        if (ref == null) draft.setCakeReferenceImageUrl(null);
        // Cung bang gia voi /booking_cake_order: gia goc banh thiet ke rieng + phu thu co + nen
        draft.setCakePrice(CakeGiftOptions.customCakePrice(size.trim(), draft.getCandleType()));
        draft.setCakeServingTime(servingTime);
        draft.setCakeDesignConfirmed(true);
    }

    public void clearCakeFromDraft(BookingDraft draft) {
        draft.setCakeId(null);
        draft.setCakeCategory(null);
        draft.setCakeName(null);
        draft.setCakePrice(BigDecimal.ZERO);
        draft.setCakeWrittenText(null);
        draft.setCakeReferenceImageUrl(null);
        draft.setCandleType(null);
        draft.setCakeSurpriseServingTime(null);
        draft.setCakeServingTime(null);
        draft.setCakeDesignConfirmed(false);
        draft.setCakeSize(null);
        draft.setCakeFlavor(null);
        draft.setCakeColor(null);
        draft.setCakeSpecialRequest(null);
    }

    public void applyGiftToDraft(BookingDraft draft,
                                 Integer giftId,
                                 String cardMessage,
                                 LocalTime deliveryTime) throws SQLException {
        applyGiftToDraft(draft, giftId, cardMessage, deliveryTime, null, null, null);
    }

    /** Chon hoa / qua co san va tuy chinh: co bo hoa (chi hoa: Lon +30%, Dac biet +60%), tong mau, yeu cau them (mien phi). */
    public void applyGiftToDraft(BookingDraft draft, Integer giftId, String cardMessage, LocalTime deliveryTime,
                                 String giftSize, String colorTone, String specialRequest) throws SQLException {
        if (giftId == null || giftId <= 0) {
            clearGiftFromDraft(draft);
            return;
        }
        GiftItem gift = dao.findGiftById(giftId);
        if (gift == null) {
            throw new BusinessException("Mẫu hoa/quà tặng đã chọn không tồn tại.");
        }
        String size = ValidationUtil.trimOrNull(giftSize);
        if ("Tiêu chuẩn".equals(size)) size = null;
        String tone = ValidationUtil.trimOrNull(colorTone);
        if (tone != null && !CakeGiftOptions.GIFT_COLOR_TONES.contains(tone)) throw new BusinessException("Tông màu không hợp lệ.");
        String req = ValidationUtil.trimOrNull(specialRequest);
        if (req != null && req.length() > 300) throw new BusinessException("Yêu cầu thêm tối đa 300 ký tự.");
        String msg = ValidationUtil.trimOrNull(cardMessage);
        if (msg != null && msg.length() > 500) throw new BusinessException("Lời nhắn trên thiệp tối đa 500 ký tự.");
        BigDecimal price;
        try {
            price = CakeGiftOptions.giftPrice(gift.getPrice(), gift.getCategory(), size);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        boolean modifiedGift = size != null || tone != null || req != null;
        if (modifiedGift && draft.getBookingDate() != null && draft.getArrivalTime() != null) {
            int needHours = BookingService.giftModifyLeadHours();
            if (needHours > 0) {
                String err = BookingService.arrivalLeadError(draft.getBookingDate(), draft.getArrivalTime(), 5,
                        new BookingService.LeadRequirement(needHours * 60, "Hoa / quà có chỉnh sửa (cỡ / tông màu / yêu cầu riêng)"));
                if (err != null) throw new BusinessException(err);
            }
        }
        com.romanticdining.util.StayWindow.require(draft, deliveryTime, "Giờ trao hoa / quà");
        draft.setGiftId(gift.getGiftId());
        draft.setGiftName(gift.getGiftName() + (size != null ? " (cỡ " + size + ")" : "")
                + (tone != null ? " · tông " + tone : "") + (req != null ? " · có yêu cầu riêng" : ""));
        draft.setGiftPrice(price);
        draft.setGiftSize(size);
        draft.setGiftColorTone(tone);
        draft.setGiftSpecialRequest(req);
        draft.setGiftCardMessage(msg);
        draft.setGiftDeliveryTimeSpot(deliveryTime);
    }

    public void clearGiftFromDraft(BookingDraft draft) {
        draft.setGiftId(null);
        draft.setGiftName(null);
        draft.setGiftPrice(BigDecimal.ZERO);
        draft.setGiftCardMessage(null);
        draft.setGiftDeliveryTimeSpot(null);
        draft.setGiftSize(null);
        draft.setGiftColorTone(null);
        draft.setGiftSpecialRequest(null);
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
