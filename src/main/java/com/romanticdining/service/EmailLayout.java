package com.romanticdining.service;

import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingBillSummary;
import com.romanticdining.entity.BookingPayment;

import java.math.BigDecimal;
import java.text.NumberFormat;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Khung giao dien chung cho moi email gui khach / nhan su (xac nhan dat ban, huy don, OTP, cam on, voucher...).
 * Viet bang bang (table) + style inline de Gmail, Outlook, ung dung mail tren dien thoai deu hien thi dung
 * (khong dung flex / grid / bien CSS / font ngoai).
 */
public final class EmailLayout {
    private EmailLayout() {}

    // Bang mau thuong hieu L'Amour
    public static final String WINE = "#7A1631";
    public static final String WINE_DARK = "#4A0D1F";
    public static final String GOLD = "#C9A35B";
    public static final String CREAM = "#FBF6F0";
    public static final String INK = "#2B2326";
    public static final String MUTED = "#7A6E72";
    public static final String LINE = "#EFE4DC";
    public static final String GREEN = "#1A7F4B";

    private static final String SANS = "Arial,Helvetica,sans-serif";
    // Times New Roman co du dau tieng Viet (Georgia bi vo dau: "đê´n")
    private static final String SERIF = "'Times New Roman',Times,serif";
    private static final DateTimeFormatter DMY = DateTimeFormatter.ofPattern("dd/MM/yyyy");

    public static String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    public static String vnd(BigDecimal v) {
        return NumberFormat.getInstance(new Locale("vi", "VN")).format(v != null ? v : BigDecimal.ZERO) + " đ";
    }

    private static boolean positive(BigDecimal v) { return v != null && v.signum() > 0; }

    // ------------------------------------------------------------------ khung thu
    /**
     * Ca trang email.
     * @param preheader dong xem truoc hien canh tieu de trong hop thu (an trong noi dung)
     * @param eyebrow   chu nho tren tieu de (vd "XÁC NHẬN ĐẶT BÀN")
     * @param heading   tieu de lon
     * @param bodyHtml  noi dung da dung san bang cac ham ben duoi
     */
    public static String page(String preheader, String eyebrow, String heading, String bodyHtml) {
        return "<!DOCTYPE html><html lang=\"vi\"><head><meta charset=\"UTF-8\">"
                + "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>" + esc(heading) + "</title></head>"
                + "<body style=\"margin:0;padding:0;background:" + CREAM + ";\">"
                + "<div style=\"display:none;max-height:0;overflow:hidden;opacity:0;color:transparent;\">" + esc(preheader) + "</div>"
                + "<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" style=\"background:" + CREAM + ";\">"
                + "<tr><td align=\"center\" style=\"padding:28px 12px;\">"
                + "<table role=\"presentation\" width=\"600\" cellpadding=\"0\" cellspacing=\"0\" style=\"width:100%;max-width:600px;\">"
                // Dai thuong hieu
                + "<tr><td style=\"background:" + WINE_DARK + ";background-image:linear-gradient(135deg," + WINE_DARK + " 0%," + WINE + " 100%);"
                + "border-radius:16px 16px 0 0;padding:26px 32px 22px 32px;\">"
                + "<div style=\"font-family:" + SERIF + ";font-size:24px;color:#FFFFFF;letter-spacing:0.5px;\">L'Amour <span style=\"color:" + GOLD + ";\">Dining</span></div>"
                + "<div style=\"font-family:" + SANS + ";font-size:11px;color:#E9CFD7;letter-spacing:2px;margin-top:4px;\">NHÀ HÀNG HẸN HÒ &amp; KỶ NIỆM</div>"
                + "</td></tr>"
                + "<tr><td style=\"background:" + GOLD + ";height:3px;line-height:3px;font-size:0;\">&nbsp;</td></tr>"
                // The noi dung
                + "<tr><td style=\"background:#FFFFFF;padding:30px 32px 26px 32px;border-left:1px solid " + LINE + ";border-right:1px solid " + LINE + ";\">"
                + (eyebrow != null ? "<div style=\"font-family:" + SANS + ";font-size:11px;font-weight:bold;letter-spacing:2px;color:" + GOLD + ";\">" + esc(eyebrow) + "</div>" : "")
                + "<h1 style=\"margin:6px 0 18px 0;font-family:" + SERIF + ";font-size:26px;line-height:1.25;color:" + WINE + ";font-weight:normal;\">" + esc(heading) + "</h1>"
                + bodyHtml
                + "</td></tr>"
                // Chan thu
                + "<tr><td style=\"background:#F6EEE7;border:1px solid " + LINE + ";border-top:0;border-radius:0 0 16px 16px;padding:18px 32px;"
                + "font-family:" + SANS + ";font-size:12px;line-height:1.6;color:" + MUTED + ";\">"
                + "Email được gửi tự động từ <strong style=\"color:" + WINE + ";\">L'Amour Dining</strong>, vui lòng không trả lời thư này.<br>"
                + "Cần hỗ trợ? Liên hệ nhà hàng và cho biết mã đơn của bạn."
                + "</td></tr>"
                + "</table></td></tr></table></body></html>";
    }

