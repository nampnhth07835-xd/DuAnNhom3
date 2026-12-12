package com.romanticdining.service;

import com.romanticdining.config.AppConfig;
import com.romanticdining.config.DBContext;
import com.romanticdining.dao.CouponDAO;
import com.romanticdining.dao.WaitlistDAO;
import com.romanticdining.entity.Coupon;
import com.romanticdining.entity.RestaurantPolicy;
import com.romanticdining.entity.TimeSlot;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.text.Normalizer;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Tro ly tu dong cua khung chat khach hang. Moi cau tra loi lay tu du lieu that trong DB:
 *   hours  - khung gio mo cua hom nay + chinh sach huy / coc / giu ban (restaurant_policies)
 *   tables - ban trong ngay luc nay + so ban con trong theo tung khung gio con lai hom nay
 *   offers - ma giam gia dang hieu luc (chung + rieng cua khach) va combo dang giam gia
 *   budget - goi hen ho (combo + trang tri + banh) vua ngan sach, VD "2 nguoi 1.5 trieu"
 * Cau tra loi la van ban thuong (widget hien bang textContent, giu xuong dong).
 */
public class ChatBotService {

    private static final Logger LOGGER = LoggerFactory.getLogger(ChatBotService.class);

    public static final String INTENT_HOURS = "hours";
    public static final String INTENT_TABLES = "tables";
    public static final String INTENT_OFFERS = "offers";
    public static final String INTENT_BUDGET = "budget";
    public static final String INTENT_MENU = "menu";
    public static final String INTENT_INFO = "info";
    public static final String INTENT_LIVE = "live";
    public static final String INTENT_GREETING = "greeting";
    public static final String INTENT_UNKNOWN = "unknown";

    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    /** Nhan dien y dinh tu cau khach go tu do (bo dau tieng Viet truoc khi so khop). */
    public static String detectIntent(String text) {
        String t = fold(text);
        if (t.isBlank()) return INTENT_UNKNOWN;
        if (containsAny(t, "nhan vien", "tu van vien", "gap nguoi", "nguoi that", "gap tu van", "goi nhan vien", "hotline")) {
            return INTENT_LIVE;
        }
        if (containsAny(t, "ten gi", "ten la gi", "ten nha hang", "ten quan", "cua hang ban ten", "dia chi", "o dau", "lien he")) {
            return INTENT_INFO;
        }
        if (containsAny(t, "goi y mon", "mon an", "thuc don", "menu", "mon nao", "duoi ")) {
            return INTENT_MENU;
        }
        if (parseBudget(text) != null) return INTENT_BUDGET;
        if (containsAny(t, "ngan sach", "goi hen ho", "goi y goi", "bao nhieu tien", "chi phi", "tong cong", "het bao nhieu")) return INTENT_BUDGET;
        if (containsAny(t, "ban trong", "con ban", "het ban", "con cho", "trong ban")) return INTENT_TABLES;
        if (containsAny(t, "uu dai", "khuyen mai", "voucher", "giam gia", "ma giam", "coupon", "khuyen mai")) return INTENT_OFFERS;
        if (containsAny(t, "gio mo", "mo cua", "dong cua", "may gio", "quy dinh", "chinh sach", "huy ban", "huy don",
                "dat coc", "tien coc", "hoan tien", "giu ban")) {
            return INTENT_HOURS;
        }
        if (t.matches("^(xin )?(chao|hello|hi|alo|hey)\\b.*") || t.equals("chao ban")) return INTENT_GREETING;
        return INTENT_UNKNOWN;
    }

    public String answer(String intent, String text, Integer customerId) {
        try {
            return switch (intent) {
                case INTENT_HOURS -> hoursAndPolicy();
                case INTENT_TABLES -> tablesToday();
                case INTENT_OFFERS -> offers(customerId);
                case INTENT_BUDGET -> budget(text);
                case INTENT_MENU -> suggestMenu(text);
                case INTENT_INFO -> restaurantInfo();
                case INTENT_GREETING -> "Xin chào! Mình là trợ lý tự động của L'Amour. Bạn có thể hỏi tên/địa chỉ nhà hàng, giờ mở cửa, bàn trống hôm nay, "
                        + "món ăn theo giá (VD: \"Gợi ý món dưới 200k\"), hoặc gõ số người + ngân sách (VD: \"2 người 1.5 triệu\") nhé.";
                default -> "Xin lỗi, mình chưa hiểu câu hỏi này. Bạn có thể hỏi tên/địa chỉ quán, gợi ý món (VD: \"món dưới 200k\"), "
                        + "gõ số người + ngân sách (VD: \"2 người 1.5 triệu\"), chọn nút gợi ý bên dưới, hoặc bấm \"Gặp nhân viên tư vấn\".";
            };
        } catch (Exception ex) {
            LOGGER.warn("Chat bot loi khi tra loi '{}': {}", intent, ex.getMessage());
            return "Xin lỗi, hệ thống đang bận nên mình chưa tra được thông tin. Bạn thử lại sau ít phút "
                    + "hoặc bấm \"Gặp nhân viên tư vấn\" nhé.";
        }
    }

