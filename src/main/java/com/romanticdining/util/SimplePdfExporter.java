package com.romanticdining.util;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.text.Normalizer;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.zip.Deflater;

/**
 * ==============================================================================
 * [VŨ - R212 & R278] Bộ xuất file PDF nhị phân (.pdf) thuần Java 17 (không cần thư viện ngoài)
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Cách hoạt động:
 *   - Tự sinh cấu trúc chuẩn PDF 1.4 khổ A4 ngang (842x595pt), gồm Banner tiêu đề, khối KPI tóm tắt,
 *     bảng dữ liệu tự phân trang nhiều trang, đánh số trang và bảng xref byte-offset chuẩn.
 *   - Dùng chung cho R212 (Xuất bảng giá Thực đơn & Combo) và R278 (Xuất báo cáo thống kê BI).
 *   - Chữ tiếng Việt CÓ DẤU: nhúng font TrueType Unicode (mặc định DroidSans trong resources/fonts,
 *     đổi bằng app.pdf.font / app.pdf.fontBold) dạng Type0 / Identity-H. Không nạp được font thì
 *     quay về Helvetica và bỏ dấu như trước để vẫn xuất được file.
 * ==============================================================================
 */
public final class SimplePdfExporter {

    private static final float PAGE_WIDTH = 842f;
    private static final float PAGE_HEIGHT = 595f;
    private static final float MARGIN = 36f;

    public record Section(String heading, List<String> headers, float[] colWidths, List<List<String>> rows) {}

    private SimplePdfExporter() {}

    public static void writeReport(OutputStream out,
                                   String title,
                                   String subtitle,
                                   List<String> summaryLines,
                                   List<Section> sections) throws IOException {
        TtfFont regular = FontCache.regular();
        TtfFont bold = FontCache.bold();
        Doc doc = (regular != null && bold != null) ? new Doc(new FontUse(regular), new FontUse(bold)) : new Doc(null, null);
        List<String> pageStreams = buildPageStreams(doc, title, subtitle, summaryLines, sections);
        writePdfDocument(out, doc, pageStreams);
    }

    private static List<String> buildPageStreams(Doc d,
                                                 String title,
                                                 String subtitle,
                                                 List<String> summaryLines,
                                                 List<Section> sections) {
        List<String> pages = new ArrayList<>();
        StringBuilder cur = new StringBuilder();
        float y = startFirstPage(d, cur, title, subtitle, summaryLines);

        for (Section sec : sections) {
            if (y < MARGIN + 80f) {
                pages.add(cur.toString());
                cur = new StringBuilder();
                y = startContinuationPage(d, cur, title);
            }

            // Section Heading
            cur.append("0.48 0.12 0.23 rg\n");
            cur.append("BT /F2 12 Tf ").append(fmt(MARGIN)).append(" ").append(fmt(y)).append(" Td ")
                    .append(d.str(sec.heading(), true)).append(" Tj ET\n");
            y -= 16f;

            // Table Header
            y = drawTableHeader(d, cur, sec.headers(), sec.colWidths(), y);

            if (sec.rows() == null || sec.rows().isEmpty()) {
                cur.append("0.45 0.45 0.45 rg\n");
                cur.append("BT /F1 9 Tf ").append(fmt(MARGIN + 6f)).append(" ").append(fmt(y - 12f))
                        .append(" Td ").append(d.str("Không có dữ liệu trong phạm vi lọc.", false)).append(" Tj ET\n");
                y -= 24f;
                continue;
            }

            int rowNum = 0;
            for (List<String> row : sec.rows()) {
                if (y < MARGIN + 34f) {
                    pages.add(cur.toString());
                    cur = new StringBuilder();
                    y = startContinuationPage(d, cur, title);
                    cur.append("0.48 0.12 0.23 rg\n");
                    cur.append("BT /F2 11 Tf ").append(fmt(MARGIN)).append(" ").append(fmt(y)).append(" Td ")
                            .append(d.str(sec.heading() + " (tiếp)", true))
                            .append(" Tj ET\n");
                    y -= 15f;
                    y = drawTableHeader(d, cur, sec.headers(), sec.colWidths(), y);
                }

                float rowH = 18f;
                if (rowNum % 2 == 1) {
                    cur.append("0.97 0.96 0.96 rg\n");
                    cur.append(fmt(MARGIN)).append(" ").append(fmt(y - rowH)).append(" ")
                            .append(fmt(PAGE_WIDTH - 2 * MARGIN)).append(" ").append(fmt(rowH)).append(" re f\n");
                }
                cur.append("0.88 0.85 0.86 RG 0.4 w\n");
                cur.append(fmt(MARGIN)).append(" ").append(fmt(y - rowH)).append(" m ")
                        .append(fmt(PAGE_WIDTH - MARGIN)).append(" ").append(fmt(y - rowH)).append(" l S\n");

                cur.append("0.15 0.13 0.14 rg\n");
                float x = MARGIN + 4f;
                for (int c = 0; c < sec.colWidths().length; c++) {
                    String val = (c < row.size() && row.get(c) != null) ? row.get(c) : "";
                    String clipped = d.clip(val, false, 8.5f, sec.colWidths()[c] - 8f);
                    cur.append("BT /F1 8.5 Tf ").append(fmt(x)).append(" ").append(fmt(y - 12.5f))
                            .append(" Td ").append(d.str(clipped, false)).append(" Tj ET\n");
                    x += sec.colWidths()[c];
                }
                y -= rowH;
                rowNum++;
            }
            y -= 16f;
        }

        pages.add(cur.toString());

        // Stamp page numbers on each page
        int totalPages = pages.size();
        String ts = LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm"));
        for (int i = 0; i < totalPages; i++) {
            String footer = "\n0.45 0.45 0.45 rg\n"
                    + "BT /F1 8 Tf " + fmt(MARGIN) + " 18 Td "
                    + d.str("L'Amour Dining - Xuất lúc: " + ts, false) + " Tj ET\n"
                    + "BT /F1 8 Tf " + fmt(PAGE_WIDTH - MARGIN - 75f) + " 18 Td "
                    + d.str("Trang " + (i + 1) + " / " + totalPages, false) + " Tj ET\n";
            pages.set(i, pages.get(i) + footer);
        }
        return pages;
    }

