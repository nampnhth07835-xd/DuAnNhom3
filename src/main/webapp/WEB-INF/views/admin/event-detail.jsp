<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <div class="flex flex-wrap gap-sm">
                <a href="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}" class="btn btn-ghost btn-sm"><i class="fa-solid fa-arrow-left"></i> Quay lại</a>
                <a href="${ctx}${portalBase}/bookings/detail?id=${booking.bookingId}" class="btn btn-outline btn-sm"><i class="fa-solid fa-file-invoice"></i> Xem chi tiết đơn &amp; hóa đơn</a>
            </div>
            <span class="badge badge-primary" style="font-size: 0.88rem;">
                <c:out value="${booking.bookingCode}"/> · <c:out value="${booking.bookingStatus}"/>
            </span>
        </div>

        <!-- Operational Briefing & Critical Alerts -->
        <div class="card mb-3">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-clipboard-list" style="color: var(--color-primary);"></i> Tóm tắt nhiệm vụ sự kiện</h3>
                <span class="text-muted" style="font-size: 0.86rem;">
                    <c:out value="${booking.bookingDate}"/> · <c:out value="${booking.slotName}"/> (<c:out value="${booking.slotStartTime}"/> - <c:out value="${booking.slotEndTime}"/>)
                </span>
            </div>
            <div class="card-body">
                <div class="grid grid-3 mb-2" style="gap: 12px; font-size: 0.9rem;">
                    <div><span class="text-muted">Khách hàng:</span> <strong><c:out value="${booking.bookerName}"/></strong> (<c:out value="${booking.bookerPhone}"/>)</div>
                    <div><span class="text-muted">Người thương:</span> <strong><c:out value="${not empty booking.partnerName ? booking.partnerName : '—'}"/></strong></div>
                    <div><span class="text-muted">Không gian:</span> <strong>Bàn <c:out value="${booking.tableNumber}"/></strong> · <c:out value="${booking.areaName}"/></div>
                </div>
                <div class="flex flex-wrap gap-sm">
                    <c:if test="${not empty linkedServices.decor and linkedServices.decor.keepSecret}">
                        <span class="badge badge-warning"><i class="fa-solid fa-user-secret"></i> GIỮ BÍ MẬT TRANG TRÍ · Chủ đề: <c:out value="${linkedServices.decor.themeName}"/></span>
                    </c:if>
                    <c:if test="${not empty linkedServices.menu and not empty linkedServices.menu.foodAllergies}">
                        <span class="badge badge-danger"><i class="fa-solid fa-triangle-exclamation"></i> Dị ứng: <c:out value="${linkedServices.menu.foodAllergies}"/></span>
                    </c:if>
                    <c:if test="${not empty linkedServices.surprise and not empty linkedServices.surprise.secretPasscode}">
                        <span class="badge badge-primary"><i class="fa-solid fa-key"></i> Passcode bất ngờ: <code><c:out value="${linkedServices.surprise.secretPasscode}"/></code></span>
                    </c:if>
                    <c:if test="${not empty linkedServices.cake}">
                        <span class="badge badge-info"><i class="fa-solid fa-cake-candles"></i> Bánh: <c:out value="${linkedServices.cake.cakeName}"/> (Ra lúc <c:out value="${linkedServices.cake.servingTime}"/>)</span>
                    </c:if>
                    <c:if test="${not empty linkedServices.gift}">
                        <span class="badge badge-gold"><i class="fa-solid fa-gift"></i> Quà: <c:out value="${linkedServices.gift.giftName}"/> (Trao lúc <c:out value="${linkedServices.gift.deliveryTime}"/>)</span>
                    </c:if>
                </div>
            </div>
        </div>

        <div class="grid grid-2 mb-3" style="gap: 20px; align-items: start;">
            <!-- 1. STAFF ASSIGNMENTS -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-users-gear"></i> 1. Phân công nhân sự</h3></div>
                <div class="card-body">
                    <c:if test="${portal == 'admin'}">
                    <form method="post" action="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}" class="grid grid-2 mb-3" style="gap: 8px; align-items: end;">
                        <input type="hidden" name="action" value="assignStaff">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <div>
                            <label class="form-label">Chọn nhân sự</label>
                            <select name="staffId" class="form-select" required>
                                <option value="">-- Chọn nhân viên --</option>
                                <c:forEach var="st" items="${staffList}">
                                    <option value="${st.userId}"><c:out value="${st.fullName}"/> (<c:out value="${st.email}"/>)</option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="form-label">Vai trò trong sự kiện</label>
                            <select name="assignedRole" class="form-select" required>
                                <option value="EVENT_LEAD">Phụ trách chính</option>
                                <option value="TABLE_SERVER">Nhân viên hỗ trợ</option>
                            </select>
                        </div>
                        <div style="grid-column: 1 / -1;">
                            <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-user-plus"></i> Phân công</button>
                        </div>
                    </form>
                    </c:if>

                    <div style="display: grid; gap: 8px;">
                        <c:choose>
                            <c:when test="${empty assignments}">
                                <p class="text-muted mb-0" style="font-size: 0.86rem;">Chưa có nhân sự nào được phân công cho buổi hẹn này.</p>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="a" items="${assignments}">
                                    <div class="flex-between" style="padding: 9px 12px; border: 1px solid var(--color-border); border-radius: 8px; font-size: 0.86rem;">
                                        <div>
                                            <strong><c:out value="${a.staffName}"/></strong>
                                            <span class="badge badge-info"><c:out value="${a.assignedRoleLabel}"/></span>
                                            <div class="text-muted" style="font-size: 0.76rem;"><c:out value="${a.staffEmail}"/></div>
                                        </div>
                                        <c:if test="${portal == 'admin'}">
                                        <form method="post" action="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}" onsubmit="return confirm('Gỡ phân công nhân sự này?');">
                                            <input type="hidden" name="action" value="removeAssignment">
                                            <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                            <input type="hidden" name="assignmentId" value="${a.assignmentId}">
                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-xmark"></i></button>
                                        </form>
                                        </c:if>
                                    </div>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>
            </div>

            <!-- 2. PREPARATION CHECKLIST -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-list-check"></i> 2. Danh mục kiểm tra</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}" class="mb-3" style="display: flex; gap: 8px;">
                        <input type="hidden" name="action" value="addChecklist">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input name="itemName" type="text" class="form-control" required placeholder="VD: Kiểm tra máy chiếu video, Đặt nhẫn vào hộp hoa...">
                        <button type="submit" class="btn btn-primary btn-sm" style="white-space: nowrap;"><i class="fa-solid fa-plus"></i> Thêm</button>
                    </form>

                    <div style="display: grid; gap: 8px;">
                        <c:choose>
                            <c:when test="${empty checklists}">
                                <p class="text-muted mb-0" style="font-size: 0.86rem;">Chưa có hạng mục checklist nào.</p>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="ck" items="${checklists}">
                                    <div class="flex-between" style="padding: 9px 12px; border: 1px solid var(--color-border); border-radius: 8px; background: ${ck.completed ? '#F0FFF4' : '#FFF'};">
                                        <div style="display: flex; gap: 10px; align-items: center;">
                                            <form method="post" action="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}">
                                                <input type="hidden" name="action" value="toggleChecklist">
                                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                <input type="hidden" name="checklistId" value="${ck.checklistId}">
                                                <input type="hidden" name="completed" value="${ck.completed ? '0' : '1'}">
                                                <button type="submit" class="btn btn-sm ${ck.completed ? 'btn-success' : 'btn-outline'}" title="Đổi trạng thái">
                                                    <i class="fa-solid ${ck.completed ? 'fa-check' : 'fa-circle'}"></i>
                                                </button>
                                            </form>
                                            <div>
                                                <div style="font-weight: 600; font-size: 0.88rem; text-decoration: ${ck.completed ? 'line-through' : 'none'};">
                                                    <c:out value="${ck.itemName}"/>
                                                </div>
                                                <c:if test="${ck.completed}">
                                                    <div class="text-muted" style="font-size: 0.74rem;">
                                                        Xong bởi <c:out value="${not empty ck.completedByStaffName ? ck.completedByStaffName : 'Nhân sự'}"/> · <c:out value="${ck.completedAt}"/>
                                                    </div>
                                                </c:if>
                                            </div>
                                        </div>
                                        <c:if test="${portal == 'admin'}">
                                        <form method="post" action="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}" onsubmit="return confirm('Xóa hạng mục này?');">
                                            <input type="hidden" name="action" value="deleteChecklist">
                                            <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                            <input type="hidden" name="checklistId" value="${ck.checklistId}">
                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                        </form>
                                        </c:if>
                                    </div>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>
            </div>
        </div>

        <div class="grid grid-2" style="gap: 20px; align-items: start;">
            <!-- 3. SETUP PROOF PHOTOS -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-camera-retro"></i> 3. Ảnh nghiệm thu bàn</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}" enctype="multipart/form-data" class="mb-3" style="padding: 12px; background: var(--color-bg); border-radius: 10px;">
                        <input type="hidden" name="action" value="uploadProof">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <div class="form-group">
                            <label class="form-label">Tải ảnh thực tế bàn đã trang trí (JPG/PNG/WebP)</label>
                            <input name="proofPhotoFile" type="file" class="form-control" accept="image/*" required>
                        </div>
                        <div class="flex-between flex-wrap gap-sm">
                            <label style="display: flex; align-items: center; gap: 6px; font-size: 0.86rem; cursor: pointer;">
                                <input type="checkbox" name="sentToCustomer" value="1" checked> Hiển thị ngay cho khách hàng xem
                            </label>
                            <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-cloud-arrow-up"></i> Tải ảnh lên</button>
                        </div>
                    </form>

                    <c:choose>
                        <c:when test="${empty proofPhotos}">
                            <p class="text-muted mb-0" style="font-size: 0.86rem;">Chưa có ảnh nghiệm thu bàn nào.</p>
                        </c:when>
                        <c:otherwise>
                            <div class="grid grid-2" style="gap: 10px;">
                                <c:forEach var="ph" items="${proofPhotos}">
                                    <div style="border: 1px solid var(--color-border); border-radius: 10px; overflow: hidden;">
                                        <img src="${ctx}${ph.photoUrl}" alt="Ảnh nghiệm thu" style="width: 100%; height: 140px; object-fit: cover;">
                                        <div style="padding: 8px 10px;" class="flex-between">
                                            <span class="badge ${ph.sentToCustomer ? 'badge-success' : 'badge-neutral'}">
                                                ${ph.sentToCustomer ? 'Đã gửi khách' : 'Nội bộ'}
                                            </span>
                                            <form method="post" action="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}">
                                                <input type="hidden" name="action" value="toggleProofSent">
                                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                <input type="hidden" name="proofId" value="${ph.proofId}">
                                                <input type="hidden" name="sent" value="${ph.sentToCustomer ? '0' : '1'}">
                                                <button type="submit" class="btn btn-ghost btn-sm">${ph.sentToCustomer ? 'Ẩn' : 'Gửi khách'}</button>
                                            </form>
                                        </div>
                                    </div>
                                </c:forEach>
                            </div>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>

            <!-- 4. LIVE EVENT PROGRESS TIMELINE -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-timeline"></i> 4. Cập nhật tiến độ trực tiếp</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}${portal == 'staff' ? '/staff/assignments' : '/admin/events'}" class="mb-3" style="padding: 12px; background: var(--color-bg); border-radius: 10px;">
                        <input type="hidden" name="action" value="addProgressLog">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <div class="grid grid-2 mb-2" style="gap: 8px;">
                            <div>
                                <label class="form-label">Bước tiến độ</label>
                                <select name="statusStep" class="form-select">
                                    <option value="DECORATING">Đang trang trí bàn</option>
                                    <option value="FLOWERS_READY">Hoa &amp; quà đã sẵn sàng</option>
                                    <option value="CAKE_ARRIVED">Bánh sự kiện đã tới</option>
                                    <option value="SOUND_TESTED">Đã thử nhạc &amp; máy chiếu</option>
                                    <option value="TABLE_READY">Bàn sẵn sàng đón khách</option>
                                    <option value="SURPRISE_TRIGGERED">Đã thực hiện bất ngờ</option>
                                </select>
                            </div>
                            <div>
                                <label class="form-label">Ghi chú chi tiết</label>
                                <input name="note" type="text" class="form-control" placeholder="VD: Đã thắp nến và kiểm tra micro...">
                            </div>
                        </div>
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-bullhorn"></i> Ghi nhật ký timeline</button>
                    </form>

                    <div style="display: grid; gap: 10px; max-height: 360px; overflow-y: auto;">
                        <c:forEach var="lg" items="${progressLogs}">
                            <div style="padding-bottom: 8px; border-bottom: 1px solid var(--color-border); font-size: 0.85rem;">
                                <div class="flex-between">
                                    <span class="badge badge-primary"><c:out value="${lg.statusStep}"/></span>
                                    <span class="text-muted" style="font-size: 0.76rem;"><c:out value="${lg.loggedAt}"/></span>
                                </div>
                                <div class="mt-1"><c:out value="${lg.note}"/></div>
                            </div>
                        </c:forEach>
                    </div>
                </div>
            </div>
        </div>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
