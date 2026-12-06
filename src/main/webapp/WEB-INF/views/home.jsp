<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main>
    <!-- Hero Banner with Live Quick Filter -->
    <section class="hero-romantic">
        <div class="container hero-grid">
            <div>
                <div class="section-eyebrow" style="color: #F0CFA0;">
                    <i class="fa-solid fa-sparkles"></i> Trải nghiệm hẹn hò được thiết kế riêng cho hai người
                </div>
                <h1 class="hero-title">
                    Lưu giữ khoảnh khắc <span>lãng mạn</span> trong không gian dành riêng cho đôi bạn
                </h1>
                <p class="hero-desc">
                    Lựa chọn bàn riêng tư cạnh cửa sổ hay ban công ngắm phố đêm, cá nhân hóa chủ đề trang trí ánh nến,
                    đặt bánh kem &amp; hoa tươi, thiết kế thực đơn chuẩn khẩu vị và lên kịch bản bất ngờ trọn gói trong một lần đặt bàn.
                </p>
                <div class="flex flex-wrap gap-md">
                    <c:choose>
                        <c:when test="${restaurantInactive}">
                            <span class="badge badge-warning" style="padding: 10px 18px; font-size: 0.92rem;">
                                <i class="fa-solid fa-circle-pause"></i> Nhà hàng hiện đang tạm ngừng nhận đặt bàn
                            </span>
                        </c:when>
                        <c:otherwise>
                            <a href="${ctx}/booking/create" class="btn btn-gold btn-lg"><i class="fa-regular fa-calendar-check"></i> Bắt đầu đặt bàn</a>
                            <a href="${ctx}/restaurants" class="btn btn-lg" style="background: rgba(255,255,255,0.12); color: #FFF; border-color: rgba(255,255,255,0.28);">
                                <i class="fa-solid fa-magnifying-glass"></i> Khám phá không gian
                            </a>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>

            <!-- Restaurant Highlights & Concierge Info Card -->
            <div class="hero-card">
                <div class="flex-between mb-2">
                    <span style="font-family: var(--font-display); font-size: 1.3rem; font-weight: 700;">
                        <c:choose>
                            <c:when test="${not empty primaryRestaurant}"><c:out value="${primaryRestaurant.restaurantName}"/></c:when>
                            <c:otherwise>L'Amour Dining</c:otherwise>
                        </c:choose>
                    </span>
                    <c:if test="${not empty primaryRestaurant}">
                        <span class="badge badge-gold"><i class="fa-solid fa-star"></i> <c:out value="${primaryRestaurant.romanticRating}"/> / 5.0</span>
                    </c:if>
                </div>

                <div style="display: grid; gap: 10px; font-size: 0.9rem; color: rgba(255, 245, 240, 0.9); margin-bottom: 18px;">
                    <c:if test="${not empty primaryRestaurant}">
                        <div>
                            <i class="fa-solid fa-location-dot" style="color: #F0CFA0; width: 18px;"></i>
                            <c:out value="${primaryRestaurant.address}"/>, <c:out value="${primaryRestaurant.district}"/>
                        </div>
                        <div>
                            <i class="fa-solid fa-phone" style="color: #F0CFA0; width: 18px;"></i>
                            Hotline: <c:out value="${primaryRestaurant.phone}"/>
                        </div>
                        <div>
                            <i class="fa-solid fa-utensils" style="color: #F0CFA0; width: 18px;"></i>
                            <c:out value="${primaryRestaurant.cuisineType}"/> &middot;
                            <strong style="color: #F0CFA0;">
                                <fmt:formatNumber value="${primaryRestaurant.avgPricePerCouple}" type="number" groupingUsed="true"/> đ
                            </strong> / cặp đôi
                        </div>
                    </c:if>
                    <div>
                        <i class="fa-regular fa-clock" style="color: #F0CFA0; width: 18px;"></i>
                        Mở cửa: 10:00 – 23:00 mỗi ngày
                    </div>
                </div>

                <c:if test="${not restaurantInactive}">
                <div class="grid grid-2" style="gap: 10px;">
                    <a href="${ctx}/themes" class="btn btn-sm" style="background: rgba(255,255,255,0.12); color: #FFF; border-color: rgba(255,255,255,0.24);">
                        <i class="fa-solid fa-wand-magic-sparkles"></i> Chọn chủ đề
                    </a>
                    <a href="${ctx}/menu" class="btn btn-sm" style="background: rgba(255,255,255,0.12); color: #FFF; border-color: rgba(255,255,255,0.24);">
                        <i class="fa-solid fa-wine-glass"></i> Xem thực đơn
                    </a>
                </div>
                </c:if>
            </div>
        </div>
    </section>

    <!-- Single Featured Restaurant from SQL Server -->
    <c:if test="${not empty primaryRestaurant}">
        <section class="section" style="padding-bottom: 24px;">
            <div class="container">
                <div class="section-header">
                    <div>
                        <div class="section-eyebrow"><i class="fa-solid fa-award"></i> Không gian chính thức</div>
                        <h2 class="section-title"><c:out value="${primaryRestaurant.restaurantName}"/></h2>
                        <p class="section-subtitle">
                            <i class="fa-solid fa-location-dot" style="color: var(--color-primary);"></i>
                            <c:out value="${primaryRestaurant.address}"/>, <c:out value="${primaryRestaurant.district}"/>
                            &middot; <c:out value="${primaryRestaurant.cuisineType}"/>
                            &middot; <fmt:formatNumber value="${primaryRestaurant.avgPricePerCouple}" type="number" groupingUsed="true"/> đ / cặp đôi
                        </p>
                    </div>
                    <c:if test="${not restaurantInactive}">
                        <a href="${ctx}/restaurants" class="btn btn-primary">Xem sơ đồ bàn &rarr;</a>
                    </c:if>
                </div>
            </div>
        </section>
    </c:if>

    <!-- Core Connected Modules Overview -->
    <section class="section">
        <div class="container">
            <div class="section-header">
                <div>
                    <div class="section-eyebrow"><i class="fa-solid fa-gem"></i> Hệ sinh thái dịch vụ trọn gói</div>
                    <h2 class="section-title">Tất cả cho một buổi hẹn hoàn hảo</h2>
                    <p class="section-subtitle">Liên kết liền mạch từ bước chọn bàn riêng tư đến vận hành sự kiện và lưu giữ kỷ niệm.</p>
                </div>
            </div>
            <div class="grid grid-3">
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-chair"></i></div><h3>Không gian &amp; sơ đồ bàn thực tế</h3><p class="text-muted mb-0">Lọc phòng riêng VIP, ban công view thành phố, bàn cạnh cửa sổ, kiểm tra lịch trống và giữ chỗ tạm thời ngay lập tức.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-wand-magic-sparkles"></i></div><h3>Chủ đề &amp; trang trí cá nhân hóa</h3><p class="text-muted mb-0">Chọn chủ đề Valentine, cầu hôn, kỷ niệm; tùy chỉnh tông màu, hoa tươi, nến, lối đi LED và duyệt mẫu thiết kế trực tiếp.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-cake-candles"></i></div><h3>Bánh sự kiện, hoa &amp; quà tặng</h3><p class="text-muted mb-0">Đặt bánh thiết kế riêng kèm lời chúc, loại nến, hẹn giờ mang bánh bất ngờ cùng bó hoa tươi và thiệp viết tay.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-utensils"></i></div><h3>Thực đơn, combo &amp; cảnh báo dị ứng</h3><p class="text-muted mb-0">Đặt combo cặp đôi ưu đãi theo khung giờ, đổi món linh hoạt, gọi thêm món lẻ và tự động cảnh báo dị ứng theo hồ sơ cặp đôi.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-film"></i></div><h3>Kịch bản bất ngờ, nhạc &amp; chụp ảnh</h3><p class="text-muted mb-0">Lên kịch bản cầu hôn/tỏ tình với mã bảo mật riêng, phát nhạc &amp; video kỷ niệm trên máy chiếu và đặt nhiếp ảnh gia.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-shield-heart"></i></div><h3>Minh bạch hóa đơn &amp; hoàn cọc</h3><p class="text-muted mb-0">Tổng hợp chi phí tự động, áp dụng mã giảm giá cặp đôi, thanh toán VNPAY / MoMo / ZaloPay / thẻ và hoàn cọc minh bạch.</p></div></div>
            </div>
        </div>
    </section>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
