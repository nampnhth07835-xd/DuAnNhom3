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
                <h1 class="section-title mb-0">Kịch bản Bất ngờ, Nhạc/Video &amp; Chụp ảnh</h1>
                <p class="section-subtitle">Lên kế hoạch cầu hôn, tỏ tình hoặc kỷ niệm bí mật với mã bảo mật riêng (secret passcode), phát video kỷ niệm trên máy chiếu và thuê nhiếp ảnh gia.</p>
            </div>
            <c:if test="${draft.hasSurpriseSelection()}">
                <span class="badge badge-success" style="font-size: 0.88rem; padding: 8px 16px;">
                    <i class="fa-solid fa-check"></i> Đã thiết lập kịch bản (Phí chụp ảnh: <fmt:formatNumber value="${draft.photographyFee}" type="number" groupingUsed="true"/> đ)
                </span>
            </c:if>
        </div>

        <form method="post" action="${ctx}/surprises" enctype="multipart/form-data">
            <input type="hidden" name="action" value="saveSurprise">

            <!-- Step 1: Select Surprise Script -->
            <h2 class="mb-2" style="font-size: 1.45rem;">1. Chọn Kịch bản Điều phối bất ngờ</h2>
            <div class="grid grid-3 mb-3">
                <label class="card" style="cursor: pointer; border-width: 2px; border-color: ${empty draft.scriptId ? 'var(--color-primary)' : 'var(--color-border)'};">
                    <div class="card-body">
                        <div class="flex-between mb-1">
                            <span class="badge badge-neutral">TÙY CHỌN</span>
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
                    <div class="card-header"><h3 class="mb-0">2. Yêu cầu Phát Nhạc &amp; Video Kỷ niệm</h3></div>
                    <div class="card-body">
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Tên bài hát yêu cầu</label>
                                <input name="songTitle" type="text" class="form-control" value="<c:out value='${draft.songTitle}'/>" placeholder="VD: Perfect, A Thousand Years">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Ca sĩ / Bản phối</label>
                                <input name="artistName" type="text" class="form-control" value="<c:out value='${draft.artistName}'/>" placeholder="VD: Ed Sheeran (Acoustic)">
                            </div>
                        </div>
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Thời điểm phát nhạc/video</label>
                                <input name="playTimeSpot" type="time" class="form-control" value="<c:out value='${draft.playTimeSpot}'/>">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Tải lên Video / Ảnh kỷ niệm</label>
                                <input name="videoFile" type="file" accept="video/*,image/*" class="form-control" style="padding: 7px;">
                            </div>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Hoặc đường dẫn Video kỷ niệm</label>
                            <input name="customVideoUrl" type="text" class="form-control" value="<c:out value='${draft.customVideoUrl}'/>" placeholder="/media/video-couple.mp4">
                        </div>
                        <label style="display: flex; align-items: center; gap: 8px; cursor: pointer; font-size: 0.9rem;">
                            <input type="checkbox" name="useProjector" value="1" ${draft.useProjector ? 'checked' : ''}>
                            <span>Yêu cầu nhà hàng bố trí <strong>Máy chiếu / Màn hình LED</strong> chiếu video kỷ niệm</span>
                        </label>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><h3 class="mb-0">3. Dịch vụ Chụp ảnh &amp; Mã bảo mật</h3></div>
                    <div class="card-body">
                        <div class="grid grid-2" style="gap: 12px;">
                            <div class="form-group">
                                <label class="form-label">Gói Chụp ảnh / Quay phim</label>
                                <select name="photoServiceType" class="form-select">
                                    <option value="">Không đặt dịch vụ chụp ảnh</option>
                                    <option value="STAFF_TAKE_PHOTO" ${draft.photoServiceType == 'STAFF_TAKE_PHOTO' ? 'selected' : ''}>Nhân viên hỗ trợ chụp (Miễn phí / 100.000đ)</option>
                                    <option value="PRO_PHOTOGRAPHER" ${draft.photoServiceType == 'PRO_PHOTOGRAPHER' ? 'selected' : ''}>Nhiếp ảnh gia chuyên nghiệp (500k - 800k)</option>
                                    <option value="PRO_VIDEOGRAPHER" ${draft.photoServiceType == 'PRO_VIDEOGRAPHER' ? 'selected' : ''}>Quay phim chuyên nghiệp (1.000k - 1.500k)</option>
                                </select>
                            </div>
                            <div class="form-group">
                                <label class="form-label">Thời lượng (phút)</label>
                                <select name="photoDurationMinutes" class="form-select">
                                    <option value="30" ${draft.photoDurationMinutes == 30 ? 'selected' : ''}>30 phút</option>
                                    <option value="45" ${draft.photoDurationMinutes == 45 ? 'selected' : ''}>45 phút</option>
                                    <option value="60" ${draft.photoDurationMinutes == 60 ? 'selected' : ''}>60 phút</option>
                                    <option value="90" ${draft.photoDurationMinutes == 90 ? 'selected' : ''}>90 phút</option>
                                </select>
                            </div>
                        </div>

                        <div class="form-group">
                            <label class="form-label">Mã bảo mật kịch bản (Secret Passcode)</label>
                            <input name="secretPasscode" type="text" maxlength="20" class="form-control"
                                   value="<c:out value='${draft.secretPasscode}'/>" placeholder="VD: LOVE2026 — Mật khẩu ra hiệu cho nhân viên">
                            <span class="form-hint">Nhân viên chỉ kích hoạt màn bất ngờ khi bạn đọc hoặc xác nhận đúng mã này.</span>
                        </div>

                        <div style="display: grid; gap: 10px;">
                            <button type="submit" class="btn btn-primary w-full">
                                <i class="fa-solid fa-heart"></i> Lưu Kịch bản vào Đơn đặt bàn
                            </button>
                            <button type="submit" name="goCheckout" value="1" class="btn btn-gold w-full">
                                Lưu &amp; Đi tới Đặt bàn ngay &rarr;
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
