<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Thông tin nhà hàng &amp; chính sách</h3>
                <c:if test="${not empty restaurants}">
                    <c:set var="r" value="${restaurants[0]}"/>
                    <div class="flex flex-wrap gap-sm">
                        <a href="${ctx}/admin/restaurants/detail?id=${r.restaurantId}" class="btn btn-primary btn-sm">
                            <i class="fa-solid fa-gear"></i> Chính sách &amp; media
                        </a>
                        <a href="${ctx}/admin/areas?restaurantId=${r.restaurantId}" class="btn btn-ghost btn-sm">
                            <i class="fa-solid fa-chair"></i> Sơ đồ bàn
                        </a>
                    </div>
                </c:if>
            </div>
            <div class="card-body">
                <c:choose>
                    <c:when test="${empty restaurants}">
                        <p class="text-muted mb-0">Chưa có dữ liệu nhà hàng.</p>
                    </c:when>
                    <c:otherwise>
                        <c:set var="r" value="${restaurants[0]}"/>
                        <div class="flex-between flex-wrap gap-md mb-3">
                            <div>
                                <h2 class="mb-1" style="font-size: 1.5rem;"><c:out value="${r.restaurantName}"/></h2>
                                <div class="text-muted" style="font-size: 0.9rem;">
                                    <i class="fa-solid fa-location-dot" style="color: var(--color-primary);"></i>
                                    <c:out value="${r.address}"/>, <c:out value="${r.district}"/>, <c:out value="${r.city}"/>
                                    &middot; <i class="fa-solid fa-phone" style="color: var(--color-primary);"></i> <c:out value="${r.phone}"/>
                                </div>
                            </div>
                            <div class="flex flex-wrap gap-sm">
                                <span class="badge ${r.status == 'ACTIVE' ? 'badge-success' : 'badge-danger'}"><c:out value="${r.status}"/></span>
                            </div>
                        </div>
                        <div class="grid grid-2" style="gap: 14px;">
                            <div class="kpi-card">
                                <div>
                                    <div class="kpi-label">Quy mô không gian</div>
                                    <div class="kpi-value" style="font-size: 1.25rem;">${r.privateAreaCount} khu · ${r.totalTables} bàn</div>
                                </div>
                            </div>
                            <div class="kpi-card">
                                <div>
                                    <div class="kpi-label">Đánh giá lãng mạn</div>
                                    <div class="kpi-value" style="font-size: 1.25rem; color: var(--color-accent-dark);">${r.romanticRating} / 5.0</div>
                                </div>
                            </div>
                        </div>
                    </c:otherwise>
                </c:choose>
            </div>
        </div>
    </main>
</div>

<!-- Create Restaurant Modal -->
<div id="createRestaurantModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0">Thêm nhà hàng mới</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/restaurants" data-validate="true" novalidate>
            <input type="hidden" name="action" value="createRestaurant">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên nhà hàng <span class="required">*</span></label>
                    <input name="restaurantName" type="text" class="form-control" data-rules="required" placeholder="VD: Château Lumière">
                </div>
                <div class="grid grid-2" style="gap: 14px;">
                    <div class="form-group">
                        <label class="form-label">Số điện thoại <span class="required">*</span></label>
                        <input name="phone" type="text" class="form-control" data-rules="required" placeholder="0243888999">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Email liên hệ</label>
                        <input name="email" type="email" class="form-control" data-rules="email">
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Địa chỉ chi tiết <span class="required">*</span></label>
                    <input name="address" type="text" class="form-control" data-rules="required" placeholder="Số nhà, đường...">
                </div>
                <div class="grid grid-2" style="gap: 14px;">
                    <div class="form-group">
                        <label class="form-label">Quận / huyện <span class="required">*</span></label>
                        <input name="district" type="text" class="form-control" data-rules="required" placeholder="VD: Hoàn Kiếm">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Thành phố <span class="required">*</span></label>
                        <input name="city" type="text" class="form-control" data-rules="required" value="Hà Nội">
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 14px;">
                    <div class="form-group mb-0">
                        <label class="form-label">Ẩm thực <span class="required">*</span></label>
                        <input name="cuisineType" type="text" class="form-control" data-rules="required" placeholder="French, Italian, Fusion...">
                    </div>
                    <div class="form-group mb-0">
                        <label class="form-label">Ngân sách TB / cặp đôi (VNĐ) <span class="required">*</span></label>
                        <input name="avgPricePerCouple" type="number" step="1000" min="1000" max="100000000" class="form-control" data-rules="required|positive" placeholder="1500000">
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-plus"></i> Tạo nhà hàng</button>
            </div>
        </form>
    </div>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
