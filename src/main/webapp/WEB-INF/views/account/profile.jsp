<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <!-- Top Profile Banner -->
        <div class="card mb-3">
            <div class="card-body flex-between flex-wrap gap-md">
                <div class="flex-center gap-md">
                    <div class="avatar-circle" style="width: 72px; height: 72px; font-size: 1.5rem;">
                        <c:choose>
                            <c:when test="${not empty profileUser.avatarUrl}">
                                <c:set var="pfAv" value="${fn:startsWith(profileUser.avatarUrl, 'http') or fn:startsWith(profileUser.avatarUrl, '//') ? profileUser.avatarUrl : (fn:startsWith(profileUser.avatarUrl, '/') ? ctx.concat(profileUser.avatarUrl) : ctx.concat('/').concat(profileUser.avatarUrl))}"/>
                                <img src="<c:out value='${pfAv}'/>" alt="<c:out value='${profileUser.fullName}'/>"
                                     onerror="this.parentElement.textContent='<c:out value="${profileUser.initials}"/>';">
                            </c:when>
                            <c:otherwise>
                                <c:out value="${profileUser.initials}"/>
                            </c:otherwise>
                        </c:choose>
                    </div>
                    <div>
                        <h2 class="mb-0" style="font-size: 1.6rem;"><c:out value="${profileUser.fullName}"/></h2>
                        <div class="text-muted" style="font-size: 0.9rem;">
                            <c:out value="${profileUser.email}"/>
                            <c:if test="${not empty profileUser.phoneNumber}">
                                &nbsp;&middot;&nbsp;<c:out value="${profileUser.phoneNumber}"/>
                            </c:if>
                        </div>
                        <div class="flex flex-wrap gap-sm mt-1">
                            <c:forEach var="r" items="${profileUser.roles}">
                                <span class="badge badge-gold"><c:out value="${r.roleName}"/></span>
                            </c:forEach>
                            <c:choose>
                                <c:when test="${emailVerified}">
                                    <span class="badge badge-success"><i class="fa-solid fa-check"></i> Email đã xác thực</span>
                                </c:when>
                                <c:otherwise>
                                    <span class="badge badge-warning"><i class="fa-solid fa-clock"></i> Email chưa xác thực</span>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </div>
                </div>

                <!-- Avatar Upload Mini Form -->
                <form method="post" action="${ctx}/account/profile" enctype="multipart/form-data" class="flex-center gap-sm flex-wrap">
                    <input type="hidden" name="action" value="updateAvatar">
                    <input type="file" name="avatarFile" accept="image/*" class="form-control" style="max-width: 240px; padding: 7px 10px;" required>
                    <button type="submit" class="btn btn-outline btn-sm">
                        <i class="fa-solid fa-camera"></i> Đổi ảnh đại diện
                    </button>
                </form>
            </div>
        </div>

        <!-- Tab Navigation -->
        <div class="flex flex-wrap gap-sm mb-3">
            <a href="${ctx}/account/profile?tab=info" class="btn btn-sm ${activeTab == 'info' ? 'btn-primary' : 'btn-ghost'}">
                <i class="fa-regular fa-user"></i> Thông tin cá nhân
            </a>
            <a href="${ctx}/account/profile?tab=anniversaries" class="btn btn-sm ${activeTab == 'anniversaries' ? 'btn-primary' : 'btn-ghost'}">
                <i class="fa-solid fa-calendar-heart"></i> Ngày kỷ niệm (${anniversaries.size()})
            </a>
            <a href="${ctx}/account/profile?tab=preferences" class="btn btn-sm ${activeTab == 'preferences' ? 'btn-primary' : 'btn-ghost'}">
                <i class="fa-solid fa-heart"></i> Sở thích người đi cùng (${preferences.size()})
            </a>
            <a href="${ctx}/account/profile?tab=history" class="btn btn-sm ${activeTab == 'history' ? 'btn-primary' : 'btn-ghost'}">
                <i class="fa-solid fa-clock-rotate-left"></i> Lịch sử đặt bàn &amp; thanh toán
            </a>
            <a href="${ctx}/account/profile?tab=security" class="btn btn-sm ${activeTab == 'security' ? 'btn-primary' : 'btn-ghost'}">
                <i class="fa-solid fa-shield-halved"></i> Mật khẩu &amp; xác thực OTP
            </a>
        </div>

        <!-- TAB 1: PERSONAL INFO -->
        <c:if test="${activeTab == 'info'}">
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0">Thông tin tài khoản cá nhân</h3>
                </div>
                <div class="card-body">
                    <form method="post" action="${ctx}/account/profile" data-validate="true" novalidate style="max-width: 680px;">
                        <input type="hidden" name="action" value="updateProfile">

                        <div class="grid grid-2" style="gap: 16px;">
                            <div class="form-group">
                                <label class="form-label" for="profName">Họ và tên <span class="required">*</span></label>
                                <input id="profName" name="fullName" type="text" class="form-control"
                                       value="<c:out value='${profileUser.fullName}'/>" data-rules="required|min:2">
                            </div>

                            <div class="form-group">
                                <label class="form-label">
                                    Email đăng nhập
                                    <span class="badge ${emailVerified ? 'badge-success' : 'badge-warning'}" style="margin-left: 6px;">
                                        ${emailVerified ? 'Đã xác thực' : 'Chưa xác thực'}
                                    </span>
                                </label>
                                <input type="email" class="form-control" value="<c:out value='${profileUser.email}'/>" disabled>
                                <span class="form-hint">
                                    <c:choose>
                                        <c:when test="${emailVerified}">Email đã xác thực. Chỉ cần xác thực lại nếu đổi sang email mới.</c:when>
                                        <c:otherwise>Vui lòng <a href="${ctx}/account/profile?tab=security">xác thực email</a> trước khi đặt bàn.</c:otherwise>
                                    </c:choose>
                                </span>
                            </div>
                        </div>

                        <div class="grid grid-2" style="gap: 16px;">
                            <div class="form-group">
                                <label class="form-label" for="profPhone">Số điện thoại liên hệ</label>
                                <input id="profPhone" name="phoneNumber" type="tel" class="form-control"
                                       data-orig-phone="<c:out value='${profileUser.phoneNumber}'/>"
                                       value="<c:out value='${profileUser.phoneNumber}'/>" data-rules="phone"
                                       placeholder="0901234567">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="profDob">Ngày sinh</label>
                                <input id="profDob" name="dob" type="date" data-no-future class="form-control"
                                       min="<%= java.time.LocalDate.now().minusYears(120) %>"
                                       max="<%= java.time.LocalDate.now().minusYears(18) %>"
                                       value="<c:out value='${profileUser.dob}'/>">
                            </div>
                        </div>

                        <div id="phoneOtpBox" style="display: none; padding: 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg); margin-bottom: 16px;">
                            <div class="flex-between flex-wrap gap-sm mb-2">
                                <div style="font-weight: 600; font-size: 0.88rem; color: var(--color-primary);">
                                    <i class="fa-solid fa-shield-halved"></i> Xác thực OTP qua email để đổi SĐT
                                </div>
                                <button type="button" id="btnSendPhoneOtp" class="btn btn-outline btn-sm"
                                        onclick="sendProfileOtp('EMAIL', 'btnSendPhoneOtp')">
                                    <i class="fa-solid fa-paper-plane"></i> Gửi mã OTP về email
                                </button>
                            </div>
                            <div class="form-group mb-0">
                                <label class="form-label" for="phoneOtpInput">Nhập mã OTP xác nhận đổi SĐT <span class="required">*</span></label>
                                <input id="phoneOtpInput" name="phoneOtp" type="text" maxlength="10" class="form-control" placeholder="Nhập 6 chữ số OTP gửi về Email">
                            </div>
                        </div>

                        <button type="submit" class="btn btn-primary">
                            <i class="fa-solid fa-floppy-disk"></i> Lưu thay đổi
                        </button>
                    </form>
                </div>
            </div>
        </c:if>

        <!-- TAB 2: COUPLE ANNIVERSARIES -->
        <c:if test="${activeTab == 'anniversaries'}">
            <div class="grid grid-2" style="grid-template-columns: 1.25fr 0.75fr; align-items: start;">
                <div class="card">
                    <div class="card-header">
                        <h3 class="mb-0">Danh sách ngày kỷ niệm cặp đôi</h3>
                    </div>
                    <div class="card-body">
                        <c:choose>
                            <c:when test="${empty anniversaries}">
                                <p class="text-muted text-center mb-0">Bạn chưa lưu ngày kỷ niệm nào. Hãy thêm ngày đặc biệt bên cạnh để nhà hàng tư vấn trang trí phù hợp!</p>
                            </c:when>
                            <c:otherwise>
                                <div style="display: grid; gap: 14px;">
                                    <c:forEach var="ann" items="${anniversaries}">
                                        <div style="border: 1px solid var(--color-border); border-radius: 12px; padding: 16px; background: var(--color-bg);">
                                            <div class="flex-between flex-wrap gap-sm">
                                                <div>
                                                    <span class="badge badge-primary"><c:out value="${ann.anniversaryTypeLabel}"/></span>
                                                    <h4 class="mt-1 mb-0" style="font-size: 1.05rem;">
                                                        Cùng <c:out value="${ann.partnerName}"/>
                                                    </h4>
                                                </div>
                                                <div class="flex gap-sm">
                                                    <button type="button" class="btn btn-ghost btn-sm"
                                                            data-id="${ann.anniversaryId}"
                                                            data-partner="<c:out value='${ann.partnerName}'/>"
                                                            data-partner-dob="<c:out value='${ann.partnerDob}'/>"
                                                            data-type="<c:out value='${ann.anniversaryType}'/>"
                                                            data-date="<c:out value='${ann.anniversaryDate}'/>"
                                                            data-notes="<c:out value='${ann.notes}'/>"
                                                            onclick="editAnniversaryFromBtn(this)">
                                                        <i class="fa-solid fa-pen"></i>
                                                    </button>
                                                    <form method="post" action="${ctx}/account/profile" data-confirm="Xóa ngày kỷ niệm này?">
                                                        <input type="hidden" name="action" value="deleteAnniversary">
                                                        <input type="hidden" name="anniversaryId" value="${ann.anniversaryId}">
                                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">
                                                            <i class="fa-solid fa-trash"></i>
                                                        </button>
                                                    </form>
                                                </div>
                                            </div>
                                            <div class="text-muted mt-1" style="font-size: 0.86rem;">
                                                <i class="fa-regular fa-calendar"></i> Ngày kỷ niệm: <strong><c:out value="${ann.anniversaryDate}"/></strong>
                                                <c:if test="${not empty ann.partnerDob}">
                                                    &nbsp;&middot;&nbsp; Sinh nhật người thương: <strong><c:out value="${ann.partnerDob}"/></strong>
                                                </c:if>
                                            </div>
                                            <c:if test="${not empty ann.notes}">
                                                <p class="mt-1 mb-0" style="font-size: 0.88rem;"><c:out value="${ann.notes}"/></p>
                                            </c:if>
                                        </div>
                                    </c:forEach>
                                </div>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <!-- Add / Edit Anniversary Form -->
                <div class="card">
                    <div class="card-header">
                        <h3 id="annFormTitle" class="mb-0">Thêm ngày kỷ niệm</h3>
                        <button type="button" class="btn btn-ghost btn-sm" onclick="resetAnniversaryForm()">Làm mới</button>
                    </div>
                    <div class="card-body">
                        <form id="annForm" method="post" action="${ctx}/account/profile" data-validate="true" novalidate>
                            <input type="hidden" name="action" value="saveAnniversary">
                            <input type="hidden" id="annId" name="anniversaryId" value="">

                            <div class="form-group">
                                <label class="form-label" for="annPartner">Tên người thương <span class="required">*</span></label>
                                <input id="annPartner" name="partnerName" type="text" class="form-control"
                                       placeholder="VD: Minh Anh" data-rules="required">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="annType">Loại dịp kỷ niệm <span class="required">*</span></label>
                                <select id="annType" name="anniversaryType" class="form-select" data-rules="required">
                                    <option value="DATING_DATE">Kỷ niệm ngày yêu nhau</option>
                                    <option value="WEDDING_DATE">Kỷ niệm ngày cưới</option>
                                    <option value="FIRST_DATE">Ngày hẹn hò đầu tiên</option>
                                    <option value="ENGAGEMENT">Ngày cầu hôn / đính hôn</option>
                                    <option value="PARTNER_BIRTHDAY">Sinh nhật người thương</option>
                                </select>
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="annDate">Ngày kỷ niệm <span class="required">*</span></label>
                                <input id="annDate" name="anniversaryDate" type="date" data-no-future class="form-control" data-rules="required">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="annPartnerDob">Sinh nhật người thương</label>
                                <input id="annPartnerDob" name="partnerDob" type="date" data-no-future class="form-control">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="annNotes">Ghi chú đặc biệt</label>
                                <textarea id="annNotes" name="notes" rows="3" class="form-textarea"
                                          placeholder="VD: Muốn tổ chức bất ngờ tại bàn ban công..."></textarea>
                            </div>

                            <button type="submit" class="btn btn-primary w-full">
                                <i class="fa-solid fa-floppy-disk"></i> Lưu ngày kỷ niệm
                            </button>
                        </form>
                    </div>
                </div>
            </div>
        </c:if>

        <!-- TAB 3: PARTNER PREFERENCES -->
        <c:if test="${activeTab == 'preferences'}">
            <div class="grid grid-2" style="grid-template-columns: 1.25fr 0.75fr; align-items: start;">
                <div class="card">
                    <div class="card-header">
                        <h3 class="mb-0">Hồ sơ sở thích &amp; dị ứng người đi cùng</h3>
                    </div>
                    <div class="card-body">
                        <p class="text-muted mb-2" style="font-size: 0.86rem;">
                            Thông tin này được liên kết tự động với phân hệ <strong>Thực đơn &amp; combo</strong> để cảnh báo món chứa thành phần dị ứng và gợi ý hoa/âm nhạc phù hợp.
                        </p>
                        <c:choose>
                            <c:when test="${empty preferences}">
                                <p class="text-muted text-center mb-0">Chưa có hồ sơ sở thích nào.</p>
                            </c:when>
                            <c:otherwise>
                                <div style="display: grid; gap: 14px;">
                                    <c:forEach var="pref" items="${preferences}">
                                        <div style="border: 1px solid var(--color-border); border-radius: 12px; padding: 16px; background: var(--color-bg);">
                                            <div class="flex-between mb-1">
                                                <strong>Hồ sơ #${pref.preferenceId}</strong>
                                                <div class="flex gap-sm">
                                                    <button type="button" class="btn btn-ghost btn-sm"
                                                            data-id="${pref.preferenceId}"
                                                            data-flower="<c:out value='${pref.favoriteFlower}'/>"
                                                            data-color="<c:out value='${pref.favoriteColor}'/>"
                                                            data-music="<c:out value='${pref.favoriteMusicGenre}'/>"
                                                            data-cuisine="<c:out value='${pref.favoriteCuisine}'/>"
                                                            data-allergies="<c:out value='${pref.allergies}'/>"
                                                            onclick="editPreferenceFromBtn(this)">
                                                        <i class="fa-solid fa-pen"></i>
                                                    </button>
                                                    <form method="post" action="${ctx}/account/profile" data-confirm="Xóa hồ sơ sở thích này?">
                                                        <input type="hidden" name="action" value="deletePreference">
                                                        <input type="hidden" name="preferenceId" value="${pref.preferenceId}">
                                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">
                                                            <i class="fa-solid fa-trash"></i>
                                                        </button>
                                                    </form>
                                                </div>
                                            </div>
                                            <div class="grid grid-2" style="gap: 8px; font-size: 0.88rem;">
                                                <div><i class="fa-solid fa-spa text-muted"></i> Hoa yêu thích: <strong><c:out value="${not empty pref.favoriteFlower ? pref.favoriteFlower : '—'}"/></strong></div>
                                                <div><i class="fa-solid fa-palette text-muted"></i> Tông màu: <strong><c:out value="${not empty pref.favoriteColor ? pref.favoriteColor : '—'}"/></strong></div>
                                                <div><i class="fa-solid fa-music text-muted"></i> Dòng nhạc: <strong><c:out value="${not empty pref.favoriteMusicGenre ? pref.favoriteMusicGenre : '—'}"/></strong></div>
                                                <div><i class="fa-solid fa-utensils text-muted"></i> Ẩm thực: <strong><c:out value="${not empty pref.favoriteCuisine ? pref.favoriteCuisine : '—'}"/></strong></div>
                                            </div>
                                            <div class="mt-2">
                                                <span class="badge ${not empty pref.allergies and pref.allergies != 'Không' ? 'badge-danger' : 'badge-success'}">
                                                    <i class="fa-solid fa-triangle-exclamation"></i>
                                                    Dị ứng: <c:out value="${not empty pref.allergies ? pref.allergies : 'Không có'}"/>
                                                </span>
                                            </div>
                                        </div>
                                    </c:forEach>
                                </div>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <!-- Add / Edit Partner Preference Form -->
                <div class="card">
                    <div class="card-header">
                        <h3 id="prefFormTitle" class="mb-0">Thêm sở thích</h3>
                        <button type="button" class="btn btn-ghost btn-sm" onclick="resetPreferenceForm()">Làm mới</button>
                    </div>
                    <div class="card-body">
                        <form method="post" action="${ctx}/account/profile">
                            <input type="hidden" name="action" value="savePreference">
                            <input type="hidden" id="prefId" name="preferenceId" value="">

                            <div class="form-group">
                                <label class="form-label" for="prefFlower">Loài hoa yêu thích</label>
                                <input id="prefFlower" name="favoriteFlower" type="text" class="form-control" placeholder="VD: Hoa hồng Ecuador, Tulip trắng">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="prefColor">Màu sắc trang trí ưa thích</label>
                                <input id="prefColor" name="favoriteColor" type="text" class="form-control" placeholder="VD: Hồng pastel, Đỏ rượu vang">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="prefMusic">Thể loại nhạc yêu thích</label>
                                <input id="prefMusic" name="favoriteMusicGenre" type="text" class="form-control" placeholder="VD: Acoustic, Jazz, Classical">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="prefCuisine">Phong cách ẩm thực</label>
                                <input id="prefCuisine" name="favoriteCuisine" type="text" class="form-control" placeholder="VD: Pháp, Ý, Nhật Bản, Hàn Quốc">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="prefAllergies">Lưu ý dị ứng thực phẩm</label>
                                <textarea id="prefAllergies" name="allergies" rows="2" class="form-textarea"
                                          placeholder="VD: Dị ứng hải sản, đậu phộng, sữa..."></textarea>
                            </div>

                            <button type="submit" class="btn btn-primary w-full">
                                <i class="fa-solid fa-floppy-disk"></i> Lưu hồ sơ sở thích
                            </button>
                        </form>
                    </div>
                </div>
            </div>
        </c:if>

        <!-- TAB 4: BOOKING & PAYMENT HISTORY -->
        <c:if test="${activeTab == 'history'}">
            <div class="flex flex-wrap gap-sm mb-3">
                <button type="button" id="btnHistBooking" class="btn btn-sm btn-primary" onclick="switchHistoryPanel('booking')">
                    <i class="fa-solid fa-calendar-check"></i> Lịch sử đặt bàn (${bookingHistory.size()})
                </button>
                <button type="button" id="btnHistPayment" class="btn btn-sm btn-outline" onclick="switchHistoryPanel('payment')">
                    <i class="fa-solid fa-credit-card"></i> Lịch sử thanh toán (${paymentHistory.size()})
                </button>
            </div>

            <div id="histBookingPanel" class="card mb-3">
                <div class="card-header">
                    <h3 class="mb-0">Lịch sử đặt bàn của bạn</h3>
                </div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Mã đơn</th>
                                <th>Nhà hàng</th>
                                <th>Ngày &amp; khung giờ</th>
                                <th>Bàn / khách</th>
                                <th>Tổng chi phí</th>
                                <th>Trạng thái</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:choose>
                                <c:when test="${empty bookingHistory}">
                                    <tr><td colspan="6" class="text-center text-muted">Bạn chưa có đơn đặt bàn nào.</td></tr>
                                </c:when>
                                <c:otherwise>
                                    <c:forEach var="bk" items="${bookingHistory}">
                                        <tr>
                                            <td><strong><c:out value="${bk.bookingCode}"/></strong></td>
                                            <td><c:out value="${bk.restaurantName}"/></td>
                                            <td><c:out value="${bk.bookingDate}"/> · <c:out value="${bk.slotName}"/></td>
                                            <td>Bàn <c:out value="${bk.tableNumber}"/> (${bk.guestCount} khách)</td>
                                            <td><fmt:formatNumber value="${bk.totalAmount}" type="number" groupingUsed="true"/> đ</td>
                                            <td><span class="badge badge-info"><c:out value="${bk.bookingStatus}"/></span></td>
                                        </tr>
                                    </c:forEach>
                                </c:otherwise>
                            </c:choose>
                        </tbody>
                    </table>
                </div>
            </div>

            <div id="histPaymentPanel" class="card" style="display: none;">
                <div class="card-header">
                    <h3 class="mb-0">Lịch sử thanh toán</h3>
                </div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Mã đơn</th>
                                <th>Loại thanh toán</th>
                                <th>Phương thức</th>
                                <th>Mã giao dịch</th>
                                <th>Số tiền</th>
                                <th>Trạng thái</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:choose>
                                <c:when test="${empty paymentHistory}">
                                    <tr><td colspan="6" class="text-center text-muted">Chưa có giao dịch thanh toán nào.</td></tr>
                                </c:when>
                                <c:otherwise>
                                    <c:forEach var="pm" items="${paymentHistory}">
                                        <tr>
                                            <td><strong><c:out value="${pm.bookingCode}"/></strong></td>
                                            <td><span data-status-code><c:out value="${pm.paymentType}"/></span></td>
                                            <td><span class="badge badge-neutral"><c:out value="${pm.paymentMethod}"/></span></td>
                                            <td><code><c:out value="${not empty pm.transactionCode ? pm.transactionCode : '—'}"/></code></td>
                                            <td><fmt:formatNumber value="${pm.amount}" type="number" groupingUsed="true"/> đ</td>
                                            <td>
                                                <span class="badge ${pm.paymentStatus == 'PAID' ? 'badge-success' : (pm.paymentStatus == 'FAILED' ? 'badge-danger' : 'badge-warning')}">
                                                    <c:out value="${pm.paymentStatus}"/>
                                                </span>
                                            </td>
                                        </tr>
                                    </c:forEach>
                                </c:otherwise>
                            </c:choose>
                        </tbody>
                    </table>
                </div>
            </div>
        </c:if>

        <!-- TAB 5: SECURITY & OTP -->
        <c:if test="${activeTab == 'security'}">
            <div class="grid grid-2" style="align-items: start;">
                <div class="card">
                    <div class="card-header">
                        <h3 class="mb-0">Đổi mật khẩu</h3>
                    </div>
                    <div class="card-body">
                        <form method="post" action="${ctx}/account/profile" data-validate="true" novalidate>
                            <input type="hidden" name="action" value="changePassword">

                            <div class="form-group">
                                <label class="form-label" for="curPass">Mật khẩu hiện tại <span class="required">*</span></label>
                                <input id="curPass" name="currentPassword" type="password" class="form-control" data-rules="required">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="newPass">Mật khẩu mới <span class="required">*</span></label>
                                <input id="newPass" name="newPassword" type="password" class="form-control"
                                       placeholder="Tối thiểu 6 ký tự" data-rules="required|min:6">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="confirmNewPass">Xác nhận mật khẩu mới <span class="required">*</span></label>
                                <input id="confirmNewPass" name="confirmPassword" type="password" class="form-control"
                                       data-rules="required|match:#newPass">
                            </div>

                            <button type="submit" class="btn btn-primary">
                                <i class="fa-solid fa-key"></i> Cập nhật mật khẩu
                            </button>
                        </form>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header">
                        <h3 class="mb-0">Xác thực OTP email</h3>
                    </div>
                    <div class="card-body" style="display: grid; gap: 16px;">
                        <div class="flex-between" style="padding: 14px; border: 1px solid var(--color-border); border-radius: 10px;">
                            <div>
                                <strong>Xác thực email</strong>
                                <div class="text-muted" style="font-size: 0.84rem;"><c:out value="${profileUser.email}"/></div>
                            </div>
                            <c:choose>
                                <c:when test="${emailVerified}">
                                    <span class="badge badge-success">Đã xác thực</span>
                                </c:when>
                                <c:otherwise>
                                    <form method="post" action="${ctx}/account/profile">
                                        <input type="hidden" name="action" value="requestOtp">
                                        <input type="hidden" name="otpType" value="EMAIL">
                                        <button type="submit" class="btn btn-outline btn-sm">Gửi mã OTP</button>
                                    </form>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </div>
                </div>
            </div>
        </c:if>
    </div>
