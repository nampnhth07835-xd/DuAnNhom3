<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="mb-2">
            <a href="${ctx}/restaurants" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Danh sách nhà hàng
            </a>
        </div>

        <!-- Restaurant Hero Overview Card -->
        <div class="card mb-3">
            <div style="display: grid; grid-template-columns: 1.1fr 0.9fr;" class="hero-grid">
                <!-- Gallery Showcase -->
                <div style="background: linear-gradient(135deg, #3A0D1D, #7B1E3B 60%, #C8A26A); min-height: 300px; position: relative; display: flex; align-items: center; justify-content: center;">
                    <c:choose>
                        <c:when test="${not empty restaurant.featuredImageUrl}">
                            <img src="${ctx}${restaurant.featuredImageUrl}" alt="<c:out value='${restaurant.restaurantName}'/>"
                                 style="width: 100%; height: 100%; max-height: 360px; object-fit: cover;"
                                 onerror="this.style.display='none';">
                        </c:when>
                        <c:otherwise>
                            <div class="text-center" style="color: #F0CFA0; padding: 32px;">
                                <i class="fa-solid fa-champagne-glasses" style="font-size: 3rem;"></i>
                                <div class="mt-2 font-display" style="font-size: 1.4rem; color: #FFF;"><c:out value="${restaurant.restaurantName}"/></div>
                            </div>
                        </c:otherwise>
                    </c:choose>
                </div>

                <!-- Summary Info -->
                <div class="card-body" style="padding: 28px;">
                    <div class="flex-between flex-wrap gap-sm mb-1">
                        <span class="badge badge-gold"><i class="fa-solid fa-star"></i> <c:out value="${restaurant.romanticRating}"/> · <c:out value="${restaurant.cuisineType}"/></span>
                        <button type="button" id="detailFavBtn" data-restaurant-id="${restaurant.restaurantId}"
                                class="btn btn-sm ${restaurant.favorited ? 'btn-primary' : 'btn-outline'}">
                            <i class="${restaurant.favorited ? 'fa-solid' : 'fa-regular'} fa-heart"></i>
                            <span>${restaurant.favorited ? 'Đã yêu thích' : 'Yêu thích'}</span>
                        </button>
                    </div>

                    <h1 style="font-size: 2rem; margin-bottom: 10px;"><c:out value="${restaurant.restaurantName}"/></h1>
                    <div class="text-muted" style="display: grid; gap: 6px; font-size: 0.9rem; margin-bottom: 18px;">
                        <div><i class="fa-solid fa-location-dot" style="color: var(--color-primary); width: 18px;"></i> <c:out value="${restaurant.address}"/>, <c:out value="${restaurant.district}"/>, <c:out value="${restaurant.city}"/></div>
                        <div><i class="fa-solid fa-phone" style="color: var(--color-primary); width: 18px;"></i> <c:out value="${restaurant.phone}"/></div>
                        <c:if test="${not empty restaurant.email}">
                            <div><i class="fa-regular fa-envelope" style="color: var(--color-primary); width: 18px;"></i> <c:out value="${restaurant.email}"/></div>
                        </c:if>
                    </div>

                    <div class="grid grid-2" style="gap: 12px; padding: 14px; background: var(--color-bg); border-radius: 12px; border: 1px solid var(--color-border);">
                        <div>
                            <div class="text-muted" style="font-size: 0.78rem;">Ngân sách cặp đôi</div>
                            <strong style="font-size: 1.15rem; color: var(--color-primary);">
                                <fmt:formatNumber value="${restaurant.avgPricePerCouple}" type="number" groupingUsed="true"/> đ
                            </strong>
                        </div>
                        <div>
                            <div class="text-muted" style="font-size: 0.78rem;">Bàn trống khung giờ chọn</div>
                            <strong id="availableCountLabel" style="font-size: 1.15rem; color: var(--color-success);">
                                ${availableTableCount} bàn sẵn sàng
                            </strong>
                        </div>
                    </div>

                    <!-- Media thumbnails if multiple -->
                    <c:if test="${mediaList.size() > 1}">
                        <div class="flex flex-wrap gap-sm mt-2">
                            <c:forEach var="m" items="${mediaList}">
                                <span class="badge badge-neutral">
                                    <i class="fa-solid ${m.mediaType == 'VIDEO' ? 'fa-video' : 'fa-image'}"></i>
                                    <c:out value="${not empty m.caption ? m.caption : m.mediaType}"/>
                                </span>
                            </c:forEach>
                        </div>
                    </c:if>
                </div>
            </div>
        </div>

        <!-- INTERACTIVE TABLE FLOOR PLAN & AVAILABILITY CHECKER -->
        <section id="floorPlanSection" class="card mb-3">
            <div class="card-header flex-wrap">
                <div>
                    <h2 class="mb-0" style="font-size: 1.45rem;">Sơ đồ Bàn &amp; Kiểm tra Trống theo Khung giờ</h2>
                    <div class="text-muted" style="font-size: 0.86rem;">Chọn ngày hẹn, ca phục vụ và vị trí bàn yêu thích để giữ chỗ tạm thời hoặc đặt ngay.</div>
                </div>
                <div class="flex flex-wrap gap-sm" style="font-size: 0.78rem;">
                    <span class="badge badge-success">Trống (AVAILABLE)</span>
                    <span class="badge badge-warning">Đang giữ chỗ (HOLD)</span>
                    <span class="badge badge-primary">Đã đặt (BOOKED)</span>
                    <span class="badge badge-neutral">Bảo trì (BLOCKED)</span>
                </div>
            </div>

            <div class="card-body">
                <!-- Slot & Table Filter Form -->
                <form method="get" action="${ctx}/restaurants/detail" class="grid grid-4 mb-3" style="gap: 14px; align-items: end;">
                    <input type="hidden" name="id" value="${restaurant.restaurantId}">

                    <div>
                        <label class="form-label" for="planDate">Ngày hẹn hò</label>
                        <input id="planDate" name="bookingDate" type="date" class="form-control"
                               min="<c:out value='${todayDate}'/>" value="<c:out value='${selectedDate}'/>">
                    </div>

                    <div>
                        <label class="form-label" for="planSlot">Khung giờ / Ca phục vụ</label>
                        <select id="planSlot" name="slotId" class="form-select">
                            <c:forEach var="ts" items="${timeSlots}">
                                <option value="${ts.slotId}" data-surcharge="${ts.slotSurcharge}" ${selectedSlotId == ts.slotId ? 'selected' : ''}>
                                    <c:out value="${ts.slotName}"/> (<c:out value="${ts.timeRangeLabel}"/>)
                                    <c:if test="${ts.slotSurcharge > 0}"> +<fmt:formatNumber value="${ts.slotSurcharge}" type="number" groupingUsed="true"/>đ</c:if>
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div>
                        <label class="form-label" for="planArea">Khu vực không gian</label>
                        <select id="planArea" name="areaId" class="form-select">
                            <option value="">Tất cả khu vực (${areas.size()})</option>
                            <c:forEach var="a" items="${areas}">
                                <option value="${a.areaId}" ${areaIdFilter == a.areaId ? 'selected' : ''}>
                                    <c:out value="${a.areaName}"/> — <c:out value="${a.privacyLabel}"/>
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary w-full">
                            <i class="fa-solid fa-rotate"></i> Kiểm tra bàn trống
                        </button>
                    </div>

                    <div style="grid-column: 1 / -1;" class="flex flex-wrap gap-sm">
                        <label class="badge ${windowOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 6px 12px;">
                            <input type="checkbox" name="windowSide" value="1" ${windowOnly ? 'checked' : ''}> Cạnh cửa sổ
                        </label>
                        <label class="badge ${cityViewOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 6px 12px;">
                            <input type="checkbox" name="cityView" value="1" ${cityViewOnly ? 'checked' : ''}> View thành phố
                        </label>
                        <label class="badge ${curtainOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 6px 12px;">
                            <input type="checkbox" name="curtain" value="1" ${curtainOnly ? 'checked' : ''}> Có rèm riêng tư
                        </label>
                        <label class="badge ${quietOnly ? 'badge-primary' : 'badge-neutral'}" style="cursor: pointer; padding: 6px 12px;">
                            <input type="checkbox" name="quiet" value="1" ${quietOnly ? 'checked' : ''}> Khu yên tĩnh
                        </label>
                    </div>
                </form>

                <!-- View Mode Toggle (2D SVG Map vs Card Grid) -->
                <div class="flex-between flex-wrap gap-sm mb-2">
                    <div class="text-muted" style="font-size: 0.84rem;">
                        <i class="fa-solid fa-hand-pointer" style="color: var(--color-primary);"></i> Bấm trực tiếp vào bất kỳ bàn nào trên <strong>Sơ đồ 2D SVG</strong> để xem ảnh góc bàn, giữ chỗ 15 phút hoặc đặt ngay.
                    </div>
                    <div class="flex gap-sm">
                        <button type="button" id="btnViewSvgMap" class="btn btn-primary btn-sm" onclick="switchFloorView('svg')">
                            <i class="fa-solid fa-vector-square"></i> Sơ đồ 2D SVG
                        </button>
                        <button type="button" id="btnViewCardGrid" class="btn btn-outline btn-sm" onclick="switchFloorView('grid')">
                            <i class="fa-solid fa-grip"></i> Dạng danh sách
                        </button>
                    </div>
                </div>

                <!-- 1. INTERACTIVE 2D SVG FLOOR MAP -->
                <c:set var="guestBoundaryVal" value="[[30,30],[1160,30],[1160,660],[30,660]]"/>
                <c:if test="${not empty floorBoundaryPoints}"><c:set var="guestBoundaryVal" value="${floorBoundaryPoints}"/></c:if>
                <div id="guestSvgMapWrap" class="mb-3">
                    <div class="svg-stage-wrap">
                        <svg id="guest-floor-stage" class="plan-svg" viewBox="0 0 1200 700"
                             data-boundary="<c:out value='${guestBoundaryVal}'/>">
                            <defs>
                                <pattern id="guest-svg-grid" width="20" height="20" patternUnits="userSpaceOnUse">
                                    <path d="M20 0H0V20" fill="none" stroke="var(--svg-grid-line)" stroke-width="0.8"/>
                                </pattern>
                                <clipPath id="guest-floor-clip">
                                    <polygon class="svg-floor-clip-poly" points="30,30 1160,30 1160,660 30,660"/>
                                </clipPath>
                            </defs>
                            <rect width="1200" height="700" fill="url(#guest-svg-grid)"/>
                            <polygon class="svg-floor-polygon" points="30,30 1160,30 1160,660 30,660"/>

                            <g clip-path="url(#guest-floor-clip)">
                                <c:forEach var="a" items="${areas}">
                                    <rect class="svg-area-rect" x="${a.posX}" y="${a.posY}" width="${a.width}" height="${a.height}"
                                          rx="12" fill="<c:out value='${a.colorTheme}'/>"/>
                                    <text class="svg-area-text" x="${a.posX + 12}" y="${a.posY + 24}">
                                        <c:out value="${a.areaName}"/> (<c:out value="${a.privacyLabel}"/>)
                                    </text>
                                </c:forEach>

                                <c:forEach var="w" items="${walls}">
                                    <c:set var="wCx" value="${w.posX + w.width / 2}"/>
                                    <c:set var="wCy" value="${w.posY + w.height / 2}"/>
                                    <g transform="rotate(${w.rotation} ${wCx} ${wCy})">
                                        <rect x="${w.posX}" y="${w.posY}" width="${w.width}" height="${w.height}"
                                              rx="${w.wallType == 'STAGE' ? 10 : 3}" fill="<c:out value='${w.color}'/>"/>
                                        <text class="svg-wall-label" x="${wCx}" y="${w.posY - 5}" text-anchor="middle"><c:out value="${w.label}"/></text>
                                    </g>
                                </c:forEach>

                                <c:forEach var="t" items="${tables}">
                                    <c:set var="slotSt" value="${t.currentSlotStatus}"/>
                                    <c:set var="tCx" value="${t.posX + t.width / 2}"/>
                                    <c:set var="tCy" value="${t.posY + t.height / 2}"/>
                                    <c:set var="tFill" value="${slotSt == 'AVAILABLE' ? 'var(--svg-avail)' : (slotSt == 'HOLD_TEMPORARY' ? 'var(--svg-hold)' : (slotSt == 'BOOKED' ? 'var(--svg-booked)' : 'var(--svg-blocked)'))}"/>
                                    <g id="svgTableNode-${t.tableId}" class="svg-table-group"
                                       transform="rotate(${t.rotation} ${tCx} ${tCy})" style="cursor: pointer;"
                                       data-table-id="${t.tableId}"
                                       data-table-number="<c:out value='${t.tableNumber}'/>"
                                       data-area-name="<c:out value='${t.areaName}'/>"
                                       data-privacy="<c:out value='${t.privacyLevel}'/>"
                                       data-capacity="${t.capacity}"
                                       data-surcharge="${t.surcharge}"
                                       data-slot-status="<c:out value='${slotSt}'/>"
                                       data-photo="<c:out value='${t.primaryPhotoUrl}'/>"
                                       data-view-desc="<c:out value='${t.viewDescription}'/>"
                                       data-window="${t.windowSide}"
                                       data-city="${t.hasCityView}"
                                       data-curtain="${t.hasCurtainDivider}"
                                       data-quiet="${t.quietZone}"
                                       data-hold-expires="<c:out value='${t.holdExpiresAt}'/>"
                                       onclick="openGuestTableModal(this)">
                                        <c:choose>
                                            <c:when test="${t.shapeType == 'ROUND'}">
                                                <ellipse class="svg-main-shape" cx="${tCx}" cy="${tCy}" rx="${t.width / 2}" ry="${t.height / 2}"
                                                         fill="${tFill}" stroke="#FFFFFF" stroke-width="2.5"/>
                                            </c:when>
                                            <c:otherwise>
                                                <rect class="svg-main-shape" x="${t.posX}" y="${t.posY}" width="${t.width}" height="${t.height}"
                                                      rx="${t.shapeType == 'SOFA' ? 18 : 8}" fill="${tFill}" stroke="#FFFFFF" stroke-width="2.5"/>
                                            </c:otherwise>
                                        </c:choose>
                                        <text x="${tCx}" y="${tCy + 2}" text-anchor="middle" font-size="12.5" font-weight="800" fill="#FFFFFF" style="pointer-events: none;">
                                            <c:out value="${t.tableNumber}"/>
                                        </text>
                                        <text x="${tCx}" y="${tCy + 16}" text-anchor="middle" font-size="9.5" fill="rgba(255,255,255,0.9)" style="pointer-events: none;">
                                            ${t.capacity} khách
                                        </text>
                                    </g>
                                </c:forEach>
                            </g>
                        </svg>
                    </div>
                    <div class="svg-legend-row">
                        <span><i class="svg-legend-dot" style="background: var(--svg-avail);"></i> Trống (Có thể chọn)</span>
                        <span><i class="svg-legend-dot" style="background: var(--svg-hold);"></i> Đang giữ chỗ</span>
                        <span><i class="svg-legend-dot" style="background: var(--svg-booked);"></i> Đã đặt</span>
                        <span><i class="svg-legend-dot" style="background: var(--svg-blocked);"></i> Bảo trì / Khóa</span>
                    </div>
                </div>

                <!-- 2. TABLE FLOOR CARDS GRID (Toggleable) -->
                <div id="guestCardGridWrap" style="display: none;">
                <c:choose>
                    <c:when test="${empty tables}">
                        <div class="alert alert-info mb-0">
                            <i class="fa-solid fa-circle-info"></i>
                            <span>Không có bàn nào khớp tiêu chí lọc trong nhà hàng này.</span>
                        </div>
                    </c:when>
                    <c:otherwise>
                        <div class="grid grid-3" style="gap: 18px;">
                            <c:forEach var="t" items="${tables}">
                                <c:set var="slotSt" value="${t.currentSlotStatus}"/>
                                <div class="card" style="border-width: 2px; border-color: ${slotSt == 'AVAILABLE' ? '#1E7E57' : (slotSt == 'HOLD_TEMPORARY' ? '#B76E15' : (slotSt == 'BOOKED' ? '#7B1E3B' : '#D6C6BC'))};">
                                    <div class="card-body" style="padding: 18px;">
                                        <div class="flex-between mb-1">
                                            <div>
                                                <strong style="font-size: 1.12rem; font-family: var(--font-display);">Bàn <c:out value="${t.tableNumber}"/></strong>
                                                <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${t.areaName}"/></div>
                                            </div>
                                            <span id="tableStatusBadge-${t.tableId}"
                                                  class="badge ${slotSt == 'AVAILABLE' ? 'badge-success' : (slotSt == 'HOLD_TEMPORARY' ? 'badge-warning' : (slotSt == 'BOOKED' ? 'badge-primary' : 'badge-neutral'))}">
                                                <c:out value="${slotSt}"/>
                                            </span>
                                        </div>

                                        <c:if test="${not empty t.primaryPhotoUrl}">
                                            <div style="height: 120px; border-radius: 10px; overflow: hidden; margin: 10px 0; background: var(--color-surface-alt);">
                                                <img src="${ctx}${t.primaryPhotoUrl}" alt="Bàn <c:out value='${t.tableNumber}'/>"
                                                     style="width: 100%; height: 100%; object-fit: cover;"
                                                     onerror="this.parentElement.style.display='none';">
                                            </div>
                                        </c:if>

                                        <div class="flex flex-wrap gap-sm mt-1 mb-2" style="font-size: 0.76rem;">
                                            <span class="badge badge-neutral"><i class="fa-solid fa-user-group"></i> ${t.capacity} khách</span>
                                            <c:if test="${t.windowSide}"><span class="badge badge-info">Cửa sổ</span></c:if>
                                            <c:if test="${t.hasCityView}"><span class="badge badge-gold">View thành phố</span></c:if>
                                            <c:if test="${t.hasCurtainDivider}"><span class="badge badge-primary">Có rèm che</span></c:if>
                                            <c:if test="${t.quietZone}"><span class="badge badge-success">Yên tĩnh</span></c:if>
                                        </div>

                                        <div class="flex-between mb-2" style="font-size: 0.86rem;">
                                            <span class="text-muted">Phụ phí vị trí bàn:</span>
                                            <strong>
                                                <c:choose>
                                                    <c:when test="${t.surcharge > 0}">
                                                        <fmt:formatNumber value="${t.surcharge}" type="number" groupingUsed="true"/> đ
                                                    </c:when>
                                                    <c:otherwise>Miễn phí</c:otherwise>
                                                </c:choose>
                                            </strong>
                                        </div>

                                        <c:choose>
                                            <c:when test="${slotSt == 'AVAILABLE' and not empty selectedSlotId}">
                                                <div class="flex gap-sm">
                                                    <button type="button"
                                                            class="btn btn-outline btn-sm btn-hold-table"
                                                            style="flex: 1;"
                                                            data-table-id="${t.tableId}"
                                                            data-table-number="<c:out value='${t.tableNumber}'/>"
                                                            data-slot-id="${selectedSlotId}"
                                                            data-booking-date="<c:out value='${selectedDate}'/>">
                                                        <i class="fa-solid fa-hourglass-half"></i> Giữ chỗ
                                                    </button>
                                                    <a href="${ctx}/booking/create?restaurantId=${restaurant.restaurantId}&amp;tableId=${t.tableId}&amp;slotId=${selectedSlotId}&amp;bookingDate=${selectedDate}"
                                                       class="btn btn-primary btn-sm" style="flex: 1;">
                                                        Đặt bàn &rarr;
                                                    </a>
                                                </div>
                                            </c:when>
                                            <c:when test="${slotSt == 'HOLD_TEMPORARY'}">
                                                <div class="text-muted" style="font-size: 0.8rem;">
                                                    <i class="fa-regular fa-clock"></i> Đang giữ chỗ đến <c:out value="${t.holdExpiresAt}"/>
                                                </div>
                                            </c:when>
                                            <c:otherwise>
                                                <button type="button" class="btn btn-ghost btn-sm w-full" disabled>
                                                    Không khả dụng ở khung giờ này
                                                </button>
                                            </c:otherwise>
                                        </c:choose>
                                    </div>
                                </div>
                            </c:forEach>
                        </div>
                    </c:otherwise>
                </c:choose>
                </div>
            </div>
        </section>

        <!-- Spaces, Policies & Service Fees -->
        <div class="grid grid-2 mb-3" style="align-items: start;">
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Các Khu vực Không gian (${areas.size()})</h3></div>
                <div class="card-body" style="display: grid; gap: 12px;">
                    <c:forEach var="a" items="${areas}">
                        <div style="padding: 14px; border: 1px solid var(--color-border); border-radius: 12px; background: var(--color-bg);">
                            <div class="flex-between mb-1">
                                <strong><c:out value="${a.areaName}"/></strong>
                                <span class="badge ${a.privacyLevel == 'EXCLUSIVE_PRIVATE' ? 'badge-primary' : (a.privacyLevel == 'HIGH' ? 'badge-gold' : 'badge-neutral')}">
                                    <c:out value="${a.privacyLabel}"/>
                                </span>
                            </div>
                            <div class="text-muted" style="font-size: 0.86rem;"><c:out value="${a.description}"/></div>
                            <div class="mt-1" style="font-size: 0.8rem;">Số lượng bàn: <strong>${a.tableCount}</strong></div>
                        </div>
                    </c:forEach>
                </div>
            </div>

            <div style="display: grid; gap: 20px;">
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Chính sách Đặt cọc, Hủy &amp; Hoàn tiền</h3></div>
                    <div class="card-body">
                        <c:choose>
                            <c:when test="${not empty policy}">
                                <div class="grid grid-2 mb-2" style="gap: 10px; font-size: 0.88rem;">
                                    <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">
                                        Yêu cầu đặt cọc: <strong>${policy.depositRequirementPercent}%</strong>
                                    </div>
                                    <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">
                                        Giữ bàn tạm thời: <strong>${policy.maxHoldTimeMinutes} phút</strong>
                                    </div>
                                    <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">
                                        Báo hủy trước: <strong>${policy.cancellationLeadHours} giờ</strong>
                                    </div>
                                    <div style="padding: 10px; background: var(--color-bg); border-radius: 8px;">
                                        Hoàn cọc tối đa: <strong>${policy.refundPercentage}%</strong>
                                    </div>
                                </div>
                                <p class="text-muted mb-0" style="font-size: 0.88rem;"><c:out value="${policy.policyTerms}"/></p>
                            </c:when>
                            <c:otherwise>
                                <p class="text-muted mb-0">Áp dụng chính sách chuẩn của hệ thống (cọc 30%, hoàn cọc khi báo trước 24h).</p>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Bảng giá Phụ phí Dịch vụ</h3></div>
                    <div class="card-body">
                        <c:choose>
                            <c:when test="${empty serviceFees}">
                                <p class="text-muted mb-0">Không có phụ phí dịch vụ bổ sung.</p>
                            </c:when>
                            <c:otherwise>
                                <div style="display: grid; gap: 8px;">
                                    <c:forEach var="fee" items="${serviceFees}">
                                        <div class="flex-between" style="padding: 8px 0; border-bottom: 1px solid var(--color-border); font-size: 0.9rem;">
                                            <span><c:out value="${fee.feeName}"/></span>
                                            <strong>
                                                <c:choose>
                                                    <c:when test="${fee.percentage}">${fee.amount}% hóa đơn</c:when>
                                                    <c:otherwise><fmt:formatNumber value="${fee.amount}" type="number" groupingUsed="true"/> đ</c:otherwise>
                                                </c:choose>
                                            </strong>
                                        </div>
                                    </c:forEach>
                                </div>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>
            </div>
        </div>

        <!-- Menu & Combos Preview + Customer Reviews -->
        <div class="grid grid-2" style="align-items: start;">
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0">Thực đơn &amp; Combo Cặp đôi</h3>
                    <a href="${ctx}/menu?restaurantId=${restaurant.restaurantId}" class="btn btn-outline btn-sm">Xem đầy đủ &rarr;</a>
                </div>
                <div class="card-body">
                    <c:if test="${not empty comboPreview}">
                        <h4 style="font-size: 0.96rem; margin-bottom: 10px;">Combo nổi bật</h4>
                        <c:forEach var="cb" items="${comboPreview}">
                            <div class="flex-between" style="padding: 10px 12px; border-radius: 10px; background: var(--color-accent-soft); margin-bottom: 10px;">
                                <div>
                                    <strong><c:out value="${cb.comboName}"/></strong>
                                    <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${cb.description}"/></div>
                                </div>
                                <div style="text-align: right; white-space: nowrap;">
                                    <c:choose>
                                        <c:when test="${not empty cb.promotionalPrice}">
                                            <div class="text-muted" style="text-decoration: line-through; font-size: 0.78rem;">
                                                <fmt:formatNumber value="${cb.comboPrice}" type="number" groupingUsed="true"/> đ
                                            </div>
                                            <strong style="color: var(--color-primary);">
                                                <fmt:formatNumber value="${cb.promotionalPrice}" type="number" groupingUsed="true"/> đ
                                            </strong>
                                        </c:when>
                                        <c:otherwise>
                                            <strong style="color: var(--color-primary);">
                                                <fmt:formatNumber value="${cb.comboPrice}" type="number" groupingUsed="true"/> đ
                                            </strong>
                                        </c:otherwise>
                                    </c:choose>
                                </div>
                            </div>
                        </c:forEach>
                    </c:if>

                    <c:if test="${not empty menuPreview}">
                        <h4 style="font-size: 0.96rem; margin: 14px 0 10px;">Món ăn phục vụ</h4>
                        <c:forEach var="mi" items="${menuPreview}">
                            <div class="flex-between" style="padding: 8px 0; border-bottom: 1px solid var(--color-border); font-size: 0.9rem;">
                                <div>
                                    <c:out value="${mi.itemName}"/>
                                    <c:if test="${mi.vegetarian}"><span class="badge badge-success" style="margin-left: 4px;">Chay</span></c:if>
                                </div>
                                <strong><fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/> đ</strong>
                            </div>
                        </c:forEach>
                    </c:if>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h3 class="mb-0">Đánh giá từ Khách hàng (${reviews.size()})</h3></div>
                <div class="card-body">
                    <c:choose>
                        <c:when test="${empty reviews}">
                            <p class="text-muted mb-0">Chưa có đánh giá nào cho nhà hàng này.</p>
                        </c:when>
                        <c:otherwise>
                            <div style="display: grid; gap: 14px;">
                                <c:forEach var="rv" items="${reviews}">
                                    <div style="padding: 14px; border: 1px solid var(--color-border); border-radius: 12px;">
                                        <div class="flex-between mb-1">
                                            <strong><c:out value="${rv.fullName}"/></strong>
                                            <span class="badge badge-gold"><i class="fa-solid fa-star"></i> ${rv.overallRating}/5</span>
                                        </div>
                                        <div class="flex flex-wrap gap-sm mb-1" style="font-size: 0.76rem; color: var(--color-text-muted);">
                                            <span>Riêng tư: ${rv.privacyRating}★</span>
                                            <span>Món ăn: ${rv.foodRating}★</span>
                                            <span>Trang trí: ${rv.decorRating}★</span>
                                            <span>Phục vụ: ${rv.serviceRating}★</span>
                                        </div>
                                        <p class="mb-0" style="font-size: 0.88rem;"><c:out value="${rv.comment}"/></p>
                                    </div>
                                </c:forEach>
                            </div>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>
        </div>
    </div>
