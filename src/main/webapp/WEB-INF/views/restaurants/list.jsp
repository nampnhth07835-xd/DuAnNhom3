<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 24px;">
            <div>
                <div class="section-eyebrow"><i class="fa-solid fa-compass"></i> Không gian hẹn hò &amp; sơ đồ bàn</div>
                <h1 class="section-title mb-0">Tìm nhà hàng &amp; phòng riêng cặp đôi</h1>
                <p class="section-subtitle">Chọn không gian phù hợp cho buổi hẹn.</p>
            </div>
            <span class="badge badge-primary" style="font-size: 0.88rem; padding: 8px 16px;">
                <i class="fa-solid fa-store"></i> Tìm thấy <strong>${restaurants.size()}</strong> không gian
            </span>
        </div>

        <!-- Multi-Criteria Filter Panel -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/restaurants">
                    <div class="grid grid-4" style="gap: 14px;">
                        <div>
                            <label class="form-label" for="fKeyword">Từ khóa / tên nhà hàng</label>
                            <input id="fKeyword" name="keyword" type="text" class="form-control"
                                   value="<c:out value='${criteria.keyword}'/>"
                                   placeholder="La Vie en Rose, Hoàn Kiếm...">
                        </div>
                        <div>
                            <label class="form-label" for="fDistrict">Khu vực / quận</label>
                            <select id="fDistrict" name="district" class="form-select">
                                <option value="">Tất cả khu vực</option>
                                <c:forEach var="d" items="${districts}">
                                    <option value="<c:out value='${d}'/>" ${criteria.district == d ? 'selected' : ''}>
                                        <c:out value="${d}"/>
                                    </option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="form-label" for="fCuisine">Phong cách ẩm thực</label>
                            <select id="fCuisine" name="cuisine" class="form-select">
                                <option value="">Tất cả ẩm thực</option>
                                <c:forEach var="cu" items="${cuisines}">
                                    <option value="<c:out value='${cu}'/>" ${criteria.cuisineType == cu ? 'selected' : ''}>
                                        <c:out value="${cu}"/>
                                    </option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="form-label" for="fPrivacy">Mức độ riêng tư</label>
                            <select id="fPrivacy" name="privacy" class="form-select">
                                <option value="">Mọi mức riêng tư</option>
                                <option value="EXCLUSIVE_PRIVATE" ${criteria.privacyLevel == 'EXCLUSIVE_PRIVATE' ? 'selected' : ''}>Phòng riêng tuyệt đối (VIP)</option>
                                <option value="HIGH" ${criteria.privacyLevel == 'HIGH' ? 'selected' : ''}>Riêng tư cao</option>
                                <option value="STANDARD" ${criteria.privacyLevel == 'STANDARD' ? 'selected' : ''}>Không gian tiêu chuẩn</option>
                            </select>
                        </div>
                    </div>

                    <div class="grid grid-4 mt-2" style="gap: 14px;">
                        <div>
                            <label class="form-label" for="fMinPrice">Ngân sách cặp đôi từ (VNĐ)</label>
                            <input id="fMinPrice" name="minPrice" type="number" step="50000" min="0" class="form-control"
                                   value="<c:out value='${criteria.minPrice}'/>" placeholder="VD: 800000">
                        </div>
                        <div>
                            <label class="form-label" for="fMaxPrice">Đến tối đa (VNĐ)</label>
                            <input id="fMaxPrice" name="maxPrice" type="number" step="50000" min="0" class="form-control"
                                   value="<c:out value='${criteria.maxPrice}'/>" placeholder="VD: 2500000">
                        </div>
                        <div class="flex gap-sm">
                            <div style="flex: 1;">
                                <label class="form-label" for="fMinTables">Số bàn từ</label>
                                <input id="fMinTables" name="minTables" type="number" min="0" class="form-control"
                                       value="<c:out value='${criteria.minTables}'/>" placeholder="1">
                            </div>
                            <div style="flex: 1;">
                                <label class="form-label" for="fMaxTables">Đến</label>
                                <input id="fMaxTables" name="maxTables" type="number" min="0" class="form-control"
                                       value="<c:out value='${criteria.maxTables}'/>" placeholder="50">
                            </div>
                        </div>
                        <div>
                            <label class="form-label" for="fSort">Sắp xếp theo</label>
                            <select id="fSort" name="sortBy" class="form-select">
                                <option value="rating_desc" ${criteria.sortBy == 'rating_desc' ? 'selected' : ''}>Đánh giá lãng mạn cao nhất</option>
                                <option value="price_asc" ${criteria.sortBy == 'price_asc' ? 'selected' : ''}>Giá cặp đôi: Thấp đến cao</option>
                                <option value="price_desc" ${criteria.sortBy == 'price_desc' ? 'selected' : ''}>Giá cặp đôi: Cao đến thấp</option>
                                <option value="popular" ${criteria.sortBy == 'popular' ? 'selected' : ''}>Phổ biến nhất</option>
                            </select>
                        </div>
                    </div>

                    <!-- Quick Attribute Checkboxes -->
                    <div class="flex-between flex-wrap gap-md mt-2" style="padding-top: 14px; border-top: 1px solid var(--color-border);">
                        <div class="flex flex-wrap gap-sm">
                            <label class="badge ${criteria.privateRoomOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 7px 14px;">
                                <input type="checkbox" name="privateRoom" value="1" ${criteria.privateRoomOnly ? 'checked' : ''}>
                                <i class="fa-solid fa-door-closed"></i> Phòng riêng cặp đôi
                            </label>
                            <label class="badge ${criteria.balconyOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 7px 14px;">
                                <input type="checkbox" name="balcony" value="1" ${criteria.balconyOnly ? 'checked' : ''}>
                                <i class="fa-solid fa-moon"></i> Khu vực ban công
                            </label>
                            <label class="badge ${criteria.windowSideOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 7px 14px;">
                                <input type="checkbox" name="windowSide" value="1" ${criteria.windowSideOnly ? 'checked' : ''}>
                                <i class="fa-regular fa-window-maximize"></i> Cạnh cửa sổ
                            </label>
                            <label class="badge ${criteria.cityViewOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 7px 14px;">
                                <input type="checkbox" name="cityView" value="1" ${criteria.cityViewOnly ? 'checked' : ''}>
                                <i class="fa-solid fa-city"></i> View thành phố
                            </label>
                            <label class="badge ${criteria.curtainDividerOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 7px 14px;">
                                <input type="checkbox" name="curtain" value="1" ${criteria.curtainDividerOnly ? 'checked' : ''}>
                                <i class="fa-solid fa-shield-heart"></i> Rèm / vách ngăn riêng tư
                            </label>
                        </div>

                        <div class="flex gap-sm">
                            <a href="${ctx}/restaurants" class="btn btn-ghost btn-sm">Xóa bộ lọc</a>
                            <button type="submit" class="btn btn-primary btn-sm">
                                <i class="fa-solid fa-magnifying-glass"></i> Áp dụng lọc
                            </button>
                        </div>
                    </div>
                </form>
            </div>
        </div>

        <!-- Restaurant Cards Grid -->
        <c:choose>
            <c:when test="${empty restaurants}">
                <div class="card">
                    <div class="card-body text-center" style="padding: 56px 24px;">
                        <div class="feature-icon" style="margin: 0 auto 14px;"><i class="fa-solid fa-magnifying-glass"></i></div>
                        <h3>Chưa tìm thấy nhà hàng phù hợp bộ lọc</h3>
                        <p class="text-muted">Hãy thử nới rộng khoảng giá, số bàn hoặc bỏ bớt tiêu chí lọc để khám phá thêm không gian lãng mạn.</p>
                        <a href="${ctx}/restaurants" class="btn btn-primary">Xem tất cả nhà hàng</a>
                    </div>
                </div>
            </c:when>
            <c:otherwise>
                <div class="grid grid-3">
                    <c:forEach var="r" items="${restaurants}">
                        <article class="card card-hover hover-pick-card" style="display: flex; flex-direction: column;">
                            <!-- Cover Area with Romantic Fallback Gradient -->
                            <div style="position: relative; height: 210px; background: linear-gradient(135deg, #4B1225 0%, #8E2546 55%, #C8A26A 100%); overflow: hidden;">
                                <c:set var="rFeatLow" value="${fn:toLowerCase(r.featuredImageUrl)}"/>
                                <c:if test="${not empty r.featuredImageUrl and not fn:endsWith(rFeatLow, '.mp4') and not fn:endsWith(rFeatLow, '.webm') and not fn:endsWith(rFeatLow, '.mov') and not fn:endsWith(rFeatLow, '.m4v') and not fn:endsWith(rFeatLow, '.ogg')}">
                                    <c:set var="rFeatImg" value="${fn:startsWith(r.featuredImageUrl, 'http') or fn:startsWith(r.featuredImageUrl, '//') ? r.featuredImageUrl : (fn:startsWith(r.featuredImageUrl, '/') ? ctx.concat(r.featuredImageUrl) : ctx.concat('/').concat(r.featuredImageUrl))}"/>
                                    <img src="<c:out value='${rFeatImg}'/>" alt="<c:out value='${r.restaurantName}'/>"
                                         style="width: 100%; height: 100%; object-fit: cover;"
                                         onerror="this.style.display='none';">
                                </c:if>
                                <span class="badge badge-gold" style="position: absolute; top: 14px; left: 14px; backdrop-filter: blur(8px);">
                                    <i class="fa-solid fa-star"></i> <c:out value="${r.romanticRating}"/>
                                </span>
                                <span class="badge" style="position: absolute; bottom: 14px; left: 14px; background: rgba(27,18,22,0.78); color: #FFF;">
                                    <c:out value="${r.cuisineType}"/>
                                </span>
                                <div class="hover-pick-bar">
                                    <a href="${ctx}/restaurants/detail?id=${r.restaurantId}#floorPlanSection" class="btn btn-primary btn-sm">
                                        <i class="fa-solid fa-calendar-plus"></i> Xem sơ đồ &amp; chọn bàn
                                    </a>
                                </div>
                                <button type="button"
                                        class="fav-btn"
                                        data-restaurant-id="${r.restaurantId}"
                                        title="Lưu nhà hàng yêu thích"
                                        style="position: absolute; top: 12px; right: 12px; width: 38px; height: 38px; border-radius: 50%; border: none; background: rgba(255,255,255,0.92); color: ${r.favorited ? '#B92B38' : '#665B60'}; cursor: pointer; display: inline-flex; align-items: center; justify-content: center; box-shadow: var(--shadow-xs);">
                                    <i class="${r.favorited ? 'fa-solid' : 'fa-regular'} fa-heart"></i>
                                </button>
                            </div>

                            <div class="card-body" style="flex: 1; display: flex; flex-direction: column;">
                                <h3 style="font-size: 1.25rem; margin-bottom: 6px;">
                                    <a href="${ctx}/restaurants/detail?id=${r.restaurantId}" style="color: var(--color-text);">
                                        <c:out value="${r.restaurantName}"/>
                                    </a>
                                </h3>
                                <div class="text-muted" style="font-size: 0.85rem; margin-bottom: 12px;">
                                    <i class="fa-solid fa-location-dot" style="color: var(--color-primary);"></i>
                                    <c:out value="${r.address}"/>, <c:out value="${r.district}"/>, <c:out value="${r.city}"/>
                                </div>

                                <div class="flex flex-wrap gap-sm mb-2">
                                    <span class="badge badge-neutral"><i class="fa-solid fa-chair"></i> ${r.totalTables} bàn</span>
                                    <c:if test="${r.privateAreaCount > 0}">
                                        <span class="badge badge-primary"><i class="fa-solid fa-lock"></i> ${r.privateAreaCount} khu riêng tư</span>
                                    </c:if>
                                    <span class="badge badge-info"><i class="fa-regular fa-comment-dots"></i> ${r.reviewCount} đánh giá</span>
                                </div>

                                <div style="margin-top: auto; padding-top: 14px; border-top: 1px solid var(--color-border);" class="flex-between">
                                    <div>
                                        <div class="text-muted" style="font-size: 0.74rem;">Trung bình / cặp đôi</div>
                                        <strong style="color: var(--color-primary); font-size: 1.05rem;">
                                            <fmt:formatNumber value="${r.avgPricePerCouple}" type="number" groupingUsed="true"/> đ
                                        </strong>
                                    </div>
                                    <a href="${ctx}/restaurants/detail?id=${r.restaurantId}" class="btn btn-primary btn-sm">
                                        Xem sơ đồ bàn &rarr;
                                    </a>
                                </div>
                            </div>
                        </article>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>
    </div>
</main>

<script>
document.addEventListener('DOMContentLoaded', () => {
    document.querySelectorAll('.fav-btn').forEach(btn => {
        btn.addEventListener('click', async () => {
            const restaurantId = btn.dataset.restaurantId;
            const body = new URLSearchParams({ restaurantId });
            try {
                const res = await App.fetchJson('/api/favorites/restaurant', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: body.toString()
                });
                const isFav = res.data && res.data.favorited;
                btn.style.color = isFav ? '#B92B38' : '#665B60';
                btn.innerHTML = isFav ? '<i class="fa-solid fa-heart"></i>' : '<i class="fa-regular fa-heart"></i>';
                App.toast(res.message, 'success');
            } catch (err) {
                // 401 handled automatically by App.fetchJson
            }
        });
    });
});
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