</main>

<script>
function editAnniversaryFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('annFormTitle').textContent = 'Cập nhật Ngày kỷ niệm #' + d.id;
    document.getElementById('annId').value = d.id || '';
    document.getElementById('annPartner').value = d.partner || '';
    document.getElementById('annPartnerDob').value = d.partnerDob || '';
    document.getElementById('annType').value = d.type || 'DATING_DATE';
    document.getElementById('annDate').value = d.date || '';
    document.getElementById('annNotes').value = d.notes || '';
    document.getElementById('annPartner').focus();
}

function resetAnniversaryForm() {
    document.getElementById('annFormTitle').textContent = 'Thêm Ngày kỷ niệm';
    document.getElementById('annId').value = '';
    document.getElementById('annForm').reset();
}

function editPreferenceFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('prefFormTitle').textContent = 'Cập nhật Hồ sơ #' + d.id;
    document.getElementById('prefId').value = d.id || '';
    document.getElementById('prefFlower').value = d.flower || '';
    document.getElementById('prefColor').value = d.color || '';
    document.getElementById('prefMusic').value = d.music || '';
    document.getElementById('prefCuisine').value = d.cuisine || '';
    document.getElementById('prefAllergies').value = d.allergies || '';
    document.getElementById('prefFlower').focus();
}

