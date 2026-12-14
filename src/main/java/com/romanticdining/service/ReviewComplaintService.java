package com.romanticdining.service;

import com.romanticdining.constant.BookingStatus;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.ReviewComplaintDAO;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingReview;
import com.romanticdining.entity.ComplaintCompensation;
import com.romanticdining.entity.CustomerComplaint;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.util.List;
import java.util.Set;

/**
 * Business service for 5-Criteria Booking Reviews (strictly for COMPLETED bookings)
 * and Customer Complaints & Compensations (Subsystem 10).
 */
public class ReviewComplaintService {

    private static final Set<String> VALID_COMPLAINT_TYPES = Set.of(
            "WRONG_DECOR", "LATE_CAKE", "NO_PRIVACY", "BAD_SERVICE", "OTHER"
    );
    private static final Set<String> VALID_COMPLAINT_STATUS = Set.of(
            "OPEN", "INVESTIGATING", "RESOLVED", "REJECTED"
    );
    private static final Set<String> VALID_COMPENSATION_TYPES = Set.of(
            "REFUND_PARTIAL", "VOUCHER", "FREE_DECOR_NEXT_TIME"
    );

    private final ReviewComplaintDAO dao = new ReviewComplaintDAO();
    private final BookingDAO bookingDAO = new BookingDAO();

    // ---------- Reviews ----------

    public BookingReview getReviewByBooking(int bookingId) throws SQLException {
        return dao.findReviewByBookingId(bookingId);
    }

    public List<BookingReview> searchReviews(Integer restaurantId, Integer minRating, String keyword)
            throws SQLException {
        return dao.findReviews(restaurantId, minRating, keyword);
    }

