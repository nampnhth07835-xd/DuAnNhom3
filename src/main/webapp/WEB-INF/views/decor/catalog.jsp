<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 20px; display: block;">
            <div class="flex-between flex-wrap gap-sm">
                <div>
                    <div class="section-eyebrow"><i class="fa-solid fa-wand-magic-sparkles"></i> Cá nhân hóa không gian</div>
                    <h1 class="section-title mb-0">Dịch vụ trang trí bàn &amp; không gian</h1>
                    <p class="section-subtitle">Chọn thêm phụ kiện và phong cách trang trí cho bàn của bạn.</p>
                </div>
                <div class="flex flex-wrap gap-sm" style="align-items: center;">
                    <c:if test="${draft.hasThemeSelection()}">
                        <span class="badge badge-neutral"><i class="fa-solid fa-palette"></i> Chủ đề: <c:out value="${draft.themeName}"/></span>
                    </c:if>
                    <c:if test="${draft.decorConfirmed}">
                        <span class="badge badge-success" style="font-size: 0.85rem; padding: 8px 14px;">
                            <i class="fa-solid fa-circle-check"></i> Đã xác nhận
                        </span>
                    </c:if>
                </div>
            </div>
            <form id="decorFilterForm" method="get" action="${ctx}/decor" data-no-auto class="flex flex-wrap gap-sm"
                  style="align-items: center; border-top: 1px dashed rgba(123,30,59,0.16); padding-top: 14px; margin-top: 14px;">
                <select name="category" class="form-select" style="width: 195px;">
                    <option value="">Tất cả nhóm dịch vụ</option>
                    <option value="FLOWER" ${categoryFilter == 'FLOWER' ? 'selected' : ''}>Hoa tươi</option>
                    <option value="CANDLE" ${categoryFilter == 'CANDLE' ? 'selected' : ''}>Nến</option>
                    <option value="STRING_LIGHT" ${categoryFilter == 'STRING_LIGHT' ? 'selected' : ''}>Đèn dây</option>
                    <option value="LED_LIGHT" ${categoryFilter == 'LED_LIGHT' ? 'selected' : ''}>Đèn LED</option>
                    <option value="LIGHTING" ${categoryFilter == 'LIGHTING' ? 'selected' : ''}>Đèn &amp; Ánh sáng</option>
                    <option value="BALLOON" ${categoryFilter == 'BALLOON' ? 'selected' : ''}>Bóng bay</option>
                    <option value="BANNER" ${categoryFilter == 'BANNER' ? 'selected' : ''}>Banner / bảng tên</option>
                    <option value="PHOTO_FRAME" ${categoryFilter == 'PHOTO_FRAME' ? 'selected' : ''}>Khung ảnh</option>
                    <option value="MEMORY_PHOTO" ${categoryFilter == 'MEMORY_PHOTO' ? 'selected' : ''}>Ảnh kỷ niệm</option>
                    <option value="WALKWAY" ${categoryFilter == 'WALKWAY' ? 'selected' : ''}>Lối đi</option>
                    <option value="PRIVATE_ROOM" ${categoryFilter == 'PRIVATE_ROOM' ? 'selected' : ''}>Phòng riêng</option>
                    <option value="COLOR_TONE" ${categoryFilter == 'COLOR_TONE' ? 'selected' : ''}>Theo tông màu</option>
                </select>
                <input name="keyword" type="text" class="form-control" style="flex: 1; min-width: 190px;"
                       value="<c:out value='${keyword}'/>"
                       placeholder="Tìm dịch vụ (hoa hồng, nến, bóng bay...)...">
                <input name="maxPrice" type="number" step="50000" class="form-control" style="width: 155px;"
                       value="<c:out value='${maxPrice}'/>" placeholder="Giá tối đa (đ)">
                <select name="sortBy" class="form-select" style="width: 175px;">
                    <option value="category" ${sortBy == 'category' ? 'selected' : ''}>Theo nhóm dịch vụ</option>
                    <option value="price_asc" ${sortBy == 'price_asc' ? 'selected' : ''}>Giá thấp đến cao</option>
                    <option value="price_desc" ${sortBy == 'price_desc' ? 'selected' : ''}>Giá cao đến thấp</option>
                </select>
                <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                <a href="${ctx}/decor" class="btn btn-ghost btn-sm" id="decorFilterReset" style="display: none;">Đặt lại</a>
            </form>
        </div>

        <!-- Main Decor Configurator Form -->
        <form id="decorConfigForm" method="post" action="${ctx}/decor" enctype="multipart/form-data" data-keep-draft>
            <input type="hidden" id="decorFormAction" name="action" value="saveDecor">
            <input type="hidden" id="decorGoCheckout" name="goCheckout" value="0">
            <input type="hidden" id="selectedSampleImageUrl" name="selectedSampleImageUrl" value="<c:out value='${draft.selectedSampleImageUrl}'/>">

            <div class="grid grid-2" style="grid-template-columns: 1.25fr 0.75fr; align-items: start; gap: 20px;">
                <!-- LEFT COLUMN: Flashcard 3 The -->
                <div style="display: grid; gap: 14px;">
                    <div class="grid grid-3" style="gap: 8px;">
                        <button type="button" class="btn btn-primary btn-sm dc-fc-tab" data-card="1" onclick="showDecorCard(1)">1. Dịch vụ trang trí</button>
                        <button type="button" class="btn btn-outline btn-sm dc-fc-tab" data-card="2" onclick="showDecorCard(2)">2. Phong cách bàn</button>
                        <button type="button" class="btn btn-outline btn-sm dc-fc-tab" data-card="3" onclick="showDecorCard(3)">3. Ảnh mẫu &amp; tham khảo</button>
                    </div>
                    <div id="decorCard1" class="dc-fc-panel">
                    <!-- 1. Danh sách Dịch vụ Trang trí -->
                    <div id="decor-services-list" class="card">
                        <div class="card-header flex-between flex-wrap gap-sm">
                            <h3 class="mb-0">1. Danh sách dịch vụ trang trí</h3>
                            <span id="decorVisibleCount" class="badge badge-neutral" style="font-size: 0.8rem;"></span>
                        </div>
                        <div class="card-body" style="padding: 14px;">
                            <c:choose>
                                <c:when test="${empty decorServices}">
                                    <div style="text-align: center; padding: 24px;" class="text-muted">
                                        Chưa có dịch vụ trong nhóm này. <a href="${ctx}/decor">Xem tất cả dịch vụ</a>
                                    </div>
                                </c:when>
                                <c:otherwise>
                                    <div id="decorServiceGrid" style="display: grid; gap: 12px;">
                                        <c:forTokens var="grpSpec" items="GROUP_FLOWER|Hoa tươi trang trí,GROUP_LIGHT|Nến & Ánh sáng,GROUP_DECOR|Bóng bay & Banner,GROUP_MEMORY|Ảnh kỷ niệm & Khung ảnh,GROUP_SPACE|Không gian & Phong cách" delims=",">
                                            <c:set var="gp" value="${fn:split(grpSpec, '|')}"/>
                                            <c:set var="gCode" value="${gp[0]}"/>
                                            <c:set var="gName" value="${gp[1]}"/>
                                            <c:set var="gHas" value="0"/>
                                            <c:forEach var="cs" items="${decorServices}">
                                                <c:if test="${cs.parentGroupCode == gCode}"><c:set var="gHas" value="${gHas + 1}"/></c:if>
                                            </c:forEach>
                                            <c:if test="${gHas > 0}">
                                                <details class="dc-svc-group" open data-group-code="${gCode}">
                                                    <summary class="dc-svc-group-head" style="cursor: pointer; list-style: none;">
                                                        <span><i class="fa-solid fa-layer-group"></i> <c:out value="${gName}"/></span>
                                                        <span class="badge badge-neutral dc-grp-count">${gHas} dịch vụ</span>
                                                    </summary>
                                                    <div class="dc-svc-grid">
                                                        <c:forEach var="s" items="${decorServices}">
                                                            <c:if test="${s.parentGroupCode == gCode}">
                                                                <c:set var="curQty" value="${not empty draft.decorServiceQuantities[s.serviceId] ? draft.decorServiceQuantities[s.serviceId] : 0}"/>
                                                                <div class="dc-svc-card decor-svc-row ${curQty > 0 ? 'is-picked' : ''}"
                                                                     data-name="<c:out value='${s.serviceName}'/> <c:out value='${s.categoryLabel}'/>"
                                                                     data-category="<c:out value='${s.category}'/>"
                                                                     data-price="${s.unitPrice}">
                                                                    <div style="display: flex; align-items: flex-start; justify-content: space-between; gap: 8px;">
                                                                        <strong style="font-size: 0.9rem; line-height: 1.35;"><c:out value="${s.serviceName}"/></strong>
                                                                        <span class="badge badge-neutral" style="font-size: 0.7rem; flex-shrink: 0;"><c:out value="${s.categoryLabel}"/></span>
                                                                    </div>
                                                                    <div class="dc-svc-foot">
                                                                        <strong style="color: var(--color-primary); font-size: 0.92rem; white-space: nowrap;">
                                                                            <fmt:formatNumber value="${s.unitPrice}" type="number" groupingUsed="true"/> đ
                                                                        </strong>
                                                                        <div class="flex" style="align-items: center; gap: 4px;">
                                                                            <button type="button" class="btn btn-outline btn-sm" style="width: 30px; height: 30px; padding: 0;" onclick="stepDecorQty(this, -1)" aria-label="Giảm">&minus;</button>
                                                                            <input type="number" min="0" max="50" step="1" inputmode="numeric"
                                                                                   name="svcQty_${s.serviceId}"
                                                                                   value="${curQty}"
                                                                                   data-svc-id="${s.serviceId}"
                                                                                   data-svc-name="<c:out value='${s.serviceName}'/>"
                                                                                   data-svc-price="${s.unitPrice}"
                                                                                   oninput="this.value = this.value.replace(/[^0-9]/g, '');"
                                                                                   class="form-control svc-qty-input"
                                                                                   style="width: 48px; text-align: center; padding: 4px;">
                                                                            <button type="button" class="btn btn-outline btn-sm" style="width: 30px; height: 30px; padding: 0;" onclick="stepDecorQty(this, 1)" aria-label="Tăng">+</button>
                                                                        </div>
                                                                    </div>
                                                                </div>
                                                            </c:if>
                                                        </c:forEach>
                                                    </div>
                                                </details>
                                            </c:if>
                                        </c:forTokens>
                                    </div>
                                    <div id="decorEmptyFilterNote" class="text-center text-muted py-3" style="display: none; font-size: 0.88rem;">Không tìm thấy dịch vụ phù hợp.</div>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </div>
                    <div class="flex-between mt-2">
                        <span></span>
                        <button type="button" class="btn btn-primary btn-sm" onclick="showDecorCard(2)">Tiếp tục · Phong cách bàn &rarr;</button>
                    </div>
                    </div>

                    <div id="decorCard2" class="dc-fc-panel" style="display: none;">
                    <!-- 2. Chọn phong cách trang trí bàn -->
                    <div class="card">
                        <div class="card-header flex-between">
                            <h3 class="mb-0">2. Chọn phong cách trang trí bàn</h3>
                            <span class="badge badge-neutral">Thẻ 2/3</span>
                        </div>
                        <div class="card-body">
                            <div class="grid grid-2" style="gap: 12px;">
                                <label style="display: block; padding: 12px; border-radius: 10px; cursor: pointer; border: 2px solid ${empty draft.decorStyleId ? 'var(--color-primary)' : 'var(--color-border)'}; background: var(--color-bg);">
                                    <div class="flex-between mb-1">
                                        <strong>Tự do / mặc định theo chủ đề</strong>
                                        <input type="radio" name="decorStyleId" value="" data-style-price="0" data-style-name="Tự do theo chủ đề" class="style-radio" ${empty draft.decorStyleId ? 'checked' : ''}>
                                    </div>
                                    <div class="text-muted" style="font-size: 0.82rem;">Không phụ phí phong cách, tự phối các hạng mục bên dưới.</div>
                                </label>

                                <c:forEach var="st" items="${decorStyles}">
                                    <label style="display: block; padding: 12px; border-radius: 10px; cursor: pointer; border: 2px solid ${draft.decorStyleId == st.styleId ? 'var(--color-primary)' : 'var(--color-border)'}; background: #fff;">
                                        <div class="flex-between mb-1">
                                            <strong><c:out value="${st.styleName}"/></strong>
                                            <input type="radio" name="decorStyleId" value="${st.styleId}"
                                                   data-style-price="${st.surchargePrice}"
                                                   data-style-name="<c:out value='${st.styleName}'/>"
                                                   data-style-tone="<c:out value='${st.defaultColorTone}'/>"
                                                   class="style-radio" ${draft.decorStyleId == st.styleId ? 'checked' : ''}>
                                        </div>
                                        <div class="text-muted" style="font-size: 0.82rem; margin-bottom: 6px;"><c:out value="${st.description}"/></div>
                                        <div class="flex-between" style="font-size: 0.82rem;">
                                            <span class="badge badge-neutral"><c:out value="${not empty st.defaultColorTone ? st.defaultColorTone : 'Đa tông màu'}"/></span>
                                            <strong style="color: var(--color-primary);">+<fmt:formatNumber value="${st.surchargePrice}" type="number" groupingUsed="true"/> đ</strong>
                                        </div>
                                    </label>
                                </c:forEach>
                            </div>
                            <div class="form-group mt-2 mb-0">
                                <label class="form-label" style="font-size: 0.82rem;">Ghi chú thêm về phong cách bày trí bàn (tùy chọn)</label>
                                <input name="customTableStyle" type="text" class="form-control"
                                       value="<c:if test='${empty draft.decorStyleId}'><c:out value='${draft.tableStyle}'/></c:if>"
                                       placeholder="VD: Xếp nến dọc cạnh cửa sổ, đặt hoa thấp giữa bàn...">
                            </div>
                        </div>
                    </div>
                    <div class="flex-between mt-2">
                        <button type="button" class="btn btn-ghost btn-sm" onclick="showDecorCard(1)">&larr; Quay lại dịch vụ</button>
                        <button type="button" class="btn btn-primary btn-sm" onclick="showDecorCard(3)">Tiếp tục · Ảnh mẫu &rarr;</button>
                    </div>
                    </div>

                    <div id="decorCard3" class="dc-fc-panel" style="display: none;">
                    <!-- 3. Yêu cầu trang trí theo hình ảnh mẫu & Tải hình ảnh tham khảo -->
                    <div class="card">
                        <div class="card-header flex-between">
                            <h3 class="mb-0">3. Ảnh mẫu &amp; ảnh tham khảo (tùy chọn)</h3>
                            <span class="badge badge-neutral">Thẻ 3/3</span>
                        </div>
                        <div class="card-body">
                            <div class="form-group">
                                <label class="form-label">Tải hình ảnh tham khảo trang trí của bạn (tùy chọn)</label>
                                <input id="referencePhotoInput" name="referencePhoto" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                                <div id="uploadedPreviewBox" class="mt-2" style="${empty draft.customUploadedPhotoUrl ? 'display:none;' : ''}">
                                    <div class="text-muted mb-1" style="font-size: 0.8rem;">Ảnh tham khảo đã tải lên:</div>
                                    <c:set var="upImg" value="${draft.customUploadedPhotoUrl}"/>
                                    <c:if test="${not empty upImg and not fn:startsWith(upImg, 'http') and not fn:startsWith(upImg, '//')}">
                                        <c:set var="upImg" value="${fn:startsWith(upImg, '/') ? ctx.concat(upImg) : ctx.concat('/').concat(upImg)}"/>
                                    </c:if>
                                    <img id="uploadedPreviewImg"
                                         src="<c:out value='${upImg}'/>"
                                         alt="Ảnh tham khảo trang trí"
                                         onerror="this.style.display='none';"
                                         style="max-height: 150px; border-radius: 10px; border: 1px solid var(--color-border);">
                                </div>
                            </div>

                            <div class="form-group mb-0">
                                <div class="flex-between mb-1">
                                    <label class="form-label mb-0">Hoặc chọn yêu cầu trang trí theo hình ảnh mẫu có sẵn:</label>
                                    <button type="button" class="btn btn-ghost btn-sm" onclick="clearSampleImage()" style="font-size: 0.78rem;">Bỏ chọn ảnh mẫu</button>
                                </div>
                                <c:choose>
                                    <c:when test="${empty sampleGallery}">
                                        <p class="text-muted mb-0" style="font-size: 0.85rem;">Chưa có hình ảnh mẫu trong thư viện. Bạn có thể tải trực tiếp ảnh tham khảo ở ô bên trên.</p>
                                    </c:when>
                                    <c:otherwise>
                                        <div class="grid grid-3" style="gap: 10px; max-height: 280px; overflow-y: auto; padding: 4px;">
                                            <c:forEach var="g" items="${sampleGallery}">
                                                <c:set var="sgImg" value="${g.imageUrl}"/>
                                                <c:if test="${not empty sgImg and not fn:startsWith(sgImg, 'http') and not fn:startsWith(sgImg, '//')}">
                                                    <c:set var="sgImg" value="${ctx}${sgImg}"/>
                                                </c:if>
                                                <div class="sample-img-card"
                                                     data-sample-url="<c:out value='${g.imageUrl}'/>"
                                                     onclick="selectSampleImage(this)"
                                                     style="cursor: pointer; border-radius: 8px; overflow: hidden; border: 2px solid ${draft.selectedSampleImageUrl == g.imageUrl ? 'var(--color-primary)' : 'var(--color-border)'}; background: #fff;">
                                                    <img src="${sgImg}" alt="<c:out value='${g.themeName}'/>"
                                                         style="width: 100%; height: 95px; object-fit: cover;">
                                                    <div style="padding: 6px 8px; font-size: 0.76rem;">
                                                        <div style="font-weight: 600; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;"><c:out value="${g.themeName}"/></div>
                                                        <div class="text-muted"><c:out value="${not empty g.colorTone ? g.colorTone : 'Ảnh mẫu'}"/></div>
                                                    </div>
                                                </div>
                                            </c:forEach>
                                        </div>
                                    </c:otherwise>
                                </c:choose>
                            </div>
                        </div>
                    </div>
                    <div class="flex-between mt-2">
                        <button type="button" class="btn btn-ghost btn-sm" onclick="showDecorCard(2)">&larr; Quay lại phong cách</button>
                        <button type="button" class="btn btn-primary btn-sm" onclick="openConfirmDecorModal()">Xác nhận trang trí &rarr;</button>
                    </div>
                    </div>
                </div>

                <!-- RIGHT COLUMN: Sticky Personalization, Cost Breakdown & Confirmation -->
                <div class="card" style="position: sticky; top: 90px;">
                    <div class="card-header">
                        <h3 class="mb-0">Chi phí &amp; xác nhận trang trí</h3>
                    </div>
                    <div class="card-body">
                        <!-- Tông màu trang trí -->
                        <c:set var="curColorTone" value="${not empty draft.colorTone ? draft.colorTone : draft.themeColorTone}"/>
                        <div class="form-group">
                            <label class="form-label" for="colorToneSelect">Màu sắc / tông màu trang trí</label>
                            <select id="colorToneSelect" class="form-select">
                                <option value="">-- Chọn tông màu trang trí --</option>
                                <c:if test="${not empty selectedTheme and not empty selectedTheme.defaultColorTone}">
                                    <option value="<c:out value='${selectedTheme.defaultColorTone}'/>"><c:out value="${selectedTheme.defaultColorTone}"/> (Gợi ý chủ đề)</option>
                                </c:if>
                                <c:forEach var="tone" items="${colorTones}">
                                    <c:if test="${empty selectedTheme or tone != selectedTheme.defaultColorTone}">
                                        <option value="<c:out value='${tone}'/>"><c:out value="${tone}"/></option>
                                    </c:if>
                                </c:forEach>
                                <option value="__custom__">Tông màu khác (tự nhập)...</option>
                            </select>
                            <input id="colorToneInput" name="colorTone" type="text" class="form-control mt-2"
                                   spellcheck="false" autocomplete="off" style="display: none;"
                                   value="<c:out value='${curColorTone}'/>"
                                   placeholder="Nhập tông màu bạn muốn...">
                        </div>

                        <div class="form-group">
                            <label class="form-label">Lời chúc trên bảng tên / banner</label>
                            <textarea id="customTextInput" name="customTextContent" rows="2" class="form-textarea"
                                      placeholder="VD: Happy Anniversary! / Làm người yêu anh nhé!"><c:out value="${draft.customTextContent}"/></textarea>
                        </div>

                        <div class="form-group">
                            <label class="form-label">Giờ hoàn tất trang trí</label>
                            <input id="deadlineInput" name="setupDeadlineTime" type="time" class="form-control" min="${stayStart}" max="${stayEnd}" value="<c:out value='${draft.setupDeadlineTime}'/>">
                            <c:if test="${not empty stayStart}">
                                <div class="fe-hint">Trang trí phải xong trong khung giờ đặt bàn: ${stayStart} – ${stayEnd}</div>
                            </c:if>
                        </div>

                        <label style="display: flex; align-items: center; gap: 8px; padding: 10px 12px; border-radius: 10px; background: var(--color-primary-soft); margin-bottom: 14px; cursor: pointer; font-size: 0.85rem;">
                            <input type="checkbox" name="keepSecret" value="1" ${draft.keepSecret ? 'checked' : ''}>
                            <span><strong>Giữ bí mật tuyệt đối</strong> với người đi cùng</span>
                        </label>

                        <!-- Itemized Cost Summary (Xem chi phí dịch vụ trang trí) -->
                        <div style="padding: 12px 14px; background: var(--color-bg); border-radius: 10px; border: 1px solid var(--color-border); margin-bottom: 14px;">
                            <div style="font-weight: 700; font-size: 0.9rem; margin-bottom: 8px;">Chi tiết chi phí dự kiến</div>

                            <div class="flex-between mb-1" style="font-size: 0.84rem;">
                                <span>Chủ đề (<c:out value="${not empty draft.themeName ? draft.themeName : 'Chưa chọn'}"/>):</span>
                                <strong><fmt:formatNumber value="${draft.themePrice}" type="number" groupingUsed="true"/> đ</strong>
                            </div>
                            <div class="flex-between mb-1" style="font-size: 0.84rem;">
                                <span>Phong cách bàn (<span id="sumStyleName"><c:out value="${not empty draft.tableStyle ? draft.tableStyle : 'Mặc định'}"/></span>):</span>
                                <strong id="sumStylePrice"><fmt:formatNumber value="${draft.decorStyleFee}" type="number" groupingUsed="true"/> đ</strong>
                            </div>
                            <div class="flex-between mb-2" style="font-size: 0.84rem;">
                                <span>Dịch vụ trang trí chọn kèm:</span>
                                <strong id="sumServicesPrice"><fmt:formatNumber value="${draft.decorServicesCost}" type="number" groupingUsed="true"/> đ</strong>
                            </div>

                            <!-- Currently Saved Decor Services with Quick Delete Button -->
                            <c:if test="${not empty draft.decorServiceQuantities}">
                                <div style="border-top: 1px dashed var(--color-border); padding-top: 8px; margin-bottom: 8px;">
                                    <div class="text-muted mb-1" style="font-size: 0.78rem;">Các dịch vụ đang chọn trong đơn:</div>
                                    <c:forEach var="entry" items="${draft.decorServiceQuantities}">
                                        <c:set var="svcObj" value="${allServicesMap[entry.key]}"/>
                                        <c:if test="${not empty svcObj}">
                                            <div class="flex-between" style="font-size: 0.8rem; padding: 3px 0;">
                                                <span><c:out value="${svcObj.serviceName}"/> &times; ${entry.value}</span>
                                                <button type="button" class="btn btn-ghost btn-sm"
                                                        style="padding: 2px 6px; color: var(--color-danger); font-size: 0.75rem;"
                                                        title="Xóa dịch vụ trang trí này"
                                                        onclick="removeSingleService('${entry.key}')">
                                                    <i class="fa-solid fa-trash"></i>
                                                </button>
                                            </div>
                                        </c:if>
                                    </c:forEach>
                                </div>
                            </c:if>

                            <div class="flex-between" style="border-top: 1px solid var(--color-border); padding-top: 8px;">
                                <strong>Tổng chi phí chủ đề &amp; trang trí:</strong>
                                <strong id="decorTotalLabel" style="font-size: 1.15rem; color: var(--color-primary);">
                                    <fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ
                                </strong>
                            </div>
                        </div>

                        <div style="display: grid; gap: 10px;">
                            <button type="submit" class="btn btn-outline w-full">
                                <i class="fa-regular fa-floppy-disk"></i> Lưu lựa chọn trang trí
                            </button>
                            <button type="button" class="btn btn-primary w-full" onclick="openConfirmDecorModal()">
                                <i class="fa-solid fa-circle-check"></i> Xác nhận yêu cầu trang trí
                            </button>
                            <button type="button" class="btn btn-gold w-full" onclick="submitConfirmedAndCheckout()">
                                Xác nhận &amp; đi tới đặt bàn &rarr;
                            </button>
                        </div>
                    </div>
                </div>
            </div>
        </form>
        </div>

        <!-- Hidden Form for Removing Single Decor Service or Clearing All Decor Services -->
        <form id="removeSingleSvcForm" method="post" action="${ctx}/decor" style="display: none;">
            <input type="hidden" name="action" value="removeService">
            <input type="hidden" id="removeSvcIdInput" name="serviceId" value="">
        </form>

        <c:if test="${draft.hasDecorServicesSelection()}">
            <form method="post" action="${ctx}/decor" class="mt-2" data-confirm="Xóa toàn bộ dịch vụ trang trí đã chọn khỏi đơn?">
                <input type="hidden" name="action" value="clearDecorServices">
                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">
                    <i class="fa-solid fa-trash"></i> Xóa toàn bộ dịch vụ trang trí đã chọn
                </button>
            </form>
        </c:if>
    </div>
