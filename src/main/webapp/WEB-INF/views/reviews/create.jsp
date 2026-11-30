<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container" style="max-width: 860px;">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <div>
                <a href="${ctx}/booking/my-bookings" class="btn btn-ghost btn-sm mb-1">
                    <i class="fa-solid fa-arrow-left"></i> Đơn đặt bàn của tôi
                </a>
                <h1 class="mb-0" style="font-size: 1.9rem;">Đánh giá Trải nghiệm Hẹn hò (5 Tiêu chí)</h1>
                <p class="text-muted mb-0">Chỉ áp dụng cho các buổi hẹn đã hoàn tất (COMPLETED). Đánh giá của hai bạn giúp cộng đồng cặp đôi chọn đúng không gian.</p>
            </div>
        </div>

        <c:choose>
            <c:when test="${empty completedBookings and empty booking}">
                <div class="card">
                    <div class="card-body text-center" style="padding: 44px 20px;">
                        <i class="fa-regular fa-star" style="font-size: 3rem; color: var(--color-accent);"></i>
                        <h3 class="mt-2 mb-1">Bạn chưa có đơn đặt bàn nào ở trạng thái Hoàn tất</h3>
                        <p class="text-muted mb-3">Sau khi hoàn thành buổi hẹn tại nhà hàng, bạn có thể quay lại đây để đánh giá 5 tiêu chí và tải ảnh kỷ niệm.</p>
                        <a href="${ctx}/booking/my-bookings" class="btn btn-primary">Xem đơn đặt bàn của tôi</a>
                    </div>
                </div>
            </c:when>
            <c:otherwise>
                <!-- Completed Booking Selector -->
                <c:if test="${not empty completedBookings and completedBookings.size() > 1}">
                    <div class="card mb-3">
                        <div class="card-body">
                            <form method="get" action="${ctx}/reviews/create" class="flex-between flex-wrap gap-sm">
                                <label class="form-label mb-0" for="rvBookingSelect">Chọn buổi hẹn đã hoàn tất:</label>
                                <div style="display: flex; gap: 8px; flex: 1; max-width: 520px;">
                                    <select id="rvBookingSelect" name="bookingId" class="form-select" onchange="this.form.submit()">
                                        <c:forEach var="cb" items="${completedBookings}">
                                            <option value="${cb.bookingId}" ${not empty booking and booking.bookingId == cb.bookingId ? 'selected' : ''}>
                                                <c:out value="${cb.bookingCode}"/> · <c:out value="${cb.restaurantName}"/> (<c:out value="${cb.bookingDate}"/>)
                                            </option>
                                        </c:forEach>
                                    </select>
                                </div>
                            </form>
                        </div>
                    </div>
                </c:if>

                <c:if test="${not empty booking}">
                    <!-- Booking Summary Banner -->
                    <div class="card mb-3" style="background: linear-gradient(135deg, #FFF9F5, #FAF2F4);">
                        <div class="card-body flex-between flex-wrap gap-sm">
                            <div>
                                <span class="badge badge-success mb-1"><c:out value="${booking.bookingStatus}"/></span>
                                <h3 class="mb-0"><c:out value="${booking.restaurantName}"/></h3>
                                <div class="text-muted" style="font-size: 0.88rem;">
                                    Mã đơn: <strong><c:out value="${booking.bookingCode}"/></strong> ·
                                    Bàn <c:out value="${booking.tableNumber}"/> (<c:out value="${booking.areaName}"/>) ·
                                    Ngày <c:out value="${booking.bookingDate}"/>
                                </div>
                            </div>
                            <a href="${ctx}/booking/detail?id=${booking.bookingId}" class="btn btn-outline btn-sm">Xem chi tiết đơn</a>
                        </div>
                    </div>

                    <c:choose>
                        <c:when test="${not empty existingReview}">
                            <!-- Already Reviewed View -->
                            <div class="card">
                                <div class="card-header">
                                    <h3 class="mb-0"><i class="fa-solid fa-circle-check" style="color: var(--color-success);"></i> Bạn đã gửi đánh giá cho đơn này</h3>
                                    <span class="badge badge-gold">Trung bình: <fmt:formatNumber value="${existingReview.averageFiveCriteria}" maxFractionDigits="1"/> / 5 ★</span>
                                </div>
                                <div class="card-body">
                                    <div class="grid grid-3 mb-3" style="gap: 10px; font-size: 0.9rem;">
                                        <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">Tổng thể: <strong>${existingReview.overallRating}/5 ★</strong></div>
                                        <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">Độ riêng tư: <strong>${existingReview.privacyRating}/5 ★</strong></div>
                                        <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">Ẩm thực: <strong>${existingReview.foodRating}/5 ★</strong></div>
                                        <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">Trang trí: <strong>${existingReview.decorRating}/5 ★</strong></div>
                                        <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">Phục vụ: <strong>${existingReview.serviceRating}/5 ★</strong></div>
                                    </div>
                                    <c:if test="${not empty existingReview.comment}">
                                        <div style="padding: 14px; background: var(--color-bg); border-radius: 10px; border-left: 3px solid var(--color-primary);">
                                            &ldquo;<c:out value="${existingReview.comment}"/>&rdquo;
                                        </div>
                                    </c:if>
                                    <c:if test="${not empty existingReview.photoUrls}">
                                        <div class="grid grid-3 mt-3" style="gap: 10px;">
                                            <c:forEach var="purl" items="${existingReview.photoUrls}">
                                                <img src="${ctx}${purl}" alt="Ảnh đánh giá" style="width: 100%; height: 150px; object-fit: cover; border-radius: 10px;">
                                            </c:forEach>
                                        </div>
                                    </c:if>
                                </div>
                            </div>
                        </c:when>

                        <c:when test="${booking.bookingStatus != 'COMPLETED'}">
                            <div class="alert alert-warning">
                                <i class="fa-solid fa-lock"></i> Đơn đặt bàn <strong><c:out value="${booking.bookingCode}"/></strong> hiện ở trạng thái <strong><c:out value="${booking.bookingStatus}"/></strong>. Chỉ đơn đã <strong>COMPLETED</strong> mới được gửi đánh giá.
                            </div>
                        </c:when>

                        <c:otherwise>
                            <!-- 5-Criteria Interactive Review Form -->
                            <div class="card">
                                <div class="card-header"><h3 class="mb-0">Chấm điểm 5 tiêu chí trải nghiệm</h3></div>
                                <div class="card-body">
                                    <form method="post" action="${ctx}/reviews/create" enctype="multipart/form-data">
                                        <input type="hidden" name="bookingId" value="${booking.bookingId}">

                                        <div class="grid grid-2 mb-3" style="gap: 16px;">
                                            <div class="form-group mb-0">
                                                <label class="form-label" for="overallRating">1. Đánh giá Tổng thể <span class="required">*</span></label>
                                                <select id="overallRating" name="overallRating" class="form-select" required>
                                                    <option value="5" selected>★★★★★ (5 - Tuyệt vời)</option>
                                                    <option value="4">★★★★☆ (4 - Rất hài lòng)</option>
                                                    <option value="3">★★★☆☆ (3 - Tạm ổn)</option>
                                                    <option value="2">★★☆☆☆ (2 - Chưa hài lòng)</option>
                                                    <option value="1">★☆☆☆☆ (1 - Rất tệ)</option>
                                                </select>
                                            </div>
                                            <div class="form-group mb-0">
                                                <label class="form-label" for="privacyRating">2. Không gian &amp; Độ riêng tư <span class="required">*</span></label>
                                                <select id="privacyRating" name="privacyRating" class="form-select" required>
                                                    <option value="5" selected>★★★★★ (5 - Riêng tư tuyệt đối)</option>
                                                    <option value="4">★★★★☆ (4 - Khá yên tĩnh)</option>
                                                    <option value="3">★★★☆☆ (3 - Bình thường)</option>
                                                    <option value="2">★★☆☆☆ (2 - Hơi ồn)</option>
                                                    <option value="1">★☆☆☆☆ (1 - Không riêng tư)</option>
                                                </select>
                                            </div>
                                            <div class="form-group mb-0">
                                                <label class="form-label" for="foodRating">3. Chất lượng Món ăn &amp; Combo <span class="required">*</span></label>
                                                <select id="foodRating" name="foodRating" class="form-select" required>
                                                    <option value="5" selected>★★★★★ (5 - Xuất sắc)</option>
                                                    <option value="4">★★★★☆ (4 - Ngon miệng)</option>
                                                    <option value="3">★★★☆☆ (3 - Ổn)</option>
                                                    <option value="2">★★☆☆☆ (2 - Chưa đạt kỳ vọng)</option>
                                                    <option value="1">★☆☆☆☆ (1 - Kém)</option>
                                                </select>
                                            </div>
                                            <div class="form-group mb-0">
                                                <label class="form-label" for="decorRating">4. Trang trí, Hoa &amp; Bất ngờ <span class="required">*</span></label>
                                                <select id="decorRating" name="decorRating" class="form-select" required>
                                                    <option value="5" selected>★★★★★ (5 - Đẹp đúng mẫu duyệt)</option>
                                                    <option value="4">★★★★☆ (4 - Lãng mạn)</option>
                                                    <option value="3">★★★☆☆ (3 - Tạm ổn)</option>
                                                    <option value="2">★★☆☆☆ (2 - Thiếu chi tiết)</option>
                                                    <option value="1">★☆☆☆☆ (1 - Sai yêu cầu)</option>
                                                </select>
                                            </div>
                                            <div class="form-group mb-0" style="grid-column: 1 / -1;">
                                                <label class="form-label" for="serviceRating">5. Thái độ Phục vụ &amp; Phối hợp sự kiện <span class="required">*</span></label>
                                                <select id="serviceRating" name="serviceRating" class="form-select" required>
                                                    <option value="5" selected>★★★★★ (5 - Tinh tế, chu đáo)</option>
                                                    <option value="4">★★★★☆ (4 - Nhiệt tình)</option>
                                                    <option value="3">★★★☆☆ (3 - Bình thường)</option>
                                                    <option value="2">★★☆☆☆ (2 - Phục vụ chậm)</option>
                                                    <option value="1">★☆☆☆☆ (1 - Thiếu chuyên nghiệp)</option>
                                                </select>
                                            </div>
                                        </div>

                                        <div class="form-group">
                                            <label class="form-label" for="rvComment">Cảm nhận chi tiết của hai bạn</label>
                                            <textarea id="rvComment" name="comment" rows="4" class="form-textarea"
                                                      placeholder="Chia sẻ trải nghiệm về không gian, ánh nến, món ăn, màn bất ngờ..."></textarea>
                                        </div>

                                        <div class="form-group">
                                            <label class="form-label" for="rvPhotos">Tải ảnh kỷ niệm đính kèm (tùy chọn, nhiều ảnh JPG/PNG/WebP)</label>
                                            <input id="rvPhotos" name="reviewPhotos" type="file" class="form-control" accept="image/*" multiple>
                                        </div>

                                        <div style="display: flex; justify-content: flex-end; gap: 10px;">
                                            <a href="${ctx}/booking/detail?id=${booking.bookingId}" class="btn btn-ghost">Hủy</a>
                                            <button type="submit" class="btn btn-primary">
                                                <i class="fa-solid fa-paper-plane"></i> Gửi Đánh giá 5 Tiêu chí
                                            </button>
                                        </div>
                                    </form>
                                </div>
                            </div>
                        </c:otherwise>
                    </c:choose>
                </c:if>
            </c:otherwise>
        </c:choose>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
