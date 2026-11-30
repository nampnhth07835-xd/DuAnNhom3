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
            <a href="${ctx}/admin/restaurants" class="btn btn-ghost btn-sm"><i class="fa-solid fa-arrow-left"></i> Danh sách nhà hàng</a>
            <div class="flex gap-sm">
                <a href="${ctx}/admin/areas?restaurantId=${restaurant.restaurantId}" class="btn btn-outline btn-sm"><i class="fa-solid fa-chair"></i> Khu vực &amp; Bàn</a>
                <a href="${ctx}/admin/slots?restaurantId=${restaurant.restaurantId}" class="btn btn-outline btn-sm"><i class="fa-regular fa-clock"></i> Khung giờ &amp; Lịch trống</a>
                <a href="${ctx}/restaurants/detail?id=${restaurant.restaurantId}" class="btn btn-ghost btn-sm"><i class="fa-solid fa-eye"></i> Xem trang khách</a>
            </div>
        </div>

        <div class="grid grid-2 mb-3" style="align-items: start;">
            <!-- Basic Restaurant Info -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Thông tin Nhà hàng</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}/admin/restaurants/detail" data-validate="true" novalidate>
                        <input type="hidden" name="action" value="updateRestaurant">
                        <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">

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
                                <label class="form-label">Quận / Huyện</label>
                                <input name="district" type="text" class="form-control" value="<c:out value='${restaurant.district}'/>" data-rules="required">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Thành phố</label>
                                <input name="city" type="text" class="form-control" value="<c:out value='${restaurant.city}'/>" data-rules="required">
                            </div>
                        </div>
                        <div class="grid grid-3" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Ẩm thực</label>
                                <input name="cuisineType" type="text" class="form-control" value="<c:out value='${restaurant.cuisineType}'/>" data-rules="required">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Giá TB / cặp đôi</label>
                                <input name="avgPricePerCouple" type="number" step="50000" class="form-control" value="${restaurant.avgPricePerCouple}" data-rules="required|positive">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Trạng thái</label>
                                <select name="status" class="form-select">
                                    <option value="ACTIVE" ${restaurant.status == 'ACTIVE' ? 'selected' : ''}>ACTIVE</option>
                                    <option value="INACTIVE" ${restaurant.status == 'INACTIVE' ? 'selected' : ''}>INACTIVE</option>
                                </select>
                            </div>
                        </div>
                        <input type="hidden" name="romanticRating" value="${restaurant.romanticRating}">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu thông tin</button>
                    </form>
                </div>
            </div>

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
        </div>

        <!-- Service Fees & Space Media -->
        <div class="grid grid-2" style="align-items: start;">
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

            <!-- Space Media Gallery -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Hình ảnh &amp; Video Không gian (${mediaList.size()})</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}/admin/restaurants/detail" enctype="multipart/form-data" class="mb-3" style="display: grid; gap: 10px;">
                        <input type="hidden" name="action" value="addMedia">
                        <input type="hidden" name="restaurantId" value="${restaurant.restaurantId}">
                        <div class="grid grid-2" style="gap: 10px;">
                            <div>
                                <label class="form-label">Loại Media</label>
                                <select name="mediaType" class="form-select">
                                    <option value="IMAGE">Hình ảnh (IMAGE)</option>
                                    <option value="VIDEO">Video giới thiệu (VIDEO)</option>
                                </select>
                            </div>
                            <div>
                                <label class="form-label">Tải tệp lên</label>
                                <input name="mediaFile" type="file" accept="image/*,video/*" class="form-control" style="padding: 7px;">
                            </div>
                        </div>
                        <div class="grid grid-2" style="gap: 10px;">
                            <input name="mediaUrl" type="text" class="form-control" placeholder="Hoặc nhập đường dẫn /media/...">
                            <input name="caption" type="text" class="form-control" placeholder="Mô tả góc chụp...">
                        </div>
                        <div class="flex-between">
                            <label style="display: inline-flex; align-items: center; gap: 6px; font-size: 0.86rem;">
                                <input type="checkbox" name="isFeatured" value="1"> Đặt làm ảnh đại diện chính
                            </label>
                            <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-upload"></i> Thêm Media</button>
                        </div>
                    </form>

                    <div style="display: grid; gap: 10px;">
                        <c:forEach var="m" items="${mediaList}">
                            <div class="flex-between" style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 10px;">
                                <div>
                                    <span class="badge ${m.featured ? 'badge-gold' : 'badge-neutral'}">${m.mediaType}${m.featured ? ' ★' : ''}</span>
                                    <strong style="margin-left: 6px;"><c:out value="${not empty m.caption ? m.caption : m.mediaUrl}"/></strong>
                                    <div class="text-muted" style="font-size: 0.78rem;"><code><c:out value="${m.mediaUrl}"/></code></div>
                                </div>
                                <form method="post" action="${ctx}/admin/restaurants/detail" onsubmit="return confirm('Xóa media này?');">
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
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