    /**
     * Validates strict rule: Only the booking owner can submit a review,
     * ONLY when booking_status == 'COMPLETED', and only once per booking.
     */
    public int submitCustomerReview(int userId, int bookingId,
                                    int overall, int privacy, int food, int decor, int service,
                                    String comment, List<String> photoUrls) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null || booking.getUserId() != userId) {
            throw new BusinessException("Không tìm thấy đơn đặt bàn hợp lệ thuộc tài khoản của bạn.");
        }
        if (!BookingStatus.COMPLETED.equalsIgnoreCase(booking.getBookingStatus())) {
            throw new BusinessException("Chỉ có thể gửi đánh giá cho đơn đặt bàn đã hoàn tất.");
        }
        if (dao.findReviewByBookingId(bookingId) != null) {
            throw new BusinessException("Đơn đặt bàn này đã được bạn đánh giá trước đó.");
        }
        validateRating(overall, "Đánh giá tổng thể");
        validateRating(privacy, "Đánh giá độ riêng tư");
        validateRating(food, "Đánh giá ẩm thực");
        validateRating(decor, "Đánh giá trang trí");
        validateRating(service, "Đánh giá thái độ phục vụ");

        BookingReview rv = new BookingReview();
        rv.setBookingId(bookingId);
        rv.setUserId(userId);
        rv.setOverallRating(overall);
        rv.setPrivacyRating(privacy);
        rv.setFoodRating(food);
        rv.setDecorRating(decor);
        rv.setServiceRating(service);
        String cleanComment = ValidationUtil.trimOrNull(comment);
        if (cleanComment != null && cleanComment.length() > 2000) {
            throw new BusinessException("Nội dung đánh giá tối đa 2000 ký tự.");
        }
        rv.setComment(cleanComment);
        try {
            return dao.createReviewWithPhotos(rv, photoUrls, booking.getRestaurantId());
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    public void deleteReviewByAdmin(int reviewId, int actorStaffId) throws SQLException {
        dao.deleteReviewByAdmin(reviewId, actorStaffId);
    }

    // ---------- Complaints & Compensations ----------

    public List<CustomerComplaint> getCustomerComplaints(int userId) throws SQLException {
        return dao.findComplaints(userId, null, null);
    }

    public List<CustomerComplaint> searchAdminComplaints(String statusFilter, String typeFilter) throws SQLException {
        return dao.findComplaints(null, statusFilter, typeFilter);
    }

    public int submitCustomerComplaint(int userId, int bookingId, String complaintType, String content)
            throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null || booking.getUserId() != userId) {
            throw new BusinessException("Không tìm thấy đơn đặt bàn thuộc tài khoản của bạn.");
        }
        String st = booking.getBookingStatus() != null ? booking.getBookingStatus().trim().toUpperCase() : "";
        if (BookingStatus.PENDING.equals(st) || BookingStatus.CANCELLED.equals(st)) {
            throw new BusinessException("Chỉ có thể gửi khiếu nại cho đơn đặt bàn đã xác nhận, đang phục vụ hoặc đã hoàn tất.");
        }
        String type = complaintType != null ? complaintType.trim().toUpperCase() : "OTHER";
        if (!VALID_COMPLAINT_TYPES.contains(type)) {
            throw new BusinessException("Loại khiếu nại không hợp lệ.");
        }
        if (ValidationUtil.isBlank(content) || content.trim().length() < 10) {
            throw new BusinessException("Vui lòng mô tả chi tiết sự cố tối thiểu 10 ký tự để nhà hàng xử lý nhanh nhất.");
        }
        CustomerComplaint c = new CustomerComplaint();
        c.setBookingId(bookingId);
        c.setUserId(userId);
        c.setComplaintType(type);
        c.setContent(content.trim());
        return dao.createComplaint(c);
    }

    public void updateComplaintStatusByStaff(int complaintId, String newStatus, int actorStaffId) throws SQLException {
        String st = newStatus != null ? newStatus.trim().toUpperCase() : "";
        if (!VALID_COMPLAINT_STATUS.contains(st)) {
            throw new BusinessException("Trạng thái khiếu nại không hợp lệ.");
        }
        dao.updateComplaintStatus(complaintId, st, actorStaffId);
    }

    /**
     * Hinh thuc boi hoan nao tao phieu giam gia rieng trong tai khoan khach: "Tang voucher" va "Mien phi trang tri lan sau"
     * (khach dung ma o lan dat sau, gia tri = gia goi trang tri). "Hoan tien mot phan" la tra tien that, khong tao ma.
     */
    public static boolean issuesCoupon(String compensationType) {
        return "VOUCHER".equalsIgnoreCase(compensationType) || "FREE_DECOR_NEXT_TIME".equalsIgnoreCase(compensationType);
    }

    public void resolveComplaintWithCompensation(int complaintId, String compensationType,
                                                 BigDecimal amount, String voucherCode,
                                                 String resolutionNote, int actorStaffId) throws SQLException {
        String type = compensationType != null ? compensationType.trim().toUpperCase() : "";
        // Bo hinh thuc "Mien phi trang tri lan sau" (phieu chi tru tien trang tri): moi phieu boi hoan tru vao tong hoa don
        if ("FREE_DECOR_NEXT_TIME".equals(type)) type = "VOUCHER";
        if (!VALID_COMPENSATION_TYPES.contains(type)) {
            throw new BusinessException("Hình thức bồi hoàn không hợp lệ.");
        }
        if (ValidationUtil.isBlank(resolutionNote)) {
            throw new BusinessException("Vui lòng nhập phương án xử lý / ghi chú bồi hoàn gửi khách hàng.");
        }
        if ("REFUND_PARTIAL".equals(type) && !ValidationUtil.isPositive(amount)) {
            throw new BusinessException("Vui lòng nhập số tiền hoàn một phần lớn hơn 0.");
        }
        if (issuesCoupon(type) && ValidationUtil.isBlank(voucherCode)) {
            throw new BusinessException("Vui lòng nhập mã phiếu giảm giá bồi hoàn cho khách hàng.");
        }
        if (issuesCoupon(type) && !ValidationUtil.isPositive(amount)) {
            // Khong co gia tri thi khong tao duoc phieu giam gia cho khach
            throw new BusinessException("Vui lòng nhập giá trị lớn hơn 0 để tạo phiếu giảm giá cho khách (miễn phí trang trí: nhập giá trị gói trang trí).");
        }
        if (issuesCoupon(type) && !voucherCode.trim().matches("[A-Za-z0-9_-]{3,30}")) {
            throw new BusinessException("Mã voucher chỉ gồm chữ, số, '-' hoặc '_' (3–30 ký tự).");
        }
        if (!issuesCoupon(type)) {
            // Chi hinh thuc "Tang voucher" moi tao phieu giam gia; cac hinh thuc khac khong luu ma de tranh khach tuong co ma
            voucherCode = null;
        }

        ComplaintCompensation comp = new ComplaintCompensation();
        comp.setComplaintId(complaintId);
        comp.setCompensationType(type);
        comp.setAmount(amount);
        comp.setVoucherCode(ValidationUtil.isBlank(voucherCode) ? null : voucherCode.trim().toUpperCase());
        comp.setResolutionNote(resolutionNote.trim());
        try {
            dao.resolveWithCompensation(complaintId, comp, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        // Email cho khach khieu nai: voucher rieng (ma + gia tri) hoac phuong an boi thuong khac - gui nen
        Integer complainantId = null;
        try (java.sql.Connection conn = com.romanticdining.config.DBContext.getConnection();
             java.sql.PreparedStatement ps = conn.prepareStatement(
                     "SELECT [user_id] FROM [customer_complaints] WHERE [complaint_id] = ?")) {
            ps.setInt(1, complaintId);
            try (java.sql.ResultSet rs = ps.executeQuery()) {
                if (rs.next()) complainantId = rs.getInt(1);
            }
        } catch (SQLException ignored) {
            // khong tim duoc khach -> bo qua email
        }
        if (complainantId != null) {
            if (issuesCoupon(type) && comp.getVoucherCode() != null) {
                CustomerEmailService.voucherGranted(complainantId, comp.getVoucherCode(), amount, comp.getResolutionNote(),
                        false);
            } else {
                CustomerEmailService.complaintResolved(complainantId,
                        "REFUND_PARTIAL".equals(type) ? "Hoàn tiền một phần" : type, amount, comp.getResolutionNote());
            }
        }
    }

    private void validateRating(int value, String label) {
        if (value < 1 || value > 5) {
            throw new BusinessException(label + " phải nằm trong khoảng từ 1 đến 5 sao.");
        }
    }
}
