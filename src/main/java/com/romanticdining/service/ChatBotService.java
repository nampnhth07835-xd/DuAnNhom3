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
    public static final String INTENT_BOOKING = "booking";
    public static final String INTENT_MY_BOOKING = "mybooking";
    public static final String INTENT_SERVICES = "services";
    public static final String INTENT_PAYMENT = "payment";
    public static final String INTENT_SPACE = "space";
    public static final String INTENT_COMPLAINT = "complaint";
    public static final String INTENT_THANKS = "thanks";
    /** Khach dang noi chuyen voi nhan vien muon quay lai tro ly tu dong. */
    public static final String INTENT_BOT = "bot";
    public static final String INTENT_UNKNOWN = "unknown";

    private static final int MAX_TOPICS_PER_REPLY = 3;

    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    /**
     * Tu khoa (da bo dau, so khop theo tu nguyen ven) cho tung chu de. Cau hoi phuc tap co the trung nhieu chu de:
     * tro ly tra loi gop toi da 3 chu de diem cao nhat trong 1 tin nhan.
     */
    private static final Map<String, String[]> KEYWORDS = new java.util.LinkedHashMap<>();
    static {
        KEYWORDS.put(INTENT_BOT, new String[]{"quay lai tro ly", "tro ly tu dong", "chat bot", "chatbot", "noi chuyen voi bot",
                "hoi tro ly", "gap tro ly", "quay lai bot", "dung bot", "ve tro ly"});
        KEYWORDS.put(INTENT_LIVE, new String[]{"gap nhan vien", "goi nhan vien", "noi chuyen voi nhan vien", "chat voi nhan vien",
                "nhan vien tu van", "tu van vien", "gap nguoi", "nguoi that", "gap tu van", "can tu van", "can nguoi ho tro",
                "nhan tin voi nhan vien", "ket noi nhan vien", "gap quan ly"});
        KEYWORDS.put(INTENT_MY_BOOKING, new String[]{"don cua toi", "don cua minh", "don cua em", "don cua anh", "don cua chi",
                "kiem tra don", "tra cuu don", "tra cuu", "ma don", "trang thai don", "lich hen cua", "da dat ban", "minh da dat",
                "toi da dat", "em da dat", "don dat ban cua", "don hom", "don da dat", "xem don"});
        KEYWORDS.put(INTENT_BOOKING, new String[]{"dat ban", "book ban", "dat cho", "dat truoc", "cach dat", "muon dat",
                "dat online", "giu cho", "dang ky ban", "booking", "dat lich"});
        KEYWORDS.put(INTENT_TABLES, new String[]{"ban trong", "con ban", "het ban", "con cho", "trong ban", "con trong",
                "kin ban", "full ban", "ban nao trong", "con ban khong", "luc nay con", "co ban", "con slot"});
        KEYWORDS.put(INTENT_HOURS, new String[]{"gio mo", "mo cua", "dong cua", "may gio", "gio phuc vu", "khung gio",
                "mo den", "mo tu", "gio lam viec", "hoat dong", "may h", "quy dinh", "chinh sach", "huy ban", "huy don",
                "huy dat", "dat coc", "tien coc", "coc", "hoan tien", "hoan coc", "giu ban", "den tre", "tre gio",
                "doi lich", "doi gio", "doi ngay"});
        KEYWORDS.put(INTENT_OFFERS, new String[]{"uu dai", "khuyen mai", "voucher", "giam gia", "ma giam", "coupon",
                "sale", "km", "chuong trinh"});
        KEYWORDS.put(INTENT_BUDGET, new String[]{"ngan sach", "goi hen ho", "goi y goi", "bao nhieu tien", "chi phi",
                "tong cong", "het bao nhieu", "gia ca", "khoang bao nhieu", "tam bao nhieu", "re nhat", "combo", "gia bao nhieu",
                "mat bao nhieu", "bao nhieu mot", "tien mot"});
        KEYWORDS.put(INTENT_MENU, new String[]{"goi y mon", "mon an", "thuc don", "menu", "mon nao", "mon gi", "an gi",
                "do uong", "nuoc uong", "ruou", "ruou vang", "mon chay", "an chay", "mon ngon", "mon dac biet", "do an",
                "mon chinh", "trang mieng", "khai vi", "bit tet", "steak", "pasta", "mi y"});
        KEYWORDS.put(INTENT_SERVICES, new String[]{"trang tri", "chu de", "bong bay", "hoa", "hoa tuoi", "qua tang", "tang qua",
                "banh", "banh kem", "sinh nhat", "ky niem", "cau hon", "chup anh", "nhiep anh", "bat ngo", "surprise",
                "nhac song", "violin", "kich ban", "valentine", "thiep"});
        KEYWORDS.put(INTENT_PAYMENT, new String[]{"thanh toan", "chuyen khoan", "tien mat", "quet ma", "qr", "momo", "vnpay",
                "zalopay", "tra tien", "quet the", "the tin dung", "hoa don", "xuat hoa don", "vat", "tra bang"});
        KEYWORDS.put(INTENT_SPACE, new String[]{"phong rieng", "khu vuc", "khong gian", "view", "rieng tu", "suc chua",
                "bao nhieu nguoi", "di nhom", "nhom ban", "dong nguoi", "tre em", "em be", "thu cung", "cho meo",
                "ban canh cua so", "cua so", "yen tinh", "phong vip", "vip", "tang may", "ngoai troi", "san thuong"});
        KEYWORDS.put(INTENT_INFO, new String[]{"ten gi", "ten la gi", "ten nha hang", "ten quan", "dia chi", "o dau",
                "lien he", "so dien thoai", "sdt", "hotline", "email", "duong nao", "chi duong", "google map", "gui xe", "do xe",
                "dau xe", "bai xe", "parking", "fanpage", "facebook", "zalo"});
        KEYWORDS.put(INTENT_COMPLAINT, new String[]{"khieu nai", "phan nan", "boi thuong", "boi hoan", "gop y",
                "khong hai long", "danh gia", "review", "phan hoi"});
        KEYWORDS.put(INTENT_THANKS, new String[]{"cam on", "thank", "thanks", "tks", "tam biet", "bye", "ok cam on", "duoc roi"});
    }

    /** Nhan dien y dinh chinh (tuong thich cu): chu de diem cao nhat. */
    public static String detectIntent(String text) {
        List<String> all = detectIntents(text);
        return all.isEmpty() ? INTENT_UNKNOWN : all.get(0);
    }

    /**
     * Cac chu de trong cau khach go (bo dau, sua viet tat "ko", "dc", "bn", "j"...), sap theo diem giam dan.
     * "Gap nhan vien" / "quay lai tro ly" dung rieng 1 minh vi la lenh chuyen che do.
     */
    public static List<String> detectIntents(String text) {
        String t = normalizeShorthand(fold(text));
        List<String> result = new ArrayList<>();
        if (t.isBlank()) return result;
        Map<String, Integer> score = new java.util.LinkedHashMap<>();
        for (Map.Entry<String, String[]> e : KEYWORDS.entrySet()) {
            int s = 0;
            for (String k : e.getValue()) {
                if ("hoa".equals(k) && t.contains("hoa don")) continue; // "hoa don" (hoa don) khong phai "hoa" (hoa tuoi)
                if (hasWord(t, k)) s += k.contains(" ") ? 2 : 1;
            }
            if (s > 0) score.put(e.getKey(), s);
        }
        Budget budget = parseBudget(text);
        boolean hasPeople = Pattern.compile("\\b\\d{1,2}\\s*(nguoi|ng|khach|pax)\\b").matcher(t).find();
        // "mon duoi 200k" = hoi mon theo gia; "2 nguoi 1tr5" / so tien lon = goi theo ngan sach
        boolean menuByPrice = score.containsKey(INTENT_MENU) && !hasPeople
                && parsePriceAmount(fold(text)) != null && parsePriceAmount(fold(text)).compareTo(BigDecimal.valueOf(500_000)) < 0;
        if (menuByPrice) {
            score.merge(INTENT_MENU, 3, Integer::sum);
            score.remove(INTENT_BUDGET);
        } else if (budget != null) {
            score.merge(INTENT_BUDGET, 3, Integer::sum);
            score.remove(INTENT_MENU); // goi theo ngan sach da gom combo mon
        }
        if (hasPeople && budget == null && score.containsKey(INTENT_TABLES)) score.merge(INTENT_SPACE, 1, Integer::sum);
        if (Pattern.compile("\\bbk\\d{6,}").matcher(t).find()) score.merge(INTENT_MY_BOOKING, 3, Integer::sum);
        if (score.containsKey(INTENT_BOT) || t.matches("(gap |ve |quay ve |noi chuyen voi )?(tro ly|bot|chat bot|chatbot)( oi| nhe| a)?")) return List.of(INTENT_BOT);
        if (score.containsKey(INTENT_LIVE)) return List.of(INTENT_LIVE);
        // "dat ban" trong cau hoi ve huy / coc / doi lich -> uu tien quy dinh; trong cau "con ban trong" -> uu tien ban trong
        if (score.containsKey(INTENT_BOOKING) && score.containsKey(INTENT_HOURS)
                && containsAny(t, "huy", "coc", "doi lich", "doi gio", "hoan")) score.remove(INTENT_BOOKING);
        if (score.containsKey(INTENT_COMPLAINT) && score.size() > 1 && !containsAny(t, "khieu nai", "phan nan", "boi thuong")) {
            score.remove(INTENT_COMPLAINT);
        }
        boolean greeting = t.matches("^(xin )?(chao|hello|hi|alo|hey|helo)\\b.*") || t.equals("chao ban");
        score.entrySet().stream()
                .sorted((a, b) -> Integer.compare(b.getValue(), a.getValue()))
                .limit(MAX_TOPICS_PER_REPLY)
                .forEach(e -> result.add(e.getKey()));
        result.remove(INTENT_THANKS);
        if (result.isEmpty() && score.containsKey(INTENT_THANKS)) result.add(INTENT_THANKS);
        if (result.isEmpty() && greeting) result.add(INTENT_GREETING);
        return result;
    }

    /**
     * Tra loi 1 tin nhan tu do: gop cau tra loi cua cac chu de nhan ra (cau hoi phuc tap hoi nhieu thu cung luc).
     * Khong nhan ra chu de nao -> goi y cach hoi + nut gap nhan vien.
     */
    public String reply(String text, Integer customerId) {
        List<String> intents = detectIntents(text);
        if (intents.isEmpty()) return answer(INTENT_UNKNOWN, text, customerId);
        if (intents.size() == 1) return answer(intents.get(0), text, customerId);
        StringBuilder sb = new StringBuilder("Mình trả lời lần lượt từng ý của bạn nhé:");
        for (String in : intents) {
            sb.append("\n\n").append(answer(in, text, customerId));
        }
        return sb.toString();
    }

    public String answer(String intent, String text, Integer customerId) {
        try {
            return switch (intent) {
                case INTENT_HOURS -> hoursAndPolicy();
                case INTENT_TABLES -> tablesToday();
                case INTENT_OFFERS -> offers(customerId);
                case INTENT_BUDGET -> budget(text);
                case INTENT_MENU -> suggestMenu(text);
                case INTENT_INFO -> restaurantInfo(text);
                case INTENT_BOOKING -> bookingHowTo();
                case INTENT_MY_BOOKING -> myBookings(text, customerId);
                case INTENT_SERVICES -> services(text);
                case INTENT_PAYMENT -> paymentInfo();
                case INTENT_SPACE -> spaceInfo();
                case INTENT_COMPLAINT -> "📝 Góp ý, đánh giá hoặc khiếu nại:\n"
                        + "• Vào \"Đơn đặt bàn của tôi\", bấm \"Đánh giá đơn này\" hoặc \"Khiếu nại\" ngay trên đơn cần phản hồi.\n"
                        + "• Khách ăn tại quán không có tài khoản: quét mã QR đánh giá in trên hóa đơn, nhập số điện thoại là đánh giá được.\n"
                        + "• Nhà hàng phản hồi đánh giá / xử lý khiếu nại và gửi kết quả qua email cho bạn.\n"
                        + "Cần trao đổi ngay, bạn bấm \"Gặp nhân viên tư vấn\" nhé.";
                case INTENT_THANKS -> "Rất vui được hỗ trợ bạn! Chúc hai bạn có buổi hẹn thật đáng nhớ tại L'Amour 💕. "
                        + "Cần gì thêm cứ nhắn mình nhé.";
                case INTENT_GREETING -> "Xin chào! Mình là trợ lý tự động của L'Amour. Bạn có thể hỏi mình:\n"
                        + "• Giờ mở cửa, quy định cọc / hủy, cách đặt bàn\n"
                        + "• Bàn trống hôm nay, phòng riêng / khu vực\n"
                        + "• Món ăn theo giá (VD: \"món dưới 200k\"), trang trí, bánh, hoa\n"
                        + "• Gói hẹn hò theo ngân sách (VD: \"2 người 1.5 triệu\"), ưu đãi đang có\n"
                        + "• Đơn của bạn, cách thanh toán, địa chỉ / gửi xe\n"
                        + "Có thể hỏi nhiều ý trong một câu, VD: \"tối nay còn bàn không, có ưu đãi gì không?\"";
                default -> unknownReply(text);
            };
        } catch (Exception ex) {
            LOGGER.warn("Chat bot loi khi tra loi '{}': {}", intent, ex.getMessage());
            return "Xin lỗi, hệ thống đang bận nên mình chưa tra được thông tin. Bạn thử lại sau ít phút "
                    + "hoặc bấm \"Gặp nhân viên tư vấn\" nhé.";
        }
    }

    private String restaurantInfo(String text) throws SQLException {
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
        if (containsAny(fold(text), "gui xe", "do xe", "dau xe", "bai xe", "parking", "o to", "xe may")) {
            sb.append("• Gửi xe: nhà hàng hỗ trợ chỗ để xe cho khách; đi ô tô vui lòng gọi số điện thoại trên để được hướng dẫn chỗ đỗ gần nhất.\n");
        }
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
        String t = fold(raw).replaceAll("\\bbk\\d+(-\\d+)?", " "); // bo ma don BK... (khong phai so tien)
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
            // Chua co ngan sach: bao gia combo dang ban truoc, roi moi khach go so nguoi + ngan sach
            List<Item> combos = loadCombos(AppConfig.getPrimaryRestaurantId());
            StringBuilder sb = new StringBuilder();
            if (!combos.isEmpty()) {
                combos.sort(Comparator.comparing(Item::price));
                sb.append("💰 Combo cặp đôi đang phục vụ (giá cho 2 người):\n");
                for (Item c : combos.subList(0, Math.min(6, combos.size()))) {
                    sb.append("• ").append(c.name()).append(": ").append(money(c.price()))
                            .append(c.note() != null ? " " + c.note() : "").append('\n');
                }
                sb.append('\n');
            }
            sb.append("Bạn cho mình biết số người và ngân sách, ví dụ: \"2 người 1.5 triệu\" hoặc \"4 người 3tr\", "
                    + "mình sẽ gợi ý gói combo + trang trí + bánh vừa túi tiền.");
            return sb.toString();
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

    /** Tu khoa xuat hien nhu 1 tu / cum tu nguyen ven (tranh "hoa" khop vao "hoan", "coc" khop vao "coca"...). */
    private static boolean hasWord(String t, String key) {
        int from = 0;
        while (true) {
            int i = t.indexOf(key, from);
            if (i < 0) return false;
            int end = i + key.length();
            boolean leftOk = i == 0 || !Character.isLetterOrDigit(t.charAt(i - 1));
            boolean rightOk = end >= t.length() || !Character.isLetterOrDigit(t.charAt(end));
            if (leftOk && rightOk) return true;
            from = i + 1;
        }
    }

    /** Sua cac kieu viet tat / khong dau hay gap khi chat. */
    static String normalizeShorthand(String t) {
        String s = " " + t.replaceAll("[?!.,;:()\"]+", " ") + " ";
        String[][] map = {
                {" ko ", " khong "}, {" k ", " khong "}, {" hok ", " khong "}, {" hong ", " khong "}, {" kh ", " khong "},
                {" dc ", " duoc "}, {" dk ", " duoc "}, {" bn ", " bao nhieu "}, {" bnhieu ", " bao nhieu "},
                {" j ", " gi "}, {" ntn ", " nhu the nao "}, {" sdt ", " so dien thoai "}, {" nv ", " nhan vien "},
                {" ad ", " nhan vien "}, {" mk ", " minh "}, {" e ", " em "}, {" a ", " anh "}, {" vs ", " voi "},
                {" r ", " roi "}, {" tn ", " toi nay "}, {" ms ", " moi "}, {" oke ", " ok "}, {" okie ", " ok "}
        };
        for (int pass = 0; pass < 2; pass++) {
            for (String[] p : map) s = s.replace(p[0], p[1]);
        }
        return s.replaceAll("\\s+", " ").trim();
    }

    private String unknownReply(String text) {
        return "Xin lỗi, mình chưa hiểu rõ câu hỏi này 😅. Bạn thử hỏi theo các ý sau nhé:\n"
                + "• \"Mấy giờ mở cửa?\" · \"Đặt cọc bao nhiêu?\" · \"Hủy bàn được hoàn tiền không?\"\n"
                + "• \"Tối nay còn bàn không?\" · \"Có phòng riêng không?\"\n"
                + "• \"Gợi ý món dưới 300k\" · \"2 người 1.5 triệu\" · \"Có ưu đãi gì không?\"\n"
                + "• \"Đặt bàn thế nào?\" · \"Đơn của tôi\" · \"Thanh toán bằng gì?\"\n"
                + "Hoặc bấm \"Gặp nhân viên tư vấn\" để nói chuyện trực tiếp với nhân viên.";
    }

    // ---------- Cach dat ban ----------

    private String bookingHowTo() throws SQLException {
        int rid = AppConfig.getPrimaryRestaurantId();
        RestaurantPolicy p = spaceService.getRestaurantPolicy(rid);
        StringBuilder sb = new StringBuilder("📅 Đặt bàn online chỉ mất khoảng 2 phút:\n");
        sb.append("1. Bấm \"Đặt bàn\" trên trang web, chọn ngày, giờ đến và số khách.\n");
        sb.append("2. Chọn bàn trên sơ đồ (bàn cạnh cửa sổ, phòng riêng...).\n");
        sb.append("3. Thêm combo món, chủ đề trang trí, bánh, hoa nếu muốn (có thể bỏ qua).\n");
        sb.append("4. Nhập mã giảm giá (nếu có)");
        if (p != null && p.getDepositRequirementPercent() != null && p.getDepositRequirementPercent().signum() > 0) {
            sb.append(" và đặt cọc ").append(p.getDepositRequirementPercent().stripTrailingZeros().toPlainString())
                    .append("% bằng quét mã QR chuyển khoản");
        }
        sb.append(".\n5. Nhận email xác nhận, theo dõi đơn trong mục \"Đơn đặt bàn của tôi\".\n");
        sb.append("\nBạn cần đăng nhập để đặt online. Không tiện đặt online thì gọi hotline hoặc bấm \"Gặp nhân viên tư vấn\", nhân viên đặt giúp bạn.");
        return sb.toString();
    }

    // ---------- Don cua khach ----------

    private String myBookings(String text, Integer customerId) throws SQLException {
        Matcher codeM = Pattern.compile("(?i)\\b(BK\\d{6,}-?\\d*)").matcher(text == null ? "" : text);
        String code = codeM.find() ? codeM.group(1).toUpperCase() : null;
        if (customerId == null) {
            return "🔎 Để xem đơn đặt bàn:\n• Đăng nhập rồi vào \"Đơn đặt bàn của tôi\" để xem trạng thái, hóa đơn, đánh giá.\n"
                    + "• Chưa có tài khoản / đặt tại quầy: dùng \"Tra cứu đơn\" (nhập mã đơn + số điện thoại).\n"
                    + "Mình không hiển thị thông tin đơn khi bạn chưa đăng nhập để bảo vệ thông tin cá nhân nhé.";
        }
        String sql = """
                SELECT TOP 5 b.[booking_code], b.[booking_date], b.[booking_status], b.[start_time], t.[table_number], bs.[remaining_amount]
                FROM [bookings] b
                LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                WHERE b.[user_id] = ?
                """ + (code != null ? " AND b.[booking_code] = ? " : " AND b.[booking_date] >= DATEADD(DAY, -30, CAST(GETDATE() AS DATE)) ") + """
                ORDER BY b.[booking_date] DESC, b.[booking_id] DESC
                """;
        StringBuilder sb = new StringBuilder(code != null ? "📋 Đơn " + code + ":\n" : "📋 Các đơn gần đây của bạn:\n");
        int n = 0;
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            if (code != null) ps.setString(2, code);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    n++;
                    Date d = rs.getDate("booking_date");
                    java.sql.Time st = rs.getTime("start_time");
                    BigDecimal remain = rs.getBigDecimal("remaining_amount");
                    String status = rs.getString("booking_status");
                    sb.append("• ").append(rs.getString("booking_code")).append(": ")
                            .append(d != null ? dm(d.toLocalDate()) : "").append(st != null ? " lúc " + hm(st.toLocalTime()) : "")
                            .append(rs.getString("table_number") != null ? " · bàn " + rs.getString("table_number") : "")
                            .append(" · ").append(com.romanticdining.util.CodeLabels.of(status));
                    if (remain != null && remain.signum() > 0 && !"CANCELLED".equals(status) && !"COMPLETED".equals(status)) {
                        sb.append(" · còn ").append(money(remain));
                    }
                    sb.append('\n');
                }
            }
        }
        if (n == 0) {
            return code != null
                    ? "Mình không thấy đơn " + code + " trong tài khoản của bạn. Đơn đặt tại quầy hoặc bằng số khác thì dùng \"Tra cứu đơn\" nhé."
                    : "Bạn chưa có đơn đặt bàn nào trong 30 ngày qua. Bấm \"Đặt bàn\" để giữ chỗ cho buổi hẹn sắp tới nhé!";
        }
        sb.append("\nXem chi tiết, thanh toán, đổi lịch hoặc hủy trong mục \"Đơn đặt bàn của tôi\".");
        return sb.toString();
    }

    // ---------- Dich vu: trang tri, banh, hoa / qua ----------

    private String services(String text) throws SQLException {
        String t = fold(text);
        boolean wantDecor = containsAny(t, "trang tri", "chu de", "bong bay", "cau hon", "sinh nhat", "ky niem", "valentine");
        boolean wantCake = containsAny(t, "banh");
        boolean wantGift = (hasWord(t, "hoa") && !t.contains("hoa don")) || containsAny(t, "qua tang", "tang qua", "thiep");
        boolean wantPhoto = containsAny(t, "chup anh", "nhiep anh", "bat ngo", "surprise", "kich ban", "nhac song", "violin");
        if (!wantDecor && !wantCake && !wantGift && !wantPhoto) { wantDecor = wantCake = wantGift = true; }
        StringBuilder sb = new StringBuilder("🎀 Dịch vụ cho buổi hẹn:\n");
        if (wantDecor) {
            List<Item> themes = loadItems("SELECT TOP 5 [theme_name], [base_price], [theme_category] FROM [romantic_themes] WHERE [base_price] IS NOT NULL ORDER BY [base_price]");
            sb.append("• Chủ đề trang trí").append(themes.isEmpty() ? ": đang cập nhật." : ":").append('\n');
            for (Item it : themes) sb.append("   - ").append(it.name()).append(": ").append(money(it.price())).append('\n');
        }
        if (wantCake) {
            List<Item> cakes = loadItems("SELECT TOP 4 [cake_name], [base_price], [size] FROM [cake_catalog] WHERE [base_price] IS NOT NULL ORDER BY [base_price]");
            sb.append("• Bánh kem").append(cakes.isEmpty() ? ": đang cập nhật." : " (có thể đặt bánh theo yêu cầu):").append('\n');
            for (Item it : cakes) sb.append("   - ").append(it.name()).append(": ").append(money(it.price())).append('\n');
        }
        if (wantGift) {
            List<Item> gifts = loadItems("SELECT TOP 4 [gift_name], [price], [category] FROM [gift_catalog] WHERE [price] IS NOT NULL ORDER BY [price]");
            sb.append("• Hoa tươi & quà tặng").append(gifts.isEmpty() ? ": đang cập nhật." : ":").append('\n');
            for (Item it : gifts) sb.append("   - ").append(it.name()).append(": ").append(money(it.price())).append('\n');
        }
        if (wantPhoto) {
            sb.append("• Kịch bản bất ngờ (cầu hôn, nhạc sống, chụp ảnh): chọn ở mục \"Kịch bản bất ngờ\" khi đặt bàn, nhân viên sẽ liên hệ chuẩn bị.\n");
        }
        sb.append("\nBạn chọn các dịch vụ này ở bước đặt bàn, hoặc thêm sau trong trang chi tiết đơn (nút \"Thêm bánh\", \"Thêm hoa / quà\").");
        return sb.toString().trim();
    }

    // ---------- Thanh toan ----------

    private String paymentInfo() throws SQLException {
        RestaurantPolicy p = spaceService.getRestaurantPolicy(AppConfig.getPrimaryRestaurantId());
        StringBuilder sb = new StringBuilder("💳 Thanh toán tại L'Amour:\n");
        sb.append("• Đặt online: đặt cọc");
        if (p != null && p.getDepositRequirementPercent() != null && p.getDepositRequirementPercent().signum() > 0) {
            sb.append(" ").append(p.getDepositRequirementPercent().stripTrailingZeros().toPlainString()).append("% giá trị đơn");
        }
        sb.append(" bằng quét mã QR chuyển khoản (VietQR), hệ thống tự xác nhận.\n");
        sb.append("• Tại nhà hàng: trả phần còn lại bằng tiền mặt hoặc quét mã QR chuyển khoản.\n");
        sb.append("• Hóa đơn chi tiết xem / tải PDF trong \"Đơn đặt bàn của tôi\"; khách tại quầy được in hóa đơn.\n");
        sb.append("• Mã giảm giá nhập khi đặt bàn hoặc khi thanh toán.");
        return sb.toString();
    }

    // ---------- Khong gian / khu vuc ----------

    private String spaceInfo() throws SQLException {
        int rid = AppConfig.getPrimaryRestaurantId();
        StringBuilder sb = new StringBuilder("🏛️ Không gian nhà hàng:\n");
        int n = 0;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT a.[area_name], a.[floor_name], a.[privacy_level],
                            COUNT(t.[table_id]) AS tables, MIN(t.[capacity]) AS min_cap, MAX(t.[capacity]) AS max_cap
                     FROM [restaurant_areas] a
                     LEFT JOIN [tables] t ON t.[area_id] = a.[area_id] AND ISNULL(t.[status], 'AVAILABLE') <> 'INACTIVE'
                     WHERE a.[restaurant_id] = ?
                     GROUP BY a.[area_id], a.[area_name], a.[floor_name], a.[privacy_level]
                     ORDER BY a.[area_id]""")) {
            ps.setInt(1, rid);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    n++;
                    String privacy = rs.getString("privacy_level");
                    sb.append("• ").append(rs.getNString("area_name"));
                    if (rs.getNString("floor_name") != null) sb.append(" (").append(rs.getNString("floor_name")).append(")");
                    if ("EXCLUSIVE_PRIVATE".equalsIgnoreCase(privacy)) sb.append(" · phòng riêng");
                    else if ("HIGH".equalsIgnoreCase(privacy)) sb.append(" · riêng tư cao");
                    int tables = rs.getInt("tables");
                    if (tables > 0) {
                        sb.append(" · ").append(tables).append(" bàn, ").append(rs.getInt("min_cap"))
                                .append(rs.getInt("max_cap") != rs.getInt("min_cap") ? "–" + rs.getInt("max_cap") : "").append(" khách/bàn");
                    }
                    sb.append('\n');
                }
            }
        }
        if (n == 0) sb.append("• Thông tin khu vực đang được cập nhật.\n");
        sb.append("\nKhi đặt bàn bạn xem sơ đồ và chọn đúng bàn mình thích (cạnh cửa sổ, yên tĩnh, có rèm...). Đi nhóm đông, nhân viên có thể ghép bàn giúp bạn.");
        return sb.toString();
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