</main>

<!-- Modal: Xác nhận yêu cầu trang trí -->
<div id="confirmDecorModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 540px;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-circle-check" style="color: var(--color-primary);"></i> Xác nhận yêu cầu trang trí</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body">
            <p class="text-muted mb-2" style="font-size: 0.9rem;">Vui lòng kiểm tra lại thông tin yêu cầu trang trí trước khi xác nhận:</p>
            <div style="background: var(--color-bg); border: 1px solid var(--color-border); border-radius: 10px; padding: 14px; font-size: 0.88rem; display: grid; gap: 6px;">
                <div><strong>Chủ đề hẹn hò:</strong> <c:out value="${not empty draft.themeName ? draft.themeName : 'Chưa chọn chủ đề (Trang trí riêng)'}"/></div>
                <div><strong>Phong cách bàn:</strong> <span id="cfStyle">—</span></div>
                <div><strong>Tông màu:</strong> <span id="cfTone">—</span></div>
                <div><strong>Lời chúc / banner:</strong> <span id="cfText">—</span></div>
                <div><strong>Hạng mục trang trí đã chọn:</strong> <span id="cfItems">—</span></div>
                <div style="border-top: 1px solid var(--color-border); padding-top: 8px; margin-top: 4px;">
                    <strong>Tổng chi phí dự kiến:</strong> <strong id="cfTotal" style="color: var(--color-primary); font-size: 1.05rem;">0 đ</strong>
                </div>
            </div>
        </div>
        <div class="modal-footer">
            <button type="button" class="btn btn-ghost" data-modal-close>Quay lại chỉnh sửa</button>
            <button type="button" class="btn btn-primary" onclick="submitConfirmedDecor(false)">Xác nhận yêu cầu</button>
            <button type="button" class="btn btn-gold" onclick="submitConfirmedDecor(true)">Xác nhận &amp; đặt bàn</button>
        </div>
    </div>
