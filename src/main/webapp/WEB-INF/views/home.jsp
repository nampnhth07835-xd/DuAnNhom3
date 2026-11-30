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
                    <a href="${ctx}/booking/create" class="btn btn-gold btn-lg"><i class="fa-regular fa-calendar-check"></i> Bắt đầu Đặt bàn</a>
                    <a href="${ctx}/restaurants" class="btn btn-lg" style="background: rgba(255,255,255,0.12); color: #FFF; border-color: rgba(255,255,255,0.28);">
                        <i class="fa-solid fa-magnifying-glass"></i> Khám phá Không gian
                    </a>
                </div>
            </div>

            <!-- Single-Restaurant Quick Booking Card -->
            <div class="hero-card">
                <div class="flex-between mb-2">
                    <span style="font-family: var(--font-display); font-size: 1.25rem; font-weight: 700;">
                        <c:choose>
                            <c:when test="${not empty primaryRestaurant}"><c:out value="${primaryRestaurant.restaurantName}"/></c:when>
                            <c:otherwise>Đặt bàn Lãng mạn nhanh</c:otherwise>
                        </c:choose>
                    </span>
                    <c:choose>
                        <c:when test="${dbConnected}">
                            <span class="badge badge-success"><i class="fa-solid fa-circle-check"></i> SQL Server Online</span>
                        </c:when>
                        <c:otherwise>
                            <span class="badge badge-warning"><i class="fa-solid fa-database"></i> Chờ cấu hình DB</span>
                        </c:otherwise>
                    </c:choose>
                </div>

                <form method="get" action="${ctx}/restaurants" style="display: grid; gap: 12px;">
                    <div class="grid grid-2" style="gap: 10px;">
                        <input name="bookingDate" type="date" class="form-control" style="background: rgba(255,255,255,0.96);">
                        <select name="privacy" class="form-select" style="background: rgba(255,255,255,0.96);">
                            <option value="">Tất cả không gian</option>
                            <option value="EXCLUSIVE_PRIVATE">Phòng riêng VIP</option>
                            <option value="HIGH">Riêng tư cao</option>
                            <option value="STANDARD">Tiêu chuẩn</option>
                        </select>
                    </div>
                    <div class="flex flex-wrap gap-sm" style="font-size: 0.82rem; color: #FFF;">
                        <label style="display: inline-flex; align-items: center; gap: 5px; cursor: pointer;">
                            <input type="checkbox" name="windowSide" value="1"> Cạnh cửa sổ
                        </label>
                        <label style="display: inline-flex; align-items: center; gap: 5px; cursor: pointer;">
                            <input type="checkbox" name="cityView" value="1"> View thành phố
                        </label>
                        <label style="display: inline-flex; align-items: center; gap: 5px; cursor: pointer;">
                            <input type="checkbox" name="curtain" value="1"> Rèm riêng tư
                        </label>
                    </div>
                    <button type="submit" class="btn btn-gold w-full">
                        <i class="fa-solid fa-chair"></i> Xem Sơ đồ bàn &amp; Chọn chỗ
                    </button>
                </form>

                <div class="mt-2">
                    <button type="button" id="btnCheckHealth" class="btn btn-sm w-full"
                            style="background: rgba(255,255,255,0.1); color: #F0CFA0; border-color: rgba(240,207,160,0.3);">
                        <i class="fa-solid fa-heart-pulse"></i> Kiểm tra kết nối RomanticDiningStore
                    </button>
                </div>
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
                    <a href="${ctx}/restaurants" class="btn btn-primary">Xem sơ đồ bàn &rarr;</a>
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
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-chair"></i></div><h3>Không gian &amp; Sơ đồ bàn thực tế</h3><p class="text-muted mb-0">Lọc phòng riêng VIP, ban công view thành phố, bàn cạnh cửa sổ, kiểm tra lịch trống và giữ chỗ tạm thời ngay lập tức.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-wand-magic-sparkles"></i></div><h3>Chủ đề &amp; Trang trí cá nhân hóa</h3><p class="text-muted mb-0">Chọn chủ đề Valentine, Cầu hôn, Kỷ niệm; tùy chỉnh tông màu, hoa tươi, nến, lối đi LED và duyệt mẫu thiết kế trực tiếp.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-cake-candles"></i></div><h3>Bánh sự kiện, Hoa &amp; Quà tặng</h3><p class="text-muted mb-0">Đặt bánh thiết kế riêng kèm lời chúc, loại nến, hẹn giờ mang bánh bất ngờ cùng bó hoa tươi và thiệp viết tay.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-utensils"></i></div><h3>Thực đơn, Combo &amp; Cảnh báo dị ứng</h3><p class="text-muted mb-0">Đặt combo cặp đôi ưu đãi theo khung giờ, đổi món linh hoạt, gọi thêm món lẻ và tự động cảnh báo dị ứng theo hồ sơ cặp đôi.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-film"></i></div><h3>Kịch bản bất ngờ, Nhạc &amp; Chụp ảnh</h3><p class="text-muted mb-0">Lên kịch bản cầu hôn/tỏ tình với mã bảo mật riêng, phát nhạc &amp; video kỷ niệm trên máy chiếu và đặt nhiếp ảnh gia.</p></div></div>
                <div class="card card-hover"><div class="card-body"><div class="feature-icon"><i class="fa-solid fa-shield-heart"></i></div><h3>Minh bạch hóa đơn &amp; Hoàn cọc</h3><p class="text-muted mb-0">Tổng hợp chi phí tự động, áp dụng mã giảm giá cặp đôi, thanh toán VNPAY / MoMo / ZaloPay / Thẻ và hoàn cọc minh bạch.</p></div></div>
            </div>
        </div>
    </section>
</main>

<script>
document.addEventListener('DOMContentLoaded', () => {
    const btn = document.getElementById('btnCheckHealth');
    if (!btn) return;
    btn.addEventListener('click', async () => {
        btn.disabled = true;
        try {
            const res = await App.fetchJson('/api/health');
            const count = res.data ? res.data.tableCount : 0;
            App.toast('SQL Server sẵn sàng! Đã tìm thấy ' + count + '/54 bảng trong RomanticDiningStore.', 'success');
        } catch (err) {
            App.toast(err.message || 'Chưa kết nối được SQL Server.', 'error');
        } finally {
            btn.disabled = false;
        }
    });
});
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