    private static float startFirstPage(Doc d, StringBuilder sb, String title, String subtitle, List<String> summaryLines) {
        // Burgundy header banner
        sb.append("0.48 0.12 0.23 rg\n");
        sb.append(fmt(MARGIN)).append(" ").append(fmt(PAGE_HEIGHT - 86f)).append(" ")
                .append(fmt(PAGE_WIDTH - 2 * MARGIN)).append(" 52 re f\n");

        sb.append("1 1 1 rg\n");
        sb.append("BT /F2 15 Tf ").append(fmt(MARGIN + 14f)).append(" ").append(fmt(PAGE_HEIGHT - 56f))
                .append(" Td ").append(d.str(title, true)).append(" Tj ET\n");
        sb.append("0.96 0.88 0.78 rg\n");
        sb.append("BT /F1 9.5 Tf ").append(fmt(MARGIN + 14f)).append(" ").append(fmt(PAGE_HEIGHT - 74f))
                .append(" Td ").append(d.str(subtitle != null ? subtitle : "", false)).append(" Tj ET\n");

        float y = PAGE_HEIGHT - 104f;
        if (summaryLines != null && !summaryLines.isEmpty()) {
            float boxH = summaryLines.size() * 14f + 12f;
            sb.append("0.98 0.96 0.93 rg\n");
            sb.append(fmt(MARGIN)).append(" ").append(fmt(y - boxH + 10f)).append(" ")
                    .append(fmt(PAGE_WIDTH - 2 * MARGIN)).append(" ").append(fmt(boxH)).append(" re f\n");
            sb.append("0.20 0.16 0.18 rg\n");
            for (String line : summaryLines) {
                sb.append("BT /F2 9 Tf ").append(fmt(MARGIN + 10f)).append(" ").append(fmt(y - 4f))
                        .append(" Td ").append(d.str(line, true)).append(" Tj ET\n");
                y -= 14f;
            }
            y -= 16f;
        }
        return y;
    }

