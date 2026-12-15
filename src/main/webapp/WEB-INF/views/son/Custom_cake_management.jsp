<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: Don banh & banh thiet ke rieng (Hibernate). Servlet: controller/son/Custom_cake_managementServlet --%>
<style>
    .thumb-wrap {
        position: relative;
        width: 40px;
        height: 40px;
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
    .cell-ellipsis {
        max-width: 200px;
        overflow: hidden;
        text-overflow: ellipsis;
        white-space: nowrap;
        display: inline-block;
        vertical-align: bottom;
    }
</style>
<c:set var="fwdQuery" value="${requestScope['jakarta.servlet.forward.query_string']}"/>
<c:set var="backUrl" value="/admin/custom_cake_management/${isFiltering ? 'search' : 'hien-thi'}${empty fwdQuery ? '' : '?'}${fwdQuery}"/>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
    <div class="flex-between mb-3 flex-wrap gap-sm">
        <div class="flex gap-sm flex-wrap">
            <a href="${ctx}/admin/cake_catalog/hien-thi" class="btn btn-outline btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-cake-candles"></i> Mẫu bánh</a>
            <a href="${ctx}/admin/custom_cake_management/hien-thi" class="btn btn-primary btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-pen-ruler"></i> Đơn bánh &amp; thiết kế riêng</a>
            <a href="${ctx}/admin/gift_catalog/hien-thi" class="btn btn-outline btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-gift"></i> Hoa &amp; quà tặng</a>
        </div>
        <span class="text-muted" style="font-size: 0.85rem;"><i class="fa-solid fa-cake-candles"></i> Tổng cộng ${listCustomCake.size()} đơn bánh</span>
    </div>
    <div class="card mb-3">
        <div class="card-header"><h3 class="mb-0">Bộ lọc tìm kiếm</h3></div>
        <div class="card-body">
            <form action="${ctx}/admin/custom_cake_management/search" method="get">
            <div class="filter-grid">
                <div class="form-group">
                    <label class="form-label">Từ khóa</label>
                    <input type="text" name="keyword" class="form-control" value="<c:out value='${param.keyword}'/>" placeholder="Tên bánh, chữ viết, màu, mã đơn, tên khách...">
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
                    <input type="text" name="flavor" class="form-control" list="flavorList" value="<c:out value='${param.flavor}'/>" placeholder="-- Tất cả --">
                    <datalist id="flavorList"><c:forEach var="v" items="${flavors}"><option value="<c:out value='${v}'/>"></c:forEach></datalist>
                </div>
                <div class="form-group">
                    <label class="form-label">Kích cỡ</label>
                    <input type="text" name="size" class="form-control" list="sizeList" value="<c:out value='${param.size}'/>" placeholder="-- Tất cả --">
                    <datalist id="sizeList">
                        <option value="14cm"><option value="16cm"><option value="18cm"><option value="2 tầng">
                        <c:forEach var="v" items="${sizes}"><option value="<c:out value='${v}'/>"></c:forEach>
                    </datalist>
                </div>
                <div class="form-group">
                    <label class="form-label">Tiến độ</label>
                    <select class="form-select" name="confirmed">
                        <option value="">-- Tất cả --</option>
                        <option value="IN_PROGRESS" ${param.confirmed == 'IN_PROGRESS' ? 'selected' : ''}>Đang làm (khách đang ngồi)</option>
                        <option value="WAITING" ${param.confirmed == 'WAITING' ? 'selected' : ''}>Chờ làm (chưa check-in)</option>
                        <option value="DONE" ${param.confirmed == 'DONE' ? 'selected' : ''}>Đã xong</option>
                        <option value="CANCELLED" ${param.confirmed == 'CANCELLED' ? 'selected' : ''}>Đơn đã hủy</option>
                    </select>
                </div>
                <div class="form-group" style="flex: 0 0 auto;">
                    <label class="form-label">&nbsp;</label>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                        <c:if test="${isFiltering}"><a href="${ctx}/admin/custom_cake_management/hien-thi" class="btn btn-ghost btn-sm">Đặt lại</a></c:if>
                    </div>
                </div>
            </div>
            </form>
        </div>
    </div>
    <div class="card">
        <div class="card-header"><h3 class="mb-0">Đơn bánh kem theo đơn đặt bàn (${listCustomCake.size()})</h3></div>
        <div class="table-responsive">
            <table class="data-table" data-pager="page">
                <thead>
                <tr>
                    <th style="min-width: 230px;">Đơn bánh</th>
                    <th>Hương vị &amp; cỡ</th>
                    <th>Màu &amp; chữ viết</th>
                    <th>Nến &amp; giờ phục vụ</th>
                    <th>Ảnh mẫu</th>
                    <th>Tiến độ</th>
                    <th style="text-align: right;">Thao tác</th>
                </tr>
                </thead>
                <tbody>
                <c:if test="${empty listCustomCake}">
                    <tr><td colspan="7" class="text-center text-muted" style="padding: 24px;">Không có đơn bánh nào phù hợp.</td></tr>
                </c:if>
                <c:forEach var="custom_cake" items="${listCustomCake}">
                    <c:set var="thumbUrl" value="${not empty custom_cake.cakeCatalog.imageUrl ? custom_cake.cakeCatalog.imageUrl : custom_cake.referenceImageUrl}"/>
                    <c:set var="serveT" value="${fn:substring(custom_cake.servingTime, 0, 5)}"/>
                    <c:set var="surpT" value="${fn:substring(custom_cake.surpriseServingTime, 0, 5)}"/>
                    <tr>
                        <td>
                            <div class="product-cell">
                                <span class="thumb-wrap">
                                    <i class="fa-solid fa-cake-candles"></i>
                                    <c:if test="${not empty thumbUrl}"><img src="${fn:startsWith(thumbUrl, 'http') ? thumbUrl : ctx += thumbUrl}" alt="" onerror="this.remove()"></c:if>
                                </span>
                                <div class="product-info">
                                    <strong><c:out value="${custom_cake.cakeCatalog.cakeName}"/></strong>
                                    <div class="text-muted" style="font-size: 0.75rem;">Mã #${custom_cake.cakeOrderId}
                                        <c:if test="${not empty custom_cake.price}"> · <fmt:formatNumber value="${custom_cake.price}" type="number" groupingUsed="true"/> đ</c:if>
                                    </div>
                                    <div style="font-size: 0.75rem;">
                                        <c:choose>
                                            <c:when test="${not empty custom_cake.bookingId}">
                                                <a href="${ctx}/admin/bookings/detail?id=${custom_cake.bookingId}"><c:out value="${custom_cake.bookingCode}"/></a>
                                                <c:if test="${not empty custom_cake.customerName}"> · <c:out value="${custom_cake.customerName}"/></c:if>
                                            </c:when>
                                            <c:otherwise><span class="text-muted">Chưa gắn đơn đặt bàn</span></c:otherwise>
                                        </c:choose>
                                    </div>
                                </div>
                            </div>
                        </td>
                        <td>
                            <c:out value="${custom_cake.displayFlavor}"/> · <c:out value="${custom_cake.displaySize}"/>
                            <div>
                                <c:choose>
                                    <c:when test="${custom_cake.cakeCatalog.category == 'CUSTOM'}"><span class="badge badge-primary">Thiết kế riêng</span></c:when>
                                    <c:when test="${custom_cake.customized}"><span class="badge badge-info" title="Bánh có sẵn nhưng khách đổi cỡ / cốt / màu / yêu cầu thêm">Mẫu có sẵn · đã chỉnh</span></c:when>
                                    <c:otherwise><span class="badge badge-neutral">Mẫu có sẵn</span></c:otherwise>
                                </c:choose>
                            </div>
                        </td>
                        <td>
                            <c:if test="${not empty custom_cake.cakeColor}"><span class="badge badge-neutral"><c:out value="${custom_cake.cakeColor}"/></span></c:if>
                            <div class="text-muted cell-ellipsis" style="font-size: 0.75rem;" title="<c:out value='${custom_cake.customWrittenText}'/>"><c:out value="${custom_cake.customWrittenText}"/></div>
                            <c:if test="${not empty custom_cake.specialRequest}">
                                <div class="cell-ellipsis" style="font-size: 0.75rem; color: var(--color-primary);" title="<c:out value='${custom_cake.specialRequest}'/>"><i class="fa-regular fa-comment"></i> <c:out value="${custom_cake.specialRequest}"/></div>
                            </c:if>
                        </td>
                        <td>
                            <div><i class="fa-solid fa-fire" style="color: var(--color-accent);"></i> <c:out value="${not empty custom_cake.candleType ? custom_cake.candleType : 'Không dùng nến'}"/></div>
                            <div class="text-muted" style="font-size: 0.75rem;">
                                <c:if test="${not empty serveT}">Phục vụ: <c:out value="${serveT}"/></c:if>
                                <c:if test="${not empty surpT}"><br>Bất ngờ: <c:out value="${surpT}"/></c:if>
                            </div>
                        </td>
                        <td>
                            <span class="thumb-wrap">
                                <i class="fa-solid fa-image"></i>
                                <c:if test="${not empty custom_cake.referenceImageUrl}"><img src="${fn:startsWith(custom_cake.referenceImageUrl, 'http') ? custom_cake.referenceImageUrl : ctx += custom_cake.referenceImageUrl}" alt="" onerror="this.remove()"></c:if>
                            </span>
                        </td>
                        <td style="white-space: nowrap;">
                            <c:set var="progress" value="${custom_cake.progressStatus}"/>
                            <%@ include file="/WEB-INF/views/son/progress-badge.jspf" %>
                        </td>
                        <td style="text-align: right; white-space: nowrap;">
                            <button type="button" class="btn btn-ghost btn-sm" onclick="App.openModal('cakeDetailModal${custom_cake.cakeOrderId}')"><i class="fa-regular fa-eye"></i> Chi tiết</button>
                        </td>
                    </tr>
                </c:forEach>
                </tbody>
            </table>
        </div>
    </div>
    <c:forEach var="custom_cake" items="${listCustomCake}">
        <c:set var="mThumb" value="${not empty custom_cake.referenceImageUrl ? custom_cake.referenceImageUrl : custom_cake.cakeCatalog.imageUrl}"/>
        <div id="cakeDetailModal${custom_cake.cakeOrderId}" class="modal-backdrop">
            <div class="modal-dialog">
                <div class="modal-header">
                    <h3 class="mb-0">Chi tiết đơn bánh #${custom_cake.cakeOrderId}</h3>
                    <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
                </div>
                <div class="modal-body">
                    <div class="flex gap-md" style="align-items: flex-start;">
                        <span class="thumb-wrap" style="width: 72px; height: 72px; border-radius: 14px;">
                            <i class="fa-solid fa-cake-candles" style="font-size: 1.3rem;"></i>
                            <c:if test="${not empty mThumb}"><img src="${fn:startsWith(mThumb, 'http') ? mThumb : ctx += mThumb}" alt="" onerror="this.remove()"></c:if>
                        </span>
                        <div style="flex: 1; min-width: 0;">
                            <h4 style="margin: 0 0 4px;"><c:out value="${custom_cake.cakeCatalog.cakeName}"/></h4>
                            <div class="text-muted" style="font-size: 0.8rem;">
                                Mã #${custom_cake.cakeOrderId}
                                <c:if test="${not empty custom_cake.price}"> · <fmt:formatNumber value="${custom_cake.price}" type="number" groupingUsed="true"/> đ</c:if>
                                <c:if test="${not empty custom_cake.bookingCode}"> · Đơn <c:out value="${custom_cake.bookingCode}"/></c:if>
                            </div>
                        </div>
                    </div>
                    <div class="grid grid-2" style="gap: 12px; margin-top: 18px;">
                        <div class="form-group" style="margin-bottom: 0;">
                            <label class="form-label">Hương vị</label>
                            <div style="font-size: 0.9rem;"><c:out value="${custom_cake.displayFlavor}"/></div>
                        </div>
                        <div class="form-group" style="margin-bottom: 0;">
                            <label class="form-label">Kích cỡ</label>
                            <div style="font-size: 0.9rem;"><c:out value="${custom_cake.displaySize}"/></div>
                        </div>
                        <div class="form-group" style="margin-bottom: 0;">
                            <label class="form-label">Màu bánh</label>
                            <div style="font-size: 0.9rem;"><c:out value="${not empty custom_cake.cakeColor ? custom_cake.cakeColor : '—'}"/></div>
                        </div>
                        <div class="form-group" style="margin-bottom: 0;">
                            <label class="form-label">Loại nến</label>
                            <div style="font-size: 0.9rem;"><c:out value="${not empty custom_cake.candleType ? custom_cake.candleType : 'Không dùng nến'}"/></div>
                        </div>
                        <div class="form-group" style="margin-bottom: 0;">
                            <label class="form-label">Giờ phục vụ</label>
                            <div style="font-size: 0.9rem;"><c:out value="${not empty custom_cake.servingTime ? fn:substring(custom_cake.servingTime, 0, 5) : '—'}"/></div>
                        </div>
                        <div class="form-group" style="margin-bottom: 0;">
                            <label class="form-label">Tiến độ</label>
                            <div>
                                <c:set var="progress" value="${custom_cake.progressStatus}"/>
                                <%@ include file="/WEB-INF/views/son/progress-badge.jspf" %>
                            </div>
                        </div>
                    </div>
                    <c:if test="${not empty custom_cake.specialRequest}">
                        <div class="form-group" style="margin: 12px 0 0;">
                            <label class="form-label">Yêu cầu của khách</label>
                            <div style="font-size: 0.9rem; white-space: pre-line;"><c:out value="${custom_cake.specialRequest}"/></div>
                        </div>
                    </c:if>
                    <form method="post" action="${ctx}/admin/custom_cake_management/update-order" style="margin-top: 16px;">
                        <input type="hidden" name="cakeOrderId" value="${custom_cake.cakeOrderId}">
                        <input type="hidden" name="back" value="<c:out value='${backUrl}'/>">
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group" style="margin-bottom: 0;">
                                <label class="form-label">Chữ viết trên bánh</label>
                                <input type="text" name="customWrittenText" class="form-control" maxlength="255" value="<c:out value='${custom_cake.customWrittenText}'/>">
                            </div>
                            <div class="form-group" style="margin-bottom: 0;">
                                <label class="form-label">Giờ mang bánh bất ngờ</label>
                                <input type="time" name="surpriseServingTime" class="form-control" value="<c:out value='${fn:substring(custom_cake.surpriseServingTime, 0, 5)}'/>">
                            </div>
                        </div>
                        <div class="modal-footer" style="padding-left: 0; padding-right: 0;">
                            <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
                            <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu chữ &amp; giờ</button>
                        </div>
                    </form>
                </div>
            </div>
        </div>
    </c:forEach>
    </main>
</div>
<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
