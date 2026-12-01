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
                <button type="button" id="btnRestTabInfo" class="btn btn-primary btn-sm" onclick="switchRestDetailTab('info')">
                    <i class="fa-solid fa-store"></i> Thông tin &amp; Ảnh đại diện
                </button>
                <button type="button" id="btnRestTabPolicy" class="btn btn-outline btn-sm" onclick="switchRestDetailTab('policy')">
                    <i class="fa-solid fa-shield-halved"></i> Chính sách &amp; Phí dịch vụ
                </button>
            </div>
            <div class="flex gap-sm">
                <a href="${ctx}/admin/areas?restaurantId=${restaurant.restaurantId}" class="btn btn-outline btn-sm"><i class="fa-solid fa-chair"></i> Khu vực &amp; Bàn</a>
                <a href="${ctx}/admin/slots?restaurantId=${restaurant.restaurantId}" class="btn btn-outline btn-sm"><i class="fa-regular fa-clock"></i> Khung giờ &amp; Lịch trống</a>
                <a href="${ctx}/restaurants/detail?id=${restaurant.restaurantId}" class="btn btn-ghost btn-sm"><i class="fa-solid fa-eye"></i> Xem trang khách</a>
            </div>
        </div>

        <!-- TAB 1: INFO & AVATAR -->
        <div id="restInfoPanel" class="grid grid-2 mb-3" style="align-items: start;">
            <!-- Basic Restaurant Info -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Thông tin Nhà hàng</h3></div>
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
                                <label class="form-label" for="restCitySelect">Thành phố / Tỉnh</label>
                                <select id="restCitySelect" name="city" class="form-select" data-current="<c:out value='${restaurant.city}'/>" data-rules="required"></select>
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="restDistrictSelect">Quận / Huyện</label>
                                <select id="restDistrictSelect" name="district" class="form-select" data-current="<c:out value='${restaurant.district}'/>" data-rules="required"></select>
                            </div>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Trạng thái hoạt động</label>
                            <select name="status" class="form-select">
                                <option value="ACTIVE" ${restaurant.status == 'ACTIVE' ? 'selected' : ''}>ACTIVE (Đang mở nhận đặt bàn)</option>
                                <option value="INACTIVE" ${restaurant.status == 'INACTIVE' ? 'selected' : ''}>INACTIVE (Tạm đóng — Ẩn chức năng khách)</option>
                            </select>
                        </div>
                        <input type="hidden" name="romanticRating" value="${restaurant.romanticRating}">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu thông tin</button>
                    </form>
                </div>
            </div>

            <!-- Restaurant Avatar / Cover Photo -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Ảnh đại diện Nhà hàng</h3></div>
                <div class="card-body">
                    <c:if test="${not empty restaurant.featuredImageUrl}">
                        <div class="mb-3" style="border-radius: 12px; overflow: hidden; border: 1px solid var(--color-border); height: 180px;">
                            <img src="${ctx}${restaurant.featuredImageUrl}" alt="<c:out value='${restaurant.restaurantName}'/>"
                                 style="width: 100%; height: 100%; object-fit: cover;">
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
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-upload"></i> Cập nhật Ảnh đại diện</button>
                    </form>

                    <div style="display: grid; gap: 8px;">
                        <c:forEach var="m" items="${mediaList}">
                            <div class="flex-between" style="padding: 8px 10px; border: 1px solid var(--color-border); border-radius: 10px;">
                                <div style="min-width: 0;">
                                    <span class="badge ${m.featured ? 'badge-gold' : 'badge-neutral'}">${m.featured ? 'Ảnh chính ★' : m.mediaType}</span>
                                    <strong style="margin-left: 6px; font-size: 0.85rem;"><c:out value="${not empty m.caption ? m.caption : m.mediaUrl}"/></strong>
                                </div>
                                <form method="post" action="${ctx}/admin/restaurants/detail" onsubmit="return confirm('Xóa ảnh này?');">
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
        </div>

        <!-- TAB 2: POLICY & SERVICE FEES -->
        <div id="restPolicyPanel" class="grid grid-2" style="align-items: start; display: none;">
            <!-- Policy Configuration -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Chính sách Đặt cọc, Hủy &amp; Hoàn tiền</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}/admin/restaurants/detail" data-validate="true" novalidate>
                        <input type="hidden" name="action" value="savePolicy">
                        <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">

                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Tỷ lệ đặt cọc (%) <span class="required">*</span></label>
                                <input name="depositRequirementPercent" type="number" step="1" min="0" max="100" class="form-control"
                                       value="${not empty policy ? policy.depositRequirementPercent : 30}" data-rules="required|nonNegative">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Giữ bàn tạm thời (phút) <span class="required">*</span></label>
                                <input name="maxHoldTimeMinutes" type="number" min="5" max="120" class="form-control"
                                       value="${not empty policy ? policy.maxHoldTimeMinutes : 15}" data-rules="required|positive">
                            </div>
                        </div>

                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Báo hủy trước (giờ) <span class="required">*</span></label>
                                <input name="cancellationLeadHours" type="number" min="0" class="form-control"
                                       value="${not empty policy ? policy.cancellationLeadHours : 24}" data-rules="required|nonNegative">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Tỷ lệ hoàn cọc (%) <span class="required">*</span></label>
                                <input name="refundPercentage" type="number" step="1" min="0" max="100" class="form-control"
                                       value="${not empty policy ? policy.refundPercentage : 100}" data-rules="required|nonNegative">
                            </div>
                        </div>

                        <div class="form-group">
                            <label class="form-label">Điều khoản chi tiết hiển thị cho khách</label>
                            <textarea name="policyTerms" rows="3" class="form-textarea"><c:out value="${policy.policyTerms}"/></textarea>
                        </div>

                        <button type="submit" class="btn btn-gold"><i class="fa-solid fa-shield-check"></i> Lưu chính sách</button>
                    </form>
                </div>
            </div>

            <!-- Service Fees -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Bảng Phụ phí Dịch vụ (${serviceFees.size()})</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}/admin/restaurants/detail" class="grid grid-2 mb-3" style="gap: 10px; align-items: end;" data-validate="true" novalidate>
                        <input type="hidden" name="action" value="addServiceFee">
                        <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">
                        <div>
                            <label class="form-label">Tên khoản phụ phí</label>
                            <input name="feeName" type="text" class="form-control" placeholder="VD: Phí phòng riêng VIP" data-rules="required">
                        </div>
                        <div>
                            <label class="form-label">Mức phí (VNĐ hoặc %)</label>
                            <input name="amount" type="number" step="1" min="0" class="form-control" placeholder="300000" data-rules="required|nonNegative">
                        </div>
                        <label style="display: inline-flex; align-items: center; gap: 6px; font-size: 0.86rem;">
                            <input type="checkbox" name="isPercentage" value="1"> Tính theo % hóa đơn
                        </label>
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-plus"></i> Thêm phụ phí</button>
                    </form>

                    <div class="table-responsive">
                        <table class="data-table">
                            <thead><tr><th>Tên phụ phí</th><th>Mức áp dụng</th><th></th></tr></thead>
                            <tbody>
                                <c:forEach var="f" items="${serviceFees}">
                                    <tr>
                                        <td><c:out value="${f.feeName}"/></td>
                                        <td>
                                            <c:choose>
                                                <c:when test="${f.percentage}">${f.amount}%</c:when>
                                                <c:otherwise><fmt:formatNumber value="${f.amount}" type="number" groupingUsed="true"/> đ</c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td style="text-align: right;">
                                            <form method="post" action="${ctx}/admin/restaurants/detail" onsubmit="return confirm('Xóa phụ phí này?');">
                                                <input type="hidden" name="action" value="deleteServiceFee">
                                                <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">
                                                <input type="hidden" name="feeId" value="${f.feeId}">
                                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                            </form>
                                        </td>
                                    </tr>
                                </c:forEach>
                            </tbody>
                        </table>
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

function switchRestDetailTab(tab) {
    const infoP = document.getElementById('restInfoPanel');
    const polP = document.getElementById('restPolicyPanel');
    const bInfo = document.getElementById('btnRestTabInfo');
    const bPol = document.getElementById('btnRestTabPolicy');
    if (!infoP || !polP || !bInfo || !bPol) return;
    const isInfo = tab === 'info';
    infoP.style.display = isInfo ? 'grid' : 'none';
    polP.style.display = isInfo ? 'none' : 'grid';
    bInfo.className = 'btn btn-sm ' + (isInfo ? 'btn-primary' : 'btn-outline');
    bPol.className = 'btn btn-sm ' + (!isInfo ? 'btn-primary' : 'btn-outline');
}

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