    private static float startContinuationPage(Doc d, StringBuilder sb, String title) {
        sb.append("0.48 0.12 0.23 rg\n");
        sb.append("BT /F2 11 Tf ").append(fmt(MARGIN)).append(" ").append(fmt(PAGE_HEIGHT - 36f))
                .append(" Td ").append(d.str(title, true)).append(" Tj ET\n");
        sb.append("0.78 0.64 0.42 RG 1 w\n");
        sb.append(fmt(MARGIN)).append(" ").append(fmt(PAGE_HEIGHT - 44f)).append(" m ")
                .append(fmt(PAGE_WIDTH - MARGIN)).append(" ").append(fmt(PAGE_HEIGHT - 44f)).append(" l S\n");
        return PAGE_HEIGHT - 62f;
    }

    private static float drawTableHeader(Doc d, StringBuilder sb, List<String> headers, float[] colWidths, float y) {
        float h = 20f;
        sb.append("0.22 0.14 0.18 rg\n");
        sb.append(fmt(MARGIN)).append(" ").append(fmt(y - h)).append(" ")
                .append(fmt(PAGE_WIDTH - 2 * MARGIN)).append(" ").append(fmt(h)).append(" re f\n");
        sb.append("1 1 1 rg\n");
        float x = MARGIN + 4f;
        for (int i = 0; i < headers.size() && i < colWidths.length; i++) {
            String clipped = d.clip(headers.get(i), true, 8.5f, colWidths[i] - 8f);
            sb.append("BT /F2 8.5 Tf ").append(fmt(x)).append(" ").append(fmt(y - 13.5f))
                    .append(" Td ").append(d.str(clipped, true)).append(" Tj ET\n");
            x += colWidths[i];
        }
        return y - h;
    }

    private static void writePdfDocument(OutputStream out, Doc d, List<String> pageStreams) throws IOException {
        // Object layout:
        // 1: Catalog, 2: Pages, 3: Font F1 (thuong), 4: Font F2 (dam)
        // For each page i (0..N-1): pageObj = 5 + i*2, contentObj = 6 + i*2
        // Font nhung (neu co): moi font 4 object (CIDFont, FontDescriptor, FontFile2, ToUnicode) dat sau cac trang
        int n = pageStreams.size();
        int fontBase = 5 + n * 2;

        ByteArrayOutputStream buf = new ByteArrayOutputStream();
        List<Integer> offsets = new ArrayList<>();
        offsets.add(0); // object 0 placeholder

        writeRaw(buf, "%PDF-1.4\n%âãÏÓ\n");

        // 1. Catalog
        offsets.add(buf.size());
        writeRaw(buf, "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");

        // 2. Pages
        StringBuilder kids = new StringBuilder();
        for (int i = 0; i < n; i++) {
            if (i > 0) kids.append(" ");
            kids.append(5 + i * 2).append(" 0 R");
        }
        offsets.add(buf.size());
        writeRaw(buf, "2 0 obj\n<< /Type /Pages /Kids [" + kids + "] /Count " + n + " >>\nendobj\n");

        // 3 & 4. Fonts
        offsets.add(buf.size());
        writeRaw(buf, d.embedded()
                ? "3 0 obj\n" + d.regular.type0Dict(fontBase) + "\nendobj\n"
                : "3 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>\nendobj\n");
        offsets.add(buf.size());
        writeRaw(buf, d.embedded()
                ? "4 0 obj\n" + d.bold.type0Dict(fontBase + 4) + "\nendobj\n"
                : "4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>\nendobj\n");

        for (int i = 0; i < n; i++) {
            int pageObj = 5 + i * 2;
            int contentObj = 6 + i * 2;
            byte[] streamBytes = pageStreams.get(i).getBytes(StandardCharsets.ISO_8859_1);

            offsets.add(buf.size());
            writeRaw(buf, pageObj + " 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 "
                    + fmt(PAGE_WIDTH) + " " + fmt(PAGE_HEIGHT)
                    + "] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents "
                    + contentObj + " 0 R >>\nendobj\n");

            offsets.add(buf.size());
            writeRaw(buf, contentObj + " 0 obj\n<< /Length " + streamBytes.length + " >>\nstream\n");
            buf.write(streamBytes);
            writeRaw(buf, "\nendstream\nendobj\n");
        }

        if (d.embedded()) {
            d.regular.writeObjects(buf, offsets, fontBase);
            d.bold.writeObjects(buf, offsets, fontBase + 4);
        }

        int xrefOffset = buf.size();
        writeRaw(buf, "xref\n0 " + offsets.size() + "\n");
        writeRaw(buf, "0000000000 65535 f \n");
        for (int i = 1; i < offsets.size(); i++) {
            writeRaw(buf, String.format("%010d 00000 n \n", offsets.get(i)));
        }
        writeRaw(buf, "trailer\n<< /Size " + offsets.size() + " /Root 1 0 R >>\nstartxref\n"
                + xrefOffset + "\n%%EOF\n");

        out.write(buf.toByteArray());
        out.flush();
    }

