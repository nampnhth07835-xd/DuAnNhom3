<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: Quan ly hoa & qua tang (Hibernate). Servlet: controller/son/Gift_catalogServlet --%>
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
    .gift-detail-overlay {
        position: fixed;
        inset: 0;
        background: rgba(15, 10, 12, 0.55);
        z-index: 9999;
        display: flex;
        align-items: center;
        justify-content: center;
        padding: 20px;
    }
    .gift-detail-card {
        background: #ffffff;
        color: #1f2937;
        width: 100%;
        max-width: 580px;
        border-radius: 16px;
        box-shadow: 0 24px 60px rgba(0,0,0,0.3);
        overflow: hidden;
        position: relative;
    }
    .gift-detail-img {
        width: 160px; height: 160px; flex-shrink: 0; border-radius: 12px; overflow: hidden;
        background: #f5f0ee; display: flex; align-items: center; justify-content: center;
        color: #aaa; font-size: 2.5rem; position: relative;
    }
    .gift-detail-img img { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
    @media (max-width: 576px) {
        .gift-detail-body { flex-direction: column; }
    }
</style>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
    <div class="flex-between mb-3 flex-wrap gap-sm">
        <div class="flex gap-sm flex-wrap">
            <a href="${ctx}/admin/cake_catalog/hien-thi" class="btn btn-outline btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-cake-candles"></i> Mẫu bánh</a>
            <a href="${ctx}/admin/custom_cake_management/hien-thi" class="btn btn-outline btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-pen-ruler"></i> Đơn bánh &amp; thiết kế riêng</a>
            <a href="${ctx}/admin/gift_catalog/hien-thi" class="btn btn-primary btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-gift"></i> Hoa &amp; quà tặng</a>
        </div>
        <button type="button" class="btn btn-gold btn-sm" onclick="resetForm(); App.openModal('addModal')">
            <i class="fa-solid fa-plus"></i> Thêm quà tặng mới
        </button>
    </div>

    <div class="card mb-3">
        <div class="card-header"><h3 class="mb-0">Bộ lọc tìm kiếm</h3></div>
        <div class="card-body">
            <form action="${ctx}/admin/gift_catalog/search" method="get">
                <div class="filter-grid">
                    <div class="form-group">
                        <label class="form-label">Từ khóa</label>
                        <input type="text" name="keyword" class="form-control"
                               value="<c:out value='${param.keyword}'/>"
                               placeholder="Tìm kiếm theo tên, mô tả quà tặng...">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Danh mục</label>
                        <select class="form-select" name="category">
                            <option value="">-- Tất cả --</option>
                            <option value="FLOWER_BOUQUET" ${param.category == 'FLOWER_BOUQUET' ? 'selected' : ''}>Bó hoa tươi</option>
                            <option value="ROSE_BOX" ${param.category == 'ROSE_BOX' ? 'selected' : ''}>Hộp hoa hồng</option>
                            <option value="GIFT_BOX" ${param.category == 'GIFT_BOX' ? 'selected' : ''}>Hộp quà</option>
                            <option value="CARD" ${param.category == 'CARD' ? 'selected' : ''}>Thiệp</option>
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
                            <c:if test="${isFiltering}"><a href="${ctx}/admin/gift_catalog/hien-thi" class="btn btn-ghost btn-sm">Đặt lại</a></c:if>
                        </div>
                    </div>
                </div>
            </form>
        </div>
    </div>

    <c:if test="${not empty gift_cata}">
    <div class="gift-detail-overlay" onclick="if(event.target === this) window.location.href='${ctx}/admin/gift_catalog/hien-thi'">
        <div class="gift-detail-card">
            <div style="display: flex; justify-content: space-between; align-items: center; padding: 16px 24px; border-bottom: 1px solid #f0e6e8;">
                <h3 style="margin: 0; font-size: 1.1rem; font-weight: 700;">Chi tiết hoa &amp; quà tặng</h3>
                <a href="${ctx}/admin/gift_catalog/hien-thi" title="Đóng" style="font-size: 1.5rem; line-height: 1; color: #888; text-decoration: none;">&times;</a>
            </div>
            <div class="gift-detail-body" style="display: flex; gap: 20px; padding: 24px; align-items: flex-start;">
                <div class="gift-detail-img">
                    <i class="fa-solid fa-gift"></i>
                    <c:if test="${not empty gift_cata.imageUrl}">
                        <img src="${fn:startsWith(gift_cata.imageUrl, 'http') ? gift_cata.imageUrl : ctx += gift_cata.imageUrl}" alt="" onerror="this.remove()">
                    </c:if>
                </div>
                <div style="flex: 1; min-width: 0;">
                    <h4 style="margin: 0 0 6px; font-size: 1.05rem;"><c:out value="${gift_cata.giftName}"/></h4>
                    <div style="color: #6b7280; font-size: 0.85rem; margin-bottom: 8px;">Mã quà tặng: <strong>#${gift_cata.giftId}</strong></div>
                    <div style="margin-bottom: 8px;">
                        <c:choose>
                            <c:when test="${gift_cata.category == 'FLOWER_BOUQUET'}"><span class="badge badge-gold">Bó hoa tươi</span></c:when>
                            <c:when test="${gift_cata.category == 'ROSE_BOX'}"><span class="badge badge-danger">Hộp hoa hồng</span></c:when>
                            <c:when test="${gift_cata.category == 'GIFT_BOX'}"><span class="badge badge-info">Hộp quà</span></c:when>
                            <c:when test="${gift_cata.category == 'CARD'}"><span class="badge badge-primary">Thiệp</span></c:when>
                            <c:otherwise><span class="badge badge-neutral"><c:out value="${gift_cata.category}"/></span></c:otherwise>
                        </c:choose>
                    </div>
                    <div style="margin-bottom: 8px; font-size: 0.95rem;"><strong>Giá bán:</strong> <fmt:formatNumber value="${gift_cata.price}" type="number" groupingUsed="true"/> đ</div>
                    <div style="font-size: 0.9rem; color: #4b5563; word-break: break-word;"><strong>Mô tả:</strong> <c:out value="${not empty gift_cata.description ? gift_cata.description : '—'}"/></div>
                </div>
            </div>
            <div style="display: flex; justify-content: flex-end; gap: 8px; padding: 14px 24px; background: #faf7f8; border-top: 1px solid #f0e6e8;">
                <a href="${ctx}/admin/gift_catalog/hien-thi" class="btn btn-ghost btn-sm">Đóng</a>
            </div>
        </div>
    </div>
    </c:if>

    <div class="card mb-3">
        <div class="card-header flex-between">
            <h3 class="mb-0">Danh mục hoa &amp; quà tặng (${not empty totalCount ? totalCount : listGiftCata.size()})</h3>
            <c:choose>
                <c:when test="${empty totalPages}"><a href="${ctx}/admin/gift_catalog/phan-trang?page=0" class="btn btn-ghost btn-sm"><i class="fa-solid fa-list-ol"></i> Xem theo trang</a></c:when>
                <c:otherwise><a href="${ctx}/admin/gift_catalog/hien-thi" class="btn btn-ghost btn-sm"><i class="fa-solid fa-list"></i> Xem tất cả</a></c:otherwise>
            </c:choose>
        </div>
        <div class="table-responsive">
            <table class="data-table" ${not empty totalPages ? 'data-no-paging' : 'data-pager="page"'}>
                <thead>
                <tr>
                    <th>Sản phẩm</th>
                    <th>Nhóm</th>
                    <th>Giá bán</th>
                    <th style="text-align: right;">Thao tác</th>
                </tr>
                </thead>
                <tbody>
                <c:if test="${empty listGiftCata}">
                    <tr><td colspan="4" class="text-center text-muted" style="padding: 24px;">Không có hoa / quà nào phù hợp.</td></tr>
                </c:if>
                <c:forEach var="gift" items="${listGiftCata}">
                    <tr>
                        <td>
                            <div class="product-cell">
                                <span class="thumb-wrap">
                                    <i class="fa-solid fa-gift"></i>
                                    <c:if test="${not empty gift.imageUrl}"><img src="${fn:startsWith(gift.imageUrl, 'http') ? gift.imageUrl : ctx += gift.imageUrl}" alt="" onerror="this.remove()"></c:if>
                                </span>
                                <div class="product-info">
                                    <strong><c:out value="${gift.giftName}"/></strong>
                                    <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${gift.description}"/></div>
                                </div>
                            </div>
                        </td>
                        <td>
                            <c:choose>
                                <c:when test="${gift.category == 'FLOWER_BOUQUET'}"><span class="badge badge-gold">Bó hoa tươi</span></c:when>
                                <c:when test="${gift.category == 'ROSE_BOX'}"><span class="badge badge-danger">Hộp hoa hồng</span></c:when>
                                <c:when test="${gift.category == 'GIFT_BOX'}"><span class="badge badge-info">Hộp quà</span></c:when>
                                <c:when test="${gift.category == 'CARD'}"><span class="badge badge-primary">Thiệp</span></c:when>
                                <c:otherwise><span class="badge badge-neutral"><c:out value="${gift.category}"/></span></c:otherwise>
                            </c:choose>
                        </td>
                        <td style="white-space: nowrap;"><fmt:formatNumber value="${gift.price}" type="number" groupingUsed="true"/> đ</td>
                        <td style="text-align: right; white-space: nowrap;">
                            <a href="${ctx}/admin/gift_catalog/detail?giftId=${gift.giftId}" class="btn btn-ghost btn-sm" title="Xem chi tiết"><i class="fa-solid fa-eye"></i></a>
                            <a href="${ctx}/admin/gift_catalog/view-update?giftId=${gift.giftId}" class="btn btn-ghost btn-sm" title="Cập nhật"><i class="fa-solid fa-pen"></i></a>
                            <form method="post" action="${ctx}/admin/gift_catalog/delete" style="display: inline;" data-confirm="Xóa hoa/quà này?">
                                <input type="hidden" name="giftId" value="${gift.giftId}">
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
            <form method="get" action="${ctx}/admin/gift_catalog/phan-trang" class="table-pager">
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

    <div class="card" id="giftOrders">
        <div class="card-header"><h3 class="mb-0">Lịch trao hoa &amp; thiệp theo đơn đặt bàn (${listGiftOrders.size()})</h3></div>
        <div class="table-responsive">
            <table class="data-table" data-pager="page2">
                <thead><tr><th>Đơn &amp; quà</th><th>Giá</th><th>Trạng thái</th><th>Thiệp &amp; giờ trao</th></tr></thead>
                <tbody>
                <c:if test="${empty listGiftOrders}">
                    <tr><td colspan="4" class="text-center text-muted" style="padding: 24px;">Chưa có đơn hoa / quà nào.</td></tr>
                </c:if>
                <c:forEach var="go" items="${listGiftOrders}">
                    <tr>
                        <td>
                            <c:choose>
                                <c:when test="${not empty go.bookingId}"><a href="${ctx}/admin/bookings/detail?id=${go.bookingId}"><strong><c:out value="${go.bookingCode}"/></strong></a></c:when>
                                <c:otherwise><strong class="text-muted">Chưa gắn đơn</strong></c:otherwise>
                            </c:choose>
                            · <c:out value="${go.giftCatalog.giftName}"/>
                            <div class="text-muted" style="font-size: 0.78rem;">Đơn quà #${go.giftOrderId}</div>
                            <c:if test="${go.customized}">
                                <div style="font-size: 0.78rem; color: var(--color-primary);">
                                    <i class="fa-solid fa-wand-magic-sparkles"></i>
                                    <c:if test="${not empty go.giftSize}">Cỡ <c:out value="${go.giftSize}"/></c:if>
                                    <c:if test="${not empty go.colorTone}"> · Tông <c:out value="${go.colorTone}"/></c:if>
                                    <c:if test="${not empty go.specialRequest}"><div class="cell-ellipsis" title="<c:out value='${go.specialRequest}'/>"><c:out value="${go.specialRequest}"/></div></c:if>
                                </div>
                            </c:if>
                        </td>
                        <td style="white-space: nowrap;"><fmt:formatNumber value="${go.price}" type="number" groupingUsed="true"/> đ</td>
                        <td style="white-space: nowrap;">
                            <c:set var="progress" value="${go.progressStatus}"/>
                            <%@ include file="/WEB-INF/views/son/progress-badge.jspf" %>
                        </td>
                        <td>
                            <form method="post" action="${ctx}/admin/gift_catalog/update-order" class="flex flex-wrap gap-sm" style="align-items: center;">
                                <input type="hidden" name="giftOrderId" value="${go.giftOrderId}">
                                <input type="text" name="cardMessageContent" class="form-control" style="flex: 1; min-width: 140px; padding: 6px;" maxlength="255" value="<c:out value='${go.cardMessageContent}'/>" placeholder="Lời nhắn trên thiệp">
                                <input type="time" name="deliveryTimeSpot" class="form-control" style="width: 115px; padding: 6px;" value="<c:out value='${go.deliveryTimeSpot}'/>">
                                <button type="submit" class="btn btn-primary btn-sm">Lưu</button>
                            </form>
                        </td>
                    </tr>
                </c:forEach>
                </tbody>
            </table>
        </div>
    </div>
    </main>
</div>

<!-- Modal Thêm quà tặng mới -->
<div id="addModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0">Thêm hoa / quà tặng</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form action="${ctx}/admin/gift_catalog/add" method="post" enctype="multipart/form-data">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên hoa / quà <span class="required">*</span></label>
                    <input type="text" name="giftName" class="form-control" maxlength="150" required>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Nhóm</label>
                        <select name="category" class="form-select">
                            <option value="FLOWER_BOUQUET">Bó hoa tươi</option>
                            <option value="ROSE_BOX">Hộp hoa hồng</option>
                            <option value="GIFT_BOX">Hộp quà</option>
                            <option value="CARD">Thiệp</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giá bán (VNĐ) <span class="required">*</span></label>
                        <input type="number" name="price" class="form-control" min="1000" max="50000000" step="1000" required>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Mô tả</label>
                    <textarea name="description" class="form-textarea" rows="2" maxlength="255"></textarea>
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
                <button type="submit" class="btn btn-primary">Lưu quà tặng</button>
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