</div>

<script>
const DRAFT_THEME_PRICE = Number('${draft.themePrice != null ? draft.themePrice : 0}');
const SAVED_OTHER_SERVICES_MAP = {
    <c:forEach var="entry" items="${draft.decorServiceQuantities}" varStatus="st">
        <c:set var="sObj" value="${allServicesMap[entry.key]}"/>
        <c:if test="${not empty sObj}">
            "${entry.key}": { name: "<c:out value='${sObj.serviceName}'/>", price: Number("${sObj.unitPrice}"), qty: Number("${entry.value}") }${!st.last ? ',' : ''}
        </c:if>
    </c:forEach>
};

function selectSampleImage(card) {
    const url = card.dataset.sampleUrl || '';
    document.getElementById('selectedSampleImageUrl').value = url;
    document.querySelectorAll('.sample-img-card').forEach(el => {
        el.style.borderColor = (el === card) ? 'var(--color-primary)' : 'var(--color-border)';
    });
}

function clearSampleImage() {
    document.getElementById('selectedSampleImageUrl').value = '';
    document.querySelectorAll('.sample-img-card').forEach(el => {
        el.style.borderColor = 'var(--color-border)';
    });
}

function removeSingleService(serviceId) {
    App.confirm('Xóa dịch vụ trang trí này khỏi đơn?').then(function (ok) {
        if (!ok) return;
        document.getElementById('removeSvcIdInput').value = serviceId;
        document.getElementById('removeSingleSvcForm').submit();
    });
}