    private static void writeRaw(ByteArrayOutputStream buf, String s) throws IOException {
        buf.write(s.getBytes(StandardCharsets.ISO_8859_1));
    }

    public static String toAsciiVietnamese(String input) {
        if (input == null) return "";
        String replaced = input.replace('đ', 'd').replace('Đ', 'D')
                .replace('–', '-').replace('—', '-').replace('·', '|')
                .replace('•', '-').replace('★', '*');
        String normalized = Normalizer.normalize(replaced, Normalizer.Form.NFD);
        String stripped = normalized.replaceAll("\\p{M}+", "");
        StringBuilder sb = new StringBuilder(stripped.length());
        for (int i = 0; i < stripped.length(); i++) {
            char ch = stripped.charAt(i);
            if (ch >= 32 && ch <= 126) sb.append(ch);
            else if (ch == '\t' || ch == '\n' || ch == '\r') sb.append(' ');
        }
        return sb.toString().trim();
    }

    private static String escRaw(String s) {
        return s.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)");
    }

    private static String fmt(float v) {
        return String.format(java.util.Locale.US, "%.2f", v);
    }

    /** Chuan hoa chu truoc khi ve: NFC (dau dung san), xuong dong / tab thanh khoang trang. */
    private static String clean(String s) {
        if (s == null) return "";
        return Normalizer.normalize(s, Normalizer.Form.NFC).replaceAll("[\\t\\r\\n]+", " ").trim();
    }

    // ===================================================================================
    // Font dung cho 1 tai lieu: font nhung (Unicode) hoac Helvetica + bo dau (du phong)
    // ===================================================================================

    private static final class Doc {
        final FontUse regular;
        final FontUse bold;

        Doc(FontUse regular, FontUse bold) {
            this.regular = regular;
            this.bold = bold;
        }

        boolean embedded() { return regular != null; }

        /** Toan hang chuoi cho toan tu Tj: <hex glyph> (font nhung) hoac (ascii) (du phong). */
        String str(String s, boolean isBold) {
            if (!embedded()) return "(" + escRaw(toAsciiVietnamese(s)) + ")";
            return (isBold ? bold : regular).encode(clean(s));
        }

        /** Cat chu cho vua o (do do rong that cua font), them "..." khi bi cat. */
        String clip(String s, boolean isBold, float size, float maxWidth) {
            if (!embedded()) {
                String a = toAsciiVietnamese(s);
                int maxLen = Math.max(6, (int) (maxWidth / (isBold ? 4.8f : 4.7f)));
                if (a.length() <= maxLen) return a;
                return maxLen > 3 ? a.substring(0, maxLen - 3) + "..." : a.substring(0, maxLen);
            }
            FontUse f = isBold ? bold : regular;
            String t = clean(s);
            if (f.font.width(t, size) <= maxWidth) return t;
            int[] cps = t.codePoints().toArray();
            int len = cps.length;
            while (len > 0) {
                String cand = new String(cps, 0, len).stripTrailing() + "...";
                if (f.font.width(cand, size) <= maxWidth) return cand;
                len--;
            }
            return "";
        }
    }

    /** Font nhung trong 1 tai lieu: ghi lai cac glyph da dung de xuat bang do rong / ToUnicode. */
    private static final class FontUse {
        final TtfFont font;
        final TreeMap<Integer, Integer> used = new TreeMap<>(); // gid -> code point

        FontUse(TtfFont font) { this.font = font; }

        String encode(String s) {
            StringBuilder hex = new StringBuilder("<");
            s.codePoints().forEach(cp -> {
                int gid = font.glyph(cp);
                used.putIfAbsent(gid, cp);
                hex.append(String.format("%04X", gid));
            });
            return hex.append('>').toString();
        }

        String type0Dict(int base) {
            return "<< /Type /Font /Subtype /Type0 /BaseFont /" + font.name + " /Encoding /Identity-H"
                    + " /DescendantFonts [" + base + " 0 R] /ToUnicode " + (base + 3) + " 0 R >>";
        }

        void writeObjects(ByteArrayOutputStream buf, List<Integer> offsets, int base) throws IOException {
            // CIDFont + bang do rong cac glyph da dung
            StringBuilder w = new StringBuilder();
            for (Map.Entry<Integer, Integer> e : used.entrySet()) {
                w.append(e.getKey()).append(" [").append(font.advance1000(e.getKey())).append("] ");
            }
            offsets.add(buf.size());
            writeRaw(buf, base + " 0 obj\n<< /Type /Font /Subtype /CIDFontType2 /BaseFont /" + font.name
                    + " /CIDSystemInfo << /Registry (Adobe) /Ordering (Identity) /Supplement 0 >>"
                    + " /FontDescriptor " + (base + 1) + " 0 R /CIDToGIDMap /Identity /DW 1000 /W [" + w + "] >>\nendobj\n");

            offsets.add(buf.size());
            writeRaw(buf, (base + 1) + " 0 obj\n<< /Type /FontDescriptor /FontName /" + font.name
                    + " /Flags 32 /FontBBox [" + font.s(font.xMin) + " " + font.s(font.yMin) + " " + font.s(font.xMax) + " " + font.s(font.yMax) + "]"
                    + " /ItalicAngle 0 /Ascent " + font.s(font.ascent) + " /Descent " + font.s(font.descent)
                    + " /CapHeight " + font.s(font.ascent) + " /StemV 80 /FontFile2 " + (base + 2) + " 0 R >>\nendobj\n");

            byte[] packed = deflate(font.data);
            offsets.add(buf.size());
            writeRaw(buf, (base + 2) + " 0 obj\n<< /Length " + packed.length + " /Length1 " + font.data.length
                    + " /Filter /FlateDecode >>\nstream\n");
            buf.write(packed);
            writeRaw(buf, "\nendstream\nendobj\n");

            // ToUnicode: de copy / tim kiem chu trong PDF ra dung tieng Viet
            StringBuilder cm = new StringBuilder();
            cm.append("/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n")
                    .append("/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n")
                    .append("/CMapName /Adobe-Identity-UCS def\n/CMapType 2 def\n")
                    .append("1 begincodespacerange\n<0000> <FFFF>\nendcodespacerange\n");
            List<Map.Entry<Integer, Integer>> entries = new ArrayList<>(used.entrySet());
            for (int i = 0; i < entries.size(); i += 100) {
                List<Map.Entry<Integer, Integer>> chunk = entries.subList(i, Math.min(entries.size(), i + 100));
                cm.append(chunk.size()).append(" beginbfchar\n");
                for (Map.Entry<Integer, Integer> e : chunk) {
                    StringBuilder u = new StringBuilder();
                    for (char ch : Character.toChars(e.getValue())) u.append(String.format("%04X", (int) ch));
                    cm.append(String.format("<%04X> <", e.getKey())).append(u).append(">\n");
                }
                cm.append("endbfchar\n");
            }
            cm.append("endcmap\nCMapName currentdict /CMap defineresource pop\nend\nend\n");
            byte[] cmBytes = cm.toString().getBytes(StandardCharsets.ISO_8859_1);
            offsets.add(buf.size());
            writeRaw(buf, (base + 3) + " 0 obj\n<< /Length " + cmBytes.length + " >>\nstream\n");
            buf.write(cmBytes);
            writeRaw(buf, "\nendstream\nendobj\n");
        }

        private static byte[] deflate(byte[] in) {
            Deflater def = new Deflater(Deflater.BEST_COMPRESSION);
            def.setInput(in);
            def.finish();
            ByteArrayOutputStream out = new ByteArrayOutputStream(in.length / 2);
            byte[] chunk = new byte[16384];
            while (!def.finished()) {
                int k = def.deflate(chunk);
                out.write(chunk, 0, k);
            }
            def.end();
            return out.toByteArray();
        }
    }

    /** Nap font 1 lan cho ca ung dung: app.pdf.font(Bold) neu co, khong thi font kem theo trong resources/fonts. */
    private static final class FontCache {
        private static volatile boolean loaded;
        private static TtfFont regular;
        private static TtfFont bold;

        static TtfFont regular() { load(); return regular; }
        static TtfFont bold() { load(); return bold; }

        private static synchronized void load() {
            if (loaded) return;
            loaded = true;
            regular = read(com.romanticdining.config.AppConfig.get("app.pdf.font", "APP_PDF_FONT", ""), "/fonts/DroidSans.ttf");
            bold = read(com.romanticdining.config.AppConfig.get("app.pdf.fontBold", "APP_PDF_FONT_BOLD", ""), "/fonts/DroidSans-Bold.ttf");
            if (bold == null) bold = regular;
        }

        private static TtfFont read(String customPath, String resource) {
            try {
                byte[] data = null;
                if (customPath != null && !customPath.isBlank() && Files.isRegularFile(Path.of(customPath.trim()))) {
                    data = Files.readAllBytes(Path.of(customPath.trim()));
                }
                if (data == null) {
                    try (InputStream in = SimplePdfExporter.class.getResourceAsStream(resource)) {
                        if (in != null) data = in.readAllBytes();
                    }
                }
                return data != null ? TtfFont.parse(data) : null;
            } catch (Exception ex) {
                org.slf4j.LoggerFactory.getLogger(SimplePdfExporter.class)
                        .warn("Khong nap duoc font PDF {} ({}), PDF se xuat chu khong dau.", resource, ex.getMessage());
                return null;
            }
        }
    }

    /** Doc toi thieu 1 file TrueType: bang ma ky tu -> glyph (cmap), do rong (hmtx) va so do (head/hhea). */
    private static final class TtfFont {
        final byte[] data;
        final String name;
        final int unitsPerEm;
        final int xMin, yMin, xMax, yMax, ascent, descent;
        final int[] advances;
        final Map<Integer, Integer> cmap = new HashMap<>();

        private TtfFont(byte[] data) {
            this.data = data;
            ByteBuffer b = ByteBuffer.wrap(data);
            int numTables = b.getShort(4) & 0xFFFF;
            Map<String, Integer> tables = new HashMap<>();
            for (int i = 0; i < numTables; i++) {
                int rec = 12 + i * 16;
                String tag = new String(data, rec, 4, StandardCharsets.ISO_8859_1);
                tables.put(tag, b.getInt(rec + 8));
            }
            int head = req(tables, "head"), hhea = req(tables, "hhea"), hmtx = req(tables, "hmtx"),
                    maxp = req(tables, "maxp"), cmapOff = req(tables, "cmap");
            unitsPerEm = b.getShort(head + 18) & 0xFFFF;
            xMin = b.getShort(head + 36);
            yMin = b.getShort(head + 38);
            xMax = b.getShort(head + 40);
            yMax = b.getShort(head + 42);
            ascent = b.getShort(hhea + 4);
            descent = b.getShort(hhea + 6);
            int numHMetrics = b.getShort(hhea + 34) & 0xFFFF;
            int numGlyphs = b.getShort(maxp + 4) & 0xFFFF;
            advances = new int[numGlyphs];
            int last = 0;
            for (int g = 0; g < numGlyphs; g++) {
                if (g < numHMetrics) last = b.getShort(hmtx + g * 4) & 0xFFFF;
                advances[g] = last;
            }
            readCmap(b, cmapOff);
            name = readName(b, tables.get("name"));
        }

        static TtfFont parse(byte[] data) {
            TtfFont f = new TtfFont(data);
            if (f.cmap.isEmpty() || f.unitsPerEm <= 0) throw new IllegalArgumentException("font khong co bang ma Unicode");
            return f;
        }

        private static int req(Map<String, Integer> t, String tag) {
            Integer off = t.get(tag);
            if (off == null) throw new IllegalArgumentException("thieu bang " + tag);
            return off;
        }

        private void readCmap(ByteBuffer b, int base) {
            int n = b.getShort(base + 2) & 0xFFFF;
            int best = -1, bestRank = 0;
            for (int i = 0; i < n; i++) {
                int rec = base + 4 + i * 8;
                int pid = b.getShort(rec) & 0xFFFF, eid = b.getShort(rec + 2) & 0xFFFF;
                int sub = base + b.getInt(rec + 4);
                int fmt = b.getShort(sub) & 0xFFFF;
                int rank = (pid == 3 && eid == 10 && fmt == 12) ? 4 : (pid == 0 && fmt == 12) ? 3
                        : (pid == 3 && eid == 1 && fmt == 4) ? 2 : (pid == 0 && fmt == 4) ? 1 : 0;
                if (rank > bestRank) { bestRank = rank; best = sub; }
            }
            if (best < 0) return;
            int fmt = b.getShort(best) & 0xFFFF;
            if (fmt == 12) {
                long groups = b.getInt(best + 12) & 0xFFFFFFFFL;
                for (int g = 0; g < groups; g++) {
                    int p = best + 16 + g * 12;
                    int start = b.getInt(p), end = b.getInt(p + 4), gid = b.getInt(p + 8);
                    for (int c = start; c <= end && c <= 0x10FFFF; c++) cmap.put(c, gid + (c - start));
                }
            } else {
                int segX2 = b.getShort(best + 6) & 0xFFFF;
                int seg = segX2 / 2;
                int ends = best + 14, starts = ends + segX2 + 2, deltas = starts + segX2, ranges = deltas + segX2;
                for (int s = 0; s < seg; s++) {
                    int end = b.getShort(ends + s * 2) & 0xFFFF;
                    int start = b.getShort(starts + s * 2) & 0xFFFF;
                    int delta = b.getShort(deltas + s * 2);
                    int ro = b.getShort(ranges + s * 2) & 0xFFFF;
                    for (int c = start; c <= end && c != 0xFFFF; c++) {
                        int gid;
                        if (ro == 0) {
                            gid = (c + delta) & 0xFFFF;
                        } else {
                            int p = ranges + s * 2 + ro + (c - start) * 2;
                            gid = b.getShort(p) & 0xFFFF;
                            if (gid != 0) gid = (gid + delta) & 0xFFFF;
                        }
                        if (gid != 0) cmap.put(c, gid);
                    }
                }
            }
        }

        private static String readName(ByteBuffer b, Integer base) {
            String fallback = "EmbeddedFont";
            if (base == null) return fallback;
            int count = b.getShort(base + 2) & 0xFFFF;
            int strings = base + (b.getShort(base + 4) & 0xFFFF);
            for (int i = 0; i < count; i++) {
                int rec = base + 6 + i * 12;
                int pid = b.getShort(rec) & 0xFFFF, nameId = b.getShort(rec + 6) & 0xFFFF;
                if (nameId != 6) continue; // PostScript name
                int len = b.getShort(rec + 8) & 0xFFFF, off = b.getShort(rec + 10) & 0xFFFF;
                byte[] raw = new byte[len];
                b.get(strings + off, raw);
                String v = (pid == 3 || pid == 0) ? new String(raw, StandardCharsets.UTF_16BE) : new String(raw, StandardCharsets.ISO_8859_1);
                v = v.replaceAll("[^A-Za-z0-9+\\-]", "");
                if (!v.isEmpty()) return v;
            }
            return fallback;
        }

        /** Glyph cho 1 ky tu; ky tu font khong co -> chu goc bo dau, cuoi cung la '?'. */
        int glyph(int cp) {
            Integer g = cmap.get(cp);
            if (g != null) return g;
            String base = toAsciiVietnamese(new String(Character.toChars(cp)));
            if (!base.isEmpty() && cmap.containsKey((int) base.charAt(0))) return cmap.get((int) base.charAt(0));
            return cmap.getOrDefault((int) '?', 0);
        }

        int advance1000(int gid) {
            int adv = gid >= 0 && gid < advances.length ? advances[gid] : 0;
            return Math.round(adv * 1000f / unitsPerEm);
        }

        float width(String s, float size) {
            float units = 0;
            for (int cp : s.codePoints().toArray()) units += advance1000(glyph(cp));
            return units * size / 1000f;
        }

        String s(int fontUnits) { return String.valueOf(Math.round(fontUnits * 1000f / unitsPerEm)); }
    }
}