function resetPreferenceForm() {
    document.getElementById('prefFormTitle').textContent = 'Thêm Sở thích';
    document.getElementById('prefId').value = '';
    document.getElementById('prefFlower').value = '';
    document.getElementById('prefColor').value = '';
    document.getElementById('prefMusic').value = '';
    document.getElementById('prefCuisine').value = '';
    document.getElementById('prefAllergies').value = '';
}

function switchHistoryPanel(which) {
    const bPanel = document.getElementById('histBookingPanel');
    const pPanel = document.getElementById('histPaymentPanel');
    const bBtn = document.getElementById('btnHistBooking');
    const pBtn = document.getElementById('btnHistPayment');
    if (!bPanel || !pPanel || !bBtn || !pBtn) return;
    const isBooking = which === 'booking';
    bPanel.style.display = isBooking ? 'block' : 'none';
    pPanel.style.display = isBooking ? 'none' : 'block';
    bBtn.className = 'btn btn-sm ' + (isBooking ? 'btn-primary' : 'btn-outline');
    pBtn.className = 'btn btn-sm ' + (!isBooking ? 'btn-primary' : 'btn-outline');
}

function startOtpCooldown(btn, seconds) {
    if (!btn) return;
    let rem = seconds;
    const origHtml = btn.innerHTML;
    btn.disabled = true;
    const t = setInterval(() => {
        rem -= 1;
        if (rem <= 0) {
            clearInterval(t);
            btn.disabled = false;
            btn.innerHTML = origHtml;
        } else {
            btn.textContent = 'Gửi lại (' + rem + 's)';
        }
    }, 1000);
}

