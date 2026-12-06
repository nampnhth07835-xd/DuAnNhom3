<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="page-home">
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<c:choose>
    <c:when test="${not empty primaryRestaurant}"><c:set var="restName" value="${primaryRestaurant.restaurantName}"/></c:when>
    <c:otherwise><c:set var="restName" value="L'Amour Dining"/></c:otherwise>
</c:choose>

<main>
    <!-- ============ Hero ============ -->
    <section class="home-hero">
        <div class="home-hero-glow"></div>
        <div class="container home-hero-grid">
            <div class="home-hero-copy">
                <span class="home-pill"><i class="fa-solid fa-heart"></i> Nhà hàng dành riêng cho các cặp đôi</span>
                <h1 class="home-hero-title">
                    Lưu giữ khoảnh khắc <span class="home-accent">lãng mạn</span> trong không gian chỉ dành cho hai người
                </h1>
                <p class="home-hero-desc">
                    Chọn bàn riêng tư cạnh cửa sổ, trang trí theo chủ đề, đặt bánh và hoa tươi, chọn thực đơn
                    và lên kịch bản bất ngờ — tất cả trong một lần đặt bàn.
                </p>
                <div class="home-hero-actions">
                    <c:choose>
                        <c:when test="${restaurantInactive}">
                            <span class="home-paused"><i class="fa-solid fa-circle-pause"></i> Nhà hàng đang tạm ngừng nhận đặt bàn</span>
                        </c:when>
                        <c:otherwise>
                            <a href="${ctx}/booking/create" class="btn btn-gold btn-lg"><i class="fa-regular fa-calendar-check"></i> Đặt bàn ngay</a>
                            <a href="${ctx}/restaurants" class="btn btn-lg btn-glass"><i class="fa-solid fa-map-location-dot"></i> Xem sơ đồ bàn</a>
                        </c:otherwise>
                    </c:choose>
                </div>
                <c:if test="${not empty primaryRestaurant}">
                    <div class="home-stats">
                        <div class="home-stat">
                            <strong><i class="fa-solid fa-star"></i> <fmt:formatNumber value="${primaryRestaurant.romanticRating}" minFractionDigits="1" maxFractionDigits="1"/></strong>
                            <span>Điểm lãng mạn</span>
                        </div>
                        <div class="home-stat">
                            <strong><fmt:formatNumber value="${primaryRestaurant.avgPricePerCouple}" type="number" groupingUsed="true"/> đ</strong>
                            <span>Trung bình mỗi cặp đôi</span>
                        </div>
                        <div class="home-stat">
                            <strong>10:00 – 23:00</strong>
                            <span>Mở cửa mỗi ngày</span>
                        </div>
                    </div>
                </c:if>
            </div>

            <aside class="home-info-card">
                <div class="home-info-head">
                    <div class="home-info-mark"><i class="fa-solid fa-champagne-glasses"></i></div>
                    <div>
                        <div class="home-info-label">Nhà hàng</div>
                        <div class="home-info-name"><c:out value="${restName}"/></div>
                    </div>
                </div>
                <ul class="home-info-list">
                    <c:if test="${not empty primaryRestaurant}">
                        <li><i class="fa-solid fa-location-dot"></i><div><span>Địa chỉ</span><c:out value="${primaryRestaurant.address}"/>, <c:out value="${primaryRestaurant.district}"/></div></li>
                        <li><i class="fa-solid fa-phone"></i><div><span>Hotline</span><c:out value="${primaryRestaurant.phone}"/></div></li>
                        <li><i class="fa-solid fa-utensils"></i><div><span>Ẩm thực</span><c:out value="${primaryRestaurant.cuisineType}"/></div></li>
                    </c:if>
                    <li><i class="fa-regular fa-clock"></i><div><span>Giờ mở cửa</span>10:00 – 23:00 mỗi ngày</div></li>
                </ul>
                <c:if test="${not restaurantInactive}">
                    <div class="home-info-actions">
                        <a href="${ctx}/themes" class="btn btn-sm btn-glass"><i class="fa-solid fa-wand-magic-sparkles"></i> Chọn chủ đề</a>
                        <a href="${ctx}/menu" class="btn btn-sm btn-glass"><i class="fa-solid fa-wine-glass"></i> Xem thực đơn</a>
                    </div>
                </c:if>
            </aside>
        </div>
    </section>

    <!-- ============ 3 buoc dat ban ============ -->
    <section class="section home-steps-section">
        <div class="container">
            <div class="home-section-head">
                <span class="section-eyebrow"><i class="fa-solid fa-route"></i> Đặt bàn dễ dàng</span>
                <h2 class="section-title">Chỉ ba bước cho một buổi hẹn trọn vẹn</h2>
            </div>
            <div class="home-steps">
                <div class="home-step">
                    <div class="home-step-no">1</div>
                    <h3>Chọn ngày, giờ &amp; bàn</h3>
                    <p>Xem sơ đồ bàn theo thời gian thực, chọn bàn cạnh cửa sổ hay phòng riêng còn trống.</p>
                </div>
                <div class="home-step">
                    <div class="home-step-no">2</div>
                    <h3>Cá nhân hóa buổi hẹn</h3>
                    <p>Thêm chủ đề trang trí, bánh kem, hoa tươi, thực đơn và kịch bản bất ngờ theo ý bạn.</p>
                </div>
                <div class="home-step">
                    <div class="home-step-no">3</div>
                    <h3>Đặt cọc &amp; nhận xác nhận</h3>
                    <p>Quét mã QR để đặt cọc, bàn được giữ ngay và bạn nhận xác nhận qua email.</p>
                </div>
            </div>
        </div>
    </section>

    <!-- ============ Dich vu ============ -->
    <section class="section home-services-section">
        <div class="container">
            <div class="home-section-head">
                <span class="section-eyebrow"><i class="fa-solid fa-gem"></i> Dịch vụ trọn gói</span>
                <h2 class="section-title">Tất cả cho một buổi hẹn hoàn hảo</h2>
                <p class="section-subtitle">Từ bước chọn bàn riêng tư đến trang trí, ẩm thực và lưu giữ kỷ niệm.</p>
            </div>
            <div class="home-services">
                <a class="home-service" href="${ctx}/restaurants">
                    <div class="home-service-icon"><i class="fa-solid fa-chair"></i></div>
                    <h3>Không gian &amp; sơ đồ bàn</h3>
                    <p>Phòng riêng, bàn cạnh cửa sổ, view thành phố. Kiểm tra bàn trống và giữ chỗ ngay.</p>
                    <span class="home-service-link">Xem sơ đồ <i class="fa-solid fa-arrow-right"></i></span>
                </a>
                <a class="home-service" href="${ctx}/themes">
                    <div class="home-service-icon"><i class="fa-solid fa-wand-magic-sparkles"></i></div>
                    <h3>Chủ đề &amp; trang trí</h3>
                    <p>Valentine, cầu hôn, kỷ niệm; tùy chỉnh tông màu, hoa tươi, nến và lối đi LED.</p>
                    <span class="home-service-link">Chọn chủ đề <i class="fa-solid fa-arrow-right"></i></span>
                </a>
                <a class="home-service" href="${ctx}/cakes-gifts">
                    <div class="home-service-icon"><i class="fa-solid fa-cake-candles"></i></div>
                    <h3>Bánh, hoa &amp; quà tặng</h3>
                    <p>Bánh thiết kế riêng kèm lời chúc, hẹn giờ mang ra bất ngờ cùng hoa và thiệp viết tay.</p>
                    <span class="home-service-link">Xem bánh &amp; quà <i class="fa-solid fa-arrow-right"></i></span>
                </a>
                <a class="home-service" href="${ctx}/menu">
                    <div class="home-service-icon"><i class="fa-solid fa-utensils"></i></div>
                    <h3>Thực đơn &amp; combo</h3>
                    <p>Combo cặp đôi ưu đãi, đổi món linh hoạt và cảnh báo dị ứng theo hồ sơ của bạn.</p>
                    <span class="home-service-link">Xem thực đơn <i class="fa-solid fa-arrow-right"></i></span>
                </a>
                <a class="home-service" href="${ctx}/surprises">
                    <div class="home-service-icon"><i class="fa-solid fa-film"></i></div>
                    <h3>Kịch bản bất ngờ</h3>
                    <p>Lên kịch bản cầu hôn, tỏ tình; phát nhạc, video kỷ niệm và đặt nhiếp ảnh gia.</p>
                    <span class="home-service-link">Lên kịch bản <i class="fa-solid fa-arrow-right"></i></span>
                </a>
                <a class="home-service" href="${ctx}/booking/create">
                    <div class="home-service-icon"><i class="fa-solid fa-shield-heart"></i></div>
                    <h3>Hóa đơn minh bạch</h3>
                    <p>Tự tổng hợp chi phí, áp dụng mã giảm giá, đặt cọc qua QR và hoàn cọc rõ ràng.</p>
                    <span class="home-service-link">Bắt đầu đặt bàn <i class="fa-solid fa-arrow-right"></i></span>
                </a>
            </div>
        </div>
    </section>

    <!-- ============ Keu goi dat ban ============ -->
    <c:if test="${not restaurantInactive}">
        <section class="home-cta-section">
            <div class="container">
                <div class="home-cta">
                    <div>
                        <h2>Sẵn sàng cho buổi hẹn đáng nhớ?</h2>
                        <p>Đặt bàn trong vài phút. Cần tư vấn kịch bản riêng, hãy gọi
                            <strong><c:out value="${not empty primaryRestaurant ? primaryRestaurant.phone : '1900 6868'}"/></strong>.</p>
                    </div>
                    <a href="${ctx}/booking/create" class="btn btn-gold btn-lg"><i class="fa-regular fa-calendar-check"></i> Đặt bàn ngay</a>
                </div>
            </div>
        </section>
    </c:if>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
