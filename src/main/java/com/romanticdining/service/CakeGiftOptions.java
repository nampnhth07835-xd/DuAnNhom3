package com.romanticdining.service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Luat tuy chinh &amp; tinh gia banh / hoa &amp; qua khi khach dat cho don dat ban (dung chung cho servlet va repository).
 * Gia luon tinh o server tu gia danh muc trong CSDL, khach khong tu dat gia.
 * <ul>
 *   <li>Banh co san: giu nguyen mau, hoac doi kich co (chenh lech theo bang phu thu co), doi cot banh (mien phi),
 *       doi mau kem / ghi chu them (mien phi, can dat truoc theo tham so cake_modify_lead_hours).</li>
 *   <li>Banh thiet ke rieng: gia nen 450.000d (14cm) + phu thu co + phu thu nen, dat truoc theo cake_custom_lead_hours.</li>
 *   <li>Hoa &amp; qua co san: doi co bo hoa (Lon +30%, Dac biet +60%, chi hoa), doi tong mau / yeu cau them (mien phi),
 *       dat truoc theo gift_modify_lead_hours.</li>
 * </ul>
 */
public final class CakeGiftOptions {

    private CakeGiftOptions() {}

    // ---------------- Banh ----------------
    public static final BigDecimal CUSTOM_BASE_PRICE = new BigDecimal("450000");

    /** Kich co -> phu thu so voi co 14cm (thu tu hien thi). */
    public static final Map<String, BigDecimal> CAKE_SIZE_FEE = ordered(
            "14cm", "0", "16cm", "150000", "18cm", "300000", "2 tầng", "600000");
    public static final Map<String, String> CAKE_SIZE_LABEL = Map.of(
            "14cm", "14cm · 2 người", "16cm", "16cm · 2–4 người", "18cm", "18cm · 4–6 người", "2 tầng", "2 tầng · tiệc đặc biệt");

    /** Loai nen -> phu thu (thu tu hien thi). "Không dùng nến" luu la null. */
    public static final Map<String, BigDecimal> CANDLE_FEE = ordered(
            "Nến pháo hoa", "45000", "Nến số tuổi", "35000", "Nến chữ Happy Birthday", "55000", "Không dùng nến", "0");

    public static final List<String> CAKE_FLAVORS = List.of("Red Velvet", "Chocolate", "Matcha", "Strawberry", "Vanilla", "Tiramisu");
    public static final Map<String, String> CAKE_FLAVOR_LABEL = Map.of(
            "Red Velvet", "Red Velvet phô mai", "Chocolate", "Socola Bỉ", "Matcha", "Trà xanh Matcha",
            "Strawberry", "Dâu tây kem tươi", "Vanilla", "Vani Madagascar", "Tiramisu", "Tiramisu");

    /** Doi co lon / nho hon mau: gia toi thieu bang 50% gia niem yet. */
    private static final BigDecimal MIN_PRICE_RATIO = new BigDecimal("0.5");

    /** Chuan hoa 1 kich co ("16cm", "Bánh 18 cm", "2 tầng"...) ve khoa trong bang phu thu, khong nhan ra thi null. */
    private static String oneSizeKey(String size) {
        String s = size.toLowerCase().replace(" ", "");
        if (s.contains("2tầng") || s.contains("2tang")) return "2 tầng";
        for (String k : List.of("14cm", "16cm", "18cm")) if (s.contains(k)) return k;
        return null;
    }

    /** Cac co mau banh ban duoc, luu cach nhau dau phay ("16cm, 18cm, 2 tầng"); co dau tien la co tinh gia goc. */
    public static List<String> cakeSizes(String size) {
        List<String> out = new java.util.ArrayList<>();
        if (size == null) return out;
        for (String part : size.split(",")) {
            String k = oneSizeKey(part);
            if (k != null && !out.contains(k)) out.add(k);
        }
        return out;
    }

    /** Co goc (tinh gia niem yet) cua mau banh, khong nhan ra thi null. */
    public static String cakeSizeKey(String size) {
        List<String> sizes = cakeSizes(size);
        return sizes.isEmpty() ? null : sizes.get(0);
    }

    /** Co thuc cua don banh: co khach doi, khong doi thi co goc cua mau (mau nhieu co "16cm, 18cm" -> "16cm"). */
    public static String effectiveSize(String customSize, String catalogSize) {
        if (customSize != null && !customSize.isBlank()) return customSize;
        String base = cakeSizeKey(catalogSize);
        return base != null ? base : catalogSize;
    }

    public static BigDecimal candleFee(String candle) {
        if (candle == null) return BigDecimal.ZERO;
        BigDecimal f = CANDLE_FEE.get(candle);
        if (f == null) throw new IllegalArgumentException("Loại nến không hợp lệ.");
        return f;
    }