</main>

<!-- Customer SVG Table Detail & Quick Hold/Book Modal -->
<div id="guestTableModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 520px;">
        <div class="modal-header">
            <h3 id="gtmTitle" class="mb-0">Chi tiết Bàn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body">
            <div id="gtmPhotoWrap" style="display: none; height: 175px; border-radius: 10px; overflow: hidden; margin-bottom: 12px; background: var(--color-bg);">
                <img id="gtmPhoto" src="" alt="Ảnh góc bàn" style="width: 100%; height: 100%; object-fit: cover;">
            </div>
            <div class="flex-between mb-2">
                <strong id="gtmArea" style="color: var(--color-primary);"></strong>
                <span id="gtmStatusBadge" class="badge"></span>
            </div>
            <div id="gtmFeatures" class="flex flex-wrap gap-sm mb-2"></div>
            <p id="gtmDesc" class="text-muted mb-2" style="font-size: 0.88rem;"></p>
            <div class="grid grid-2" style="gap: 10px; padding: 10px 12px; background: var(--color-bg); border-radius: 10px; font-size: 0.88rem;">
                <div>Sức chứa: <strong id="gtmCapacity"></strong></div>
                <div>Phụ phí bàn: <strong id="gtmSurcharge" style="color: var(--color-primary);"></strong></div>
            </div>
            <div id="gtmHoldNote" class="text-muted mt-2" style="font-size: 0.82rem; display: none;"></div>
        </div>
        <div class="modal-footer">
            <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
            <button type="button" id="gtmHoldBtn" class="btn btn-outline"><i class="fa-solid fa-hourglass-half"></i> Giữ chỗ 15p</button>
            <a id="gtmBookLink" href="#" class="btn btn-primary">Đặt bàn này &rarr;</a>
        </div>
    </div>
