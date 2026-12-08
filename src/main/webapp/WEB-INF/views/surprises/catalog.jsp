<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 22px;">
            <div>
                <div class="section-eyebrow"><i class="fa-solid fa-heart"></i> Đạo diễn khoảnh khắc đáng nhớ</div>
                <h1 class="section-title mb-0">Kịch bản bất ngờ, nhạc/video &amp; chụp ảnh</h1>
                <p class="section-subtitle">Lên kế hoạch cầu hôn, kỷ niệm bất ngờ.</p>
            </div>
            <c:if test="${draft.hasSurpriseSelection()}">
                <span class="badge badge-success" style="font-size: 0.88rem; padding: 8px 16px;">
                    <i class="fa-solid fa-check"></i> Đã thiết lập kịch bản (phí chụp ảnh: <fmt:formatNumber value="${draft.photographyFee}" type="number" groupingUsed="true"/> đ)
                </span>
            </c:if>
        </div>

        <form method="post" action="${ctx}/surprises" enctype="multipart/form-data">
            <input type="hidden" name="action" value="saveSurprise">

            <!-- Step 1: Select Surprise Script -->
            <h2 class="mb-2" style="font-size: 1.45rem;">1. Chọn kịch bản điều phối bất ngờ</h2>
            <div class="grid grid-3 mb-3">
                <label class="card" style="cursor: pointer; border-width: 2px; border-color: ${empty draft.scriptId ? 'var(--color-primary)' : 'var(--color-border)'};">
                    <div class="card-body">
                        <div class="flex-between mb-1">
                            <span class="badge badge-neutral">Tùy chọn</span>
                            <input type="radio" name="scriptId" value="" ${empty draft.scriptId ? 'checked' : ''}>
                        </div>
                        <h4>Không chọn kịch bản sẵn</h4>
                        <p class="text-muted mb-0" style="font-size: 0.85rem;">Chỉ đặt riêng nhạc nền / video kỷ niệm hoặc gói chụp ảnh bên dưới.</p>
                    </div>
                </label>

                <c:forEach var="sc" items="${scripts}">
                    <label class="card card-hover" style="cursor: pointer; border-width: 2px; border-color: ${draft.scriptId == sc.scriptId ? 'var(--color-primary)' : 'var(--color-border)'};">
                        <div class="card-body">
                            <div class="flex-between mb-1">
                                <span class="badge badge-primary"><c:out value="${sc.scriptTypeLabel}"/></span>
                                <input type="radio" name="scriptId" value="${sc.scriptId}" ${draft.scriptId == sc.scriptId ? 'checked' : ''}>
                            </div>
                            <h3 class="mb-1" style="font-size: 1.12rem;"><c:out value="${sc.scriptTitle}"/></h3>
                            <p class="text-muted" style="font-size: 0.84rem; margin-bottom: 8px;"><c:out value="${sc.stepByStepInstructions}"/></p>
                            <c:if test="${not empty sc.staffCoordinationNote}">
                                <div style="font-size: 0.78rem; color: var(--color-accent-dark);">
                                    <i class="fa-solid fa-headset"></i> <c:out value="${sc.staffCoordinationNote}"/>
                                </div>
                            </c:if>
                        </div>
                    </label>
                </c:forEach>
            </div>

            <!-- Step 2: Music/Video & Step 3: Photography + Secret Passcode -->
            <div class="grid grid-2" style="align-items: start;">
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">2. Yêu cầu phát nhạc &amp; video kỷ niệm</h3></div>
                    <div class="card-body">
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Tên bài hát yêu cầu</label>
                                <input name="songTitle" type="text" class="form-control" value="<c:out value='${draft.songTitle}'/>" placeholder="VD: Perfect, A Thousand Years">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Ca sĩ / bản phối</label>
                                <input name="artistName" type="text" class="form-control" value="<c:out value='${draft.artistName}'/>" placeholder="VD: Ed Sheeran (Acoustic)">
                            </div>
                        </div>
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Thời điểm phát nhạc/video</label>
                                <input name="playTimeSpot" type="time" class="form-control" min="${stayStart}" max="${stayEnd}" value="<c:out value='${draft.playTimeSpot}'/>">
                                <c:choose><c:when test="${not empty stayStart}"><div class="text-muted mt-1" style="font-size: 0.78rem;"><i class="fa-regular fa-clock"></i> Trong lúc bạn ngồi tại bàn: <strong>${stayStart} – ${stayEnd}</strong></div></c:when><c:otherwise><div class="text-muted mt-1" style="font-size: 0.78rem;"><i class="fa-regular fa-clock"></i> Giờ này phải nằm trong thời gian bạn ngồi tại bàn (chọn giờ đến ở trang Đặt bàn).</div></c:otherwise></c:choose>

                            </div>
                            <div class="form-group">
                                <label class="form-label">Tải lên video / ảnh kỷ niệm</label>
                                <input name="videoFile" type="file" accept="video/*,image/*" class="form-control" style="padding: 7px;">
                            </div>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Hoặc đường dẫn video kỷ niệm</label>
                            <input name="customVideoUrl" type="text" class="form-control" value="<c:out value='${draft.customVideoUrl}'/>" placeholder="/media/video-couple.mp4">
                        </div>
                        <label style="display: flex; align-items: center; gap: 8px; cursor: pointer; font-size: 0.9rem;">
                            <input type="checkbox" name="useProjector" value="1" ${draft.useProjector ? 'checked' : ''}>
                            <span>Yêu cầu nhà hàng bố trí <strong>Máy chiếu / màn hình LED</strong> chiếu video kỷ niệm</span>
                        </label>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><h3 class="mb-0">3. Dịch vụ chụp ảnh &amp; mã bảo mật</h3></div>
                    <div class="card-body">
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Gói chụp ảnh / quay phim</label>
                                <select name="photoServiceType" id="photoType" class="form-select">
                                    <option value="">Không đặt dịch vụ chụp ảnh</option>
                                    <c:forEach var="e" items="${photoPricing}">
                                        <option value="${e.key}" ${draft.photoServiceType == e.key ? 'selected' : ''}
                                                data-base="${e.value.base}" data-included="${e.value.included}" data-extra="${e.value.extraPer30}">
                                            <c:choose>
                                                <c:when test="${e.key == 'STAFF_TAKE_PHOTO'}">Nhân viên hỗ trợ chụp (miễn phí ${e.value.included} phút đầu)</c:when>
                                                <c:when test="${e.key == 'PRO_PHOTOGRAPHER'}">Nhiếp ảnh gia chuyên nghiệp (<fmt:formatNumber value="${e.value.base}" type="number" groupingUsed="true"/>đ / ${e.value.included} phút đầu)</c:when>
                                                <c:otherwise>Quay phim chuyên nghiệp (<fmt:formatNumber value="${e.value.base}" type="number" groupingUsed="true"/>đ / ${e.value.included} phút đầu)</c:otherwise>
                                            </c:choose>
                                        </option>
                                    </c:forEach>
                                </select>
                            </div>
                            <div class="form-group">
                                <label class="form-label">Thời lượng (phút)</label>
                                <select name="photoDurationMinutes" id="photoDur" class="form-select">
                                    <c:forEach var="m" begin="30" end="${photoMaxMinutes}" step="30">
                                        <option value="${m}" ${draft.photoDurationMinutes == m ? 'selected' : ''}>${m} phút</option>
                                    </c:forEach>
                                </select>
                            </div>
                        </div>
                        <div class="photo-fee" id="photoFeeBox" style="background:#fffaf7;border:1px solid #f0e6e1;border-radius:12px;padding:10px 12px;font-size:0.88rem;margin-bottom:14px;">
                            <div id="photoFeeLine"><i class="fa-solid fa-camera"></i> Chưa chọn gói chụp ảnh.</div>
                            <small class="text-muted" style="display:block;margin-top:4px;">Quy định: mỗi gói có số phút đầu theo giá gói; sau đó cứ mỗi 30 phút cộng thêm phí (lẻ phút tính tròn 30 phút). Tối đa ${photoMaxMinutes} phút.</small>
                        </div>
                        <script>
                        (function () {
                            const type = document.getElementById('photoType'), dur = document.getElementById('photoDur'), line = document.getElementById('photoFeeLine');
                            const vnd = function (n) { return Math.round(n).toLocaleString('vi-VN') + 'đ'; };
                            function calc() {
                                const o = type.selectedOptions[0];
                                if (!o || !o.value) { line.innerHTML = '<i class="fa-solid fa-camera"></i> Chưa chọn gói chụp ảnh.'; dur.disabled = true; return; }
                                dur.disabled = false;
                                const base = Number(o.dataset.base), inc = Number(o.dataset.included), extra = Number(o.dataset.extra), d = Number(dur.value);
                                const blocks = Math.ceil(Math.max(0, d - inc) / 30);
                                const fee = base + blocks * extra;
                                line.innerHTML = '<i class="fa-solid fa-camera"></i> ' + d + ' phút = ' + (base > 0 ? vnd(base) + ' (' + inc + ' phút đầu)' : inc + ' phút đầu miễn phí')
                                    + (blocks > 0 ? ' + ' + blocks + ' × ' + vnd(extra) + ' (mỗi 30 phút thêm)' : '') + ' → <strong>' + vnd(fee) + '</strong>';
                            }
                            type.addEventListener('change', calc); dur.addEventListener('change', calc); calc();
                        })();
                        </script>

                        <div class="form-group">
                            <label class="form-label">Mã bảo mật kịch bản (secret passcode)</label>
                            <input name="secretPasscode" type="text" maxlength="20" class="form-control"
                                   value="<c:out value='${draft.secretPasscode}'/>" placeholder="VD: LOVE2026 — Mật khẩu ra hiệu cho nhân viên">
                            <span class="form-hint">Nhân viên chỉ kích hoạt màn bất ngờ khi bạn đọc hoặc xác nhận đúng mã này.</span>
                        </div>

                        <div style="display: grid; gap: 10px;">
                            <button type="submit" class="btn btn-primary w-full">
                                <i class="fa-solid fa-heart"></i> Lưu kịch bản vào đơn đặt bàn
                            </button>
                            <button type="submit" name="goCheckout" value="1" class="btn btn-gold w-full">
                                Lưu &amp; đi tới đặt bàn ngay &rarr;
                            </button>
                        </div>
                    </div>
                </div>
            </div>
        </form>

        <c:if test="${draft.hasSurpriseSelection()}">
            <form method="post" action="${ctx}/surprises" class="mt-2">
                <input type="hidden" name="action" value="clearSurprise">
                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">
                    <i class="fa-solid fa-trash"></i> Gỡ kịch bản bất ngờ khỏi đơn hiện tại
                </button>
            </form>
        </c:if>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