    /** Chenh lech gia khi doi co banh co san (co the am khi doi nho hon). Khong doi / khong nhan ra co goc thi 0. */
    public static BigDecimal cakeSizeDelta(String catalogSize, String newSize) {
        if (newSize == null) return BigDecimal.ZERO;
        BigDecimal to = CAKE_SIZE_FEE.get(newSize);
        if (to == null) throw new IllegalArgumentException("Kích cỡ bánh không hợp lệ.");
        String fromKey = cakeSizeKey(catalogSize);
        if (fromKey == null) throw new IllegalArgumentException("Mẫu bánh này không đổi được kích cỡ. Bạn có thể đặt bánh thiết kế riêng.");
        List<String> allowed = cakeSizes(catalogSize);
        if (!allowed.contains(newSize)) {
            throw new IllegalArgumentException("Mẫu bánh này chỉ có cỡ: " + String.join(", ", allowed) + ". Cỡ khác hãy đặt bánh thiết kế riêng.");
        }
        return to.subtract(CAKE_SIZE_FEE.get(fromKey));
    }

    /** Gia banh co san sau tuy chinh = gia niem yet + chenh lech co + phu thu nen (toi thieu 50% gia niem yet + nen). */
    public static BigDecimal catalogCakePrice(BigDecimal basePrice, String catalogSize, String newSize, String candle) {
        BigDecimal base = basePrice != null ? basePrice : BigDecimal.ZERO;
        BigDecimal cake = base.add(cakeSizeDelta(catalogSize, newSize)).max(base.multiply(MIN_PRICE_RATIO));
        return cake.add(candleFee(candle)).setScale(0, RoundingMode.HALF_UP);
    }

    /** Phu thu nen, loai nen cu / khong co trong bang (vd "Nến trái tim") tinh 0d. */
    public static BigDecimal candleFeeOrZero(String candle) {
        if (candle == null) return BigDecimal.ZERO;
        return CANDLE_FEE.getOrDefault(candle, BigDecimal.ZERO);
    }

    /** Nhu catalogCakePrice nhung nen la loai bat ky (luong dat ban kem dich vu). */
    public static BigDecimal catalogCakePriceLenient(BigDecimal basePrice, String catalogSize, String newSize, String candle) {
        BigDecimal base = basePrice != null ? basePrice : BigDecimal.ZERO;
        BigDecimal cake = base.add(cakeSizeDelta(catalogSize, newSize)).max(base.multiply(MIN_PRICE_RATIO));
        return cake.add(candleFeeOrZero(candle)).setScale(0, RoundingMode.HALF_UP);
    }

    public static BigDecimal customCakePrice(String size, String candle) {
        BigDecimal fee = CAKE_SIZE_FEE.get(size);
        if (fee == null) throw new IllegalArgumentException("Vui lòng chọn kích thước bánh.");
        return CUSTOM_BASE_PRICE.add(fee).add(candleFee(candle));
    }

    // ---------------- Hoa & qua ----------------
    /** Co bo hoa -> he so gia (thu tu hien thi). "Tiêu chuẩn" = giu nguyen mau. */
    public static final Map<String, BigDecimal> GIFT_SIZE_FACTOR = ordered("Tiêu chuẩn", "1", "Lớn", "1.3", "Đặc biệt", "1.6");
    public static final Map<String, String> GIFT_SIZE_LABEL = Map.of(
            "Tiêu chuẩn", "Tiêu chuẩn (như ảnh mẫu)", "Lớn", "Lớn hơn · thêm hoa (+30%)", "Đặc biệt", "Đặc biệt · bó to (+60%)");
    /** Chi hoa moi doi co duoc (hop qua / thiep giu nguyen). */
    public static final Set<String> RESIZABLE_GIFT_CATEGORIES = Set.of("FLOWER_BOUQUET", "ROSE_BOX");
    public static final List<String> GIFT_COLOR_TONES = List.of("Đỏ", "Hồng pastel", "Trắng", "Tím", "Vàng", "Xanh pastel", "Mix nhiều màu");

    public static boolean isResizable(String category) {
        return category != null && RESIZABLE_GIFT_CATEGORIES.contains(category.toUpperCase());
    }

    /** Gia qua sau doi co, lam tron den 1.000d. Co null / "Tiêu chuẩn" = gia niem yet. */
    public static BigDecimal giftPrice(BigDecimal basePrice, String category, String giftSize) {
        BigDecimal base = basePrice != null ? basePrice : BigDecimal.ZERO;
        if (giftSize == null || "Tiêu chuẩn".equals(giftSize)) return base;
        BigDecimal factor = GIFT_SIZE_FACTOR.get(giftSize);
        if (factor == null) throw new IllegalArgumentException("Kích cỡ hoa / quà không hợp lệ.");
        if (!isResizable(category)) throw new IllegalArgumentException("Sản phẩm này không đổi được kích cỡ.");
        return base.multiply(factor).divide(new BigDecimal("1000"), 0, RoundingMode.HALF_UP).multiply(new BigDecimal("1000"));
    }

    private static Map<String, BigDecimal> ordered(String... kv) {
        Map<String, BigDecimal> m = new LinkedHashMap<>();
        for (int i = 0; i + 1 < kv.length; i += 2) m.put(kv[i], new BigDecimal(kv[i + 1]));
        return java.util.Collections.unmodifiableMap(m);
    }
}