</div>

<script src="${ctx}/assets/js/svg-floorplan.js"></script>
<script>
const DETAIL_CTX = '${ctx}';
const DETAIL_REST_ID = '${restaurant.restaurantId}';
const DETAIL_SLOT_ID = '${selectedSlotId}';
const DETAIL_DATE = '<c:out value="${selectedDate}"/>';

function switchFloorView(mode) {
    const svgWrap = document.getElementById('guestSvgMapWrap');
    const gridWrap = document.getElementById('guestCardGridWrap');
    const btnSvg = document.getElementById('btnViewSvgMap');
    const btnGrid = document.getElementById('btnViewCardGrid');
    const isSvg = (mode === 'svg');
    svgWrap.style.display = isSvg ? 'block' : 'none';
    gridWrap.style.display = isSvg ? 'none' : 'block';
    btnSvg.className = 'btn btn-sm ' + (isSvg ? 'btn-primary' : 'btn-outline');
    btnGrid.className = 'btn btn-sm ' + (isSvg ? 'btn-outline' : 'btn-primary');
}

function openGuestTableModal(node) {
    const d = node.dataset;
    const status = d.slotStatus || 'AVAILABLE';
    document.getElementById('gtmTitle').textContent = 'Bàn ' + d.tableNumber;
    document.getElementById('gtmArea').textContent = (d.areaName || 'Không gian chính') + (d.privacy ? ' · ' + d.privacy : '');

    const badge = document.getElementById('gtmStatusBadge');
    badge.textContent = status;
    badge.className = 'badge ' + (status === 'AVAILABLE' ? 'badge-success' : (status === 'HOLD_TEMPORARY' ? 'badge-warning' : (status === 'BOOKED' ? 'badge-primary' : 'badge-neutral')));

    const photoWrap = document.getElementById('gtmPhotoWrap');
    const photoImg = document.getElementById('gtmPhoto');
    if (d.photo) {
        photoImg.src = d.photo.indexOf('http') === 0 ? d.photo : (DETAIL_CTX + d.photo);
        photoWrap.style.display = 'block';
    } else {
        photoWrap.style.display = 'none';
    }

    const feats = [];
    if (d.window === 'true') feats.push('<span class="badge badge-info">Cạnh cửa sổ</span>');
    if (d.city === 'true') feats.push('<span class="badge badge-gold">View thành phố</span>');
    if (d.curtain === 'true') feats.push('<span class="badge badge-primary">Có rèm riêng tư</span>');
    if (d.quiet === 'true') feats.push('<span class="badge badge-success">Khu yên tĩnh</span>');
    document.getElementById('gtmFeatures').innerHTML = feats.join(' ');

    document.getElementById('gtmDesc').textContent = d.viewDesc || 'Bàn hẹn hò lãng mạn được sắp xếp riêng tư theo sơ đồ thực tế của nhà hàng.';
    document.getElementById('gtmCapacity').textContent = (d.capacity || '2') + ' khách';
    const sur = Number(d.surcharge || 0);
    document.getElementById('gtmSurcharge').textContent = sur > 0 ? (Math.round(sur).toLocaleString('vi-VN') + ' đ') : 'Miễn phí';

    const holdNote = document.getElementById('gtmHoldNote');
    const holdBtn = document.getElementById('gtmHoldBtn');
    const bookLink = document.getElementById('gtmBookLink');

    if (status === 'AVAILABLE' && DETAIL_SLOT_ID) {
        holdNote.style.display = 'none';
        holdBtn.style.display = 'inline-flex';
        holdBtn.disabled = false;
        holdBtn.onclick = async function() {
            holdBtn.disabled = true;
            try {
                const body = new URLSearchParams({ tableId: d.tableId, slotId: DETAIL_SLOT_ID, bookingDate: DETAIL_DATE });
                await App.fetchJson('/api/booking/hold', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: body.toString()
                });
                d.slotStatus = 'HOLD_TEMPORARY';
                const shape = node.querySelector('.svg-main-shape');
                if (shape) shape.setAttribute('fill', 'var(--svg-hold)');
                badge.textContent = 'HOLD_TEMPORARY';
                badge.className = 'badge badge-warning';
                App.toast('Đã giữ tạm bàn ' + d.tableNumber + ' trong 15 phút! Bạn có thể bấm Đặt bàn ngay.', 'success');
                holdBtn.style.display = 'none';
            } catch (err) {
                holdBtn.disabled = false;
                if (err.message && err.message !== 'Unauthorized') App.toast(err.message, 'error');
            }
        };
        bookLink.style.display = 'inline-flex';
        bookLink.href = DETAIL_CTX + '/booking/create?restaurantId=' + encodeURIComponent(DETAIL_REST_ID)
            + '&tableId=' + encodeURIComponent(d.tableId)
            + '&slotId=' + encodeURIComponent(DETAIL_SLOT_ID)
            + '&bookingDate=' + encodeURIComponent(DETAIL_DATE);
    } else if (status === 'HOLD_TEMPORARY') {
        holdNote.style.display = 'block';
        holdNote.textContent = 'Bàn đang được giữ chỗ tạm thời' + (d.holdExpires ? (' đến ' + d.holdExpires) : '') + '.';
        holdBtn.style.display = 'none';
        bookLink.style.display = 'inline-flex';
        bookLink.href = DETAIL_CTX + '/booking/create?restaurantId=' + encodeURIComponent(DETAIL_REST_ID)
            + '&tableId=' + encodeURIComponent(d.tableId)
            + '&slotId=' + encodeURIComponent(DETAIL_SLOT_ID)
            + '&bookingDate=' + encodeURIComponent(DETAIL_DATE);
    } else {
        holdNote.style.display = 'block';
        holdNote.textContent = 'Bàn không khả dụng ở khung giờ này. Vui lòng chọn bàn màu xanh lá trên sơ đồ.';
        holdBtn.style.display = 'none';
        bookLink.style.display = 'none';
    }

    App.openModal('guestTableModal');
}