function computeDecorSummary() {
    let stylePrice = 0;
    let styleName = 'Tự do theo chủ đề';
    const checkedStyle = document.querySelector('.style-radio:checked');
    if (checkedStyle) {
        stylePrice = Number(checkedStyle.dataset.stylePrice || 0);
        styleName = checkedStyle.dataset.styleName || styleName;
    }

    const combined = Object.assign({}, SAVED_OTHER_SERVICES_MAP);
    document.querySelectorAll('.svc-qty-input').forEach(inp => {
        const id = inp.dataset.svcId;
        const qty = Math.max(0, Number(inp.value || 0));
        const price = Number(inp.dataset.svcPrice || 0);
        const name = inp.dataset.svcName || ('Dịch vụ #' + id);
        if (qty > 0) {
            combined[id] = { name, price, qty };
        } else {
            delete combined[id];
        }
    });

    let servicesTotal = 0;
    const itemLabels = [];
    Object.values(combined).forEach(it => {
        servicesTotal += it.price * it.qty;
        itemLabels.push(it.name + ' (x' + it.qty + ')');
    });

    const grandTotal = DRAFT_THEME_PRICE + stylePrice + servicesTotal;
    document.getElementById('sumStyleName').textContent = styleName;
    document.getElementById('sumStylePrice').textContent = App.formatVND(stylePrice);
    document.getElementById('sumServicesPrice').textContent = App.formatVND(servicesTotal);
    document.getElementById('decorTotalLabel').textContent = App.formatVND(grandTotal);

    return { styleName, stylePrice, servicesTotal, grandTotal, itemLabels };
}

