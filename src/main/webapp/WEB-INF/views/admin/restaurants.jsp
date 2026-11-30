<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/restaurants" class="flex flex-wrap gap-md" style="align-items: flex-end;">
                    <div style="flex: 1; min-width: 240px;">
                        <label class="form-label" for="restKw">Tìm kiếm nhà hàng</label>
                        <input id="restKw" name="keyword" type="text" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="Tên nhà hàng, quận, phong cách ẩm thực...">
                    </div>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Tìm</button>
                        <a href="${ctx}/admin/restaurants" class="btn btn-ghost">Đặt lại</a>
                        <button type="button" class="btn btn-gold" onclick="App.openModal('createRestaurantModal')">
                            <i class="fa-solid fa-plus"></i> Thêm Nhà hàng
                        </button>
                    </div>
                </form>
            </div>
        </div>

        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Danh mục Nhà hàng (${restaurants.size()})</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Nhà hàng &amp; Địa chỉ</th>
                            <th>Ẩm thực</th>
                            <th>Ngân sách cặp đôi</th>
                            <th>Số khu / bàn</th>
                            <th>Đánh giá</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="r" items="${restaurants}">
                            <tr>
                                <td>#${r.restaurantId}</td>
                                <td>
                                    <strong><c:out value="${r.restaurantName}"/></strong>
                                    <div class="text-muted" style="font-size: 0.8rem;">
                                        <c:out value="${r.address}"/>, <c:out value="${r.district}"/>, <c:out value="${r.city}"/> · <c:out value="${r.phone}"/>
                                    </div>
                                </td>
                                <td><span class="badge badge-neutral"><c:out value="${r.cuisineType}"/></span></td>
                                <td><fmt:formatNumber value="${r.avgPricePerCouple}" type="number" groupingUsed="true"/> đ</td>
                                <td>${r.privateAreaCount} khu · ${r.totalTables} bàn</td>
                                <td><span class="badge badge-gold"><i class="fa-solid fa-star"></i> ${r.romanticRating}</span></td>
                                <td><span class="badge ${r.status == 'ACTIVE' ? 'badge-success' : 'badge-danger'}"><c:out value="${r.status}"/></span></td>
                                <td style="text-align: right; white-space: nowrap;">
                                    <a href="${ctx}/admin/restaurants/detail?id=${r.restaurantId}" class="btn btn-primary btn-sm">
                                        <i class="fa-solid fa-gear"></i> Chính sách &amp; Media
                                    </a>
                                    <a href="${ctx}/admin/areas?restaurantId=${r.restaurantId}" class="btn btn-ghost btn-sm">
                                        <i class="fa-solid fa-chair"></i> Sơ đồ bàn
                                    </a>
                                </td>
                            </tr>
                        </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>
    </main>
</div>

<!-- Create Restaurant Modal -->
<div id="createRestaurantModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0">Thêm Nhà hàng mới</h3>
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
                        <label class="form-label">Quận / Huyện <span class="required">*</span></label>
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
                        <input name="avgPricePerCouple" type="number" step="50000" class="form-control" data-rules="required|positive" placeholder="1500000">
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
