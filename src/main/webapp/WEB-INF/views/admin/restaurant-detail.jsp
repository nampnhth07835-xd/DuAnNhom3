<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between mb-3 flex-wrap gap-sm">
            <div class="flex flex-wrap gap-sm">
                <span class="badge badge-primary"><i class="fa-solid fa-store"></i> Thông tin &amp; ảnh đại diện</span>
            </div>
            <div class="flex gap-sm">
                <a href="${ctx}/admin/parameters?restaurantId=${restaurant.restaurantId}" class="btn btn-outline btn-sm"><i class="fa-solid fa-sliders"></i> Chính sách &amp; tham số</a>
                <a href="${ctx}/admin/areas?restaurantId=${restaurant.restaurantId}" class="btn btn-outline btn-sm"><i class="fa-solid fa-chair"></i> Khu vực &amp; bàn</a>
                <a href="${ctx}/admin/slots?restaurantId=${restaurant.restaurantId}" class="btn btn-outline btn-sm"><i class="fa-regular fa-clock"></i> Khung giờ &amp; lịch trống</a>
                <a href="${ctx}/restaurants/detail?id=${restaurant.restaurantId}" class="btn btn-ghost btn-sm"><i class="fa-solid fa-eye"></i> Xem trang khách</a>
            </div>
        </div>

        <!-- TAB 1: INFO & AVATAR -->
        <div id="restInfoPanel" class="grid grid-2 mb-3" style="align-items: start;">
            <!-- Basic Restaurant Info -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Thông tin nhà hàng</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}/admin/restaurants/detail" data-validate="true" novalidate>
                        <input type="hidden" name="action" value="updateRestaurant">
                        <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">
                        <input type="hidden" name="cuisineType" value="<c:out value='${not empty restaurant.cuisineType ? restaurant.cuisineType : "Fine Dining"}'/>">
                        <input type="hidden" name="avgPricePerCouple" value="${not empty restaurant.avgPricePerCouple ? restaurant.avgPricePerCouple : 1500000}">

                        <div class="form-group">
                            <label class="form-label">Tên nhà hàng <span class="required">*</span></label>
                            <input name="restaurantName" type="text" class="form-control" value="<c:out value='${restaurant.restaurantName}'/>" data-rules="required">
                        </div>
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">SĐT <span class="required">*</span></label>
                                <input name="phone" type="text" class="form-control" value="<c:out value='${restaurant.phone}'/>" data-rules="required">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Email</label>
                                <input name="email" type="email" class="form-control" value="<c:out value='${restaurant.email}'/>" data-rules="email">
                            </div>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Địa chỉ <span class="required">*</span></label>
                            <input name="address" type="text" class="form-control" value="<c:out value='${restaurant.address}'/>" data-rules="required">
                        </div>
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label" for="restCitySelect">Thành phố / tỉnh</label>
                                <select id="restCitySelect" name="city" class="form-select" data-current="<c:out value='${restaurant.city}'/>" data-rules="required"></select>
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="restDistrictSelect">Quận / huyện</label>
                                <select id="restDistrictSelect" name="district" class="form-select" data-current="<c:out value='${restaurant.district}'/>" data-rules="required"></select>
                            </div>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Trạng thái hoạt động</label>
                            <select name="status" class="form-select">
                                <option value="ACTIVE" ${restaurant.status == 'ACTIVE' ? 'selected' : ''}>Đang mở nhận đặt bàn</option>
                                <option value="INACTIVE" ${restaurant.status == 'INACTIVE' ? 'selected' : ''}>Tạm đóng — Ẩn chức năng khách</option>
                            </select>
                        </div>
                        <input type="hidden" name="romanticRating" value="${restaurant.romanticRating}">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu thông tin</button>
                    </form>
                </div>
            </div>

            <!-- Restaurant Avatar / Cover Photo -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Ảnh đại diện nhà hàng</h3></div>
                <div class="card-body">
                    <c:set var="rfLow" value="${fn:toLowerCase(restaurant.featuredImageUrl)}"/>
                    <c:if test="${not empty restaurant.featuredImageUrl and not fn:endsWith(rfLow, '.mp4') and not fn:endsWith(rfLow, '.webm') and not fn:endsWith(rfLow, '.mov') and not fn:endsWith(rfLow, '.m4v') and not fn:endsWith(rfLow, '.ogg')}">
                        <c:set var="rfImg" value="${fn:startsWith(restaurant.featuredImageUrl, 'http') or fn:startsWith(restaurant.featuredImageUrl, '//') ? restaurant.featuredImageUrl : (fn:startsWith(restaurant.featuredImageUrl, '/') ? ctx.concat(restaurant.featuredImageUrl) : ctx.concat('/').concat(restaurant.featuredImageUrl))}"/>
                        <div class="mb-3" style="border-radius: 12px; overflow: hidden; border: 1px solid var(--color-border); height: 180px;">
                            <img src="<c:out value='${rfImg}'/>" alt="<c:out value='${restaurant.restaurantName}'/>"
                                 style="width: 100%; height: 100%; object-fit: cover;"
                                 onerror="this.parentElement.innerHTML='<div class=\'img-placeholder\'><i class=\'fa-regular fa-image\'></i><span>Chưa có ảnh đại diện</span></div>';">
                        </div>
                    </c:if>
                    <form method="post" action="${ctx}/admin/restaurants/detail" enctype="multipart/form-data" class="mb-3" style="display: grid; gap: 10px;">
                        <input type="hidden" name="action" value="addMedia">
                        <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">
                        <input type="hidden" name="mediaType" value="IMAGE">
                        <input type="hidden" name="isFeatured" value="1">
                        <div>
                            <label class="form-label">Tải ảnh đại diện mới (JPG/PNG/WebP)</label>
                            <input name="mediaFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                        </div>
                        <div class="grid grid-2" style="gap: 10px;">
                            <input name="mediaUrl" type="text" class="form-control" placeholder="Hoặc nhập URL ảnh...">
                            <input name="caption" type="text" class="form-control" placeholder="Mô tả ảnh (tùy chọn)">
                        </div>
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-upload"></i> Cập nhật ảnh đại diện</button>
                    </form>

                    <div style="display: grid; gap: 8px;">
                        <c:forEach var="m" items="${mediaList}">
                            <div class="flex-between" style="padding: 8px 10px; border: 1px solid var(--color-border); border-radius: 10px;">
                                <div style="min-width: 0;">
                                    <span class="badge ${m.featured ? 'badge-gold' : 'badge-neutral'}">${m.featured ? 'Ảnh chính ★' : m.mediaType}</span>
                                    <strong style="margin-left: 6px; font-size: 0.85rem;"><c:out value="${not empty m.caption ? m.caption : m.mediaUrl}"/></strong>
                                </div>
                                <form method="post" action="${ctx}/admin/restaurants/detail" data-confirm="Xóa ảnh này?">
                                    <input type="hidden" name="action" value="deleteMedia">
                                    <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">
                                    <input type="hidden" name="mediaId" value="${m.mediaId}">
                                    <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                </form>
                            </div>
                        </c:forEach>
                    </div>
                </div>
            </div>

            <!-- Anh trang dang nhap cua khach: banner trong the + anh nen ca trang -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Ảnh trang đăng nhập</h3></div>
                <div class="card-body">
                    <p class="text-muted" style="font-size: 0.84rem; margin-top: 0;">Banner là ảnh trong thẻ bên trái khung đăng nhập; ảnh nền phủ toàn trang (có lớp màu tối để chữ dễ đọc). Chưa đặt riêng thì dùng ảnh đại diện nhà hàng.</p>
                    <div class="grid grid-2" style="gap: 14px;">
                        <c:forEach var="kind" items="banner,background">
                            <c:set var="cur" value="${kind == 'banner' ? loginBannerCustom : loginBgCustom}"/>
                            <c:set var="shown" value="${not empty cur ? cur : (empty restaurant.featuredImageUrl or restaurant.featuredImageUrl.toLowerCase().matches('.*[.](mp4|webm|mov|m4v|ogg)$') ? '' : restaurant.featuredImageUrl)}"/>
                            <div style="border: 1px solid var(--color-border); border-radius: 12px; padding: 10px; display: grid; gap: 8px; align-content: start;">
                                <strong style="font-size: 0.88rem;">${kind == 'banner' ? 'Banner (ảnh trong thẻ)' : 'Ảnh nền trang'}
                                    <span class="badge ${not empty cur ? 'badge-gold' : 'badge-neutral'}" style="margin-left: 4px;">${not empty cur ? 'Ảnh riêng' : 'Theo ảnh đại diện'}</span></strong>
                                <div style="border-radius: 10px; overflow: hidden; aspect-ratio: 16 / 9; background: #360E1D;">
                                    <c:if test="${not empty shown}">
                                        <img src="${shown.startsWith('http') ? shown : ctx.concat(shown)}" alt="${kind == 'banner' ? 'Banner đăng nhập' : 'Ảnh nền đăng nhập'}"
                                             style="width: 100%; height: 100%; object-fit: cover; display: block;${kind == 'background' ? ' filter: brightness(.55);' : ''}">
                                    </c:if>
                                </div>
                                <form method="post" action="${ctx}/admin/restaurants/detail" enctype="multipart/form-data" style="display: grid; gap: 6px;">
                                    <input type="hidden" name="action" value="setLoginImage">
                                    <input type="hidden" name="kind" value="${kind}">
                                    <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">
                                    <input name="mediaFile" type="file" accept="image/*" class="form-control" style="padding: 6px;">
                                    <input name="mediaUrl" type="text" class="form-control" placeholder="Hoặc nhập URL ảnh...">
                                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-upload"></i> Đổi ${kind == 'banner' ? 'banner' : 'ảnh nền'}</button>
                                </form>
                                <c:if test="${not empty cur}">
                                    <form method="post" action="${ctx}/admin/restaurants/detail" data-confirm="Bỏ ảnh riêng và dùng lại ảnh đại diện nhà hàng?">
                                        <input type="hidden" name="action" value="setLoginImage">
                                        <input type="hidden" name="kind" value="${kind}">
                                        <input type="hidden" name="reset" value="1">
                                        <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="width: 100%;"><i class="fa-solid fa-rotate-left"></i> Dùng ảnh đại diện</button>
                                    </form>
                                </c:if>
                            </div>
                        </c:forEach>
                    </div>
                </div>
            </div>
        </div>
    </main>
