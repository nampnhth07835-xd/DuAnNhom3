package com.romanticdining.service;

import com.romanticdining.constant.BookingStatus;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.PaymentRefundDAO;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingBillSummary;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.BookingPayment;
import com.romanticdining.entity.BookingRefund;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Core Master Booking Service enforcing validation, ownership/IDOR security,
 * lifecycle transitions, atomic rescheduling, and policy-based cancellation/refunds.
 */
public class BookingService {

    private static final Set<String> VALID_LIFECYCLE = Set.of(
            BookingStatus.PENDING,
            BookingStatus.CONFIRMED,
            BookingStatus.ARRIVED,
            BookingStatus.COMPLETED,
            BookingStatus.CANCELLED
    );

    private final BookingDAO bookingDAO = new BookingDAO();
    private final PaymentRefundDAO paymentRefundDAO = new PaymentRefundDAO();

    public record BookingDetailBundle(
            Booking booking,
            BookingBillSummary bill,
            Map<String, Object> linkedServices,
            List<BookingPayment> payments,
            List<BookingRefund> refunds
    ) {}

    public int createMasterBooking(int userId,
                                   BookingDraft draft,
                                   String bookerName,
                                   String bookerPhone,
                                   String partnerName,
                                   String specialNotes,
                                   String couponCode) throws SQLException {
        if (draft == null || draft.getRestaurantId() == null || draft.getTableId() == null
                || draft.getSlotId() == null || draft.getBookingDate() == null) {
            throw new BusinessException("Vui lòng chọn đầy đủ Nhà hàng, Ngày hẹn, Khung giờ và Bàn ăn.");
        }
        if (draft.getBookingDate().isBefore(LocalDate.now())) {
            throw new BusinessException("Ngày đặt bàn phải từ hôm nay trở đi.");
        }
        if (draft.getBookingDate().isAfter(LocalDate.now().plusDays(10))) {
            throw new BusinessException("Chỉ được đặt bàn trước tối đa 10 ngày kể từ hôm nay.");
        }
        if (draft.getGuestCount() < 1 || draft.getGuestCount() > 20) {
            throw new BusinessException("Số lượng khách tham dự phải từ 1 đến 20 người.");
        }
        if (ValidationUtil.isBlank(bookerName) || bookerName.trim().length() < 2) {
            throw new BusinessException("Vui lòng nhập họ tên người đặt bàn.");
        }
        if (!ValidationUtil.isValidPhone(bookerPhone)) {
            throw new BusinessException("Số điện thoại liên hệ không hợp lệ (VD: 0901234567).");
        }
        if (draft.getDurationHours() == null || draft.getDurationHours().compareTo(new BigDecimal("0.5")) < 0) {
            draft.setDurationHours(new BigDecimal("2.0"));
        }

        List<Booking> existing = bookingDAO.findBookings(userId, null, null, null);
        for (Booking b : existing) {
            String st = b.getBookingStatus();
            if (BookingStatus.PENDING.equalsIgnoreCase(st)
                    || BookingStatus.CONFIRMED.equalsIgnoreCase(st)
                    || BookingStatus.ARRIVED.equalsIgnoreCase(st)) {
                throw new BusinessException("Mỗi tài khoản khách hàng chỉ được đặt 1 bàn đang hoạt động tại một thời điểm (đơn hiện tại: " + b.getBookingCode() + ").");
            }
        }

        try {
            return bookingDAO.createMasterBooking(
                    userId,
                    draft,
                    bookerName.trim(),
                    bookerPhone.trim(),
                    ValidationUtil.trimOrNull(partnerName),
                    ValidationUtil.trimOrNull(specialNotes),
                    ValidationUtil.trimOrNull(couponCode)
            );
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    public List<Booking> findCustomerBookings(int userId, String keyword, String status) throws SQLException {
        return bookingDAO.findBookings(userId, keyword, status, null);
    }

    public List<Booking> findAllAdminBookings(String keyword, String status, LocalDate bookingDate) throws SQLException {
        return bookingDAO.findBookings(null, keyword, status, bookingDate);
    }

    /**
     * Loads full booking details with strict ownership check (prevents IDOR across customers).
     */
    public BookingDetailBundle getBookingDetail(int bookingId, Integer requestingCustomerId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) {
            throw new BusinessException("Không tìm thấy đơn đặt bàn #" + bookingId);
        }
        if (requestingCustomerId != null && booking.getUserId() != requestingCustomerId) {
            throw new BusinessException("Bạn không có quyền xem đơn đặt bàn này.");
        }
        return new BookingDetailBundle(
                booking,
                bookingDAO.findBillByBookingId(bookingId),
                bookingDAO.findLinkedServicesSummary(bookingId),
                paymentRefundDAO.findPaymentsByBookingId(bookingId),
                paymentRefundDAO.findRefundsByBookingId(bookingId)
        );
    }

    public void rescheduleBooking(int bookingId, Integer requestingCustomerId,
                                  LocalDate newDate, int newSlotId, int newTableId, int newGuestCount,
                                  Integer actorStaffId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        if (requestingCustomerId != null && booking.getUserId() != requestingCustomerId) {
            throw new BusinessException("Bạn không có quyền thay đổi đơn đặt bàn này.");
        }
        if (newDate == null || newDate.isBefore(LocalDate.now())) {
            throw new BusinessException("Ngày hẹn mới phải từ hôm nay trở đi.");
        }
        if (newGuestCount < 1 || newGuestCount > 20) {
            throw new BusinessException("Số khách không hợp lệ.");
        }
        try {
            bookingDAO.rescheduleBooking(bookingId, newDate, newSlotId, newTableId, newGuestCount, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    public BookingDAO.CancellationResult cancelBooking(int bookingId, Integer requestingCustomerId,
                                                       String reason, Integer actorStaffId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) throw new BusinessException("Đơn đặt bàn không tồn tại.");
        if (requestingCustomerId != null && booking.getUserId() != requestingCustomerId) {
            throw new BusinessException("Bạn không có quyền hủy đơn đặt bàn này.");
        }
        try {
            return bookingDAO.cancelBookingWithRefund(
                    bookingId,
                    ValidationUtil.isBlank(reason) ? "Khách hàng yêu cầu hủy đặt bàn" : reason.trim(),
                    actorStaffId
            );
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    public void updateBookingStatusByStaff(int bookingId, String newStatus, int actorStaffId) throws SQLException {
        if (newStatus == null || !VALID_LIFECYCLE.contains(newStatus.toUpperCase())) {
            throw new BusinessException("Trạng thái đơn đặt bàn không hợp lệ.");
        }
        if (BookingStatus.CANCELLED.equalsIgnoreCase(newStatus)) {
            cancelBooking(bookingId, null, "Nhân viên hủy đơn trên hệ thống quản trị", actorStaffId);
            return;
        }
        bookingDAO.updateBookingStatus(bookingId, newStatus.toUpperCase(), actorStaffId);
    }
}