    // ------------------------------------------------------------------ khoi noi dung
    public static String greeting(String name) {
        return para("Xin chào <strong style=\"color:" + INK + ";\">" + esc(name != null && !name.isBlank() ? name : "Quý khách") + "</strong>,");
    }

    /** Doan van; {@code html} da escape san. */
    public static String para(String html) {
        return "<p style=\"margin:0 0 14px 0;font-family:" + SANS + ";font-size:15px;line-height:1.6;color:" + INK + ";\">" + html + "</p>";
    }

    public static String sectionTitle(String text) {
        return "<div style=\"margin:24px 0 10px 0;font-family:" + SERIF + ";font-size:18px;color:" + WINE + ";\">" + esc(text)
                + "</div>";
    }

    /** The thong tin nhan / gia tri (gia tri escape tu dong). */
    public static String infoCard(List<String[]> rows) {
        if (rows == null || rows.isEmpty()) return "";
        StringBuilder sb = new StringBuilder("<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" "
                + "style=\"background:" + CREAM + ";border:1px solid " + LINE + ";border-radius:12px;margin:4px 0 8px 0;\">");
        for (int i = 0; i < rows.size(); i++) {
            String[] r = rows.get(i);
            String border = i < rows.size() - 1 ? "border-bottom:1px solid " + LINE + ";" : "";
            sb.append("<tr><td style=\"padding:10px 16px;").append(border).append("font-family:").append(SANS)
              .append(";font-size:13px;color:").append(MUTED).append(";width:38%;vertical-align:top;\">").append(esc(r[0]))
              .append("</td><td style=\"padding:10px 16px;").append(border).append("font-family:").append(SANS)
              .append(";font-size:14px;color:").append(INK).append(";font-weight:bold;vertical-align:top;\">")
              .append(esc(r.length > 1 ? r[1] : "")).append("</td></tr>");
        }
        return sb.append("</table>").toString();
    }

    public static String button(String href, String label) {
        return "<table role=\"presentation\" cellpadding=\"0\" cellspacing=\"0\" style=\"margin:18px 0 8px 0;\"><tr>"
                + "<td style=\"background:" + WINE + ";border-radius:10px;\">"
                + "<a href=\"" + esc(href) + "\" style=\"display:inline-block;padding:13px 26px;font-family:" + SANS
                + ";font-size:15px;font-weight:bold;color:#FFFFFF;text-decoration:none;border-radius:10px;\">" + esc(label) + "</a>"
                + "</td></tr></table>";
    }

    /** Hop ghi chu noi bat. tone: "info" | "warn" | "ok". {@code html} da escape san. */
    public static String callout(String html, String tone) {
        String bg = "#FFF6E5", bd = "#F0D9A8";
        if ("ok".equals(tone)) { bg = "#EAF6EF"; bd = "#BFE3CD"; }
        else if ("info".equals(tone)) { bg = "#F7EEF1"; bd = "#E8CDD6"; }
        return "<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" style=\"margin:16px 0 6px 0;\"><tr>"
                + "<td style=\"background:" + bg + ";border:1px solid " + bd + ";border-radius:12px;padding:14px 16px;font-family:" + SANS
                + ";font-size:14px;line-height:1.6;color:" + INK + ";\">" + html + "</td></tr></table>";
    }

    public static String smallNote(String html) {
        return "<p style=\"margin:16px 0 0 0;font-family:" + SANS + ";font-size:13px;line-height:1.6;color:" + MUTED + ";\">" + html + "</p>";
    }