function openConfirmDecorModal() {
    const s = computeDecorSummary();
    document.getElementById('cfStyle').textContent = s.styleName;
    document.getElementById('cfTone').textContent = document.getElementById('colorToneInput').value || 'Theo chủ đề mặc định';
    document.getElementById('cfText').textContent = document.getElementById('customTextInput').value || 'Không có';
    document.getElementById('cfItems').textContent = s.itemLabels.length ? s.itemLabels.join(', ') : 'Chưa chọn dịch vụ kèm thêm';
    document.getElementById('cfTotal').textContent = App.formatVND(s.grandTotal);
    App.openModal('confirmDecorModal');
}

function submitConfirmedDecor(goCheckout) {
    document.getElementById('decorFormAction').value = 'confirmDecor';
    document.getElementById('decorGoCheckout').value = goCheckout ? '1' : '0';
    document.getElementById('decorConfigForm').submit();
}

function submitConfirmedAndCheckout() {
    submitConfirmedDecor(true);
}

function showDecorCard(n) {
    [1, 2, 3].forEach(function (i) {
        var el = document.getElementById('decorCard' + i);
        if (el) el.style.display = (i === n) ? '' : 'none';
    });
    document.querySelectorAll('.dc-fc-tab').forEach(function (b) {
        var active = Number(b.dataset.card) === n;
        b.className = 'btn ' + (active ? 'btn-primary' : 'btn-outline') + ' btn-sm dc-fc-tab';
    });
}
function stepDecorQty(btn, delta) {
    const inp = btn.parentElement.querySelector('.svc-qty-input');
    if (!inp) return;
    const min = Number(inp.min || 0), max = Number(inp.max || 50);
    const cur = Math.floor(Number(inp.value || 0)) || 0;
    const next = Math.max(min, Math.min(max, cur + delta));
    inp.value = next;
    const card = inp.closest('.dc-svc-card');
    if (card) card.classList.toggle('is-picked', next > 0);
    inp.dispatchEvent(new Event("input", { bubbles: true }));
}