document.addEventListener('DOMContentLoaded', () => {
    // Toggle Favorite
    const favBtn = document.getElementById('detailFavBtn');
    if (favBtn) {
        favBtn.addEventListener('click', async () => {
            const body = new URLSearchParams({ restaurantId: favBtn.dataset.restaurantId });
            try {
                const res = await App.fetchJson('/api/favorites/restaurant', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: body.toString()
                });
                const isFav = res.data && res.data.favorited;
                favBtn.className = 'btn btn-sm ' + (isFav ? 'btn-primary' : 'btn-outline');
                favBtn.innerHTML = (isFav ? '<i class="fa-solid fa-heart"></i> <span>Đã yêu thích</span>' : '<i class="fa-regular fa-heart"></i> <span>Yêu thích</span>');
                App.toast(res.message, 'success');
            } catch (err) {}
        });
    }

    // Hold Table Temporarily (AJAX)
    document.querySelectorAll('.btn-hold-table').forEach(btn => {
        btn.addEventListener('click', async () => {
            const tableId = btn.dataset.tableId;
            const tableNumber = btn.dataset.tableNumber;
            const slotId = btn.dataset.slotId;
            const bookingDate = btn.dataset.bookingDate;

            btn.disabled = true;
            try {
                const body = new URLSearchParams({ tableId, slotId, bookingDate });
                const res = await App.fetchJson('/api/booking/hold', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: body.toString()
                });
                App.toast('Đã giữ tạm bàn ' + tableNumber + ' thành công! Bạn có thể tiếp tục đặt bàn ngay.', 'success');
                const badge = document.getElementById('tableStatusBadge-' + tableId);
                if (badge) {
                    badge.className = 'badge badge-warning';
                    badge.textContent = 'HOLD_TEMPORARY';
                }
                btn.textContent = 'Đã giữ chỗ';
            } catch (err) {
                btn.disabled = false;
                if (err.message && err.message !== 'Unauthorized') {
                    App.toast(err.message, 'error');
                }
            }
        });
    });
});
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
