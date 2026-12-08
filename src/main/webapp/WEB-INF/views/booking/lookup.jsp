<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<style>
    .lk-wrap { max-width: 780px; margin: 0 auto; }
    .lk-form { display: grid; grid-template-columns: 1fr 1fr auto; gap: 12px; align-items: end; }
    @media (max-width: 680px) { .lk-form { grid-template-columns: 1fr; } }
    .lk-card { border: 1px solid var(--color-border, #E8DDD6); border-radius: 16px; background: #fff; padding: 18px 20px; margin-bottom: 14px; }
    .lk-head { display: flex; justify-content: space-between; align-items: flex-start; gap: 10px; flex-wrap: wrap; }
    .lk-code { font-weight: 800; font-size: 1.1rem; color: #3A0D1D; }
    .lk-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 8px 16px; margin-top: 12px; font-size: .9rem; }
    .lk-grid span { color: #8A7A72; font-size: .8rem; display: block; }
    .lk-bar { height: 8px; border-radius: 999px; background: #F1E7E2; overflow: hidden; margin-top: 4px; }
    .lk-bar i { display: block; height: 100%; background: linear-gradient(90deg, #B4235A, #7B1E3B); }
    .lk-status { padding: 4px 12px; border-radius: 999px; font-size: .8rem; font-weight: 700; }
    .lk-PENDING { background: #FFF4DE; color: #92400E; }
    .lk-CONFIRMED { background: #E7F0FF; color: #1E40AF; }
    .lk-ARRIVED { background: #FCE7EF; color: #7B1E3B; }
    .lk-COMPLETED { background: #E7F7EC; color: #166534; }
    .lk-CANCELLED { background: #F1F1F1; color: #6B7280; }
</style>

<main class="section-sm">
    <div class="container lk-wrap">
        <span class="badge badge-gold mb-1"><i class="fa-solid fa-magnifying-glass"></i> Không cần đăng nhập</span>
        <h1 class="mb-1" style="font-size: 1.9rem;">Tra cứu đơn đặt bàn</h1>
        <p class="text-muted">Nhập số điện thoại đã dùng khi đặt bàn (kèm mã đơn nếu có) để xem trạng thái, giờ hẹn, bàn và tiến độ chuẩn bị.
            Thông tin cá nhân được che một phần để bảo mật.</p>

        <div class="card mb-3">
            <div class="card-body">
                <form method="post" action="${ctx}/booking/lookup" class="lk-form" autocomplete="off">
                    <div>
                        <label class="form-label" for="lkPhone">Số điện thoại <span class="required">*</span></label>
                        <input id="lkPhone" name="phone" class="form-control" required inputmode="tel" maxlength="15"
                               value="<c:out value='${phoneInput}'/>" placeholder="VD: 0901234567">
                    </div>
                    <div>
                        <label class="form-label" for="lkCode">Mã đơn (tùy chọn)</label>
                        <input id="lkCode" name="code" class="form-control" maxlength="30"
                               value="<c:out value='${codeInput}'/>" placeholder="VD: BK20261208-1234">
                    </div>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Tra cứu</button>
                </form>
            </div>
        </div>

        <c:if test="${not empty lookupError}">
            <div class="alert alert-warning"><i class="fa-solid fa-circle-info"></i> <c:out value="${lookupError}"/></div>
        </c:if>

        <c:forEach var="r" items="${results}">
            <div class="lk-card">
                <div class="lk-head">
                    <div>
                        <div class="lk-code"><c:out value="${r.bookingCode}"/></div>
                        <div class="text-muted" style="font-size: .85rem;"><c:out value="${r.restaurantName}"/> · <c:out value="${r.channelLabel}"/></div>
                    </div>
                    <span class="lk-status lk-${r.status}"><c:out value="${r.statusLabel}"/></span>
                </div>
                <div class="lk-grid">
                    <div><span>Ngày hẹn</span><strong>${r.dateText}</strong><c:if test="${r.isToday}"> <span class="badge badge-gold" style="display: inline-block;">Hôm nay</span></c:if></div>
                    <div><span>Giờ</span><strong><c:out value="${r.timeText}"/></strong></div>
                    <div><span>Bàn</span><strong><c:out value="${empty r.tableNumber ? '-' : r.tableNumber}"/></strong><c:if test="${not empty r.areaName}"> · <c:out value="${r.areaName}"/></c:if></div>
                    <div><span>Số khách</span><strong>${r.guestCount}</strong></div>
                    <div><span>Người đặt</span><strong><c:out value="${r.bookerNameMasked}"/></strong></div>
                    <div><span>Điện thoại</span><strong><c:out value="${r.phoneMasked}"/></strong></div>
                    <c:if test="${not empty r.emailMasked}"><div><span>Email</span><strong><c:out value="${r.emailMasked}"/></strong></div></c:if>
                    <c:if test="${r.status != 'CANCELLED'}">
                        <div><span>Tổng hóa đơn</span><strong><fmt:formatNumber value="${r.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                        <div><span>Đã thanh toán / còn lại</span><strong><fmt:formatNumber value="${r.totalPaid}" type="number" groupingUsed="true"/> đ</strong>
                            / <fmt:formatNumber value="${r.remainingAmount}" type="number" groupingUsed="true"/> đ</div>
                    </c:if>
                </div>
                <c:if test="${r.status != 'CANCELLED' and (r.menuTotal + r.svcTotal) > 0}">
                    <div style="margin-top: 12px; font-size: .86rem;">
                        <strong>Tiến độ chuẩn bị · ${r.progressPct}%</strong>
                        <span class="text-muted">
                            <c:if test="${r.menuTotal > 0}"> · món đã lên ${r.menuDone}/${r.menuTotal}</c:if>
                            <c:if test="${r.svcTotal > 0}"> · dịch vụ (trang trí, bánh, quà...) xong ${r.svcDone}/${r.svcTotal}</c:if>
                        </span>
                        <div class="lk-bar"><i style="width: ${r.progressPct}%;"></i></div>
                    </div>
                </c:if>
                <c:if test="${r.claimable}">
                    <div style="margin-top: 12px; padding-top: 10px; border-top: 1px dashed #EADFD8; font-size: .86rem;">
                        <c:choose>
                            <c:when test="${empty currentUser}">
                                <i class="fa-solid fa-link"></i> Đơn đặt tại quầy này chưa gắn với tài khoản nào.
                                <a href="${ctx}/auth/login?returnUrl=%2Fbooking%2Flookup">Đăng nhập</a> hoặc <a href="${ctx}/auth/register">đăng ký</a>
                                bằng đúng số điện thoại đặt bàn, rồi tra cứu lại kèm mã đơn để gắn đơn vào tài khoản.
                            </c:when>
                            <c:when test="${empty codeInput}">
                                <i class="fa-solid fa-link"></i> Để gắn đơn này vào tài khoản, hãy tra cứu lại kèm <strong>mã đơn</strong> (in trên hóa đơn / phiếu đặt bàn).
                            </c:when>
                            <c:otherwise>
                                <form method="post" action="${ctx}/booking/lookup" style="display: flex; gap: 10px; align-items: center; flex-wrap: wrap; margin: 0;">
                                    <input type="hidden" name="action" value="claim">
                                    <input type="hidden" name="phone" value="<c:out value='${phoneInput}'/>">
                                    <input type="hidden" name="code" value="<c:out value='${r.bookingCode}'/>">
                                    <span><i class="fa-solid fa-link"></i> Đơn đặt tại quầy chưa gắn với tài khoản nào.</span>
                                    <button type="submit" class="btn btn-sm btn-primary">Gắn đơn vào tài khoản của tôi</button>
                                </form>
                                <div class="text-muted" style="font-size: .78rem; margin-top: 4px;">Chỉ gắn được khi số điện thoại trong hồ sơ của bạn trùng số đã dùng khi đặt bàn.
                                    Các đơn tại quầy khác của cùng số điện thoại cũng được gắn theo.</div>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </c:if>
            </div>
        </c:forEach>

        <c:if test="${not empty results}">
            <p class="text-muted" style="font-size: .84rem;"><i class="fa-solid fa-lock"></i> Muốn đổi lịch, hủy đơn, thanh toán cọc hoặc in hóa đơn?
                <a href="${ctx}/auth/login">Đăng nhập</a> hoặc <a href="${ctx}/auth/register">đăng ký</a> bằng số điện thoại đã đặt bàn,
                rồi tra cứu kèm mã đơn để gắn đơn đặt tại quầy vào tài khoản.</p>
        </c:if>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
