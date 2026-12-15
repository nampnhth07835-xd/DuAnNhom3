<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: Quan ly danh gia & anh ky niem (Hibernate). Servlet: controller/son/Booking_reviewsServlet --%>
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
        max-width: 220px;
        overflow: hidden;
        text-overflow: ellipsis;
        white-space: nowrap;
        display: inline-block;
        vertical-align: bottom;
    }
    .photo-grid { display: flex; flex-wrap: wrap; gap: 8px; }
    .photo-grid a { width: 96px; height: 96px; border-radius: 10px; overflow: hidden; display: block; background: var(--color-surface-alt); }
    .photo-grid img { width: 100%; height: 100%; object-fit: cover; }
    .rating-row { display: flex; justify-content: space-between; font-size: 0.88rem; padding: 4px 0; border-bottom: 1px dashed var(--color-border, #eee); }
    .rating-row .stars { color: var(--color-accent); letter-spacing: 1px; }
    .review-quote { background: var(--color-surface-alt); border-radius: 10px; padding: 10px 12px; font-size: 0.9rem; white-space: pre-wrap; word-break: break-word; }
</style>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
    <div class="flex-between mb-3 flex-wrap gap-sm">
        <div class="flex gap-sm flex-wrap">
            <a href="${ctx}/admin/review_photo/hien-thi" class="btn btn-primary btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-star"></i> Đánh giá</a>
            <a href="${ctx}/admin/customer_complaints/hien-thi" class="btn btn-outline btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-triangle-exclamation"></i> Khiếu nại &amp; bồi hoàn</a>
        </div>
        <span class="text-muted" style="font-size: 0.85rem;"><i class="fa-solid fa-star"></i> Tổng cộng ${listBookingReview.size()} đánh giá</span>
    </div>

    <div class="card mb-3">
        <div class="card-header"><h3 class="mb-0">Bộ lọc tìm kiếm đánh giá</h3></div>
        <div class="card-body">
            <form action="${ctx}/admin/review_photo/search" method="get">
                <div class="filter-grid">
                    <div class="form-group">
                        <label class="form-label">Từ khóa</label>
                        <input type="text" name="keyword" value="<c:out value='${param.keyword}'/>" class="form-control"
                               placeholder="Mã đánh giá, mã đơn, tên khách, nội dung...">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Số sao</label>
                        <select class="form-select" name="rating">
                            <option value="">-- Tất cả --</option>
                            <option value="5" ${param.rating == '5' ? 'selected' : ''}>5 sao</option>
                            <option value="4" ${param.rating == '4' ? 'selected' : ''}>4 sao</option>
                            <option value="3" ${param.rating == '3' ? 'selected' : ''}>3 sao</option>
                            <option value="2" ${param.rating == '2' ? 'selected' : ''}>2 sao</option>
                            <option value="1" ${param.rating == '1' ? 'selected' : ''}>1 sao</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Tiêu chí</label>
                        <select class="form-select" name="criteria">
                            <option value="">Tổng thể (mặc định)</option>
                            <option value="overall" ${param.criteria == 'overall' ? 'selected' : ''}>Tổng thể</option>
                            <option value="privacy" ${param.criteria == 'privacy' ? 'selected' : ''}>Riêng tư</option>
                            <option value="food" ${param.criteria == 'food' ? 'selected' : ''}>Món ăn</option>
                            <option value="decor" ${param.criteria == 'decor' ? 'selected' : ''}>Trang trí</option>
                            <option value="service" ${param.criteria == 'service' ? 'selected' : ''}>Phục vụ</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Trạng thái phản hồi</label>
                        <select class="form-select" name="isResponded">
                            <option value="">-- Tất cả --</option>
                            <option value="1" ${param.isResponded == '1' ? 'selected' : ''}>Đã phản hồi</option>
                            <option value="0" ${param.isResponded == '0' ? 'selected' : ''}>Chưa phản hồi</option>
                        </select>
                    </div>
                    <div class="form-group" style="flex: 0 0 auto;">
                        <label class="form-label">&nbsp;</label>
                        <div class="flex gap-sm">
                            <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                            <c:if test="${isFiltering}"><a href="${ctx}/admin/review_photo/hien-thi" class="btn btn-ghost btn-sm">Đặt lại</a></c:if>
                        </div>
                    </div>
                </div>
            </form>
        </div>
    </div>

    <div class="card">
        <div class="card-header"><h3 class="mb-0">Đánh giá &amp; ảnh kỷ niệm (${listBookingReview.size()})</h3></div>
        <div class="table-responsive">
            <table class="data-table" data-pager="page">
                <thead>
                <tr>
                    <th>Ảnh</th>
                    <th>Đánh giá</th>
                    <th>Điểm</th>
                    <th>Nhận xét</th>
                    <th>Phản hồi</th>
                    <th>Thời gian</th>
                    <th style="text-align: right;">Thao tác</th>
                </tr>
                </thead>
                <tbody>
                <c:forEach var="rv" items="${listBookingReview}">
                    <c:set var="rvDate" value="${fn:replace(fn:substringBefore(rv.createdAt, '.'), 'T', ' ')}"/>
                    <c:if test="${empty rvDate}"><c:set var="rvDate" value="${fn:replace(rv.createdAt, 'T', ' ')}"/></c:if>
                    <c:set var="rvPhotos" value="${photosByReviewId[rv.reviewId]}"/>
                    <tr>
                        <td>
                            <c:choose>
                                <c:when test="${not empty rvPhotos}">
                                    <c:set var="p0" value="${rvPhotos[0]}"/>
                                    <span class="thumb-wrap" title="${fn:length(rvPhotos)} ảnh">
                                        <i class="fa-solid fa-image"></i>
                                        <img src="${fn:startsWith(p0, 'http') ? p0 : ctx += p0}" alt="" onerror="this.remove()">
                                    </span>
                                </c:when>
                                <c:otherwise>
                                    <span class="text-muted">—</span>
                                </c:otherwise>
                            </c:choose>
                        </td>
                        <td>
                            <strong>Mã #${rv.reviewId}</strong>
                            <div style="font-size: 0.78rem;">
                                <c:choose>
                                    <c:when test="${not empty rv.bookingCode}"><a href="${ctx}/admin/bookings/detail?id=${rv.bookingId}"><c:out value="${rv.bookingCode}"/></a></c:when>
                                    <c:otherwise>Booking #${rv.bookingId}</c:otherwise>
                                </c:choose>
                            </div>
                            <div class="text-muted" style="font-size: 0.75rem;" data-cust-uid="${rv.userId}"><c:out value="${rv.customerName}"/></div>
                        </td>
                        <td style="white-space: nowrap;">
                            <strong style="color: var(--color-accent);"><i class="fa-solid fa-star"></i> <fmt:formatNumber value="${rv.averageRating}" type="number" maxFractionDigits="1" groupingUsed="false"/></strong>
                            <div class="text-muted" style="font-size: 0.7rem;">
                                QT ${rv.overallRating} ·
                                RT ${rv.privacyRating} ·
                                MA ${rv.foodRating} ·
                                TD ${rv.decorRating} ·
                                PV ${rv.serviceRating}
                            </div>
                        </td>
                        <td>
                            <span class="cell-ellipsis text-muted" style="font-size: 0.8rem;" title="<c:out value='${rv.comment}'/>"><c:out value="${rv.comment}"/></span>
                        </td>
                        <td>
                            <c:choose>
                                <c:when test="${rv.isResponded}">
                                    <span class="badge badge-success">Đã phản hồi</span>
                                </c:when>
                                <c:when test="${rv.guestReview}">
                                    <span class="badge badge-neutral" title="Khách không có tài khoản web nên không phản hồi">Khách vãng lai</span>
                                </c:when>
                                <c:otherwise>
                                    <span class="badge badge-warning">Chưa phản hồi</span>
                                </c:otherwise>
                            </c:choose>
                            <c:if test="${not empty rv.reviewResponse}">
                                <div class="text-muted cell-ellipsis" style="font-size: 0.72rem; max-width: 180px;" title="<c:out value='${rv.reviewResponse}'/>"><c:out value="${rv.reviewResponse}"/></div>
                            </c:if>
                        </td>
                        <td style="white-space: nowrap; font-size: 0.8rem;">
                            <c:choose>
                                <c:when test="${fn:length(rvDate) >= 16}">
                                    ${fn:substring(rvDate,8,10)}/${fn:substring(rvDate,5,7)}/${fn:substring(rvDate,0,4)} ${fn:substring(rvDate,11,13)}:${fn:substring(rvDate,14,16)}
                                </c:when>
                                <c:otherwise><c:out value="${rvDate}"/></c:otherwise>
                            </c:choose>
                        </td>
                        <td style="text-align: right; white-space: nowrap;">
                            <a href="${ctx}/admin/review_photo/detail?reviewId=${rv.reviewId}" class="btn btn-ghost btn-sm"><i class="fa-regular fa-eye"></i> Chi tiết</a>
                            <c:if test="${not rv.guestReview}"><a href="${ctx}/admin/review_photo/view-update?reviewId=${rv.reviewId}" class="btn btn-outline btn-sm"><i class="fa-solid fa-reply"></i> Phản hồi</a></c:if>
                            <form method="post" action="${ctx}/admin/review_photo/delete" style="display: inline;" data-confirm="Xóa đánh giá #${rv.reviewId} (kèm ảnh)? Điểm nhà hàng sẽ được tính lại.">
                                <input type="hidden" name="reviewId" value="${rv.reviewId}">
                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" title="Xóa đánh giá vi phạm"><i class="fa-solid fa-trash"></i></button>
                            </form>
                        </td>
                    </tr>
                </c:forEach>
                <c:if test="${empty listBookingReview}">
                    <tr><td colspan="7" class="text-center text-muted" style="padding: 28px;">Chưa có đánh giá nào.</td></tr>
                </c:if>
                </tbody>
            </table>
        </div>
    </div>

    <%-- Chi tiet danh gia --%>
    <c:if test="${not empty detailReview}">
        <c:set var="rv" value="${detailReview}"/>
        <div id="reviewDetailModal" class="modal-backdrop open">
            <div class="modal-dialog">
                <div class="modal-header">
                    <h3 class="mb-0">Đánh giá #${rv.reviewId} · <c:out value="${rv.bookingCode}"/></h3>
                    <a href="${ctx}/admin/review_photo/hien-thi" class="toast-close" style="font-size: 1.4rem; text-decoration: none;">&times;</a>
                </div>
                <div class="modal-body">
                    <div class="text-muted" style="font-size: 0.85rem; margin-bottom: 10px;">
                        <c:out value="${rv.customerName}"/><c:if test="${not empty rv.restaurantName}"> · <c:out value="${rv.restaurantName}"/></c:if>
                        · <c:out value="${fn:replace(fn:substring(rv.createdAt, 0, 16), 'T', ' ')}"/>
                    </div>
                    <div class="rating-row"><span>Tổng thể</span><span class="stars">${rv.overallRating} ★</span></div>
                    <div class="rating-row"><span>Riêng tư</span><span class="stars">${rv.privacyRating} ★</span></div>
                    <div class="rating-row"><span>Món ăn</span><span class="stars">${rv.foodRating} ★</span></div>
                    <div class="rating-row"><span>Trang trí</span><span class="stars">${rv.decorRating} ★</span></div>
                    <div class="rating-row"><span>Phục vụ</span><span class="stars">${rv.serviceRating} ★</span></div>
                    <div class="rating-row" style="border-bottom: none;"><strong>Trung bình</strong><strong class="stars"><fmt:formatNumber value="${rv.averageRating}" maxFractionDigits="1"/> ★</strong></div>
                    <label class="form-label" style="margin-top: 12px;">Nhận xét của khách</label>
                    <div class="review-quote"><c:out value="${not empty rv.comment ? rv.comment : '(Không có nhận xét)'}"/></div>
                    <c:if test="${not empty selectedPhotos}">
                        <label class="form-label" style="margin-top: 12px;">Ảnh kỷ niệm (${fn:length(selectedPhotos)})</label>
                        <div class="photo-grid">
                            <c:forEach var="p" items="${selectedPhotos}">
                                <c:set var="pu" value="${fn:startsWith(p, 'http') ? p : ctx += p}"/>
                                <a href="${pu}" target="_blank" rel="noopener"><img src="${pu}" alt="" onerror="this.remove()"></a>
                            </c:forEach>
                        </div>
                    </c:if>
                    <c:if test="${not empty rv.reviewResponse}">
                        <label class="form-label" style="margin-top: 12px;">Phản hồi của nhà hàng</label>
                        <div class="review-quote"><c:out value="${rv.reviewResponse}"/></div>
                    </c:if>
                </div>
                <div class="modal-footer">
                    <a href="${ctx}/admin/review_photo/hien-thi" class="btn btn-ghost">Đóng</a>
                    <c:if test="${not rv.guestReview}"><a href="${ctx}/admin/review_photo/view-update?reviewId=${rv.reviewId}" class="btn btn-primary"><i class="fa-solid fa-reply"></i> Phản hồi</a></c:if>
                </div>
            </div>
        </div>
    </c:if>

    <%-- Form phan hoi khach --%>
    <c:if test="${not empty replyReview}">
        <c:set var="rv" value="${replyReview}"/>
        <div id="reviewReplyModal" class="modal-backdrop open">
            <div class="modal-dialog">
                <div class="modal-header">
                    <h3 class="mb-0">Phản hồi đánh giá #${rv.reviewId}</h3>
                    <a href="${ctx}/admin/review_photo/hien-thi" class="toast-close" style="font-size: 1.4rem; text-decoration: none;">&times;</a>
                </div>
                <form method="post" action="${ctx}/admin/review_photo/update">
                    <input type="hidden" name="reviewId" value="${rv.reviewId}">
                    <div class="modal-body">
                        <div class="text-muted" style="font-size: 0.85rem; margin-bottom: 8px;">
                            <c:out value="${rv.customerName}"/> · <c:out value="${rv.bookingCode}"/> ·
                            <strong style="color: var(--color-accent);"><fmt:formatNumber value="${rv.averageRating}" maxFractionDigits="1"/> ★</strong>
                        </div>
                        <div class="review-quote" style="margin-bottom: 12px;"><c:out value="${not empty rv.comment ? rv.comment : '(Không có nhận xét)'}"/></div>
                        <div class="form-group mb-0">
                            <label class="form-label">Nội dung phản hồi gửi khách</label>
                            <textarea name="reviewResponse" class="form-textarea" rows="4" maxlength="2000"
                                      placeholder="Cảm ơn quý khách đã dành thời gian đánh giá..."><c:out value="${rv.reviewResponse}"/></textarea>
                            <div class="text-muted" style="font-size: 0.78rem; margin-top: 4px;">Để trống rồi lưu để gỡ phản hồi.</div>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <a href="${ctx}/admin/review_photo/hien-thi" class="btn btn-ghost">Hủy</a>
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-paper-plane"></i> Lưu phản hồi</button>
                    </div>
                </form>
            </div>
        </div>
    </c:if>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