</div>

<script>
const VN_LOCATIONS = {
    "Hà Nội": ["Ba Đình", "Hoàn Kiếm", "Tây Hồ", "Long Biên", "Cầu Giấy", "Đống Đa", "Hai Bà Trưng", "Hoàng Mai", "Thanh Xuân", "Hà Đông", "Nam Từ Liêm", "Bắc Từ Liêm"],
    "TP. Hồ Chí Minh": ["Quận 1", "Quận 3", "Quận 4", "Quận 5", "Quận 7", "Quận 10", "Bình Thạnh", "Phú Nhuận", "Tân Bình", "Gò Vấp", "TP. Thủ Đức"],
    "Đà Nẵng": ["Hải Châu", "Thanh Khê", "Sơn Trà", "Ngũ Hành Sơn", "Liên Chiểu", "Cẩm Lệ"],
    "Hải Phòng": ["Hồng Bàng", "Ngô Quyền", "Lê Chân", "Hải An", "Kiến An", "Đồ Sơn"],
    "Cần Thơ": ["Ninh Kiều", "Bình Thủy", "Cái Răng", "Ô Môn", "Thốt Nốt"],
    "Khánh Hòa": ["TP. Nha Trang", "TP. Cam Ranh", "Ninh Hòa"],
    "Lâm Đồng": ["TP. Đà Lạt", "TP. Bảo Lộc", "Đức Trọng"],
    "Thừa Thiên Huế": ["TP. Huế", "Hương Thủy", "Hương Trà"],
    "Quảng Ninh": ["TP. Hạ Long", "TP. Cẩm Phả", "TP. Uông Bí", "TP. Móng Cái"],
    "Bà Rịa - Vũng Tàu": ["TP. Vũng Tàu", "TP. Bà Rịa", "Phú Mỹ"]
};

