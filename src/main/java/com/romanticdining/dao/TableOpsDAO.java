package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.constant.BookingStatus;
import com.romanticdining.entity.CoupleCombo;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Van hanh ban tai nha hang:
 *  - So do trang thai ban theo ngay / gio (ban trong, da dat, khach dang ngoi, cho coc).
 *  - Gop ban: them ban trong vao don, hoac gop ca don khac (ban + mon + dich vu + thanh toan) vao don nay.
 *  - Tach ban: chuyen mot phan mon goi them sang ban khac thanh don / hoa don rieng.
 * Moi thao tac chay trong 1 transaction va tinh lai hoa don cua cac don lien quan.
 */
public class TableOpsDAO extends BaseDAO {

    private static final List<String> SERVING = List.of(BookingStatus.CONFIRMED, BookingStatus.ARRIVED);
    private final BookingDAO bookingDAO = new BookingDAO();

    // ------------------------------------------------------------------ So do trang thai ban

    /** Moi dong = 1 ban dang duoc 1 don (khac CANCELLED) su dung trong ngay (ban chinh + ban gop). */
    public List<Map<String, Object>> findDayOccupancy(int restaurantId, LocalDate date) throws SQLException {
        String sql = """
                SELECT b.[booking_id], b.[booking_code], b.[booker_name], b.[booker_phone], b.[guest_count],
                       b.[booking_status], b.[booking_channel], b.[payment_deadline],
                       COALESCE(b.[start_time], ts.[start_time]) AS st,
                       COALESCE(b.[end_time], ts.[end_time]) AS et,
                       ISNULL(bs.[total_amount], 0) AS total_amount,
                       ISNULL(bs.[remaining_amount], 0) AS remaining_amount,
                       x.[table_id] AS occ_table_id, x.[is_extra]
                FROM [bookings] b
                LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                CROSS APPLY (
                    SELECT b.[table_id] AS table_id, 0 AS is_extra
                    UNION ALL
                    SELECT e.[table_id], 1 FROM [booking_extra_tables] e WHERE e.[booking_id] = b.[booking_id]
                ) x
                WHERE b.[restaurant_id] = ? AND b.[booking_date] = ? AND b.[booking_status] <> 'CANCELLED'
                ORDER BY st ASC, b.[booking_id] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            ps.setDate(2, Date.valueOf(date));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("bookingId", rs.getInt("booking_id"));
                    m.put("bookingCode", rs.getString("booking_code"));
                    m.put("bookerName", rs.getNString("booker_name"));
                    m.put("bookerPhone", rs.getString("booker_phone"));
                    m.put("guestCount", rs.getInt("guest_count"));
                    m.put("status", rs.getNString("booking_status"));
                    m.put("channel", rs.getString("booking_channel"));
                    m.put("awaitingDeposit", rs.getTimestamp("payment_deadline") != null
                            && BookingStatus.PENDING.equalsIgnoreCase(rs.getNString("booking_status")));
                    m.put("start", getLocalTime(rs, "st"));
                    m.put("end", getLocalTime(rs, "et"));
                    m.put("total", getBigDecimalOrZero(rs, "total_amount"));
                    m.put("remaining", getBigDecimalOrZero(rs, "remaining_amount"));
                    m.put("tableId", rs.getInt("occ_table_id"));
                    m.put("extra", rs.getInt("is_extra") == 1);
                    list.add(m);
                }
            }
        }
        return list;
    }

    /** Cac ban gop them vao don (ngoai ban chinh). */
    public List<Map<String, Object>> findExtraTables(int bookingId) throws SQLException {
        String sql = """
                SELECT e.[table_id], e.[surcharge], e.[source_booking_id], t.[table_number], t.[capacity],
                       ra.[area_name], ra.[floor_number], ra.[floor_name], sb.[booking_code] AS source_code
                FROM [booking_extra_tables] e
                INNER JOIN [tables] t ON e.[table_id] = t.[table_id]
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                LEFT JOIN [bookings] sb ON e.[source_booking_id] = sb.[booking_id]
                WHERE e.[booking_id] = ?
                ORDER BY e.[id] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("tableId", rs.getInt("table_id"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("capacity", rs.getInt("capacity"));
                    m.put("areaName", rs.getNString("area_name"));
                    int floor = rs.getInt("floor_number");
                    String floorName = rs.getNString("floor_name");
                    m.put("floorName", floorName != null && !floorName.isBlank() ? floorName : "Tầng " + Math.max(1, floor));
                    m.put("surcharge", getBigDecimalOrZero(rs, "surcharge"));
                    m.put("sourceCode", rs.getString("source_code"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /** Don khac cung ngay co the gop vao don nay. */
    public List<Map<String, Object>> findMergeCandidates(int bookingId) throws SQLException {
        String sql = """
                SELECT o.[booking_id], o.[booking_code], o.[booker_name], o.[guest_count], o.[booking_status],
                       t.[table_number], ISNULL(bs.[total_amount], 0) AS total_amount
                FROM [bookings] b
                INNER JOIN [bookings] o ON o.[restaurant_id] = b.[restaurant_id] AND o.[booking_date] = b.[booking_date]
                INNER JOIN [tables] t ON o.[table_id] = t.[table_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = o.[booking_id]
                WHERE b.[booking_id] = ? AND o.[booking_id] <> b.[booking_id]
                  AND o.[slot_id] = b.[slot_id]
                  AND o.[booking_status] IN ('CONFIRMED', 'ARRIVED')
                ORDER BY t.[table_number] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("bookingId", rs.getInt("booking_id"));
                    m.put("bookingCode", rs.getString("booking_code"));
                    m.put("bookerName", rs.getNString("booker_name"));
                    m.put("guestCount", rs.getInt("guest_count"));
                    m.put("status", rs.getNString("booking_status"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("total", getBigDecimalOrZero(rs, "total_amount"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /** Ban con trong (chua co don nao dung) trong ca cua don -> de gop them hoac tach sang. */
    public List<Map<String, Object>> findFreeTablesForBooking(int bookingId) throws SQLException {
        // Trung gio = don khac con hieu luc tren ban chong lan khoang gio cua don nay (khong xet theo ca nua)
        String oStart = BookingDAO.B_START_MIN.replace("b.[", "o.[");   // tsb.[ -> tso.[
        String oEnd = BookingDAO.B_END_MIN.replace("b.[", "o.[");
        String bStart = BookingDAO.B_START_MIN.replace("tsb.[", "tsx.[");
        String bEnd = BookingDAO.B_END_MIN.replace("tsb.[", "tsx.[");
        String sql = """
                SELECT t.[table_id], t.[table_number], t.[capacity], t.[surcharge],
                       ra.[area_name], ra.[floor_number], ra.[floor_name]
                FROM [bookings] b
                LEFT JOIN [time_slots] tsx ON tsx.[slot_id] = b.[slot_id]
                INNER JOIN [restaurant_areas] ra ON ra.[restaurant_id] = b.[restaurant_id]
                INNER JOIN [tables] t ON t.[area_id] = ra.[area_id]
                WHERE b.[booking_id] = ? AND t.[status] = 'AVAILABLE'
                  AND NOT EXISTS (
                      SELECT 1 FROM [table_availability_slots] tas
                      WHERE tas.[table_id] = t.[table_id] AND tas.[slot_id] = b.[slot_id]
                        AND tas.[booking_date] = b.[booking_date]
                        AND (tas.[status] = 'BLOCKED'
                             OR (tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE()))
                  )
                  AND NOT EXISTS (
                      SELECT 1 FROM [bookings] o
                      LEFT JOIN [time_slots] tso ON tso.[slot_id] = o.[slot_id]
                      WHERE o.[booking_date] = b.[booking_date]
                        AND o.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                        AND (o.[table_id] = t.[table_id]
                             OR EXISTS (SELECT 1 FROM [booking_extra_tables] e WHERE e.[booking_id] = o.[booking_id] AND e.[table_id] = t.[table_id]))
                        AND OSTART < BEND AND OEND > BSTART
                  )
                ORDER BY ra.[floor_number] ASC, t.[table_number] ASC
                """.replace("OSTART", oStart).replace("OEND", oEnd).replace("BSTART", bStart).replace("BEND", bEnd);
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("tableId", rs.getInt("table_id"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("capacity", rs.getInt("capacity"));
                    m.put("surcharge", getBigDecimalOrZero(rs, "surcharge"));
                    m.put("areaName", rs.getNString("area_name"));
                    int floor = rs.getInt("floor_number");
                    String floorName = rs.getNString("floor_name");
                    m.put("floorName", floorName != null && !floorName.isBlank() ? floorName : "Tầng " + Math.max(1, floor));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /**
     * Ban co the check-in cho don (doi ban luc khach den): ban dang AVAILABLE, du cho cho so khach,
     * khong bi khoa / giu tam trong ca va KHONG trung gio voi don khac (tinh ca thoi gian don ban buffer_minutes).
     * Gom ca ban khach da dat (isCurrent = true) neu ban do van hop le.
     */
    public List<Map<String, Object>> findCheckinTablesForBooking(int bookingId) throws SQLException {
        int buf = BookingDAO.bufferMinutes();
        String oStart = BookingDAO.B_START_MIN.replace("b.[", "o.[");
        String oEnd = BookingDAO.B_END_MIN.replace("b.[", "o.[");
        String bStart = BookingDAO.B_START_MIN.replace("tsb.[", "tsx.[");
        String bEnd = BookingDAO.B_END_MIN.replace("tsb.[", "tsx.[");
        String sql = """
                SELECT t.[table_id], t.[table_number], t.[capacity], t.[surcharge],
                       ra.[area_name], ra.[floor_number], ra.[floor_name],
                       CASE WHEN t.[table_id] = b.[table_id] THEN 1 ELSE 0 END AS is_current
                FROM [bookings] b
                LEFT JOIN [time_slots] tsx ON tsx.[slot_id] = b.[slot_id]
                INNER JOIN [restaurant_areas] ra ON ra.[restaurant_id] = b.[restaurant_id]
                INNER JOIN [tables] t ON t.[area_id] = ra.[area_id]
                WHERE b.[booking_id] = ? AND t.[status] = 'AVAILABLE'
                  AND (t.[table_id] = b.[table_id] OR t.[capacity] >= b.[guest_count])
                  AND NOT EXISTS (
                      SELECT 1 FROM [table_availability_slots] tas
                      WHERE tas.[table_id] = t.[table_id] AND tas.[slot_id] = b.[slot_id]
                        AND tas.[booking_date] = b.[booking_date]
                        AND (tas.[status] = 'BLOCKED'
                             OR (t.[table_id] <> b.[table_id] AND tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE()))
                  )
                  AND NOT EXISTS (
                      SELECT 1 FROM [bookings] o
                      LEFT JOIN [time_slots] tso ON tso.[slot_id] = o.[slot_id]
                      WHERE o.[booking_date] = b.[booking_date] AND o.[booking_id] <> b.[booking_id]
                        AND o.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                        AND (o.[table_id] = t.[table_id]
                             OR EXISTS (SELECT 1 FROM [booking_extra_tables] e WHERE e.[booking_id] = o.[booking_id] AND e.[table_id] = t.[table_id]))
                        AND OSTART < BEND + BUF AND OEND + BUF > BSTART
                  )
                ORDER BY is_current DESC, ra.[floor_number] ASC, t.[table_number] ASC
                """.replace("OSTART", oStart).replace("OEND", oEnd).replace("BSTART", bStart).replace("BEND", bEnd)
                .replace("BUF", String.valueOf(buf));
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("tableId", rs.getInt("table_id"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("capacity", rs.getInt("capacity"));
                    m.put("surcharge", getBigDecimalOrZero(rs, "surcharge"));
                    m.put("areaName", rs.getNString("area_name"));
                    int floor = rs.getInt("floor_number");
                    String floorName = rs.getNString("floor_name");
                    m.put("floorName", floorName != null && !floorName.isBlank() ? floorName : "Tầng " + Math.max(1, floor));
                    m.put("current", rs.getInt("is_current") == 1);
                    list.add(m);
                }
            }
        }
        return list;
    }

    // ------------------------------------------------------------------ Gop ban

    /** Gop them 1 ban trong vao don (nhom khach dong hon) - phu phi ban duoc cong vao hoa don. */
    public void addExtraTable(int bookingId, int tableId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            BookingRow b = lockBooking(conn, bookingId);
            requireServing(b, "gộp bàn");
            if (b.tableId == tableId || isExtraTable(conn, bookingId, tableId)) {
                throw new IllegalArgumentException("Bàn này đã thuộc đơn " + b.code + ".");
            }
            BigDecimal surcharge = tableSurchargeInRestaurant(conn, tableId, b.restaurantId);
            bookingDAO.lockTableForBooking(conn, tableId, b.slotId, b.date, bookingId);
            insertExtraTable(conn, bookingId, tableId, surcharge, null);
            addToBill(conn, bookingId, "table_surcharge", surcharge);
            recalcBillTotals(conn, bookingId);
            String tableNo = tableNumber(conn, tableId);
            progressLog(conn, bookingId, "TABLE_MERGED", "Gộp thêm bàn " + tableNo + " vào đơn (phụ phí bàn " + vnd(surcharge) + ").");
            logStaffAudit(conn, actorStaffId, "MERGE_TABLE", "bookings", bookingId,
                    "Gộp thêm bàn " + tableNo + " vào đơn " + b.code);
        });
    }

    /** Tra lai 1 ban da gop (khach dung it ban hon) - tru phu phi ban khoi hoa don. */
    public void removeExtraTable(int bookingId, int tableId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            BookingRow b = lockBooking(conn, bookingId);
            requireServing(b, "trả bàn gộp");
            BigDecimal surcharge = deleteExtraTable(conn, bookingId, tableId);
            bookingDAO.releaseBookedSlot(conn, tableId, b.slotId, b.date);
            addToBill(conn, bookingId, "table_surcharge", surcharge.negate());
            recalcBillTotals(conn, bookingId);
            ensurePaidNotExceedTotal(conn, bookingId, "trả bàn gộp");
            String tableNo = tableNumber(conn, tableId);
            progressLog(conn, bookingId, "TABLE_UNMERGED", "Trả lại bàn gộp " + tableNo + ".");
            logStaffAudit(conn, actorStaffId, "UNMERGE_TABLE", "bookings", bookingId,
                    "Trả bàn gộp " + tableNo + " khỏi đơn " + b.code);
        });
    }

    /**
     * Gop ca don nguon vao don dich: ban cua don nguon thanh ban gop, mon an, chi phi dich vu,
     * giam gia va cac khoan da thanh toan chuyen sang hoa don don dich; don nguon dong lai (CANCELLED, merged_into).
     */
    public void mergeBookings(int targetId, int sourceId, int actorStaffId) throws SQLException {
        if (targetId == sourceId) throw new IllegalArgumentException("Không thể gộp một đơn vào chính nó.");
        DBContext.executeInTransactionVoid(conn -> {
            BookingRow tgt = lockBooking(conn, targetId);
            BookingRow src = lockBooking(conn, sourceId);
            requireServing(tgt, "gộp đơn");
            requireServing(src, "gộp đơn");
            if (tgt.restaurantId != src.restaurantId || !tgt.date.equals(src.date)) {
                throw new IllegalArgumentException("Chỉ gộp được các đơn cùng nhà hàng và cùng ngày.");
            }
            if (tgt.slotId != src.slotId) {
                throw new IllegalArgumentException("Chỉ gộp được các đơn cùng ca phục vụ (bàn được giữ theo ca).");
            }
            // Phu phi ban chinh cua don nguon = tong phu phi ban - phu phi cac ban gop cua no (ban gop chuyen rieng)
            BigDecimal srcExtraSurcharge = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT ISNULL(SUM([surcharge]), 0) FROM [booking_extra_tables] WHERE [booking_id] = ?")) {
                ps.setInt(1, sourceId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getBigDecimal(1) != null) srcExtraSurcharge = rs.getBigDecimal(1);
                }
            }

            // 1. Mon an: chuyen toan bo dong mon cua don nguon sang thuc don cua don dich
            Integer srcMenu = menuOrderOf(conn, sourceId);
            if (srcMenu != null) {
                int tgtMenu = ensureMenuOrder(conn, targetId);
                Integer srcCombo = comboOf(conn, srcMenu);
                Integer tgtCombo = comboOf(conn, tgtMenu);
                if (srcCombo != null) {
                    if (tgtCombo == null) {
                        try (PreparedStatement ps = conn.prepareStatement(
                                "UPDATE [booking_menu_orders] SET [combo_id] = ? WHERE [menu_order_id] = ?")) {
                            ps.setInt(1, srcCombo);
                            ps.setInt(2, tgtMenu);
                            ps.executeUpdate();
                        }
                    } else {
                        convertComboLinesToPricedExtras(conn, srcMenu, comboPrice(conn, srcCombo));
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [booking_menu_item_details] SET [menu_order_id] = ? WHERE [menu_order_id] = ?")) {
                    ps.setInt(1, tgtMenu);
                    ps.setInt(2, srcMenu);
                    ps.executeUpdate();
                }
                recalcMenu(conn, srcMenu, sourceId);
                recalcMenu(conn, tgtMenu, targetId);
            }

            // 2. Chi phi dich vu khac (ban, trang tri, banh, qua, bat ngo) + giam gia cong vao don dich
            BigDecimal[] srcBill = readBill(conn, sourceId);
            addToBill(conn, targetId, "table_surcharge", srcBill[0]);
            addToBill(conn, targetId, "decor_cost", srcBill[1]);
            addToBill(conn, targetId, "cake_cost", srcBill[2]);
            addToBill(conn, targetId, "gift_cost", srcBill[3]);
            addToBill(conn, targetId, "photography_cost", srcBill[5]);
            addToBill(conn, targetId, "discount_amount", srcBill[6]);

            // 3. Thanh toan + checklist dich vu + ban gop cua don nguon chuyen sang don dich
            for (String table : new String[]{"booking_payments", "event_prep_checklists", "booking_extra_tables"}) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [" + table + "] SET [booking_id] = ? WHERE [booking_id] = ?")) {
                    ps.setInt(1, targetId);
                    ps.setInt(2, sourceId);
                    ps.executeUpdate();
                }
            }
            BigDecimal srcMainSurcharge = srcBill[0].subtract(srcExtraSurcharge);
            insertExtraTable(conn, targetId, src.tableId, srcMainSurcharge.signum() > 0 ? srcMainSurcharge : BigDecimal.ZERO, sourceId);
            // Tien coc cua don nguon cong vao don dich (cac khoan thanh toan coc da chuyen o tren)
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE t SET t.[deposit_amount] = ISNULL(t.[deposit_amount], 0) + ISNULL(s.[deposit_amount], 0)
                    FROM [booking_bill_summaries] t INNER JOIN [booking_bill_summaries] s ON s.[booking_id] = ?
                    WHERE t.[booking_id] = ?
                    """)) {
                ps.setInt(1, sourceId);
                ps.setInt(2, targetId);
                ps.executeUpdate();
            }

            // 4. Dong don nguon, don dich nhan them khach
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [booking_bill_summaries]
                    SET [table_surcharge] = 0, [decor_cost] = 0, [cake_cost] = 0, [gift_cost] = 0, [menu_cost] = 0,
                        [photography_cost] = 0, [discount_amount] = 0, [total_amount] = 0, [deposit_amount] = 0, [remaining_amount] = 0
                    WHERE [booking_id] = ?
                    """)) {
                ps.setInt(1, sourceId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [bookings]
                    SET [booking_status] = 'CANCELLED', [merged_into_booking_id] = ?, [payment_deadline] = NULL,
                        [special_notes] = LEFT(CONCAT(ISNULL([special_notes], N''), N' [Đã gộp vào đơn ', ?, N']'), 1000)
                    WHERE [booking_id] = ?
                    """)) {
                ps.setInt(1, targetId);
                ps.setString(2, tgt.code);
                ps.setInt(3, sourceId);
                ps.executeUpdate();
            }
            boolean arrived = BookingStatus.ARRIVED.equalsIgnoreCase(tgt.status) || BookingStatus.ARRIVED.equalsIgnoreCase(src.status);
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [bookings] SET [guest_count] = [guest_count] + ?, [booking_status] = ? WHERE [booking_id] = ?")) {
                ps.setInt(1, src.guestCount);
                ps.setNString(2, arrived ? BookingStatus.ARRIVED : tgt.status);
                ps.setInt(3, targetId);
                ps.executeUpdate();
            }
            recalcBillTotals(conn, targetId);

            String srcTable = tableNumber(conn, src.tableId);
            progressLog(conn, targetId, "BOOKING_MERGED", "Gộp đơn " + src.code + " (bàn " + srcTable + ", "
                    + src.guestCount + " khách) vào đơn này: món, dịch vụ và thanh toán đã chuyển sang hóa đơn chung.");
            progressLog(conn, sourceId, "BOOKING_MERGED", "Đơn đã được gộp vào đơn " + tgt.code + ".");
            logStaffAudit(conn, actorStaffId, "MERGE_BOOKING", "bookings", targetId,
                    "Gộp đơn " + src.code + " vào đơn " + tgt.code);
        });
    }

    // ------------------------------------------------------------------ Tach ban

    /**
     * Tach ban: tao don moi o ban dich voi so khach va cac mon goi them duoc chon (so luong tung mon).
     * Ban dich co the la ban dang gop trong don (tra lai ban gop) hoac 1 ban trong khac.
     * Hoa don don goc giam tuong ung; don moi co hoa don rieng (khong coc), thanh toan rieng.
     */
    public int splitBooking(int sourceId, int targetTableId, int guestCount, Map<Integer, Integer> moveQty,
                            int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            BookingRow src = lockBooking(conn, sourceId);
            requireServing(src, "tách bàn");
            if (targetTableId == src.tableId) {
                throw new IllegalArgumentException("Hãy chọn bàn khác với bàn chính của đơn.");
            }
            if (guestCount < 1 || guestCount >= src.guestCount) {
                throw new IllegalArgumentException("Số khách tách sang phải từ 1 đến " + (src.guestCount - 1) + " (đơn hiện có " + src.guestCount + " khách).");
            }

            // 1. Ban dich
            BigDecimal targetSurcharge;
            if (isExtraTable(conn, sourceId, targetTableId)) {
                targetSurcharge = deleteExtraTable(conn, sourceId, targetTableId);
                addToBill(conn, sourceId, "table_surcharge", targetSurcharge.negate());
            } else {
                targetSurcharge = tableSurchargeInRestaurant(conn, targetTableId, src.restaurantId);
                bookingDAO.lockTableForBooking(conn, targetTableId, src.slotId, src.date, sourceId);
            }

            // 2. Don moi
            String code = bookingDAO.generateBookingCode(src.date);
            int newId;
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [bookings]
                        ([booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count],
                         [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status])
                    SELECT ?, [user_id], [restaurant_id], ?, [slot_id], [booking_date], ?, [duration_hours],
                           [booker_name], [booker_phone], NULL, ?, [booking_status]
                    FROM [bookings] WHERE [booking_id] = ?
                    """, Statement.RETURN_GENERATED_KEYS)) {
                ps.setString(1, code);
                ps.setInt(2, targetTableId);
                ps.setInt(3, guestCount);
                ps.setNString(4, "Tách từ đơn " + src.code);
                ps.setInt(5, sourceId);
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Khong tao duoc don tach.");
                    newId = keys.getInt(1);
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE n SET n.[start_time] = s.[start_time], n.[end_time] = s.[end_time],
                                 n.[booking_channel] = ISNULL(s.[booking_channel], 'WALK_IN'), n.[split_from_booking_id] = s.[booking_id]
                    FROM [bookings] n INNER JOIN [bookings] s ON s.[booking_id] = ?
                    WHERE n.[booking_id] = ?
                    """)) {
                ps.setInt(1, sourceId);
                ps.setInt(2, newId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [bookings] SET [guest_count] = [guest_count] - ? WHERE [booking_id] = ?")) {
                ps.setInt(1, guestCount);
                ps.setInt(2, sourceId);
                ps.executeUpdate();
            }

            // 3. Chuyen mon goi them
            int movedLines = 0;
            BigDecimal newMenuTotal = BigDecimal.ZERO;
            Integer srcMenu = menuOrderOf(conn, sourceId);
            Integer newMenu = null;
            if (moveQty != null && !moveQty.isEmpty()) {
                if (srcMenu == null) throw new IllegalArgumentException("Đơn gốc chưa có món nào để tách.");
                newMenu = createEmptyMenuOrder(conn, "Món tách từ đơn " + src.code);
                for (Map.Entry<Integer, Integer> e : moveQty.entrySet()) {
                    int qty = e.getValue() != null ? e.getValue() : 0;
                    if (qty <= 0) continue;
                    movedLines += moveMenuLine(conn, e.getKey(), srcMenu, newMenu, qty);
                }
                recalcMenu(conn, srcMenu, sourceId);
                newMenuTotal = recalcMenu(conn, newMenu, null);
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [booking_service_links] ([booking_id], [menu_order_id]) VALUES (?, ?)")) {
                ps.setInt(1, newId);
                setNullableInt(ps, 2, newMenu);
                ps.executeUpdate();
            }

            // 4. Hoa don rieng cua don moi (khong coc - thanh toan tai quay)
            BigDecimal total = targetSurcharge.add(newMenuTotal);
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [booking_bill_summaries]
                        ([booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost],
                         [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount])
                    VALUES (?, ?, 0, 0, 0, ?, 0, 0, ?, 0, ?)
                    """)) {
                ps.setInt(1, newId);
                ps.setBigDecimal(2, targetSurcharge);
                ps.setBigDecimal(3, newMenuTotal);
                ps.setBigDecimal(4, total);
                ps.setBigDecimal(5, total);
                ps.executeUpdate();
            }
            recalcBillTotals(conn, sourceId);
            ensurePaidNotExceedTotal(conn, sourceId, "tách bàn");

            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed]) VALUES (?, ?, 0)")) {
                ps.setInt(1, newId);
                ps.setNString(2, "Xác nhận vị trí bàn tách & phục vụ khách");
                ps.executeUpdate();
                if (movedLines > 0) {
                    ps.setInt(1, newId);
                    ps.setNString(2, "Bếp phục vụ các món đã tách sang bàn này");
                    ps.executeUpdate();
                }
            }

            String tableNo = tableNumber(conn, targetTableId);
            progressLog(conn, newId, "BOOKING_SPLIT", "Tách từ đơn " + src.code + " sang bàn " + tableNo + " (" + guestCount
                    + " khách, " + movedLines + " dòng món). Hóa đơn riêng: " + vnd(total) + ".");
            progressLog(conn, sourceId, "BOOKING_SPLIT", "Tách " + guestCount + " khách sang bàn " + tableNo + " thành đơn " + code + ".");
            logStaffAudit(conn, actorStaffId, "SPLIT_BOOKING", "bookings", sourceId,
                    "Tách đơn " + src.code + " -> " + code + " (bàn " + tableNo + ")");
            return newId;
        });
    }

    // ------------------------------------------------------------------ Helpers

    private record BookingRow(int id, String code, String status, int restaurantId, int tableId, int slotId,
                              LocalDate date, int guestCount) {}

    private BookingRow lockBooking(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT [booking_id], [booking_code], [booking_status], [restaurant_id], [table_id],
                       ISNULL([slot_id], 0) AS slot_id, [booking_date], [guest_count]
                FROM [bookings] WITH (UPDLOCK, ROWLOCK) WHERE [booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn #" + bookingId + ".");
                return new BookingRow(rs.getInt("booking_id"), rs.getString("booking_code"), rs.getNString("booking_status"),
                        rs.getInt("restaurant_id"), rs.getInt("table_id"), rs.getInt("slot_id"),
                        getLocalDate(rs, "booking_date"), rs.getInt("guest_count"));
            }
        }
    }

    private static void requireServing(BookingRow b, String action) {
        if (!SERVING.contains(b.status() == null ? "" : b.status().toUpperCase())) {
            throw new IllegalArgumentException("Chỉ " + action + " cho đơn đã xác nhận hoặc khách đã check-in (đơn "
                    + b.code() + " đang ở trạng thái " + b.status() + ").");
        }
        if (b.slotId() <= 0) {
            throw new IllegalArgumentException("Đơn " + b.code() + " chưa gắn ca phục vụ nên không thể " + action + ".");
        }
    }

    private BigDecimal tableSurchargeInRestaurant(Connection conn, int tableId, int restaurantId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT t.[surcharge], t.[status] FROM [tables] t
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                WHERE t.[table_id] = ? AND ra.[restaurant_id] = ?
                """)) {
            ps.setInt(1, tableId);
            ps.setInt(2, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Bàn không thuộc nhà hàng của đơn.");
                if (!"AVAILABLE".equalsIgnoreCase(rs.getNString("status"))) {
                    throw new IllegalArgumentException("Bàn đang bảo trì, không thể sử dụng.");
                }
                return getBigDecimalOrZero(rs, "surcharge");
            }
        }
    }

    private boolean isExtraTable(Connection conn, int bookingId, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT 1 FROM [booking_extra_tables] WHERE [booking_id] = ? AND [table_id] = ?")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, tableId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next(); }
        }
    }

    private void insertExtraTable(Connection conn, int bookingId, int tableId, BigDecimal surcharge, Integer sourceBookingId)
            throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "INSERT INTO [booking_extra_tables] ([booking_id], [table_id], [surcharge], [source_booking_id]) VALUES (?, ?, ?, ?)")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, tableId);
            ps.setBigDecimal(3, surcharge != null ? surcharge : BigDecimal.ZERO);
            setNullableInt(ps, 4, sourceBookingId);
            ps.executeUpdate();
        }
    }

    /** Xoa ban gop khoi don, tra ve phu phi da tinh cho ban do. */
    private BigDecimal deleteExtraTable(Connection conn, int bookingId, int tableId) throws SQLException {
        BigDecimal surcharge = null;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [surcharge] FROM [booking_extra_tables] WHERE [booking_id] = ? AND [table_id] = ?")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) surcharge = getBigDecimalOrZero(rs, "surcharge");
            }
        }
        if (surcharge == null) throw new IllegalArgumentException("Bàn này không phải bàn gộp của đơn.");
        try (PreparedStatement ps = conn.prepareStatement(
                "DELETE FROM [booking_extra_tables] WHERE [booking_id] = ? AND [table_id] = ?")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, tableId);
            ps.executeUpdate();
        }
        return surcharge;
    }

    private static final List<String> BILL_COLUMNS = List.of(
            "table_surcharge", "decor_cost", "cake_cost", "gift_cost", "menu_cost", "photography_cost", "discount_amount");

    private void addToBill(Connection conn, int bookingId, String column, BigDecimal delta) throws SQLException {
        if (!BILL_COLUMNS.contains(column)) throw new IllegalArgumentException("Cot hoa don khong hop le: " + column);
        if (delta == null || delta.signum() == 0) return;
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_bill_summaries] SET [" + column + "] = CASE WHEN [" + column + "] + ? > 0 THEN [" + column + "] + ? ELSE 0 END WHERE [booking_id] = ?")) {
            ps.setBigDecimal(1, delta);
            ps.setBigDecimal(2, delta);
            ps.setInt(3, bookingId);
            ps.executeUpdate();
        }
    }

    /** {table, decor, cake, gift, menu, photography, discount} */
    private BigDecimal[] readBill(Connection conn, int bookingId) throws SQLException {
        BigDecimal[] v = new BigDecimal[BILL_COLUMNS.size()];
        java.util.Arrays.fill(v, BigDecimal.ZERO);
        try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    for (int i = 0; i < BILL_COLUMNS.size(); i++) v[i] = getBigDecimalOrZero(rs, BILL_COLUMNS.get(i));
                }
            }
        }
        return v;
    }

    /** Tong = cac khoan - giam gia; con lai = tong - da thanh toan. */
    private void recalcBillTotals(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE bs
                SET bs.[total_amount] = x.total,
                    bs.[remaining_amount] = CASE WHEN x.total - x.paid > 0 THEN x.total - x.paid ELSE 0 END
                FROM [booking_bill_summaries] bs
                CROSS APPLY (
                    SELECT CASE WHEN bs.[table_surcharge] + bs.[decor_cost] + bs.[cake_cost] + bs.[gift_cost] + bs.[menu_cost]
                                     + bs.[photography_cost] - bs.[discount_amount] > 0
                                THEN bs.[table_surcharge] + bs.[decor_cost] + bs.[cake_cost] + bs.[gift_cost] + bs.[menu_cost]
                                     + bs.[photography_cost] - bs.[discount_amount]
                                ELSE 0 END AS total,
                           ISNULL((SELECT SUM(p.[amount]) FROM [booking_payments] p
                                   WHERE p.[booking_id] = bs.[booking_id] AND p.[payment_status] = 'PAID'), 0) AS paid
                ) x
                WHERE bs.[booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        }
    }

    private void ensurePaidNotExceedTotal(Connection conn, int bookingId, String action) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT bs.[total_amount],
                       ISNULL((SELECT SUM(p.[amount]) FROM [booking_payments] p
                               WHERE p.[booking_id] = bs.[booking_id] AND p.[payment_status] = 'PAID'), 0) AS paid
                FROM [booking_bill_summaries] bs WHERE bs.[booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next() && getBigDecimalOrZero(rs, "paid").compareTo(getBigDecimalOrZero(rs, "total_amount")) > 0) {
                    throw new IllegalArgumentException("Không thể " + action + ": khách đã thanh toán "
                            + vnd(getBigDecimalOrZero(rs, "paid")) + ", nhiều hơn hóa đơn còn lại "
                            + vnd(getBigDecimalOrZero(rs, "total_amount")) + ". Hãy " + action + " trước khi thanh toán.");
                }
            }
        }
    }

    private Integer menuOrderOf(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [menu_order_id] FROM [booking_service_links] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? getNullableInt(rs, "menu_order_id") : null;
            }
        }
    }

    private int createEmptyMenuOrder(Connection conn, String note) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "INSERT INTO [booking_menu_orders] ([combo_id], [serving_schedule_note], [total_menu_price]) VALUES (NULL, ?, 0)",
                Statement.RETURN_GENERATED_KEYS)) {
            setNullableNString(ps, 1, note);
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Khong tao duoc thuc don.");
                return keys.getInt(1);
            }
        }
    }

    private int ensureMenuOrder(Connection conn, int bookingId) throws SQLException {
        Integer existing = menuOrderOf(conn, bookingId);
        if (existing != null) return existing;
        int id = createEmptyMenuOrder(conn, null);
        boolean hasLink;
        try (PreparedStatement ps = conn.prepareStatement("SELECT 1 FROM [booking_service_links] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) { hasLink = rs.next(); }
        }
        try (PreparedStatement ps = conn.prepareStatement(hasLink
                ? "UPDATE [booking_service_links] SET [menu_order_id] = ? WHERE [booking_id] = ?"
                : "INSERT INTO [booking_service_links] ([menu_order_id], [booking_id]) VALUES (?, ?)")) {
            ps.setInt(1, id);
            ps.setInt(2, bookingId);
            ps.executeUpdate();
        }
        return id;
    }

    private Integer comboOf(Connection conn, int menuOrderId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [combo_id] FROM [booking_menu_orders] WHERE [menu_order_id] = ?")) {
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? getNullableInt(rs, "combo_id") : null;
            }
        }
    }

    private BigDecimal comboPrice(Connection conn, Integer comboId) throws SQLException {
        if (comboId == null) return BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [couple_combos] WHERE [combo_id] = ?")) {
            ps.setInt(1, comboId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return BigDecimal.ZERO;
                CoupleCombo cc = new CoupleCombo();
                cc.setComboPrice(getBigDecimalOrZero(rs, "combo_price"));
                cc.setPromotionalPrice(rs.getBigDecimal("promotional_price"));
                cc.setPromoStartDate(getLocalDate(rs, "promo_start_date"));
                cc.setPromoEndDate(getLocalDate(rs, "promo_end_date"));
                return cc.getEffectivePrice();
            }
        }
    }

    /** Khi ca 2 don deu co combo: doi cac mon combo cua don nguon thanh mon le, gia combo tinh vao dong dau tien. */
    private void convertComboLinesToPricedExtras(Connection conn, int menuOrderId, BigDecimal comboPrice) throws SQLException {
        List<int[]> lines = new ArrayList<>(); // {detailId, qty}
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [menu_item_detail_id], [quantity] FROM [booking_menu_item_details] WHERE [menu_order_id] = ? AND [item_source] <> 'EXTRA_ITEM' ORDER BY [menu_item_detail_id]")) {
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) lines.add(new int[]{rs.getInt(1), Math.max(1, rs.getInt(2))});
            }
        }
        for (int i = 0; i < lines.size(); i++) {
            BigDecimal unit = i == 0
                    ? comboPrice.divide(BigDecimal.valueOf(lines.get(i)[1]), 0, RoundingMode.HALF_UP)
                    : BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [item_source] = 'EXTRA_ITEM', [unit_price] = ? WHERE [menu_item_detail_id] = ?")) {
                ps.setBigDecimal(1, unit);
                ps.setInt(2, lines.get(i)[0]);
                ps.executeUpdate();
            }
        }
    }

    /** Chuyen qty phan cua 1 dong mon goi them tu thuc don nguon sang thuc don moi. */
    private int moveMenuLine(Connection conn, int detailId, int srcMenu, int newMenu, int qty) throws SQLException {
        int lineQty;
        String source;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [quantity], [item_source] FROM [booking_menu_item_details] WHERE [menu_item_detail_id] = ? AND [menu_order_id] = ?")) {
            ps.setInt(1, detailId);
            ps.setInt(2, srcMenu);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Món #" + detailId + " không thuộc đơn gốc.");
                lineQty = rs.getInt("quantity");
                source = rs.getString("item_source");
            }
        }
        if (!"EXTRA_ITEM".equalsIgnoreCase(source)) {
            throw new IllegalArgumentException("Món trong combo không tách riêng được (combo tính cho bàn gốc). Chỉ tách được món gọi thêm.");
        }
        if (qty > lineQty) throw new IllegalArgumentException("Số lượng tách vượt quá số lượng món đã gọi.");
        if (qty == lineQty) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [menu_order_id] = ? WHERE [menu_item_detail_id] = ?")) {
                ps.setInt(1, newMenu);
                ps.setInt(2, detailId);
                ps.executeUpdate();
            }
        } else {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [quantity] = [quantity] - ? WHERE [menu_item_detail_id] = ?")) {
                ps.setInt(1, qty);
                ps.setInt(2, detailId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [booking_menu_item_details]
                        ([menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status])
                    SELECT ?, [item_id], ?, [unit_price], [item_source], [serving_time_note], [prep_status]
                    FROM [booking_menu_item_details] WHERE [menu_item_detail_id] = ?
                    """)) {
                ps.setInt(1, newMenu);
                ps.setInt(2, qty);
                ps.setInt(3, detailId);
                ps.executeUpdate();
            }
        }
        return 1;
    }

    /** Tinh lai tong thuc don (gia combo + mon goi them); neu bookingId != null dong bo vao hoa don. */
    private BigDecimal recalcMenu(Connection conn, int menuOrderId, Integer bookingId) throws SQLException {
        BigDecimal total = comboPrice(conn, comboOf(conn, menuOrderId));
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT ISNULL(SUM([quantity] * [unit_price]), 0) FROM [booking_menu_item_details] WHERE [menu_order_id] = ? AND [item_source] = 'EXTRA_ITEM'")) {
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next() && rs.getBigDecimal(1) != null) total = total.add(rs.getBigDecimal(1));
            }
        }
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_menu_orders] SET [total_menu_price] = ? WHERE [menu_order_id] = ?")) {
            ps.setBigDecimal(1, total);
            ps.setInt(2, menuOrderId);
            ps.executeUpdate();
        }
        if (bookingId != null) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_bill_summaries] SET [menu_cost] = ? WHERE [booking_id] = ?")) {
                ps.setBigDecimal(1, total);
                ps.setInt(2, bookingId);
                ps.executeUpdate();
            }
            recalcBillTotals(conn, bookingId);
        }
        return total;
    }

    private String tableNumber(Connection conn, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [table_number] FROM [tables] WHERE [table_id] = ?")) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getString(1) : ("#" + tableId);
            }
        }
    }

    private void progressLog(Connection conn, int bookingId, String step, String note) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, ?, ?)")) {
            ps.setInt(1, bookingId);
            ps.setNString(2, step);
            ps.setNString(3, note);
            ps.executeUpdate();
        }
    }

    /** Tra lai cac ban gop khi don bi huy / tu huy (goi trong transaction huy don). */
    public static void releaseExtraTablesInTransaction(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE tas SET tas.[status] = 'AVAILABLE', tas.[hold_expires_at] = NULL
                FROM [table_availability_slots] tas
                INNER JOIN [bookings] b ON b.[booking_id] = ?
                INNER JOIN [booking_extra_tables] e ON e.[booking_id] = b.[booking_id] AND e.[table_id] = tas.[table_id]
                WHERE tas.[slot_id] = b.[slot_id] AND tas.[booking_date] = b.[booking_date]
                """)) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        } catch (SQLException ex) {
            // bang booking_extra_tables chua tao -> khong co ban gop
            if (!String.valueOf(ex.getMessage()).contains("booking_extra_tables")) throw ex;
        }
    }

    private static String vnd(BigDecimal v) {
        return String.format("%,.0f đ", v != null ? v : BigDecimal.ZERO).replace(',', '.');
    }

}
