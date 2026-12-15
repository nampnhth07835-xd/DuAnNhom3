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

        <style>
            .sp-steps { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin-bottom: 10px; }
            .sp-step-tab { display: flex; align-items: center; gap: 8px; padding: 10px 14px; border: 1.5px solid var(--color-border);
                border-radius: 12px; background: #FFF; color: var(--color-text-muted); font-weight: 600; font-size: 0.86rem; cursor: pointer; transition: all .18s ease; }
            .sp-step-tab .num { width: 24px; height: 24px; border-radius: 50%; display: inline-flex; align-items: center; justify-content: center;
                background: var(--color-surface-alt); font-size: 0.8rem; flex-shrink: 0; }
            .sp-step-tab.active { border-color: var(--color-primary); background: var(--color-primary-soft); color: var(--color-primary-dark); }
            .sp-step-tab.active .num, .sp-step-tab.done .num { background: var(--color-primary); color: #FFF; }
            .sp-fc-panel { display: none; }
            .sp-fc-panel.active { display: block; animation: spFade .2s ease-out; }
            @keyframes spFade { from { opacity: 0; transform: translateY(6px); } to { opacity: 1; transform: translateY(0); } }
            .sp-progress { height: 5px; background: var(--color-surface-alt); border-radius: 999px; overflow: hidden; margin-bottom: 18px; }
            .sp-progress-bar { height: 100%; background: var(--color-primary); border-radius: 999px; transition: width .25s ease; }
            @media (max-width: 720px) { .sp-steps { grid-template-columns: 1fr; } }
        </style>

        <div class="sp-steps">
            <button type="button" class="sp-step-tab active" data-card="1" onclick="showSurpriseCard(1)"><span class="num">1</span> Kịch bản điều phối</button>
            <button type="button" class="sp-step-tab" data-card="2" onclick="showSurpriseCard(2)"><span class="num">2</span> Nhạc &amp; video kỷ niệm</button>
            <button type="button" class="sp-step-tab" data-card="3" onclick="showSurpriseCard(3)"><span class="num">3</span> Chụp ảnh &amp; mã bảo mật</button>
        </div>
        <div class="sp-progress"><div class="sp-progress-bar" id="spProgressBar" style="width: 33.33%;"></div></div>

        <form id="surpriseForm" method="post" action="${ctx}/surprises" enctype="multipart/form-data" data-keep-draft>
            <input type="hidden" name="action" value="saveSurprise">

            <!-- Flashcard 1: Select Surprise Script -->
            <section id="spCard1" class="sp-fc-panel active">
                <div class="card mb-3">
                    <div class="card-header flex-between flex-wrap gap-sm">
                        <h3 class="mb-0">Thẻ 1/3 · Chọn kịch bản điều phối bất ngờ <span class="text-muted" style="font-size: 0.85rem; font-weight: 400;">(tùy chọn)</span></h3>
                        <span class="text-muted" style="font-size: 0.82rem;">Không bắt buộc chọn đủ cả 3 thẻ</span>
                    </div>
                    <div class="card-body">
                        <div class="grid grid-3 mb-3">
                            <label class="card" style="cursor: pointer; border-width: 2px; border-color: ${empty draft.scriptId ? 'var(--color-primary)' : 'var(--color-border)'};">
                                <div class="card-body">
                                    <div class="flex-between mb-1">
                                        <span class="badge badge-neutral">Tùy chọn</span>
                                        <input type="radio" name="scriptId" value="" ${empty draft.scriptId ? 'checked' : ''}>
                                    </div>
                                    <h4>Không chọn kịch bản sẵn</h4>
                                    <p class="text-muted mb-0" style="font-size: 0.85rem;">Chỉ đặt riêng nhạc nền / video kỷ niệm hoặc gói chụp ảnh ở các thẻ sau.</p>
                                </div>
                            </label>

                            <c:forEach var="sc" items="${scripts}">
                                <label class="card card-hover" style="cursor: pointer; border-width: 2px; border-color: ${draft.scriptId == sc.scriptId ? 'var(--color-primary)' : 'var(--color-border)'};">
                                    <div class="card-body">
                                        <div class="flex-between mb-1">
                                            <span class="badge badge-primary"><c:out value="${sc.scriptTypeLabel}"/></span>
                                            <input type="radio" name="scriptId" value="${sc.scriptId}" ${draft.scriptId == sc.scriptId ? 'checked' : ''}>
                                        </div>
                                        <h3 class="mb-1" style="font-size: 1.08rem;"><c:out value="${sc.scriptTitle}"/></h3>
                                        <div class="text-muted" style="font-size: 0.84rem; margin-bottom: 8px;">
                                            <c:forEach var="st" items="${sc.steps}" varStatus="si">
                                                <div><strong>Bước ${si.count}:</strong> <c:out value="${st}"/></div>
                                            </c:forEach>
                                        </div>
                                        <c:if test="${not empty sc.staffCoordinationNote}">
                                            <div style="font-size: 0.78rem; color: var(--color-accent-dark);">
                                                <i class="fa-solid fa-headset"></i> <c:out value="${sc.staffCoordinationNote}"/>
                                            </div>
                                        </c:if>
                                    </div>
                                </label>
                            </c:forEach>
                        </div>
                        <div class="flex-between">
                            <span></span>
                            <button type="button" class="btn btn-primary btn-sm" onclick="showSurpriseCard(2)">Tiếp tục · Nhạc &amp; video &rarr;</button>
                        </div>
                    </div>
                </div>
            </section>

            <!-- Flashcard 2: Music & Video -->
            <section id="spCard2" class="sp-fc-panel">
                <div class="card mb-3">
                    <div class="card-header"><h3 class="mb-0">Thẻ 2/3 · Yêu cầu phát nhạc &amp; video kỷ niệm</h3></div>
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
                        <label style="display: flex; align-items: center; gap: 8px; cursor: pointer; font-size: 0.9rem; margin-bottom: 16px;">
                            <input type="checkbox" name="useProjector" value="1" ${draft.useProjector ? 'checked' : ''}>
                            <span>Yêu cầu nhà hàng bố trí <strong>Máy chiếu / màn hình LED</strong> chiếu video kỷ niệm</span>
                        </label>
                        <div class="flex-between">
                            <button type="button" class="btn btn-ghost btn-sm" onclick="showSurpriseCard(1)">&larr; Quay lại kịch bản</button>
                            <button type="button" class="btn btn-primary btn-sm" onclick="showSurpriseCard(3)">Tiếp tục · Chụp ảnh &amp; mật mã &rarr;</button>
                        </div>
                    </div>
                </div>
            </section>

            <!-- Flashcard 3: Photography & Secret Passcode -->
            <section id="spCard3" class="sp-fc-panel">
                <div class="card mb-3">
                    <div class="card-header"><h3 class="mb-0">Thẻ 3/3 · Dịch vụ chụp ảnh &amp; mã bảo mật</h3></div>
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

                        <div class="form-group">
                            <label class="form-label">Mã bảo mật kịch bản (secret passcode)</label>
                            <input name="secretPasscode" type="text" maxlength="20" class="form-control"
                                   value="<c:out value='${draft.secretPasscode}'/>" placeholder="VD: LOVE2026 — Mật khẩu ra hiệu cho nhân viên">
                            <span class="nb-live-hint">Nhân viên chỉ kích hoạt màn bất ngờ khi bạn đọc hoặc xác nhận đúng mã này.</span>
                        </div>

                        <div class="flex-between flex-wrap gap-sm mt-3">
                            <button type="button" class="btn btn-ghost btn-sm" onclick="showSurpriseCard(2)">&larr; Quay lại nhạc &amp; video</button>
                            <div class="flex flex-wrap gap-sm">
                                <button type="submit" class="btn btn-primary btn-sm">
                                    <i class="fa-solid fa-heart"></i> Lưu kịch bản vào đơn đặt bàn
                                </button>
                                <button type="submit" name="goCheckout" value="1" class="btn btn-gold btn-sm">
                                    Lưu &amp; đi tới đặt bàn ngay &rarr;
                                </button>
                            </div>
                        </div>
                    </div>
                </div>
            </section>
        </form>

        <script>
        function showSurpriseCard(n) {
            [1, 2, 3].forEach(function (i) {
                var p = document.getElementById('spCard' + i);
                if (p) p.classList.toggle('active', i === n);
            });
            document.querySelectorAll('.sp-step-tab').forEach(function (b) {
                var idx = Number(b.dataset.card);
                b.classList.toggle('active', idx === n);
                b.classList.toggle('done', idx < n);
            });
            var bar = document.getElementById('spProgressBar');
            if (bar) bar.style.width = (n * 100 / 3) + '%';
        }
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