document.addEventListener('DOMContentLoaded', () => {
    const citySel = document.getElementById('restCitySelect');
    const distSel = document.getElementById('restDistrictSelect');
    if (!citySel || !distSel) return;

    const curCity = (citySel.dataset.current || '').trim();
    const curDist = (distSel.dataset.current || '').trim();

    if (curCity && !VN_LOCATIONS[curCity]) {
        VN_LOCATIONS[curCity] = curDist ? [curDist] : [curCity];
    }

    Object.keys(VN_LOCATIONS).forEach(city => {
        const opt = document.createElement('option');
        opt.value = city;
        opt.textContent = city;
        if (city === curCity) opt.selected = true;
        citySel.appendChild(opt);
    });

    function populateDistricts(selectedDist) {
        const city = citySel.value;
        const list = VN_LOCATIONS[city] || [];
        distSel.innerHTML = '';
        if (selectedDist && !list.includes(selectedDist)) {
            list.unshift(selectedDist);
        }
        list.forEach(d => {
            const opt = document.createElement('option');
            opt.value = d;
            opt.textContent = d;
            if (d === selectedDist) opt.selected = true;
            distSel.appendChild(opt);
        });
    }

    citySel.addEventListener('change', () => populateDistricts(''));
    populateDistricts(curDist);
});
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
