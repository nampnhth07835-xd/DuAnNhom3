<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: khach danh gia buoi hen (Hibernate). Servlet: controller/son/Booking_reviewsClientServlet --%>
<style>

        /* Khung bọc trang đánh giá */
        .review-wrapper {
            max-width: 980px;
            margin: 0 auto;
            padding: 0 16px;
        }

        /* Tiêu đề nhóm tiêu chí (A, B, C) */
        .group-header {
            display: flex;
            align-items: center;
            gap: 12px;
            margin-top: 28px;
            margin-bottom: 14px;
        }

        .group-badge {
            width: 28px;
            height: 28px;
            border-radius: 50%;
            background-color: #881337;
            color: #ffffff;
            font-weight: 700;
            font-size: 13px;
            display: flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
        }

        .group-title {
            font-size: 16px;
            font-weight: 700;
            color: #2b2b2b;
            margin: 0;
        }

        .group-subtitle {
            font-size: 12px;
            color: #8c8c8c;
            margin: 0;
            display: block;
        }

        /* Từng dòng tiêu chí: nền màu xám nhạt giống ảnh 2, bo góc tròn nhẹ nhàng */
        .rating-criteria-item {
            background-color: #f8f9fa; /* Màu xám nhạt nhẹ dịu chuẩn ảnh 2 */
            border: 1px solid #edf0f2;
            border-radius: 12px;
            padding: 14px 18px;
            margin-bottom: 12px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 16px;
            transition: all 0.2s ease;
        }

        .rating-criteria-item:hover {
            background-color: #f1f3f5;
            border-color: #dee2e6;
            box-shadow: 0 4px 12px rgba(0, 0, 0, 0.04);
        }

        /* Cụm thông tin bên trái (Icon + Tên tiêu chí & Mô tả) */
        .criteria-info {
            display: flex;
            align-items: center;
            gap: 14px;
            flex-grow: 1;
        }

        /* Hộp icon bo tròn màu hồng rượu nhạt tinh tế */
        .criteria-icon-box {
            width: 42px;
            height: 42px;
            border-radius: 10px;
            background-color: #fcecef;
            color: #881337;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 18px;
            flex-shrink: 0;
        }

        .criteria-title {
            font-size: 14.5px;
            font-weight: 700;
            color: #212529;
            margin: 0 0 3px 0;
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .criteria-tag {
            font-size: 10.5px;
            font-weight: 600;
            padding: 2px 7px;
            border-radius: 4px;
            background-color: #e9ecef;
            color: #495057;
        }

        .criteria-desc {
            font-size: 12.5px;
            color: #6c757d;
            margin: 0;
            line-height: 1.4;
        }

        /* Khung dropdown chọn sao chuẩn kích thước */
        .rating-select-wrapper {
            flex-shrink: 0;
            min-width: 175px;
        }

        .rating-select-box {
            height: 38px;
            font-size: 13.5px;
            font-weight: 600;
            color: #343a40;
            background-color: #ffffff;
            border: 1.5px solid #dcdfe3;
            border-radius: 8px;
            padding: 4px 12px;
            cursor: pointer;
            box-shadow: 0 1px 3px rgba(0, 0, 0, 0.02);
            transition: all 0.2s ease;
        }

        .rating-select-box:focus {
            border-color: #881337;
            box-shadow: 0 0 0 3px rgba(136, 19, 55, 0.12);
            outline: none;
        }

        /* Nút Submit gửi đánh giá */
        .btn-submit-review {
            background-color: #881337;
            color: #ffffff;
            font-weight: 600;
            font-size: 15px;
            padding: 12px 32px;
            border-radius: 10px;
            border: none;
            cursor: pointer;
            transition: background-color 0.2s ease, transform 0.1s ease;
        }

        .btn-submit-review:hover {
            background-color: #70102e;
            transform: translateY(-1px);
        }

        /* Card tổng thể bao bọc phần tải ảnh */
        .upload-card-container {
            background-color: #ffffff;
            border: 1px solid #f0e6e1;
            border-radius: 16px;
            padding: 24px;
            margin-top: 24px;
            box-shadow: 0 4px 16px rgba(136, 19, 55, 0.03);
        }

        /* Tiêu đề & mô tả */
        .upload-header {
            display: flex;
            align-items: center;
            gap: 12px;
            margin-bottom: 16px;
        }

        .upload-header-icon {
            width: 38px;
            height: 38px;
            border-radius: 10px;
            background-color: #fcf2eb;
            color: #881337;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 18px;
            flex-shrink: 0;
        }

        .upload-header-title {
            font-size: 16px;
            font-weight: 700;
            color: #881337;
            margin: 0;
        }

        .upload-header-desc {
            font-size: 13px;
            color: #7a7a7a;
            margin: 2px 0 0 0;
        }

        /* Khung ô tải ảnh duy nhất (Dropzone) */
        .single-upload-box {
            border: 2px dashed #e6c8be;
            background-color: #fffaf7;
            border-radius: 14px;
            padding: 32px 20px;
            text-align: center;
            cursor: pointer;
            transition: all 0.25s ease;
            position: relative;
            overflow: hidden;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            min-height: 180px;
        }

        .single-upload-box:hover {
            background-color: #fdf2eb;
            border-color: #881337;
            transform: translateY(-1px);
        }

        /* Icon máy ảnh/tải lên */
        .upload-icon-circle {
            width: 48px;
            height: 48px;
            background-color: #fcecef;
            color: #881337;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 22px;
            margin-bottom: 12px;
            transition: transform 0.2s ease;
        }

        .single-upload-box:hover .upload-icon-circle {
            transform: scale(1.08);
        }

        /* Văn bản hướng dẫn trong ô tải ảnh */
        .upload-label-main {
            font-size: 14.5px;
            font-weight: 700;
            color: #2b2b2b;
            margin-bottom: 4px;
        }

        .upload-label-sub {
            font-size: 12px;
            color: #8c8c8c;
            margin-bottom: 0;
        }

        /* Vùng hiển thị ảnh xem trước khi người dùng đã chọn ảnh */
        .preview-image-wrap {
            display: none; /* Mặc định ẩn, khi có ảnh JS sẽ kích hoạt */
            width: 100%;
            max-height: 220px;
            border-radius: 10px;
            overflow: hidden;
            position: relative;
        }

        .preview-image-wrap img {
            width: 100%;
            max-height: 220px;
            object-fit: cover;
            border-radius: 10px;
        }

        /* Nút xóa ảnh đã chọn */
        .btn-remove-preview {
            position: absolute;
            top: 8px;
            right: 8px;
            background-color: rgba(136, 19, 55, 0.85);
            color: #ffffff;
            border: none;
            border-radius: 50%;
            width: 30px;
            height: 30px;
            display: flex;
            align-items: center;
            justify-content: center;
            cursor: pointer;
            transition: background-color 0.2s ease;
        }

        .btn-remove-preview:hover {
            background-color: #881337;
        }

        /* Dòng cam kết bảo mật ở đáy */
        .upload-footer-privacy {
            display: flex;
            align-items: center;
            gap: 8px;
            margin-top: 14px;
            font-size: 12px;
            color: #8c8c8c;
        }
        .booking-hero {
            display: grid;
            grid-template-columns: 5fr 7fr;
            border: 1px solid var(--color-border, #eee);
            border-radius: 18px;
            overflow: hidden;
            background: #fff;
            box-shadow: 0 4px 16px rgba(136, 19, 55, 0.05);
            margin-bottom: 26px;
        }
        .booking-hero-img { min-height: 220px; background: linear-gradient(135deg, #6A1833, #C8A26A); position: relative; }
        .booking-hero-img img { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
        .booking-hero-body { padding: 24px; display: flex; flex-direction: column; gap: 12px; }
        .info-tile { background: #faf6f4; border-radius: 12px; padding: 12px 14px; }
        .info-tile p { margin: 0; }
        .preview-grid { display: flex; flex-wrap: wrap; gap: 10px; margin-top: 12px; }
        .preview-grid img { width: 90px; height: 90px; object-fit: cover; border-radius: 10px; }
        .my-review { border: 1px solid var(--color-border, #eee); border-radius: 14px; padding: 16px; margin-bottom: 14px; background: #fff; }
        .my-review .photos { display: flex; gap: 8px; flex-wrap: wrap; margin-top: 8px; }
        .my-review .photos img { width: 64px; height: 64px; object-fit: cover; border-radius: 8px; }
        .reply-box { margin-top: 10px; padding: 10px 12px; border-left: 3px solid #881337; background: #fff5f7; border-radius: 8px; font-size: 0.9rem; }
        @media (max-width: 768px) {
            .booking-hero { grid-template-columns: 1fr; }
            .rating-criteria-item { flex-direction: column; align-items: flex-start; }
        }
    </style>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>
<main class="section-sm">
<div class="container" style="max-width: 980px;">
    <div class="section-header" style="margin-bottom: 18px;">
        <div>
            <div class="section-eyebrow"><i class="fa-solid fa-star"></i> Sau buổi hẹn</div>
            <h1 class="section-title mb-0">Đánh giá trải nghiệm</h1>
            <p class="section-subtitle">Ý kiến chân thành của hai bạn là nguồn cảm hứng để chúng tôi hoàn thiện.</p>
        </div>
    </div>

    <c:choose>
        <c:when test="${empty selectedBooking}">
          <c:choose>
            <%-- Don da danh gia: hien danh gia + phan hoi cua nha hang --%>
            <c:when test="${not empty selectedReview}">
                <c:set var="rv" value="${selectedReview}"/>
                <div class="my-review" style="padding: 20px;">
                    <div class="flex-between flex-wrap gap-sm">
                        <div>
                            <div class="text-muted" style="font-size: 0.8rem;">Đánh giá của bạn cho đơn</div>
                            <strong style="color: #881337; font-size: 1.1rem;"><c:out value="${rv.bookingCode}"/></strong>
                            <span class="text-muted" style="font-size: 0.85rem;"> · <c:out value="${rv.restaurantName}"/> · gửi lúc <c:out value="${fn:replace(fn:substring(rv.createdAt, 0, 16), 'T', ' ')}"/></span>
                        </div>
                        <strong style="color: #881337; font-size: 1.2rem;"><i class="fa-solid fa-star"></i> <fmt:formatNumber value="${rv.averageRating}" maxFractionDigits="1"/></strong>
                    </div>
                    <div class="text-muted" style="font-size: 0.82rem; margin-top: 6px;">
                        Tổng thể ${rv.overallRating} · Riêng tư ${rv.privacyRating} · Món ăn ${rv.foodRating} · Trang trí ${rv.decorRating} · Phục vụ ${rv.serviceRating}
                    </div>
                    <c:if test="${not empty rv.comment}"><p style="margin: 10px 0 0; white-space: pre-wrap;"><c:out value="${rv.comment}"/></p></c:if>
                    <c:set var="rvPhotos" value="${photosByReviewId[rv.reviewId]}"/>
                    <c:if test="${not empty rvPhotos}">
                        <div class="photos">
                            <c:forEach var="p" items="${rvPhotos}">
                                <img src="${fn:startsWith(p, 'http') ? p : ctx += p}" alt="" onerror="this.remove()">
                            </c:forEach>
                        </div>
                    </c:if>
                    <c:choose>
                        <c:when test="${not empty rv.reviewResponse}">
                            <div class="reply-box"><strong><i class="fa-solid fa-reply"></i> Phản hồi từ nhà hàng<c:if test="${not empty rv.respondedAt}"> (<c:out value="${fn:replace(fn:substring(rv.respondedAt, 0, 16), 'T', ' ')}"/>)</c:if>:</strong>
                                <div style="white-space: pre-wrap; margin-top: 4px;"><c:out value="${rv.reviewResponse}"/></div></div>
                        </c:when>
                        <c:otherwise>
                            <div class="reply-box" style="border-left-color: #C9B8BE; background: #FAF7F8; color: #6B5A60;"><i class="fa-regular fa-clock"></i> Nhà hàng chưa phản hồi. Khi nhà hàng trả lời, phản hồi sẽ hiện ngay tại đây.</div>
                        </c:otherwise>
                    </c:choose>
                </div>
                <c:if test="${not guestMode}">
                    <a href="${ctx}/booking_reviews_client/hien-thi" class="btn btn-ghost btn-sm mb-3"><i class="fa-regular fa-star"></i> Xem tất cả đánh giá của tôi</a>
                </c:if>
            </c:when>
            <c:when test="${guestNotReady}">
                <div class="card mb-3"><div class="card-body text-center" style="padding: 32px;">
                    <i class="fa-regular fa-clock" style="font-size: 2rem; color: #881337;"></i>
                    <h3 style="margin: 10px 0 6px;">Đơn <c:out value="${guestCode}"/> chưa hoàn tất</h3>
                    <p class="text-muted mb-0">Bạn đánh giá được sau khi đã thanh toán và kết thúc bữa ăn. Hẹn gặp lại bạn sau bữa tối nhé!</p>
                </div></div>
            </c:when>
            <c:when test="${singleMode}">
                <div class="card mb-3"><div class="card-body text-center" style="padding: 32px;">
                    <i class="fa-regular fa-star" style="font-size: 2rem; color: #881337;"></i>
                    <h3 style="margin: 10px 0 6px;">Đơn này chưa đánh giá được</h3>
                    <p class="text-muted mb-2">Chỉ đánh giá được đơn <strong>đã hoàn tất bữa tối</strong> thuộc tài khoản của bạn, mỗi đơn một lần.</p>
                    <a href="${ctx}/booking/my-bookings" class="btn btn-outline btn-sm"><i class="fa-solid fa-receipt"></i> Về đơn đặt bàn của tôi</a>
                </div></div>
            </c:when>
            <%-- Khong chon don: liet ke don cho danh gia, moi don 1 nut (khong co o chon) --%>
            <c:when test="${not empty reviewableBookings}">
                <h2 style="font-size: 1.15rem; margin: 0 0 12px;">Buổi hẹn đang chờ bạn đánh giá (${fn:length(reviewableBookings)})</h2>
                <c:forEach var="opt" items="${reviewableBookings}">
                    <div class="my-review flex-between flex-wrap gap-sm" style="align-items: center;">
                        <div>
                            <strong style="color: #881337;"><c:out value="${opt.bookingCode}"/></strong>
                            <div class="text-muted" style="font-size: 0.85rem;"><c:out value="${opt.restaurantName}"/><c:if test="${not empty opt.tableNumber}"> · Bàn <c:out value="${opt.tableNumber}"/></c:if> · <c:out value="${opt.bookingDate}"/> (<c:out value="${opt.timeRange}"/>)</div>
                        </div>
                        <a href="${ctx}/booking_reviews_client/hien-thi?bookingId=${opt.bookingId}" class="btn btn-primary btn-sm"><i class="fa-solid fa-star"></i> Đánh giá đơn này</a>
                    </div>
                </c:forEach>
            </c:when>
            <c:otherwise>
            <div class="card mb-3">
                <div class="card-body text-center" style="padding: 32px;">
                    <i class="fa-regular fa-star" style="font-size: 2rem; color: #881337;"></i>
                    <h3 style="margin: 10px 0 6px;">Chưa có buổi hẹn nào cần đánh giá</h3>
                    <p class="text-muted mb-2">Bạn chỉ đánh giá được đơn đặt bàn <strong>đã hoàn tất bữa tối</strong> và mỗi đơn đánh giá một lần.</p>
                    <a href="${ctx}/booking/my-bookings" class="btn btn-outline btn-sm"><i class="fa-solid fa-receipt"></i> Xem đơn đặt bàn của tôi</a>
                </div>
            </div>
            </c:otherwise>
          </c:choose>
        </c:when>
        <c:otherwise>
            <c:set var="sb" value="${selectedBooking}"/>
            <!-- Thông tin đơn đang đánh giá -->
            <div class="booking-hero">
                <div class="booking-hero-img">
                    <div style="position: absolute; inset: 0; display: flex; align-items: center; justify-content: center; color: rgba(255,255,255,0.9); font-size: 3.2rem;"><i class="fa-solid fa-heart"></i></div>
                </div>
                <div class="booking-hero-body">
                    <div class="flex-between flex-wrap gap-sm">
                        <div>
                            <span class="text-muted">Mã đặt bàn</span>
                            <strong style="color: #881337; margin-left: 6px;"><c:out value="${sb.bookingCode}"/></strong>
                        </div>
                        <span class="badge badge-success">● Đã hoàn tất bữa tối</span>
                    </div>
                    <div class="info-tile">
                        <p style="font-weight: 700;">Nhà hàng &amp; không gian</p>
                        <p class="text-muted" style="font-size: 0.88rem;"><c:out value="${sb.restaurantName}"/><c:if test="${not empty sb.tableNumber}"> · Bàn <c:out value="${sb.tableNumber}"/></c:if></p>
                    </div>
                    <div class="info-tile">
                        <p style="font-weight: 700;">Thời gian diễn ra</p>
                        <p class="text-muted" style="font-size: 0.88rem;"><c:out value="${sb.bookingDate}"/> · <c:out value="${sb.timeRange}"/></p>
                    </div>
                </div>
            </div>

            <c:choose>
                <c:when test="${guestMode}"><c:set var="reviewAction" value="${ctx}/review/add"/></c:when>
                <c:otherwise><c:set var="reviewAction" value="${ctx}/booking_reviews_client/add"/></c:otherwise>
            </c:choose>
            <form action="${reviewAction}" enctype="multipart/form-data" method="post" class="review-wrapper">
                <input type="hidden" name="bookingId" value="${sb.bookingId}">

                <div class="flex-between flex-wrap" style="align-items: flex-end; padding-bottom: 12px; margin-bottom: 12px; border-bottom: 1px solid var(--color-border, #eee);">
                    <div>
                        <div style="font-size: 11px; letter-spacing: 1px; color: #881337; font-weight: 700; text-transform: uppercase;">Thang chấm điểm tinh tế</div>
                        <h3 style="margin: 4px 0 0;">1. Đánh giá 5 tiêu chí</h3>
                    </div>
                    <div class="text-muted" style="font-size: 0.85rem;"><span style="color: #881337;">●</span> Chọn từ 1 đến 5 sao theo mức độ hài lòng</div>
                </div>

                <!-- NHÓM A: KHÔNG GIAN & BẦU KHÔNG KHÍ -->
                <div class="group-header">
                    <span class="group-badge">A</span>
                    <div>
                        <h6 class="group-title">Không gian &amp; bầu không khí</h6>
                        <span class="group-subtitle">Tính riêng tư, độ tinh tế của ánh nến và thanh âm du dương</span>
                    </div>
                </div>
                <div class="rating-criteria-item">
                    <div class="criteria-info">
                        <div class="criteria-icon-box"><i class="fa-solid fa-user-shield"></i></div>
                        <div>
                            <div class="criteria-title">Mức độ riêng tư &amp; thân mật <span class="criteria-tag">Cặp đôi</span></div>
                            <p class="criteria-desc">Khoảng cách giữa các bàn, độ cách âm cùng rèm lụa mềm mang lại sự tự nhiên trong cuộc trò chuyện của hai bạn.</p>
                        </div>
                    </div>
                    <div class="rating-select-wrapper">
                        <select name="privacyRating" class="form-select rating-select-box">
                            <option value="5" selected>5 sao ⭐⭐⭐⭐⭐</option><option value="4">4 sao ⭐⭐⭐⭐</option><option value="3">3 sao ⭐⭐⭐</option><option value="2">2 sao ⭐⭐</option><option value="1">1 sao ⭐</option>
                        </select>
                    </div>
                </div>
                <div class="rating-criteria-item">
                    <div class="criteria-info">
                        <div class="criteria-icon-box"><i class="fa-solid fa-wand-magic-sparkles"></i></div>
                        <div>
                            <div class="criteria-title">Nghệ thuật trang trí bàn hoa &amp; tên riêng</div>
                            <p class="criteria-desc">Độ tươi mới của hoa, bảng tên kỷ niệm thiết kế riêng, ánh nến và bố cục tổng thể của bàn tiệc.</p>
                        </div>
                    </div>
                    <div class="rating-select-wrapper">
                        <select name="decorRating" class="form-select rating-select-box">
                            <option value="5" selected>5 sao ⭐⭐⭐⭐⭐</option><option value="4">4 sao ⭐⭐⭐⭐</option><option value="3">3 sao ⭐⭐⭐</option><option value="2">2 sao ⭐⭐</option><option value="1">1 sao ⭐</option>
                        </select>
                    </div>
                </div>

                <!-- NHÓM B: ẨM THỰC -->
                <div class="group-header">
                    <span class="group-badge">B</span>
                    <div>
                        <h6 class="group-title">Ẩm thực &amp; bàn tiệc kỷ niệm</h6>
                        <span class="group-subtitle">Hương vị món ăn, rượu vang và bánh kỷ niệm</span>
                    </div>
                </div>
                <div class="rating-criteria-item">
                    <div class="criteria-info">
                        <div class="criteria-icon-box"><i class="fa-solid fa-utensils"></i></div>
                        <div>
                            <div class="criteria-title">Chất lượng món ăn &amp; rượu vang <span class="criteria-tag">Haute Cuisine</span></div>
                            <p class="criteria-desc">Nhiệt độ đĩa ăn, sự kết hợp vị giác hài hòa, bánh kem kỷ niệm và dòng vang tuyển chọn đi kèm.</p>
                        </div>
                    </div>
                    <div class="rating-select-wrapper">
                        <select name="foodRating" class="form-select rating-select-box">
                            <option value="5" selected>5 sao ⭐⭐⭐⭐⭐</option><option value="4">4 sao ⭐⭐⭐⭐</option><option value="3">3 sao ⭐⭐⭐</option><option value="2">2 sao ⭐⭐</option><option value="1">1 sao ⭐</option>
                        </select>
                    </div>
                </div>

                <!-- NHÓM C: DỊCH VỤ & CẢM XÚC -->
                <div class="group-header">
                    <span class="group-badge">C</span>
                    <div>
                        <h6 class="group-title">Dịch vụ tinh tế &amp; cảm xúc</h6>
                        <span class="group-subtitle">Sự thấu hiểu kín đáo và cảm nhận chung về buổi hẹn</span>
                    </div>
                </div>
                <div class="rating-criteria-item">
                    <div class="criteria-info">
                        <div class="criteria-icon-box"><i class="fa-solid fa-hand-holding-heart"></i></div>
                        <div>
                            <div class="criteria-title">Thái độ phục vụ tinh tế của nhân viên</div>
                            <p class="criteria-desc">Sự nhẹ nhàng, không làm gián đoạn khoảnh khắc hai người, đúng giờ mang bánh / quà bất ngờ và hỗ trợ chụp ảnh.</p>
                        </div>
                    </div>
                    <div class="rating-select-wrapper">
                        <select name="serviceRating" class="form-select rating-select-box">
                            <option value="5" selected>5 sao ⭐⭐⭐⭐⭐</option><option value="4">4 sao ⭐⭐⭐⭐</option><option value="3">3 sao ⭐⭐⭐</option><option value="2">2 sao ⭐⭐</option><option value="1">1 sao ⭐</option>
                        </select>
                    </div>
                </div>
                <div class="rating-criteria-item">
                    <div class="criteria-info">
                        <div class="criteria-icon-box"><i class="fa-solid fa-heart-pulse"></i></div>
                        <div>
                            <div class="criteria-title">Mức độ hài lòng chung &amp; sẵn sàng quay lại <span class="criteria-tag">Quan trọng</span></div>
                            <p class="criteria-desc">Điểm tổng thể: tính vào điểm lãng mạn của nhà hàng hiển thị cho khách khác.</p>
                        </div>
                    </div>
                    <div class="rating-select-wrapper">
                        <select name="overallRating" class="form-select rating-select-box">
                            <option value="5" selected>5 sao ⭐⭐⭐⭐⭐</option><option value="4">4 sao ⭐⭐⭐⭐</option><option value="3">3 sao ⭐⭐⭐</option><option value="2">2 sao ⭐⭐</option><option value="1">1 sao ⭐</option>
                        </select>
                    </div>
                </div>

                <!-- VIẾT ĐÁNH GIÁ -->
                <div class="card mb-3" style="margin-top: 22px;">
                    <div class="card-body">
                        <h3 style="margin: 0 0 10px;"><i class="fa-solid fa-pen-to-square" style="color: #881337;"></i> 2. Viết đánh giá</h3>
                        <textarea name="comment" class="form-textarea" rows="5" maxlength="2000"
                                  placeholder="Cảm xúc của bạn về buổi hẹn, món ăn yêu thích nhất, hoặc lời nhắn dành tặng đội ngũ phục vụ..."></textarea>
                    </div>
                </div>

                <div class="upload-card-container">
                    <div class="upload-header">
                        <div class="upload-header-icon"><i class="fa-solid fa-images"></i></div>
                        <div>
                            <h5 class="upload-header-title">3. Lưu giữ kỷ niệm</h5>
                            <p class="upload-header-desc">Ảnh bàn tiệc, hoa và khoảnh khắc hạnh phúc của hai bạn (tối đa 5 ảnh)</p>
                        </div>
                    </div>
                    <div class="single-upload-box" id="dropZone" onclick="document.getElementById('photoInput').click()">
                        <input type="file" name="reviewPhotos" id="photoInput" multiple
                               accept="image/png, image/jpeg, image/jpg, image/webp" style="display: none;"
                               onchange="previewSelectedImages(this)">
                        <div id="uploadPrompt">
                            <div class="upload-icon-circle"><i class="fa-solid fa-camera"></i></div>
                            <div class="upload-label-main">Chạm để chọn ảnh tải lên</div>
                            <p class="upload-label-sub">Hỗ trợ JPG, PNG, WEBP (tối đa 10MB mỗi ảnh)</p>
                        </div>
                    </div>
                    <div id="previewGrid" class="preview-grid"></div>
                    <div class="upload-footer-privacy">
                        <i class="fa-solid fa-lock"></i>
                        <span>Ảnh đánh giá chỉ dùng để nâng tầm dịch vụ và hiển thị kèm đánh giá của bạn.</span>
                    </div>
                </div>

                <div style="text-align: right; margin: 22px 0 36px;">
                    <button type="submit" class="btn-submit-review"><i class="fa-solid fa-paper-plane"></i> Gửi đánh giá ngay</button>
                </div>
            </form>
        </c:otherwise>
    </c:choose>

    <c:if test="${not empty myReviews and not singleMode}">
        <h2 style="font-size: 1.3rem; margin: 10px 0 14px;">Đánh giá của bạn (${fn:length(myReviews)})</h2>
        <c:forEach var="rv" items="${myReviews}">
            <div class="my-review">
                <div class="flex-between flex-wrap gap-sm">
                    <div>
                        <strong><c:out value="${rv.bookingCode}"/></strong>
                        <span class="text-muted" style="font-size: 0.85rem;"> · <c:out value="${rv.restaurantName}"/> · <c:out value="${fn:replace(fn:substring(rv.createdAt, 0, 16), 'T', ' ')}"/></span>
                    </div>
                    <strong style="color: #881337;"><i class="fa-solid fa-star"></i> <fmt:formatNumber value="${rv.averageRating}" maxFractionDigits="1"/></strong>
                </div>
                <div class="text-muted" style="font-size: 0.78rem; margin-top: 4px;">
                    Tổng thể ${rv.overallRating} · Riêng tư ${rv.privacyRating} · Món ăn ${rv.foodRating} · Trang trí ${rv.decorRating} · Phục vụ ${rv.serviceRating}
                </div>
                <c:if test="${not empty rv.comment}"><p style="margin: 8px 0 0; white-space: pre-wrap;"><c:out value="${rv.comment}"/></p></c:if>
                <c:set var="rvPhotos" value="${photosByReviewId[rv.reviewId]}"/>
                <c:if test="${not empty rvPhotos}">
                    <div class="photos">
                        <c:forEach var="p" items="${rvPhotos}">
                            <img src="${fn:startsWith(p, 'http') ? p : ctx += p}" alt="" onerror="this.remove()">
                        </c:forEach>
                    </div>
                </c:if>
                <c:choose>
                    <c:when test="${not empty rv.reviewResponse}">
                        <div class="reply-box"><strong><i class="fa-solid fa-reply"></i> Phản hồi từ nhà hàng:</strong> <c:out value="${rv.reviewResponse}"/></div>
                    </c:when>
                    <c:otherwise><div class="text-muted" style="font-size: 0.8rem; margin-top: 8px;"><i class="fa-regular fa-clock"></i> Chờ nhà hàng phản hồi</div></c:otherwise>
                </c:choose>
            </div>
        </c:forEach>
    </c:if>
</div>
</main>

<script>
    function previewSelectedImages(input) {
        const grid = document.getElementById('previewGrid');
        grid.innerHTML = '';
        if (!input.files) return;
        if (input.files.length > 5) {
            alert('Chỉ chọn tối đa 5 ảnh.');
            input.value = '';
            return;
        }
        Array.from(input.files).forEach(function (f) {
            const img = document.createElement('img');
            img.src = URL.createObjectURL(f);
            img.alt = f.name;
            grid.appendChild(img);
        });
        document.getElementById('uploadPrompt').querySelector('.upload-label-main').textContent =
            input.files.length ? ('Đã chọn ' + input.files.length + ' ảnh · chạm để chọn lại') : 'Chạm để chọn ảnh tải lên';
    }
</script>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