    // ------------------------------------------------------------------ hoa don chi tiet
    /**
     * Hoa don day du nhu trang "Xem chi tiet hoa don": tung hang muc (bang ke trang tri, tung mon), tam tinh, giam gia,
     * tong, coc, da tra, con lai va lich su thanh toan.
     *
     * @param services ban do dich vu lien ket cua don (decor / cake / gift / menu / surprise) + "menuLines",
     *                 "payments" (List&lt;BookingPayment&gt;), "couponCode" (co the thieu)
     */
    @SuppressWarnings("unchecked")
    public static String invoice(Booking b, BookingBillSummary bill, Map<String, Object> services) {
        if (bill == null) return "";
        Map<String, Object> sv = services != null ? services : Map.of();
        StringBuilder rows = new StringBuilder();

        // Phu thu ban
        String when = (b.getDisplayTime() != null ? b.getDisplayTime() + " · " : "")
                + (b.getBookingDate() != null ? b.getBookingDate().format(DMY) : "");
        if (positive(bill.getTableSurcharge())) {
            rows.append(line("Phụ thu bàn &amp; khung giờ", "Bàn " + esc(b.getTableNumber()) + " · " + esc(when), bill.getTableSurcharge()));
        }
        // Trang tri + bang ke
        Map<String, Object> decor = (Map<String, Object>) sv.get("decor");
        if (decor != null || positive(bill.getDecorCost())) {
            rows.append(line("Chủ đề &amp; trang trí", decor != null ? esc(str(decor.get("themeName"), "Thiết kế riêng")) : "", bill.getDecorCost()));
            if (decor != null) {
                if (decor.get("themePrice") instanceof BigDecimal tp) rows.append(sub("Chủ đề " + esc(str(decor.get("themeName"), "")), vnd(tp)));
                if (decor.get("styleFee") instanceof BigDecimal sf && sf.signum() > 0) {
                    rows.append(sub("Phong cách " + esc(str(decor.get("styleName"), "")), vnd(sf)));
                }
                if (decor.get("items") instanceof List<?> its) {
                    for (Object o : its) {
                        if (!(o instanceof Map<?, ?> it)) continue;
                        String amount = it.get("lineTotal") instanceof BigDecimal lt ? vnd(lt) : "";
                        rows.append(sub(esc(String.valueOf(it.get("name"))) + " × " + it.get("quantity"), amount));
                    }
                }
            }
        }
        // Banh
        Map<String, Object> cake = (Map<String, Object>) sv.get("cake");
        if (cake != null || positive(bill.getCakeCost())) {
            String d = cake == null ? "" : esc(str(cake.get("cakeName"), "Bánh kỷ niệm"))
                    + join(" · ", esc(str(cake.get("size"), "")), esc(str(cake.get("flavor"), "")));
            rows.append(line("Bánh sự kiện", d, bill.getCakeCost()));
        }
        // Hoa / qua
        Map<String, Object> gift = (Map<String, Object>) sv.get("gift");
        if (gift != null || positive(bill.getGiftCost())) {
            rows.append(line("Hoa tươi &amp; quà tặng", gift != null ? esc(str(gift.get("giftName"), "Quà tặng")) : "", bill.getGiftCost()));
        }
        // Thuc don + tung mon
        Map<String, Object> menu = (Map<String, Object>) sv.get("menu");
        List<?> menuLines = sv.get("menuLines") instanceof List<?> l ? l : List.of();
        if (menu != null || positive(bill.getMenuCost()) || !menuLines.isEmpty()) {
            String combo = menu != null && menu.get("comboName") != null ? String.valueOf(menu.get("comboName")) : null;
            rows.append(line("Thực đơn &amp; món ăn", esc(combo != null ? "Combo " + combo : "Món gọi riêng"), bill.getMenuCost()));
            // Gia combo = tien thuc don - mon goi them - phu thu doi mon (giong hoa don tren web)
            BigDecimal outside = BigDecimal.ZERO;
            boolean hasCombo = false;
            for (Object o : menuLines) {
                if (!(o instanceof Map<?, ?> ml)) continue;
                if (Boolean.TRUE.equals(ml.get("inCombo"))) hasCombo = true;
                if (ml.get("lineTotal") instanceof BigDecimal x) outside = outside.add(x);
            }
            if (hasCombo && bill.getMenuCost() != null) {
                rows.append(sub("<strong>Giá combo</strong>", vnd(bill.getMenuCost().subtract(outside).max(BigDecimal.ZERO))));
            }
            for (Object o : menuLines) {
                if (!(o instanceof Map<?, ?> ml)) continue;
                BigDecimal lt = ml.get("lineTotal") instanceof BigDecimal x ? x : BigDecimal.ZERO;
                String name = ml.get("quantity") + " × " + esc(String.valueOf(ml.get("itemName")));
                if (ml.get("swappedFrom") != null) name += " <span style=\"color:" + MUTED + ";\">(đổi từ " + esc(String.valueOf(ml.get("swappedFrom"))) + ")</span>";
                String amount;
                if (Boolean.TRUE.equals(ml.get("inCombo"))) amount = lt.signum() > 0 ? "+" + vnd(lt) + " phụ thu" : "trong combo";
                else amount = lt.signum() > 0 ? vnd(lt) : "tính chung combo";
                rows.append(sub(name, amount));
            }
        }
        // Kich ban / nhiep anh
        Map<String, Object> sp = (Map<String, Object>) sv.get("surprise");
        if (sp != null || positive(bill.getPhotographyCost())) {
            String d = "";
            if (sp != null) {
                String photo = sp.get("photoServiceType") != null ? com.romanticdining.util.CodeLabels.of(String.valueOf(sp.get("photoServiceType"))) : null;
                d = esc(join(" · ", str(sp.get("scriptTitle"), ""), str(photo, "")).replaceFirst("^ · ", ""));
                if (d.isBlank()) d = "Kịch bản bất ngờ";
            }
            rows.append(line("Kịch bản &amp; nhiếp ảnh", d, bill.getPhotographyCost()));
        }
        if (rows.length() == 0) rows.append(line("Đặt bàn", "Bàn " + esc(b.getTableNumber()) + " · " + esc(when), BigDecimal.ZERO));

        // Tong ket
        BigDecimal paid = BigDecimal.ZERO;
        List<BookingPayment> payments = sv.get("payments") instanceof List<?> pl ? (List<BookingPayment>) pl : List.of();
        for (BookingPayment p : payments) {
            if ("PAID".equalsIgnoreCase(p.getPaymentStatus()) && p.getAmount() != null) paid = paid.add(p.getAmount());
        }
        if (payments.isEmpty() && b.getTotalPaid() != null) paid = b.getTotalPaid();
        BigDecimal remaining = bill.getTotalAmount() != null ? bill.getTotalAmount().subtract(paid).max(BigDecimal.ZERO) : BigDecimal.ZERO;
        String coupon = sv.get("couponCode") != null ? String.valueOf(sv.get("couponCode")) : null;

        StringBuilder tot = new StringBuilder();
        tot.append(total("Tạm tính", vnd(bill.getSubtotalBeforeDiscount()), false, null));
        if (positive(bill.getDiscountAmount())) {
            tot.append(total("Giảm giá" + (coupon != null ? " (mã " + esc(coupon) + ")" : ""), "-" + vnd(bill.getDiscountAmount()), false, GREEN));
        }
        tot.append("<tr><td colspan=\"2\" style=\"padding:4px 0;\"><div style=\"border-top:1px dashed " + LINE + ";height:1px;line-height:1px;font-size:0;\">&nbsp;</div></td></tr>");
        tot.append(total("Tổng thanh toán", vnd(bill.getTotalAmount()), true, WINE));
        if (positive(bill.getDepositAmount())) tot.append(total("Tiền cọc quy định", vnd(bill.getDepositAmount()), false, null));
        tot.append(total("Đã thanh toán", vnd(paid), false, GREEN));
        tot.append(total("Còn lại cần thanh toán", vnd(remaining), true, remaining.signum() > 0 ? "#9A5B00" : GREEN));

        StringBuilder sb = new StringBuilder();
        sb.append(sectionTitle("Chi tiết hóa đơn"));
        sb.append("<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" style=\"border:1px solid ").append(LINE)
          .append(";border-radius:12px;border-collapse:separate;\">")
          .append("<tr><td style=\"padding:10px 16px;background:").append(WINE).append(";border-radius:11px 0 0 0;font-family:").append(SANS)
          .append(";font-size:12px;font-weight:bold;letter-spacing:1px;color:#FFFFFF;\">HẠNG MỤC</td>")
          .append("<td align=\"right\" style=\"padding:10px 16px;background:").append(WINE).append(";border-radius:0 11px 0 0;font-family:").append(SANS)
          .append(";font-size:12px;font-weight:bold;letter-spacing:1px;color:#FFFFFF;\">THÀNH TIỀN</td></tr>")
          .append(rows)
          .append("<tr><td colspan=\"2\" style=\"padding:12px 16px 14px 16px;background:").append(CREAM).append(";border-radius:0 0 11px 11px;\">")
          .append("<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\">").append(tot).append("</table>")
          .append("</td></tr></table>");

        // Lich su thanh toan
        if (!payments.isEmpty()) {
            sb.append(sectionTitle("Lịch sử thanh toán"));
            sb.append("<table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" style=\"border:1px solid ").append(LINE)
              .append(";border-radius:12px;\">");
            for (int i = 0; i < payments.size(); i++) {
                BookingPayment p = payments.get(i);
                String border = i < payments.size() - 1 ? "border-bottom:1px solid " + LINE + ";" : "";
                String status = switch (String.valueOf(p.getPaymentStatus()).toUpperCase()) {
                    case "PAID" -> "<span style=\"color:" + GREEN + ";\">Đã thanh toán</span>";
                    case "PENDING" -> "<span style=\"color:#9A5B00;\">Đang chờ</span>";
                    case "REFUNDED" -> "<span style=\"color:" + MUTED + ";\">Đã hoàn tiền</span>";
                    default -> "<span style=\"color:" + MUTED + ";\">Không thành công</span>";
                };
                sb.append("<tr><td style=\"padding:10px 16px;").append(border).append("font-family:").append(SANS).append(";font-size:13px;color:").append(INK).append(";\">")
                  .append("<strong>").append(esc(p.getPaymentTypeLabel())).append("</strong> · ").append(esc(p.getPaymentMethodLabel()))
                  .append("<br><span style=\"font-size:12px;color:").append(MUTED).append(";\">")
                  .append(p.getPaidAtLabel() != null && !p.getPaidAtLabel().isBlank() ? esc(p.getPaidAtLabel()) + " · " : "").append(status).append("</span></td>")
                  .append("<td align=\"right\" style=\"padding:10px 16px;").append(border).append("font-family:").append(SANS)
                  .append(";font-size:14px;font-weight:bold;color:").append(INK).append(";white-space:nowrap;vertical-align:top;\">")
                  .append(vnd(p.getAmount())).append("</td></tr>");
            }
            sb.append("</table>");
        }
        return sb.toString();
    }

