<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: Quan ly banh (Hibernate). Servlet: controller/son/Cake_catalogServlet --%>
<style>
    .thumb-wrap {
        position: relative;
        width: 44px;
        height: 44px;
        border-radius: 10px;
        overflow: hidden;
        background: var(--color-surface-alt);
        display: inline-flex;
        align-items: center;
        justify-content: center;
        color: var(--color-text-light);
        flex-shrink: 0;
    }
    .thumb-wrap img {
        position: absolute;
        inset: 0;
        width: 100%;
        height: 100%;
        object-fit: cover;
    }
    .product-cell {
        display: flex;
        align-items: center;
        gap: 12px;
        min-width: 0;
    }
    .product-cell .product-info {
        min-width: 0;
    }
    .filter-grid {
        display: flex;
        gap: 12px;
        align-items: flex-end;
        flex-wrap: wrap;
    }
    .filter-grid .form-group {
        flex: 1;
        min-width: 170px;
        margin-bottom: 0;
    }
    .son-detail-img {
        width: 160px;
        height: 160px;
        flex-shrink: 0;
        border-radius: 12px;
        overflow: hidden;
        background: var(--color-surface-alt);
        display: flex;
        align-items: center;
        justify-content: center;
        color: var(--color-text-light);
        font-size: 2.5rem;
        position: relative;
    }
    .son-detail-img img { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
    @media (max-width: 576px) {
        .son-detail-body { flex-direction: column; }
    }
</style>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
    <div class="flex-between mb-3 flex-wrap gap-sm">
        <div class="flex gap-sm flex-wrap">
            <a href="${ctx}/admin/cake_catalog/hien-thi" class="btn btn-primary btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-cake-candles"></i> Mẫu bánh</a>
            <a href="${ctx}/admin/custom_cake_management/hien-thi" class="btn btn-outline btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-pen-ruler"></i> Đơn bánh &amp; thiết kế riêng</a>
            <a href="${ctx}/admin/gift_catalog/hien-thi" class="btn btn-outline btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-gift"></i> Hoa &amp; quà tặng</a>
        </div>
        <button type="button" class="btn btn-primary btn-sm" onclick="resetForm(); App.openModal('addModal')">
            <i class="fa-solid fa-plus"></i> Thêm bánh mới
        </button>
    </div>

    <div class="card mb-3">
        <div class="card-header"><h3 class="mb-0">Bộ lọc tìm kiếm</h3></div>
        <div class="card-body">
            <form action="${ctx}/admin/cake_catalog/search" method="get">
                <div class="filter-grid">
                    <div class="form-group">
                        <label class="form-label">Từ khóa</label>
                        <input type="text" name="keyword" class="form-control" value="<c:out value='${param.keyword}'/>" placeholder="Tìm theo tên bánh, hương vị...">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Danh mục</label>
                        <select class="form-select" name="category">
                            <option value="">-- Tất cả --</option>
                            <c:forEach var="v" items="${categories}">
                                <option value="<c:out value='${v}'/>" ${param.category == v ? 'selected' : ''}>
                                    <c:choose>
                                        <c:when test="${v == 'ANNIVERSARY'}">Kỷ niệm</c:when>
                                        <c:when test="${v == 'VALENTINE'}">Valentine</c:when>
                                        <c:when test="${v == 'BIRTHDAY'}">Sinh nhật</c:when>
                                        <c:when test="${v == 'CUSTOM'}">Tùy chỉnh</c:when>
                                        <c:otherwise><c:out value="${v}"/></c:otherwise>
                                    </c:choose>
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Hương vị</label>
                        <select class="form-select" name="flavor">
                            <option value="">-- Tất cả --</option>
                            <c:forEach var="v" items="${flavors}">
                                <option value="<c:out value='${v}'/>" ${param.flavor == v ? 'selected' : ''}><c:out value="${v}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Kích cỡ</label>
                        <select class="form-select" name="size">
                            <option value="">-- Tất cả --</option>
                            <c:forEach var="v" items="${sizes}">
                                <option value="<c:out value='${v}'/>" ${param.size == v ? 'selected' : ''}><c:out value="${v}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Khoảng giá</label>
                        <select class="form-select" name="priceRange">
                            <option value="">-- Tất cả --</option>
                            <option value="under500" ${param.priceRange == 'under500' ? 'selected' : ''}>Dưới 500.000 đ</option>
                            <option value="500to800" ${param.priceRange == '500to800' ? 'selected' : ''}>500.000 đ - 800.000 đ</option>
                            <option value="above800" ${param.priceRange == 'above800' ? 'selected' : ''}>Trên 800.000 đ</option>
                        </select>
                    </div>
                    <div class="form-group" style="flex: 0 0 auto;">
                        <label class="form-label">&nbsp;</label>
                        <div class="flex gap-sm">
                            <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                            <c:if test="${isFiltering}"><a href="${ctx}/admin/cake_catalog/hien-thi" class="btn btn-ghost btn-sm">Đặt lại</a></c:if>
                        </div>
                    </div>
                </div>
            </form>
        </div>
    </div>

    <c:if test="${not empty cake_cata}">
    <div id="detailModal" class="modal-backdrop open">
        <div class="modal-dialog">
            <div class="modal-header">
                <h3 class="mb-0">Chi tiết mẫu bánh</h3>
                <a href="${ctx}/admin/cake_catalog/hien-thi" class="toast-close" style="font-size: 1.4rem; text-decoration: none;">&times;</a>
            </div>
            <div class="modal-body">
                <div class="son-detail-body" style="display: flex; gap: 20px; align-items: flex-start;">
                    <div class="son-detail-img">
                        <i class="fa-solid fa-cake-candles"></i>
                        <c:if test="${not empty cake_cata.imageUrl}">
                            <img src="${fn:startsWith(cake_cata.imageUrl, 'http') ? cake_cata.imageUrl : ctx += cake_cata.imageUrl}" alt="" onerror="this.remove()">
                        </c:if>
                    </div>
                    <div style="flex: 1; min-width: 0;">
                        <h4 style="margin: 0 0 6px;"><c:out value="${cake_cata.cakeName}"/></h4>
                        <div class="text-muted" style="font-size: 0.85rem; margin-bottom: 8px;">Mã bánh: <strong>#${cake_cata.cakeId}</strong></div>
                        <div style="margin-bottom: 8px;"><span class="badge badge-gold"><c:out value="${cake_cata.category}"/></span></div>
                        <div style="margin-bottom: 6px;"><strong>Hương vị:</strong> <c:out value="${cake_cata.flavor}"/></div>
                        <div style="margin-bottom: 6px;"><strong>Kích cỡ:</strong> <c:out value="${cake_cata.size}"/></div>
                        <div><strong>Giá bán:</strong> <fmt:formatNumber value="${cake_cata.basePrice}" type="number" groupingUsed="true"/> đ</div>
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <a href="${ctx}/admin/cake_catalog/hien-thi" class="btn btn-ghost">Đóng</a>
            </div>
        </div>
    </div>
    </c:if>

    <div class="card">
        <div class="card-header flex-between">
            <h3 class="mb-0">Danh mục bánh sự kiện (${not empty totalCount ? totalCount : listCakeCata.size()})</h3>
            <c:choose>
                <c:when test="${empty totalPages}"><a href="${ctx}/admin/cake_catalog/phan-trang?page=0" class="btn btn-ghost btn-sm"><i class="fa-solid fa-list-ol"></i> Xem theo trang</a></c:when>
                <c:otherwise><a href="${ctx}/admin/cake_catalog/hien-thi" class="btn btn-ghost btn-sm"><i class="fa-solid fa-list"></i> Xem tất cả</a></c:otherwise>
            </c:choose>
        </div>
        <div class="table-responsive">
            <table class="data-table" ${not empty totalPages ? 'data-no-paging' : 'data-pager="page"'}>
                <thead>
                <tr>
                    <th>Sản phẩm</th>
                    <th>Hương vị &amp; cỡ</th>
                    <th>Giá bán</th>
                    <th style="text-align: right;">Thao tác</th>
                </tr>
                </thead>
                <tbody>
                <c:if test="${empty listCakeCata}">
                    <tr><td colspan="4" class="text-center text-muted" style="padding: 24px;">Không có mẫu bánh nào phù hợp.</td></tr>
                </c:if>
                <c:forEach var="cake" items="${listCakeCata}">
                    <tr>
                        <td>
                            <div class="product-cell">
                                <span class="thumb-wrap">
                                    <i class="fa-solid fa-cake-candles"></i>
                                    <c:if test="${not empty cake.imageUrl}"><img src="${fn:startsWith(cake.imageUrl, 'http') ? cake.imageUrl : ctx += cake.imageUrl}" alt="" onerror="this.remove()"></c:if>
                                </span>
                                <div class="product-info">
                                    <strong><c:out value="${cake.cakeName}"/></strong>
                                    <div>
                                        <c:choose>
                                            <c:when test="${cake.category == 'ANNIVERSARY'}"><span class="badge badge-gold">Kỷ niệm</span></c:when>
                                            <c:when test="${cake.category == 'VALENTINE'}"><span class="badge badge-danger">Valentine</span></c:when>
                                            <c:when test="${cake.category == 'BIRTHDAY'}"><span class="badge badge-info">Sinh nhật</span></c:when>
                                            <c:when test="${cake.category == 'CUSTOM'}"><span class="badge badge-primary">Tùy chỉnh</span></c:when>
                                            <c:otherwise><span class="badge badge-neutral"><c:out value="${cake.category}"/></span></c:otherwise>
                                        </c:choose>
                                    </div>
                                </div>
                            </div>
                        </td>
                        <td><c:out value="${cake.flavor}"/> · <c:out value="${cake.size}"/></td>
                        <td style="white-space: nowrap;"><fmt:formatNumber value="${cake.basePrice}" type="number" groupingUsed="true"/> đ</td>
                        <td style="text-align: right; white-space: nowrap;">
                            <a href="${ctx}/admin/cake_catalog/detail?cakeId=${cake.cakeId}" class="btn btn-ghost btn-sm" title="Xem chi tiết"><i class="fa-solid fa-eye"></i></a>
                            <a href="${ctx}/admin/cake_catalog/view-update?cakeId=${cake.cakeId}" class="btn btn-ghost btn-sm" title="Cập nhật"><i class="fa-solid fa-pen"></i></a>
                            <form method="post" action="${ctx}/admin/cake_catalog/delete" style="display: inline;" data-confirm="Xóa mẫu bánh này?">
                                <input type="hidden" name="cakeId" value="${cake.cakeId}">
                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" title="Xóa"><i class="fa-solid fa-trash"></i></button>
                            </form>
                        </td>
                    </tr>
                </c:forEach>
                </tbody>
            </table>
        </div>
        <c:if test="${not empty totalPages}">
            <%-- Che do phan trang phia may chu (Hibernate): cung giao dien thanh phan trang chung (.table-pager), tham so page dem tu 0 --%>
            <form method="get" action="${ctx}/admin/cake_catalog/phan-trang" class="table-pager">
                <span class="pager-info">Trang <strong>${page + 1}</strong> / <strong>${totalPages}</strong> · <strong>${totalCount}</strong> dòng</span>
                <div class="pager-buttons">
                    <button type="submit" name="page" value="${page - 1}" title="Trang trước" ${page <= 0 ? 'disabled' : ''}><i class="fa-solid fa-chevron-left"></i></button>
                    <c:forEach var="i" begin="0" end="${totalPages - 1}">
                        <button type="submit" name="page" value="${i}" class="${i == page ? 'active' : ''}">${i + 1}</button>
                    </c:forEach>
                    <button type="submit" name="page" value="${page + 1}" title="Trang sau" ${page >= totalPages - 1 ? 'disabled' : ''}><i class="fa-solid fa-chevron-right"></i></button>
                </div>
            </form>
        </c:if>
    </div>
    </main>
</div>

<!-- Modal Thêm bánh mới -->
<div id="addModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0">Thêm bánh mới</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form action="${ctx}/admin/cake_catalog/add" method="post" enctype="multipart/form-data">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên bánh <span class="required">*</span></label>
                    <input type="text" name="cakeName" class="form-control" maxlength="150" required>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Danh mục <span class="required">*</span></label>
                        <select name="category" class="form-select" required>
                            <c:forEach var="v" items="${cakeCategories}"><option value="<c:out value='${v}'/>" ${cake_cata.category == v ? 'selected' : ''}><c:out value="${CodeLabels.of(v)}"/></option></c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Hương vị <span class="required">*</span></label>
                        <input type="text" name="flavor" class="form-control" maxlength="50" required>
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Kích cỡ <span class="required">*</span></label>
                        <div style="display: flex; flex-wrap: wrap; gap: 6px 16px; padding-top: 6px;">
                            <c:forEach var="k" items="${cakeSizeKeys}">
                                <label style="display: inline-flex; align-items: center; gap: 6px; font-weight: 500; cursor: pointer;"><input type="checkbox" name="size" value="${k}" ${not empty pickedSizes and pickedSizes.contains(k) ? 'checked' : ''}> <c:out value="${cakeSizeLabels[k]}"/></label>
                            </c:forEach>
                        </div>
                        <span class="son-note">Tick mọi cỡ bán được. Giá cơ bản tính cho cỡ nhỏ nhất đã tick, cỡ lớn hơn cộng phụ thu.</span>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giá bán (VNĐ) <span class="required">*</span></label>
                        <input type="number" name="basePrice" class="form-control" min="1000" max="50000000" step="1000" required>
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group mb-0">
                        <label class="form-label">Tải ảnh lên</label>
                        <input type="file" name="imageFile" class="form-control" accept="image/*">
                    </div>
                    <div class="form-group mb-0">
                        <label class="form-label">Hoặc URL ảnh</label>
                        <input type="text" name="imageUrl" class="form-control" placeholder="/media/... hoặc https://...">
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu bánh</button>
            </div>
        </form>
    </div>
</div>

<script>
    function resetForm() {
        document.querySelector("#addModal form").reset();
    }
</script>
<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