function filterDecorRows() {
    const f = document.getElementById('decorFilterForm');
    if (f) f.classList.remove('is-filtering');
    const cat = f ? (f.elements.category.value || '') : '';
    const kw = f ? (f.elements.keyword.value || '').trim().toLowerCase() : '';
    const maxPrice = f && f.elements.maxPrice ? Number(f.elements.maxPrice.value || 0) : 0;
    const sortBy = f ? f.elements.sortBy.value : 'category';
    const rows = Array.from(document.querySelectorAll('.decor-svc-row'));
    rows.forEach((r, i) => { if (r.dataset.order == null) r.dataset.order = i; });
    document.querySelectorAll('#decorServiceGrid .dc-svc-group').forEach(grp => {
        const innerGrid = grp.querySelector('.dc-svc-grid');
        const gRows = Array.from(grp.querySelectorAll('.decor-svc-row'));
        const sorted = gRows.slice().sort((a, b) => {
            if (sortBy === 'price_asc') return Number(a.dataset.price) - Number(b.dataset.price) || a.dataset.order - b.dataset.order;
            if (sortBy === 'price_desc') return Number(b.dataset.price) - Number(a.dataset.price) || a.dataset.order - b.dataset.order;
            return a.dataset.order - b.dataset.order;
        });
        if (innerGrid) sorted.forEach(r => innerGrid.appendChild(r));
        let vis = 0;
        sorted.forEach(r => {
            const hay = (r.dataset.name || '').toLowerCase();
            const match = (!kw || hay.includes(kw))
                && (!cat || r.dataset.category === cat)
                && (!maxPrice || Number(r.dataset.price) <= maxPrice);
            r.style.display = match ? '' : 'none';
            if (match) vis++;
        });
        grp.style.display = vis > 0 ? '' : 'none';
        const cBadge = grp.querySelector('.dc-grp-count');
        if (cBadge) cBadge.textContent = vis + ' dịch vụ';
    });
    const matchedCount = rows.filter(r => r.style.display !== 'none').length;
    const emptyNote = document.getElementById('decorEmptyFilterNote');
    if (emptyNote) emptyNote.style.display = matchedCount === 0 && rows.length > 0 ? 'block' : 'none';
    const cnt = document.getElementById('decorVisibleCount');
    if (cnt && rows.length) cnt.textContent = matchedCount + '/' + rows.length + ' dịch vụ';
    const reset = document.getElementById('decorFilterReset');
    if (reset) reset.style.display = (cat || kw || maxPrice || sortBy !== 'category') ? '' : 'none';
}

