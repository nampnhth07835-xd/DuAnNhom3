package com.romanticdining.util;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.text.Normalizer;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

/**
 * ==============================================================================
 * [VŨ - R212 & R278] Bộ xuất file PDF nhị phân (.pdf) thuần Java 17 (không cần thư viện ngoài)
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Cách hoạt động:
 *   - Tự sinh cấu trúc chuẩn PDF 1.4 khổ A4 ngang (842x595pt), gồm Banner tiêu đề, khối KPI tóm tắt,
 *     bảng dữ liệu tự phân trang nhiều trang, đánh số trang và bảng xref byte-offset chuẩn.
 *   - Dùng chung cho R212 (Xuất bảng giá Thực đơn & Combo) và R278 (Xuất báo cáo thống kê BI).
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
        List<String> pageStreams = buildPageStreams(title, subtitle, summaryLines, sections);
        writePdfDocument(out, pageStreams);
    }

    private static List<String> buildPageStreams(String title,
                                                 String subtitle,
                                                 List<String> summaryLines,
                                                 List<Section> sections) {
        List<String> pages = new ArrayList<>();
        StringBuilder cur = new StringBuilder();
        float y = startFirstPage(cur, title, subtitle, summaryLines);

        for (Section sec : sections) {
            if (y < MARGIN + 80f) {
                pages.add(cur.toString());
                cur = new StringBuilder();
                y = startContinuationPage(cur, title);
            }

            // Section Heading
            cur.append("0.48 0.12 0.23 rg\n");
            cur.append("BT /F2 12 Tf ").append(fmt(MARGIN)).append(" ").append(fmt(y)).append(" Td (")
                    .append(esc(sec.heading())).append(") Tj ET\n");
            y -= 16f;

            // Table Header
            y = drawTableHeader(cur, sec.headers(), sec.colWidths(), y);

            if (sec.rows() == null || sec.rows().isEmpty()) {
                cur.append("0.45 0.45 0.45 rg\n");
                cur.append("BT /F1 9 Tf ").append(fmt(MARGIN + 6f)).append(" ").append(fmt(y - 12f))
                        .append(" Td (Khong co du lieu trong pham vi loc.) Tj ET\n");
                y -= 24f;
                continue;
            }

            int rowNum = 0;
            for (List<String> row : sec.rows()) {
                if (y < MARGIN + 34f) {
                    pages.add(cur.toString());
                    cur = new StringBuilder();
                    y = startContinuationPage(cur, title);
                    cur.append("0.48 0.12 0.23 rg\n");
                    cur.append("BT /F2 11 Tf ").append(fmt(MARGIN)).append(" ").append(fmt(y)).append(" Td (")
                            .append(esc(sec.heading() + " (tiep)"))
                            .append(") Tj ET\n");
                    y -= 15f;
                    y = drawTableHeader(cur, sec.headers(), sec.colWidths(), y);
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
                    int maxChars = Math.max(6, (int) ((sec.colWidths()[c] - 8f) / 4.7f));
                    String clipped = clip(toAsciiVietnamese(val), maxChars);
                    cur.append("BT /F1 8.5 Tf ").append(fmt(x)).append(" ").append(fmt(y - 12.5f))
                            .append(" Td (").append(escRaw(clipped)).append(") Tj ET\n");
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
                    + "BT /F1 8 Tf " + fmt(MARGIN) + " 18 Td ("
                    + escRaw("L'Amour Dining - Xuat luc: " + ts) + ") Tj ET\n"
                    + "BT /F1 8 Tf " + fmt(PAGE_WIDTH - MARGIN - 75f) + " 18 Td ("
                    + escRaw("Trang " + (i + 1) + " / " + totalPages) + ") Tj ET\n";
            pages.set(i, pages.get(i) + footer);
        }
        return pages;
    }

    private static float startFirstPage(StringBuilder sb, String title, String subtitle, List<String> summaryLines) {
        // Burgundy header banner
        sb.append("0.48 0.12 0.23 rg\n");
        sb.append(fmt(MARGIN)).append(" ").append(fmt(PAGE_HEIGHT - 86f)).append(" ")
                .append(fmt(PAGE_WIDTH - 2 * MARGIN)).append(" 52 re f\n");

        sb.append("1 1 1 rg\n");
        sb.append("BT /F2 15 Tf ").append(fmt(MARGIN + 14f)).append(" ").append(fmt(PAGE_HEIGHT - 56f))
                .append(" Td (").append(esc(title)).append(") Tj ET\n");
        sb.append("0.96 0.88 0.78 rg\n");
        sb.append("BT /F1 9.5 Tf ").append(fmt(MARGIN + 14f)).append(" ").append(fmt(PAGE_HEIGHT - 74f))
                .append(" Td (").append(esc(subtitle != null ? subtitle : "")).append(") Tj ET\n");

        float y = PAGE_HEIGHT - 104f;
        if (summaryLines != null && !summaryLines.isEmpty()) {
            float boxH = summaryLines.size() * 14f + 12f;
            sb.append("0.98 0.96 0.93 rg\n");
            sb.append(fmt(MARGIN)).append(" ").append(fmt(y - boxH + 10f)).append(" ")
                    .append(fmt(PAGE_WIDTH - 2 * MARGIN)).append(" ").append(fmt(boxH)).append(" re f\n");
            sb.append("0.20 0.16 0.18 rg\n");
            for (String line : summaryLines) {
                sb.append("BT /F2 9 Tf ").append(fmt(MARGIN + 10f)).append(" ").append(fmt(y - 4f))
                        .append(" Td (").append(esc(line)).append(") Tj ET\n");
                y -= 14f;
            }
            y -= 16f;
        }
        return y;
    }

    private static float startContinuationPage(StringBuilder sb, String title) {
        sb.append("0.48 0.12 0.23 rg\n");
        sb.append("BT /F2 11 Tf ").append(fmt(MARGIN)).append(" ").append(fmt(PAGE_HEIGHT - 36f))
                .append(" Td (").append(esc(title)).append(") Tj ET\n");
        sb.append("0.78 0.64 0.42 RG 1 w\n");
        sb.append(fmt(MARGIN)).append(" ").append(fmt(PAGE_HEIGHT - 44f)).append(" m ")
                .append(fmt(PAGE_WIDTH - MARGIN)).append(" ").append(fmt(PAGE_HEIGHT - 44f)).append(" l S\n");
        return PAGE_HEIGHT - 62f;
    }

    private static float drawTableHeader(StringBuilder sb, List<String> headers, float[] colWidths, float y) {
        float h = 20f;
        sb.append("0.22 0.14 0.18 rg\n");
        sb.append(fmt(MARGIN)).append(" ").append(fmt(y - h)).append(" ")
                .append(fmt(PAGE_WIDTH - 2 * MARGIN)).append(" ").append(fmt(h)).append(" re f\n");
        sb.append("1 1 1 rg\n");
        float x = MARGIN + 4f;
        for (int i = 0; i < headers.size() && i < colWidths.length; i++) {
            int maxChars = Math.max(6, (int) ((colWidths[i] - 8f) / 4.8f));
            String clipped = clip(toAsciiVietnamese(headers.get(i)), maxChars);
            sb.append("BT /F2 8.5 Tf ").append(fmt(x)).append(" ").append(fmt(y - 13.5f))
                    .append(" Td (").append(escRaw(clipped)).append(") Tj ET\n");
            x += colWidths[i];
        }
        return y - h;
    }

    private static void writePdfDocument(OutputStream out, List<String> pageStreams) throws IOException {
        // Object layout:
        // 1: Catalog
        // 2: Pages
        // 3: Font F1 (Helvetica)
        // 4: Font F2 (Helvetica-Bold)
        // For each page i (0..N-1):
        //   pageObj = 5 + i*2
        //   contentObj = 6 + i*2
        ByteArrayOutputStream buf = new ByteArrayOutputStream();
        List<Integer> offsets = new ArrayList<>();
        offsets.add(0); // object 0 placeholder

        writeRaw(buf, "%PDF-1.4\n%\u00E2\u00E3\u00CF\u00D3\n");

        // 1. Catalog
        offsets.add(buf.size());
        writeRaw(buf, "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");

        // 2. Pages
        StringBuilder kids = new StringBuilder();
        for (int i = 0; i < pageStreams.size(); i++) {
            if (i > 0) kids.append(" ");
            kids.append(5 + i * 2).append(" 0 R");
        }
        offsets.add(buf.size());
        writeRaw(buf, "2 0 obj\n<< /Type /Pages /Kids [" + kids + "] /Count " + pageStreams.size() + " >>\nendobj\n");

        // 3. Helvetica Regular
        offsets.add(buf.size());
        writeRaw(buf, "3 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>\nendobj\n");

        // 4. Helvetica Bold
        offsets.add(buf.size());
        writeRaw(buf, "4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>\nendobj\n");

        for (int i = 0; i < pageStreams.size(); i++) {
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
                .replace('\u2013', '-').replace('\u2014', '-').replace('\u00B7', '|')
                .replace('\u2022', '-').replace('\u2605', '*');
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

    private static String esc(String s) {
        return escRaw(toAsciiVietnamese(s));
    }

    private static String escRaw(String s) {
        return s.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)");
    }

    private static String clip(String s, int maxLen) {
        if (s.length() <= maxLen) return s;
        return maxLen > 3 ? s.substring(0, maxLen - 3) + "..." : s.substring(0, maxLen);
    }

    private static String fmt(float v) {
        return String.format(java.util.Locale.US, "%.2f", v);
    }
}