function sendProfileOtp(otpType, btnId) {
    const btn = document.getElementById(btnId);
    const body = new URLSearchParams({ action: 'sendProfileOtp', otpType: otpType }).toString();
    fetch('${ctx}/account/profile', {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8', 'X-Requested-With': 'XMLHttpRequest', 'Accept': 'application/json' },
        body: body
    }).then(r => r.json().then(data => ({ ok: r.ok, data })))
      .then(({ ok, data }) => {
          if (ok && data.success) {
              App.toast(data.message || 'Đã gửi mã OTP.', 'success');
              startOtpCooldown(btn, (data.data && data.data.cooldownSec) ? data.data.cooldownSec : 60);
          } else {
              App.toast((data && data.message) || 'Không thể gửi mã OTP.', 'warning');
          }
      }).catch(() => App.toast('Lỗi kết nối khi gửi OTP.', 'error'));
}

function sendProfileOtpFromSelect(selectId, btnId) {
    const sel = document.getElementById(selectId);
    sendProfileOtp(sel ? sel.value : 'EMAIL', btnId);
}

document.addEventListener('DOMContentLoaded', () => {
    const phoneInp = document.getElementById('profPhone');
    const otpBox = document.getElementById('phoneOtpBox');
    if (phoneInp && otpBox) {
        const orig = (phoneInp.dataset.origPhone || '').trim();
        const toggleBox = () => {
            const changed = phoneInp.value.trim() !== orig;
            otpBox.style.display = changed ? 'block' : 'none';
        };
        phoneInp.addEventListener('input', toggleBox);
        phoneInp.addEventListener('change', toggleBox);
    }
});
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