document.addEventListener('DOMContentLoaded', () => {
    document.querySelectorAll('.style-radio, .svc-qty-input').forEach(el => {
        el.addEventListener('change', computeDecorSummary);
        el.addEventListener('input', computeDecorSummary);
    });
    const filterForm = document.getElementById("decorFilterForm");
    if (filterForm) {
        // Loc / sap xep ngay tren trang, khong tai lai de giu nguyen cac lua chon chua luu
        filterForm.addEventListener("submit", function (e) { e.preventDefault(); filterDecorRows(); });
        filterForm.addEventListener("change", filterDecorRows);
        filterForm.elements.keyword.addEventListener("input", filterDecorRows);
        const reset = document.getElementById("decorFilterReset");
        if (reset) reset.addEventListener("click", function (e) {
            e.preventDefault();
            filterForm.reset();
            Array.from(filterForm.elements).forEach(function (el) { if (el.name === "keyword" || el.name === "maxPrice") el.value = ""; else if (el.name === "category") el.value = ""; else if (el.name === "sortBy") el.value = "category"; });
            filterDecorRows();
        });
    }
    filterDecorRows();
    const photoInput = document.getElementById('referencePhotoInput');
    if (photoInput) {
        photoInput.addEventListener('change', (e) => {
            const file = e.target.files && e.target.files[0];
            if (file) {
                const reader = new FileReader();
                reader.onload = ev => {
                    document.getElementById('uploadedPreviewImg').src = ev.target.result;
                    document.getElementById('uploadedPreviewBox').style.display = 'block';
                };
                reader.readAsDataURL(file);
            }
        });
    }
    const toneSel = document.getElementById('colorToneSelect');
    const toneInp = document.getElementById('colorToneInput');
    if (toneSel && toneInp) {
        const cur = (toneInp.value || '').trim();
        const opts = Array.from(toneSel.options).map(o => o.value);
        if (!cur) {
            toneSel.value = '';
            toneInp.style.display = 'none';
        } else if (opts.indexOf(cur) !== -1) {
            toneSel.value = cur;
            toneInp.style.display = 'none';
        } else {
            toneSel.value = '__custom__';
            toneInp.style.display = '';
        }
        // O tong mau duoc dien lai (giu lua chon chua luu) -> dong bo lai o chon
        toneInp.addEventListener("change", function () {
            const v = (toneInp.value || "").trim();
            if (!v) { toneSel.value = ""; toneInp.style.display = "none"; }
            else if (opts.indexOf(v) !== -1) { toneSel.value = v; toneInp.style.display = "none"; }
            else { toneSel.value = "__custom__"; toneInp.style.display = ""; }
        });
        toneSel.addEventListener('change', function () {
            if (toneSel.value === '__custom__') {
                toneInp.style.display = '';
                if (opts.indexOf(toneInp.value) !== -1) toneInp.value = '';
                toneInp.focus();
            } else {
                toneInp.value = toneSel.value;
                toneInp.style.display = 'none';
            }
        });
    }
    computeDecorSummary();
});
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