    private static String line(String labelHtml, String descHtml, BigDecimal amount) {
        return "<tr><td style=\"padding:12px 16px 4px 16px;border-top:1px solid " + LINE + ";font-family:" + SANS + ";font-size:14px;color:" + INK + ";\">"
                + "<strong>" + labelHtml + "</strong>"
                + (descHtml != null && !descHtml.isBlank() ? "<br><span style=\"font-size:13px;color:" + MUTED + ";\">" + descHtml + "</span>" : "")
                + "</td><td align=\"right\" style=\"padding:12px 16px 4px 16px;border-top:1px solid " + LINE + ";font-family:" + SANS
                + ";font-size:14px;font-weight:bold;color:" + INK + ";white-space:nowrap;vertical-align:top;\">" + vnd(amount) + "</td></tr>";
    }

    private static String sub(String nameHtml, String amount) {
        return "<tr><td style=\"padding:2px 16px 2px 30px;font-family:" + SANS + ";font-size:12px;color:" + MUTED + ";\">• " + nameHtml + "</td>"
                + "<td align=\"right\" style=\"padding:2px 16px;font-family:" + SANS + ";font-size:12px;color:" + MUTED + ";white-space:nowrap;\">"
                + esc(amount) + "</td></tr>";
    }

    private static String total(String labelHtml, String value, boolean strong, String color) {
        String c = color != null ? color : INK;
        String size = strong ? "16px" : "14px";
        return "<tr><td style=\"padding:4px 0;font-family:" + SANS + ";font-size:" + size + ";color:" + (strong ? INK : MUTED) + ";"
                + (strong ? "font-weight:bold;" : "") + "\">" + labelHtml + "</td>"
                + "<td align=\"right\" style=\"padding:4px 0;font-family:" + SANS + ";font-size:" + size + ";font-weight:bold;color:" + c
                + ";white-space:nowrap;\">" + esc(value) + "</td></tr>";
    }

    private static String str(Object v, String fallback) {
        return v == null || String.valueOf(v).isBlank() ? fallback : String.valueOf(v);
    }

    private static String join(String sep, String... parts) {
        StringBuilder sb = new StringBuilder();
        for (String p : parts) if (p != null && !p.isBlank()) sb.append(sep).append(p);
        return sb.toString();
    }
}