    private String restaurantInfo() throws SQLException {
        int rid = AppConfig.getPrimaryRestaurantId();
        var r = spaceService.getRestaurantById(rid, null);
        if (r == null) return "Nhà hàng L'Amour Dining — không gian ẩm thực lãng mạn dành cho cặp đôi.";
        StringBuilder sb = new StringBuilder("🏡 Thông tin nhà hàng:\n");
        sb.append("• Tên: ").append(r.getRestaurantName()).append('\n');
        if (r.getAddress() != null) {
            sb.append("• Địa chỉ: ").append(r.getAddress());
            if (r.getDistrict() != null) sb.append(", ").append(r.getDistrict());
            if (r.getCity() != null) sb.append(", ").append(r.getCity());
            sb.append('\n');
        }
        if (r.getPhone() != null) sb.append("• Điện thoại: ").append(r.getPhone()).append('\n');
        if (r.getEmail() != null) sb.append("• Email: ").append(r.getEmail()).append('\n');
        return sb.toString().trim();
    }

    private String suggestMenu(String text) throws SQLException {
        int rid = AppConfig.getPrimaryRestaurantId();
        BigDecimal maxPrice = parsePriceAmount(fold(text));
        String sql = """
                SELECT TOP 8 [item_name], [unit_price], [category]
                FROM [menu_items]
                WHERE [restaurant_id] = ? AND [status] = 'AVAILABLE'
                """ + (maxPrice != null ? " AND [unit_price] <= ? " : "") + """
                ORDER BY [unit_price] ASC
                """;
        List<Item> items = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, rid);
            if (maxPrice != null) ps.setBigDecimal(2, maxPrice);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    items.add(new Item(rs.getNString("item_name"), rs.getBigDecimal("unit_price"), rs.getNString("category")));
                }
            }
        }
        if (items.isEmpty()) {
            return maxPrice != null
                    ? "Hiện chưa có món nào từ " + money(maxPrice) + " trở xuống. Bạn có thể xem toàn bộ thực đơn ở mục Thực đơn & Combo nhé."
                    : "Hiện chưa có món ăn nào khả dụng trong thực đơn.";
        }
        StringBuilder sb = new StringBuilder(maxPrice != null
                ? "🍽️ Gợi ý các món có giá từ " + money(maxPrice) + " trở xuống:\n"
                : "🍽️ Một số món nổi bật tại nhà hàng:\n");
        for (Item it : items) {
            sb.append("• ").append(it.name()).append(": ").append(money(it.price())).append('\n');
        }
        sb.append("\nBạn có thể xem thêm hoặc đặt trước tại mục \"Thực đơn & Combo\".");
        return sb.toString().trim();
    }

    private static BigDecimal parsePriceAmount(String rest) {
        if (rest == null) return null;
        Matcher m = Pattern.compile("(\\d+(?:[.,]\\d+)?)\\s*(trieu|tr|cu|m)\\b").matcher(rest);
        if (m.find()) return new BigDecimal(m.group(1).replace(',', '.')).multiply(BigDecimal.valueOf(1_000_000));
        m = Pattern.compile("(\\d+(?:[.,]\\d+)?)\\s*(k|nghin|ngan|n)\\b").matcher(rest);
        if (m.find()) return new BigDecimal(m.group(1).replace(',', '.')).multiply(BigDecimal.valueOf(1000));
        return null;
    }

    // ---------- Gio mo cua & quy dinh ----------

    private String hoursAndPolicy() throws SQLException {
        int rid = AppConfig.getPrimaryRestaurantId();
        LocalDate today = LocalDate.now();
        StringBuilder sb = new StringBuilder("🕒 Giờ phục vụ hôm nay (").append(dm(today)).append("):\n");
        List<TimeSlot> slots = spaceService.getOpenTimeSlotsByRestaurantAndDate(rid, today);
        if (slots.isEmpty()) {
            sb.append("• Hôm nay nhà hàng không mở khung giờ đặt bàn nào.\n");
        } else {
            for (TimeSlot s : slots) {
                sb.append("• ").append(s.getSlotName() != null ? s.getSlotName() + ": " : "")
                        .append(hm(s.getStartTime())).append(" – ").append(hm(s.getEndTime()));
                if (s.getSlotSurcharge() != null && s.getSlotSurcharge().signum() > 0) {
                    sb.append(" (phụ thu ").append(money(s.getSlotSurcharge())).append(")");
                }
                sb.append('\n');
            }
        }
        RestaurantPolicy p = spaceService.getRestaurantPolicy(rid);
        if (p != null) {
            sb.append("\n📋 Quy định đặt bàn:\n");
            sb.append("• Hủy miễn phí trước giờ hẹn ").append(p.getCancellationLeadHours()).append(" tiếng");
            if (p.getRefundPercentage() != null) {
                sb.append(", hoàn ").append(p.getRefundPercentage().stripTrailingZeros().toPlainString()).append("% tiền cọc");
            }
            sb.append(".\n");
            if (p.getDepositRequirementPercent() != null && p.getDepositRequirementPercent().signum() > 0) {
                sb.append("• Đặt cọc ").append(p.getDepositRequirementPercent().stripTrailingZeros().toPlainString())
                        .append("% giá trị đơn khi đặt bàn.\n");
            }
            if (p.getMaxHoldTimeMinutes() > 0) {
                sb.append("• Nhà hàng giữ bàn tối đa ").append(p.getMaxHoldTimeMinutes()).append(" phút sau giờ hẹn.\n");
            }
            if (p.getPolicyTerms() != null && !p.getPolicyTerms().isBlank()) {
                String terms = p.getPolicyTerms().trim();
                sb.append("• ").append(terms.length() > 400 ? terms.substring(0, 400) + "…" : terms).append('\n');
            }
        }
        sb.append("\nĐặt bàn trực tuyến tại mục \"Đặt bàn\" trên trang web.");
        return sb.toString().trim();
    }

    // ---------- Ban trong hom nay ----------

    private String tablesToday() throws SQLException {
        int rid = AppConfig.getPrimaryRestaurantId();
        LocalDate today = LocalDate.now();
        LocalTime now = LocalTime.now();
        StringBuilder sb = new StringBuilder("🪑 Tình trạng bàn hôm nay (").append(dm(today)).append("):\n");
        List<Map<String, Object>> free = new WaitlistDAO().findFreeTablesNow();
        long readyNow = free.stream().filter(t -> t.get("cleaningUntil") == null).count();
        if (readyNow > 0) {
            TreeMap<Integer, Integer> byCap = new TreeMap<>();
            for (Map<String, Object> t : free) {
                if (t.get("cleaningUntil") != null) continue;
                Object cap = t.get("capacity");
                int c = cap instanceof Number n ? n.intValue() : 0;
                byCap.merge(c, 1, Integer::sum);
            }
            sb.append("• Ngay lúc này còn ").append(readyNow).append(" bàn trống (");
            List<String> parts = new ArrayList<>();
            byCap.forEach((cap, cnt) -> parts.add(cnt + " bàn " + cap + " chỗ"));
            sb.append(String.join(", ", parts)).append(").\n");
        } else {
            sb.append("• Ngay lúc này chưa có bàn trống, bạn có thể lấy số chờ tại quầy hoặc đặt khung giờ sau.\n");
        }
        List<TimeSlot> slots = spaceService.getOpenTimeSlotsByRestaurantAndDate(rid, today);
        boolean any = false;
        for (TimeSlot s : slots) {
            if (s.getEndTime() != null && !s.getEndTime().isAfter(now)) continue;
            int count = spaceService.countAvailableTables(rid, today, s.getSlotId());
            if (!any) {
                sb.append("\nCác khung giờ còn lại hôm nay:\n");
                any = true;
            }
            sb.append("• ").append(s.getSlotName() != null ? s.getSlotName() + " " : "")
                    .append(hm(s.getStartTime())).append(" – ").append(hm(s.getEndTime())).append(": ")
                    .append(count > 0 ? "còn " + count + " bàn" : "đã kín bàn").append('\n');
        }
        if (!any) sb.append("• Hôm nay không còn khung giờ đặt bàn nào, mời bạn đặt cho ngày mai nhé.\n");
        sb.append("\nSố bàn thay đổi liên tục; giữ chỗ chắc chắn bằng cách đặt bàn trực tuyến.");
        return sb.toString().trim();
    }

    // ---------- Uu dai ----------

    private String offers(Integer customerId) throws SQLException {
        StringBuilder sb = new StringBuilder("🎁 Ưu đãi đang có:\n");
        List<Coupon> coupons = new CouponDAO().findAvailableForUser(customerId, null);
        int shown = 0;
        for (Coupon c : coupons) {
            if (shown >= 6) break;
            sb.append("• Mã ").append(c.getCode()).append(": giảm ").append(c.getDiscountLabel().replaceFirst("^-", ""));
            if (c.getMinOrderValue() != null && c.getMinOrderValue().signum() > 0) {
                sb.append(" cho đơn từ ").append(money(c.getMinOrderValue()));
            }
            if (c.getEndDate() != null) sb.append(", hạn ").append(c.getEndDateText());
            if (c.isPersonal()) sb.append(" (voucher riêng của bạn)");
            sb.append('\n');
            shown++;
        }
        if (shown == 0) sb.append("• Hiện chưa có mã giảm giá công khai.\n");

        List<String> promoCombos = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT TOP 5 [combo_name], [combo_price], [promotional_price], [promo_end_date]
                     FROM [couple_combos]
                     WHERE [status] = 'ACTIVE' AND [restaurant_id] = ? AND [promotional_price] IS NOT NULL
                       AND [promotional_price] < [combo_price]
                       AND ([promo_start_date] IS NULL OR [promo_start_date] <= CAST(GETDATE() AS DATE))
                       AND ([promo_end_date] IS NULL OR [promo_end_date] >= CAST(GETDATE() AS DATE))
                     ORDER BY ([combo_price] - [promotional_price]) DESC
                     """)) {
            ps.setInt(1, AppConfig.getPrimaryRestaurantId());
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Date end = rs.getDate("promo_end_date");
                    promoCombos.add("• " + rs.getNString("combo_name") + ": " + money(rs.getBigDecimal("promotional_price"))
                            + " (giá gốc " + money(rs.getBigDecimal("combo_price")) + ")"
                            + (end != null ? ", đến " + dm(end.toLocalDate()) : ""));
                }
            }
        }
        if (!promoCombos.isEmpty()) {
            sb.append("\nCombo đang giảm giá:\n").append(String.join("\n", promoCombos)).append('\n');
        }
        sb.append("\nNhập mã ở bước thanh toán khi đặt bàn để được giảm.");
        if (customerId == null) sb.append(" Đăng nhập để xem thêm voucher riêng của bạn.");
        return sb.toString().trim();
    }

    // ---------- Goi y goi hen ho theo ngan sach ----------

    record Item(String name, BigDecimal price, String note) { }

    record Budget(BigDecimal amount, int people) { }

    /** Doc ngan sach + so nguoi tu cau khach go: "2 nguoi 1.5 trieu", "1tr5", "800k", "1.500.000d". */
    public static Budget parseBudget(String raw) {
        if (raw == null) return null;
        String t = fold(raw);
        int people = 2;
        Matcher pm = Pattern.compile("(\\d{1,2})\\s*(nguoi|ng|khach|pax|vi)\\b").matcher(t);
        if (pm.find()) people = Math.max(1, Math.min(20, Integer.parseInt(pm.group(1))));
        String rest = t;
        if (pm.find(0)) rest = t.substring(0, pm.start()) + " " + t.substring(pm.end());

        BigDecimal amount = null;
        Matcher m = Pattern.compile("(\\d+(?:[.,]\\d+)?)\\s*(trieu|tr|cu|m)\\s*(\\d{1,3})?(?![a-z])").matcher(rest);
        if (m.find()) {
            amount = new BigDecimal(m.group(1).replace(',', '.')).multiply(BigDecimal.valueOf(1_000_000));
            if (m.group(3) != null && !m.group(1).contains(".") && !m.group(1).contains(",")) {
                // "1tr5" = 1.5 trieu, "1tr250" = 1.25 trieu
                String frac = m.group(3);
                amount = amount.add(new BigDecimal("0." + frac).multiply(BigDecimal.valueOf(1_000_000)));
            }
        } else {
            m = Pattern.compile("(\\d+(?:[.,]\\d+)?)\\s*(k|nghin|ngan|n)\\b").matcher(rest);
            if (m.find()) {
                amount = new BigDecimal(m.group(1).replace(',', '.')).multiply(BigDecimal.valueOf(1000));
            } else {
                m = Pattern.compile("(?<![\\d.,])(\\d{1,3}(?:[.,]\\d{3})+|\\d{6,9})(?![\\d.,]?\\d)").matcher(rest);
                if (m.find()) amount = new BigDecimal(m.group(1).replace(".", "").replace(",", ""));
            }
        }
        if (amount == null || amount.compareTo(BigDecimal.valueOf(100_000)) < 0
                || amount.compareTo(BigDecimal.valueOf(500_000_000)) > 0) {
            return null;
        }
        return new Budget(amount, people);
    }

    private String budget(String text) throws SQLException {
        Budget b = parseBudget(text);
        if (b == null) {
            return "Bạn cho mình biết số người và ngân sách nhé, ví dụ: \"2 người 1.5 triệu\" hoặc \"4 người 3tr\". "
                    + "Mình sẽ gợi ý combo món + trang trí + bánh vừa túi tiền.";
        }
        int rid = AppConfig.getPrimaryRestaurantId();
        int sets = (b.people() + 1) / 2;   // combo cap doi: 1 suat cho 2 nguoi
        List<Item> combos = loadCombos(rid);
        if (combos.isEmpty()) {
            return "Hiện nhà hàng chưa mở bán combo nào nên mình chưa gợi ý được. Bấm \"Gặp nhân viên tư vấn\" để được hỗ trợ nhé.";
        }
        List<Item> themes = loadItems("SELECT [theme_name], [base_price], [theme_category] FROM [romantic_themes] WHERE [base_price] IS NOT NULL");
        List<Item> cakes = loadItems("SELECT [cake_name], [base_price], [size] FROM [cake_catalog] WHERE [base_price] IS NOT NULL");

        record Pack(Item combo, Item theme, Item cake, BigDecimal total) { }
        List<Pack> packs = new ArrayList<>();
        List<Item> themeOpts = new ArrayList<>(themes);
        themeOpts.add(null);
        List<Item> cakeOpts = new ArrayList<>(cakes);
        cakeOpts.add(null);
        for (Item c : combos) {
            BigDecimal comboTotal = c.price().multiply(BigDecimal.valueOf(sets));
            for (Item th : themeOpts) {
                for (Item ck : cakeOpts) {
                    BigDecimal total = comboTotal.add(th != null ? th.price() : BigDecimal.ZERO)
                            .add(ck != null ? ck.price() : BigDecimal.ZERO);
                    if (total.compareTo(b.amount()) <= 0) packs.add(new Pack(c, th, ck, total));
                }
            }
        }
        StringBuilder sb = new StringBuilder("💝 Gợi ý cho ").append(b.people()).append(" người, ngân sách ")
                .append(money(b.amount())).append(":\n");
        if (packs.isEmpty()) {
            Item cheapest = combos.stream().min(Comparator.comparing(Item::price)).get();
            sb.append("Ngân sách này hơi thấp so với thực đơn hiện tại. Combo rẻ nhất là ").append(cheapest.name())
                    .append(" ").append(money(cheapest.price())).append("/suất 2 người, tức khoảng ")
                    .append(money(cheapest.price().multiply(BigDecimal.valueOf(sets)))).append(" cho ")
                    .append(b.people()).append(" người. Bạn có thể tăng ngân sách hoặc gọi món lẻ tại bàn nhé.");
            return sb.toString();
        }
        // Uu tien goi day du (combo + trang tri + banh), gan ngan sach nhat; moi goi khac combo hoac khac trang tri
        packs.sort(Comparator.<Pack>comparingInt(p -> (p.theme() != null ? 1 : 0) + (p.cake() != null ? 1 : 0)).reversed()
                .thenComparing(Pack::total, Comparator.reverseOrder()));
        List<Pack> picked = new ArrayList<>();
        Set<String> usedCombos = new HashSet<>();
        for (Pack p : packs) {
            if (picked.size() >= 3) break;
            if (usedCombos.add(p.combo().name())) picked.add(p);
        }
        for (Pack p : packs) {
            if (picked.size() >= 3) break;
            if (!picked.contains(p) && picked.stream().noneMatch(x -> x.combo() == p.combo() && x.theme() == p.theme())) picked.add(p);
        }
        picked.sort(Comparator.<Pack>comparingInt(p -> (p.theme() != null ? 1 : 0) + (p.cake() != null ? 1 : 0)).reversed()
                .thenComparing(Pack::total, Comparator.reverseOrder()));
        int i = 1;
        for (Pack p : picked) {
            sb.append("\nGói ").append(i++).append(" – tổng ").append(money(p.total()))
                    .append(" (còn dư ").append(money(b.amount().subtract(p.total()))).append(")\n");
            String cn = p.combo().name();
            sb.append(fold(cn).startsWith("combo") ? "• " : "• Combo ").append(cn).append(sets > 1 ? " × " + sets : "").append(": ")
                    .append(money(p.combo().price().multiply(BigDecimal.valueOf(sets))))
                    .append(p.combo().note() != null ? " " + p.combo().note() : "").append('\n');
            if (p.theme() != null) {
                sb.append("• Trang trí: ").append(p.theme().name()).append(": ").append(money(p.theme().price())).append('\n');
            }
            if (p.cake() != null) {
                sb.append("• Bánh: ").append(p.cake().name())
                        .append(p.cake().note() != null && !p.cake().note().isBlank() ? " (" + p.cake().note() + ")" : "")
                        .append(": ").append(money(p.cake().price())).append('\n');
            }
        }
        sb.append("\nGiá chưa gồm phụ thu bàn / khung giờ (nếu có). Chọn combo, trang trí và bánh ở bước đặt bàn.");
        return sb.toString().trim();
    }

    private List<Item> loadCombos(int rid) throws SQLException {
        List<Item> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT [combo_name], [combo_price], [promotional_price],
                            CASE WHEN [promotional_price] IS NOT NULL AND [promotional_price] < [combo_price]
                                  AND ([promo_start_date] IS NULL OR [promo_start_date] <= CAST(GETDATE() AS DATE))
                                  AND ([promo_end_date] IS NULL OR [promo_end_date] >= CAST(GETDATE() AS DATE))
                                 THEN 1 ELSE 0 END AS on_promo
                     FROM [couple_combos] WHERE [status] = 'ACTIVE' AND [restaurant_id] = ? AND [combo_price] > 0
                     """)) {
            ps.setInt(1, rid);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    boolean promo = rs.getInt("on_promo") == 1;
                    BigDecimal price = promo ? rs.getBigDecimal("promotional_price") : rs.getBigDecimal("combo_price");
                    list.add(new Item(rs.getNString("combo_name"), price,
                            promo ? "(giá ưu đãi, gốc " + money(rs.getBigDecimal("combo_price")) + ")" : null));
                }
            }
        }
        return list;
    }

    private List<Item> loadItems(String sql) throws SQLException {
        List<Item> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                BigDecimal price = rs.getBigDecimal(2);
                if (price != null && price.signum() > 0) list.add(new Item(rs.getNString(1), price, rs.getNString(3)));
            }
        }
        return list;
    }

    // ---------- helpers ----------

    static String fold(String s) {
        if (s == null) return "";
        String n = Normalizer.normalize(s.toLowerCase().replace('đ', 'd'), Normalizer.Form.NFD);
        return n.replaceAll("\\p{M}+", "").replaceAll("\\s+", " ").trim();
    }

    private static boolean containsAny(String t, String... keys) {
        for (String k : keys) if (t.contains(k)) return true;
        return false;
    }

    static String money(BigDecimal v) {
        if (v == null) return "0đ";
        return String.format("%,d", v.setScale(0, java.math.RoundingMode.HALF_UP).longValue()).replace(',', '.') + "đ";
    }

    private static String hm(LocalTime t) {
        return t == null ? "" : String.format("%02d:%02d", t.getHour(), t.getMinute());
    }

    private static String dm(LocalDate d) {
        return String.format("%02d/%02d", d.getDayOfMonth(), d.getMonthValue());
    }
}
