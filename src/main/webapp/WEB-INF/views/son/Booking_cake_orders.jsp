<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: khach dat banh cho don dat ban da co (Hibernate). Servlet: controller/son/Booking_cake_ordersServlet --%>
<style>
    .lead-note { display: flex; gap: 8px; align-items: flex-start; background: #f6f1ff; border: 1px solid #e4dafb; color: #4c3a75; border-radius: 12px; padding: 10px 14px; margin-bottom: 14px; font-size: 0.88rem; }
    .lead-warn { display: flex; gap: 8px; align-items: flex-start; background: #fdecef; border: 1px solid #f9c6d1; color: #9f1239; border-radius: 12px; padding: 10px 14px; margin-bottom: 14px; font-size: 0.88rem; }
    .lead-note[hidden], .lead-warn[hidden] { display: none; }
    #orderCakeModal .modal-dialog { max-height: 92vh; overflow-y: auto; }
    /* Thẻ bánh */
    .cake-card {
        border: none;
        border-radius: 15px;
        overflow: hidden;
        transition: 0.3s;
        background-color: #fff;
    }

    /* Hiệu ứng khi di chuột */
    .cake-card:hover {
        transform: translateY(-5px);
        box-shadow: 0 8px 20px rgba(0, 0, 0, 0.12) !important;
    }

    /* Hình ảnh */
    .cake-img {
        height: 155px;
        flex: none;
        position: relative;
        overflow: hidden;
    }

    .cake-img img {
        width: 100%;
        height: 100%;
        object-fit: cover;
        object-position: center;
        display: block;
    }

    /* Nhãn bánh */
    .cake-badge {
        position: absolute;
        top: 12px;
        left: 12px;
        background-color: #8b1e45;
        padding: 7px 10px;
        border-radius: 20px;
    }

    /* Tên bánh: tối đa 2 dòng, giữ cùng chiều cao để giá / nút thẳng hàng */
    .cake-title {
        font-size: 16px;
        font-weight: 700;
        color: #263238;
        line-height: 1.35;
        min-height: 2.7em;
        margin: 0 0 6px;
        display: -webkit-box;
        -webkit-line-clamp: 2;
        -webkit-box-orient: vertical;
        overflow: hidden;
    }

    /* Thông số bánh: kích thước · hương vị trên 1 hàng */
    .cake-meta { display: flex; align-items: center; flex-wrap: wrap; gap: 2px 6px; color: #777; font-size: 13.5px; }
    .cake-meta i { color: #9b4765; font-size: 12px; }
    .cake-meta-dot { color: #c9b3ba; }

    /* Giá bánh */
    .cake-price {
        display: flex;
        flex-direction: column;
        margin: 8px 0 12px;
    }

    .cake-price strong {
        font-size: 18px;
        color: #8b1e45;
    }

    /* Nút đẩy xuống đáy thẻ -> các thẻ cùng hàng cao bằng nhau, nút thẳng hàng */
    .btn-detail {
        margin-top: auto;
        width: 100%;
        height: 38px;
        display: inline-flex;
        align-items: center;
        justify-content: center;
        gap: 6px;
        white-space: nowrap;
        background-color: #8b1e45;
        color: white;
        border-radius: 8px;
    }

    .btn-detail:hover {
        background-color: #681431;
        color: white;
    }

    .cake-form-card {
        background: #ffffff;
        border: 1px solid #f0e6e1;
        border-radius: 16px;
        padding: 24px;
        box-shadow: 0 8px 24px rgba(136, 19, 55, 0.06);
        transition: box-shadow 0.3s ease, border-color 0.3s ease;
        scroll-margin-top: 90px;
    }
    /* Bam pill / nut "Banh Thiet Ke Rieng" -> card form nhay sang va noi bat chop nhoang */
    .cake-form-card.is-highlight { border-color: #881337; box-shadow: 0 0 0 4px rgba(136, 19, 55, 0.18), 0 8px 24px rgba(136, 19, 55, 0.1); }
    /* Noi dung chinh 2 cot: danh sach banh | form thiet ke rieng; man hinh nho xep 1 cot */
    .cake-layout { display: grid; grid-template-columns: minmax(0, 1fr) 370px; gap: 24px; align-items: start; margin-top: 26px; }
    @media (max-width: 1024px) { .cake-layout { grid-template-columns: 1fr; } }
    .cake-card[hidden] { display: none; }
    .field-hint { font-size: 0.78rem; margin-top: 4px; }
    .custom-price { background: #fffaf7; border: 1px solid #f0e6e1; border-radius: 12px; padding: 10px 14px; margin-bottom: 14px; }
    .custom-confirm { display: flex; gap: 8px; align-items: flex-start; cursor: pointer; font-size: 0.9rem; background-color: #fff3eb; border: 1px solid #f3e0d4; border-radius: 12px; padding: 12px 14px; margin-bottom: 16px; }
    .custom-confirm input { margin-top: 4px; flex: none; }

    .form-title {
        color: #881337;
        font-weight: 700;
    }

    .btn-submit-cake {
        background-color: #881337;
        color: #ffffff;
        font-weight: 600;
        padding: 12px;
        border-radius: 10px;
        border: none;
        transition: background-color 0.2s ease;
    }

    .btn-submit-cake:hover {
        background-color: #6b0f2b;
        color: #ffffff;
    }

    /* Khung lựa chọn căn phải */
    .quick-select-wrapper {
        margin-top: 20px;
        padding: 20px;
        background-color: #ffffff;
        border: 1px solid #f0e6e1;
        border-radius: 14px;
        box-shadow: 0 4px 16px rgba(136, 19, 55, 0.04);
    }

    .btn-choice-pill {
        border: 1px solid #e6d5cf;
        background-color: #fffaf7;
        color: #3d2c31;
        border-radius: 999px;
        padding: 6px 14px;
        font-size: 13px;
        font-weight: 500;
        transition: all 0.2s ease;
        cursor: pointer;
    }

    .btn-choice-pill:hover {
        border-color: #881337;
        color: #881337;
        background-color: #fff5f7;
    }

    .btn-choice-pill.active {
        background-color: #881337;
        border-color: #881337;
        color: #ffffff;
        font-weight: 600;
    }

    .cake-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(230px, 1fr)); gap: 18px; }
    .cake-card { box-shadow: 0 4px 14px rgba(0, 0, 0, 0.05); display: flex; flex-direction: column; height: 100%; }
    .cake-card .card-body { display: flex; flex-direction: column; flex: 1; padding: 14px; }
    .cake-img { background: #FAF5F6; }
    .cake-badge { color: #fff; font-size: 12px; font-weight: 600; }
    .pill-row { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; margin-bottom: 12px; }
    .pill-row .pill-label { font-weight: 700; font-size: 13px; min-width: 100px; }
    .booking-picker { border: 2px solid #f0e6e1; background: #fffaf7; }
    .price-line { display: flex; justify-content: space-between; font-size: 14px; padding: 3px 0; }
    .price-total { border-top: 1px dashed #e6d5cf; margin-top: 6px; padding-top: 8px; font-weight: 700; color: #881337; font-size: 17px; }
    .filter-grid { display: flex; gap: 12px; align-items: flex-end; flex-wrap: wrap; }
    .filter-grid > div { flex: 1; min-width: 150px; }
</style>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>
<main class="section-sm">
<div class="container">
    <div class="section-header" style="margin-bottom: 18px;">
        <div>
            <div class="section-eyebrow"><i class="fa-solid fa-cake-candles"></i> Ngọt ngào cho buổi hẹn</div>
            <h1 class="section-title mb-0">Đặt bánh kem cho đơn đã đặt</h1>
            <p class="section-subtitle">Chọn bánh kèm lời viết tay, loại nến, hẹn giờ mang bánh bất ngờ hoặc tự thiết kế chiếc bánh riêng.</p>
        </div>
        <a href="${ctx}/booking_gift_orders/hien-thi${not empty selectedBookingId ? '?bookingId=' += selectedBookingId : ''}" class="btn btn-outline btn-sm"><i class="fa-solid fa-gift"></i> Đặt hoa &amp; quà tặng</a>
    </div>

    <%-- 1. Chọn đơn đặt bàn để gắn bánh --%>
    <div class="card booking-picker mb-3">
        <div class="card-body">
            <c:choose>
                <c:when test="${empty activeBookings}">
                    <div class="flex-between flex-wrap gap-sm">
                        <div>
                            <strong><i class="fa-regular fa-calendar-xmark"></i> Bạn chưa có đơn đặt bàn nào đang hiệu lực.</strong>
                            <div class="text-muted" style="font-size: 0.88rem;">Bánh được gắn vào một đơn đặt bàn (chờ cọc / đã xác nhận / đang dùng bữa). Hãy đặt bàn trước, hoặc chọn bánh ngay trong lúc đặt bàn.</div>
                        </div>
                        <a href="${ctx}/booking/create" class="btn btn-primary btn-sm"><i class="fa-regular fa-calendar-check"></i> Đặt bàn ngay</a>
                    </div>
                </c:when>
                <c:otherwise>
                    <label class="form-label" for="bookingPicker"><i class="fa-solid fa-receipt"></i> Gắn bánh vào đơn đặt bàn <span class="required">*</span></label>
                    <select id="bookingPicker" class="form-select">
                        <c:forEach var="b" items="${activeBookings}">
                            <option value="${b.bookingId}" ${b.hasCake ? 'disabled' : ''} ${b.bookingId == selectedBookingId ? 'selected' : ''}
                                    data-start="${b.startTime}" data-end="${b.endTime}" data-hours="${b.hoursUntil}">
                                <c:out value="${b.bookingCode}"/> — <c:out value="${b.bookingDateLabel}"/> lúc <c:out value="${b.startTime}"/><c:if test="${not empty b.tableNumber}"> · Bàn <c:out value="${b.tableNumber}"/></c:if><c:if test="${b.hasCake}"> (đã có bánh)</c:if>
                            </option>
                        </c:forEach>
                    </select>
                    <div class="text-muted" style="font-size: 0.82rem; margin-top: 6px;">Mỗi đơn đặt bàn đặt được 1 bánh. Tiền bánh được cộng vào hóa đơn của đơn đó.</div>
                </c:otherwise>
            </c:choose>
        </div>
    </div>

    <%-- 2. Bộ lọc tìm kiếm --%>
    <form id="quickSelectForm" action="${ctx}/booking_cake_order/search" method="get" class="card mb-3">
        <div class="card-body">
            <c:if test="${not empty selectedBookingId}"><input type="hidden" name="bookingId" value="${selectedBookingId}"></c:if>
            <div class="filter-grid" style="margin-bottom: 16px;">
                <div style="flex: 2;">
                    <label class="form-label">Từ khóa</label>
                    <input type="text" name="keyword" value="<c:out value='${param.keyword}'/>" class="form-control" placeholder="Tìm theo tên bánh, hương vị...">
                </div>
                <div>
                    <label class="form-label">Loại bánh</label>
                    <select class="form-select" name="category" id="selectCategory">
                        <option value="">-- Tất cả --</option>
                        <option value="ANNIVERSARY" ${param.category == 'ANNIVERSARY' ? 'selected' : ''}>Kỷ niệm</option>
                        <option value="BIRTHDAY" ${param.category == 'BIRTHDAY' ? 'selected' : ''}>Sinh nhật</option>
                        <option value="VALENTINE" ${param.category == 'VALENTINE' ? 'selected' : ''}>Valentine</option>
                        <option value="CUSTOM" ${param.category == 'CUSTOM' ? 'selected' : ''}>Thiết kế riêng</option>
                    </select>
                </div>
                <div>
                    <label class="form-label">Hương vị</label>
                    <select class="form-select" name="flavor" id="selectFlavor">
                        <option value="">-- Tất cả --</option>
                        <c:forEach var="v" items="${flavors}"><option value="<c:out value='${v}'/>" ${param.flavor == v ? 'selected' : ''}><c:out value="${v}"/></option></c:forEach>
                    </select>
                </div>
                <div>
                    <label class="form-label">Kích cỡ</label>
                    <select class="form-select" name="size" id="selectSize">
                        <option value="">-- Tất cả --</option>
                        <c:forEach var="v" items="${sizes}"><option value="<c:out value='${v}'/>" ${param.size == v ? 'selected' : ''}><c:out value="${v}"/></option></c:forEach>
                    </select>
                </div>
                <div>
                    <label class="form-label">Giá</label>
                    <select class="form-select" name="priceRange">
                        <option value="">-- Tất cả --</option>
                        <option value="under500" ${param.priceRange == 'under500' ? 'selected' : ''}>Dưới 500.000đ</option>
                        <option value="500to800" ${param.priceRange == '500to800' ? 'selected' : ''}>500.000đ - 800.000đ</option>
                        <option value="above800" ${param.priceRange == 'above800' ? 'selected' : ''}>Trên 800.000đ</option>
                    </select>
                </div>
                <div style="flex: 0 0 auto;">
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-filter"></i> Lọc</button>
                </div>
            </div>
            <%-- Loc nhanh dang pill: bam de chon / bam lai de bo, loc ngay danh sach ben duoi (ket hop voi o tu khoa) --%>
            <div class="pill-filters" id="pillFilters"
                 data-server-category="<c:out value='${param.category}'/>" data-server-flavor="<c:out value='${param.flavor}'/>" data-server-size="<c:out value='${param.size}'/>">
                <div class="pill-row">
                    <span class="pill-label">Loại bánh:</span>
                    <button type="button" class="btn-choice-pill" data-dim="category" data-value="BIRTHDAY">Bánh Sinh Nhật</button>
                    <button type="button" class="btn-choice-pill" data-dim="category" data-value="ANNIVERSARY">Bánh Kỷ Niệm</button>
                    <button type="button" class="btn-choice-pill" data-dim="category" data-value="VALENTINE">Bánh Valentine</button>
                    <button type="button" class="btn-choice-pill" data-dim="category" data-value="CUSTOM">Bánh Thiết Kế Riêng</button>
                </div>
                <div class="pill-row">
                    <span class="pill-label">Hương vị:</span>
                    <button type="button" class="btn-choice-pill" data-dim="flavor" data-value="Chocolate">Chocolate</button>
                    <button type="button" class="btn-choice-pill" data-dim="flavor" data-value="Red Velvet">Red Velvet</button>
                    <button type="button" class="btn-choice-pill" data-dim="flavor" data-value="Tiramisu">Tiramisu</button>
                    <button type="button" class="btn-choice-pill" data-dim="flavor" data-value="Strawberry">Strawberry</button>
                </div>
                <div class="pill-row" style="margin-bottom: 0;">
                    <span class="pill-label">Kích thước:</span>
                    <button type="button" class="btn-choice-pill" data-dim="size" data-value="14cm">14cm</button>
                    <button type="button" class="btn-choice-pill" data-dim="size" data-value="16cm">16cm</button>
                    <button type="button" class="btn-choice-pill" data-dim="size" data-value="18cm">18cm</button>
                    <button type="button" class="btn-choice-pill" data-dim="size" data-value="2 tầng">2 tầng</button>
                    <c:if test="${not empty param.keyword or not empty param.category or not empty param.flavor or not empty param.size or not empty param.priceRange}">
                        <a href="${ctx}/booking_cake_order/hien-thi${not empty selectedBookingId ? '?bookingId=' += selectedBookingId : ''}" class="btn btn-ghost btn-sm">Bỏ lọc</a>
                    </c:if>
                </div>
            </div>
        </div>
    </form>

    <%-- 3. Noi dung chinh 2 cot: trai = danh muc banh, phai = dat banh thiet ke rieng (man hinh nho xep xuong duoi) --%>
    <div class="cake-layout">
        <section class="cake-list-col">
            <h2 style="font-size: 1.35rem; margin: 0 0 14px;">Danh mục bánh kem (<span id="cakeCount">${fn:length(listCake)}</span>)</h2>
            <c:if test="${empty listCake}">
                <div class="card"><div class="card-body text-center text-muted">Không có mẫu bánh nào phù hợp bộ lọc.</div></div>
            </c:if>
            <div class="card" id="cakeEmpty" hidden><div class="card-body text-center text-muted">Không có mẫu bánh nào khớp lựa chọn. Bấm lại pill đang chọn để bỏ lọc.</div></div>
            <div class="cake-grid" id="cakeGrid">
                <c:forEach var="cake" items="${listCake}">
                    <div class="card cake-card" data-category="<c:out value='${cake.category}'/>" data-flavor="<c:out value='${cake.flavor}'/>" data-size="<c:out value='${cake.size}'/>" data-name="<c:out value='${cake.cakeName}'/>">
                        <div class="cake-img">
                            <c:if test="${not empty cake.imageUrl}">
                                <img src="${fn:startsWith(cake.imageUrl, 'http') ? cake.imageUrl : ctx += cake.imageUrl}" alt="<c:out value='${cake.cakeName}'/>" onerror="this.remove()">
                            </c:if>
                            <span class="cake-badge">
                                <c:choose>
                                    <c:when test="${cake.category == 'ANNIVERSARY'}">Kỷ niệm</c:when>
                                    <c:when test="${cake.category == 'VALENTINE'}">Valentine</c:when>
                                    <c:when test="${cake.category == 'BIRTHDAY'}">Sinh nhật</c:when>
                                    <c:when test="${cake.category == 'CUSTOM'}">Thiết kế riêng</c:when>
                                    <c:otherwise><c:out value="${cake.category}"/></c:otherwise>
                                </c:choose>
                            </span>
                        </div>
                        <div class="card-body">
                            <h5 class="cake-title"><c:out value="${cake.cakeName}"/></h5>
                            <div class="cake-meta"><i class="fa-solid fa-ruler"></i><span><c:out value="${cake.size}"/></span><span class="cake-meta-dot">·</span><i class="fa-solid fa-mug-hot"></i><span><c:out value="${cake.flavor}"/></span></div>
                            <div class="cake-price">
                                <strong><fmt:formatNumber value="${cake.basePrice}" type="number" groupingUsed="true"/> đ</strong>
                            </div>
                            <c:choose>
                                <c:when test="${cake.category == 'CUSTOM'}">
                                    <a href="#customCake" class="btn btn-detail" onclick="focusCustomForm(); return false;"><i class="fa-solid fa-pen-ruler"></i> Thiết kế bánh riêng</a>
                                </c:when>
                                <c:otherwise>
                                    <button type="button" class="btn btn-detail" ${empty activeBookings ? 'disabled' : ''}
                                            data-id="${cake.cakeId}" data-name="<c:out value='${cake.cakeName}'/>"
                                            data-flavor="<c:out value='${cake.flavor}'/>" data-size="<c:out value='${cake.size}'/>"
                                            data-base="${cake.basePrice.longValue()}"
                                            onclick="openOrderModal(this)">
                                        <i class="fa-solid fa-cart-plus"></i> Đặt / tùy chỉnh bánh
                                    </button>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </div>
                </c:forEach>
            </div>
        </section>

        <%-- Banh thiet ke rieng: khach tu chon huong vi, co, mau, chu viet, anh mau, nen, 2 moc gio. Bep can dat truoc ${customLeadHours} gio. --%>
        <aside class="cake-form-card" id="customCake">
            <h3 class="form-title" style="margin-bottom: 4px;">Đặt Bánh Thiết Kế Riêng</h3>
            <p class="text-muted" style="font-size: 0.9rem; margin: 0 0 18px;">Tùy chỉnh chiếc bánh kỷ niệm mang dấu ấn riêng cho buổi hẹn của bạn</p>
            <form action="${ctx}/booking_cake_order/custom" method="post" enctype="multipart/form-data" class="js-booking-form" data-lead="${customLeadHours}" data-kind="custom">
                <input type="hidden" name="bookingId" class="js-booking-id">

                <div class="form-group">
                    <label class="form-label" for="customFlavor">Hương vị bánh <span class="required">*</span></label>
                    <select name="flavor" id="customFlavor" class="form-select" required>
                        <option value="">-- Chọn hương vị --</option>
                        <c:forEach var="f" items="${customFlavors}"><option value="${f}"><c:out value="${flavorLabels[f]}"/></option></c:forEach>
                    </select>
                </div>
                <div class="form-group">
                    <label class="form-label" for="customSize">Kích thước bánh <span class="required">*</span></label>
                    <select name="size" id="customSize" class="form-select" required onchange="calcCustomPrice()">
                        <c:forEach var="e" items="${cakeSizeFees}">
                            <option value="${e.key}" data-fee="${e.value.longValue()}"><c:out value="${fn:replace(cakeSizeLabels[e.key], ' · ', ' - ')}"/> <c:choose><c:when test="${e.value > 0}">(+<fmt:formatNumber value="${e.value}" type="number" groupingUsed="true"/>đ)</c:when><c:otherwise>(Tiêu chuẩn)</c:otherwise></c:choose></option>
                        </c:forEach>
                    </select>
                </div>
                <div class="form-group">
                    <label class="form-label" for="customColor">Màu sắc bánh <span class="required">*</span></label>
                    <input type="text" name="cakeColor" id="customColor" class="form-control" maxlength="50" required placeholder="VD: Đỏ Burgundy, Hồng Pastel, Trắng Kem...">
                </div>
                <div class="form-group">
                    <label class="form-label" for="customText">Nội dung chữ viết trên bánh</label>
                    <input type="text" name="customWrittenText" id="customText" class="form-control" maxlength="40" placeholder="VD: Happy Anniversary My Love">
                    <div class="text-muted field-hint">Tối đa 40 ký tự để đảm bảo thẩm mỹ trên mặt bánh.</div>
                </div>
                <div class="form-group">
                    <label class="form-label" for="customRefUrl">Link hình ảnh mẫu bánh mong muốn (Tùy chọn)</label>
                    <input type="url" name="referenceImageUrl" id="customRefUrl" class="form-control" maxlength="500" placeholder="https://example.com/cake.jpg">
                </div>
                <div class="form-group">
                    <label class="form-label" for="customCandle">Mẫu nến sinh nhật</label>
                    <select name="candleType" id="customCandle" class="form-select" onchange="calcCustomPrice()">
                        <c:forEach var="e" items="${candleFees}">
                            <option value="${e.key}" data-fee="${e.value.longValue()}"><c:out value="${e.key}"/><c:if test="${e.value > 0}"> (+<fmt:formatNumber value="${e.value}" type="number" groupingUsed="true"/>đ)</c:if></option>
                        </c:forEach>
                    </select>
                </div>
                <div class="form-group">
                    <label class="form-label" for="customServe">Thời gian dự kiến phục vụ bánh <span class="required">*</span></label>
                    <input type="time" name="servingTime" id="customServe" value="20:00" data-offset="60" class="form-control js-serve-time" required>
                    <div class="text-muted field-hint js-stay-hint"></div>
                </div>
                <div class="form-group">
                    <label class="form-label" for="customSurprise">Thời điểm mang bánh ra bất ngờ <span class="required">*</span></label>
                    <input type="time" name="surpriseServingTime" id="customSurprise" value="20:30" data-offset="90" class="form-control js-serve-time" required>
                    <div class="text-muted field-hint">Chọn giờ cụ thể để nhân viên mang bánh ra tạo bất ngờ.</div>
                </div>

                <div class="custom-price">
                    <div class="price-line"><span>Bánh thiết kế riêng (cỡ 14cm)</span><span><fmt:formatNumber value="${customBasePrice}" type="number" groupingUsed="true"/>đ</span></div>
                    <div class="price-line"><span>Phụ thu kích thước</span><span id="feeSize">0đ</span></div>
                    <div class="price-line"><span>Nến</span><span id="feeCandle">0đ</span></div>
                    <div class="price-line price-total"><span>Tạm tính (cộng vào hóa đơn)</span><span id="feeTotal">0đ</span></div>
                    <c:if test="${customLeadHours > 0}"><div class="text-muted field-hint"><i class="fa-regular fa-clock"></i> Cần đặt trước giờ hẹn ít nhất ${customLeadHours} giờ.</div></c:if>
                </div>

                <label class="custom-confirm">
                    <input type="checkbox" name="designConfirmed" value="true" required>
                    <span>Tôi xác nhận đã kiểm tra kỹ thông số bánh, lời chúc và thời điểm phục vụ trước khi đặt.</span>
                </label>
                <div class="lead-warn js-lead-warn" hidden></div>
                <button type="submit" class="btn-submit-cake js-submit" style="width: 100%;" ${empty activeBookings ? 'disabled' : ''}>
                    <i class="fa-solid fa-cake-candles"></i> Thêm bánh vào đơn đặt bàn
                </button>
            </form>
        </aside>
    </div>
</div>
</main>

<%-- Modal đặt bánh có sẵn: giữ nguyên mẫu hoặc tùy chỉnh cỡ / cốt / màu / yêu cầu thêm. Giá tính lại ở máy chủ. --%>
<div id="orderCakeModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0">Đặt bánh có sẵn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form action="${ctx}/booking_cake_order/add" method="post" class="js-booking-form" data-lead="${modifyLeadHours}" data-kind="catalog">
            <input type="hidden" name="bookingId" class="js-booking-id">
            <input type="hidden" name="cakeId" id="modalCakeId">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Mẫu bánh</label>
                    <div style="font-weight: 700;" id="modalCakeName"></div>
                    <div class="text-muted" style="font-size: 0.82rem;" id="modalCakeMeta"></div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Kích cỡ</label>
                        <select name="size" id="modalSize" class="form-select js-mod" onchange="calcModalPrice()"></select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Cốt bánh</label>
                        <select name="flavor" id="modalFlavor" class="form-select js-mod" onchange="calcModalPrice()">
                            <option value="">Giữ nguyên theo mẫu</option>
                            <c:forEach var="f" items="${customFlavors}"><option value="${f}">Đổi sang <c:out value="${flavorLabels[f]}"/> (miễn phí)</option></c:forEach>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Màu kem / trang trí (nếu muốn đổi)</label>
                    <input type="text" name="cakeColor" class="form-control js-mod" maxlength="50" oninput="calcModalPrice()" placeholder="Để trống = giữ như ảnh mẫu. VD: đổi sang hồng pastel">
                </div>
                <div class="form-group">
                    <label class="form-label">Yêu cầu thêm</label>
                    <textarea name="specialRequest" class="form-control js-mod" rows="2" maxlength="300" oninput="calcModalPrice()" placeholder="VD: bớt ngọt, thêm dâu tươi trên mặt, không dùng hạt..."></textarea>
                </div>
                <div class="form-group">
                    <label class="form-label">Chữ trên bánh</label>
                    <input type="text" name="customWrittenText" class="form-control" maxlength="40" placeholder="VD: Happy Anniversary My Love">
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Nến</label>
                        <select name="candleType" id="modalCandle" class="form-select" onchange="calcModalPrice()">
                            <c:forEach var="e" items="${candleFees}">
                                <option value="${e.key}" data-fee="${e.value.longValue()}"><c:out value="${e.key}"/><c:if test="${e.value > 0}"> (+<fmt:formatNumber value="${e.value}" type="number" groupingUsed="true"/>đ)</c:if></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giờ mang bánh ra <span class="required">*</span></label>
                        <input type="time" name="servingTime" class="form-control js-serve-time" required>
                        <div class="text-muted js-stay-hint" style="font-size: 0.78rem; margin-top: 4px;"></div>
                    </div>
                </div>
                <div class="info-tile" style="background: #fffaf7; border: 1px solid #f0e6e1; border-radius: 12px; padding: 10px 14px;">
                    <div class="price-line"><span>Giá mẫu</span><span id="mBase">0đ</span></div>
                    <div class="price-line"><span>Chênh lệch kích cỡ</span><span id="mSize">0đ</span></div>
                    <div class="price-line"><span>Nến</span><span id="mCandle">0đ</span></div>
                    <div class="price-line price-total"><span>Tạm tính</span><span id="mTotal">0đ</span></div>
                </div>
                <div class="lead-note" id="modalModNote" hidden style="margin-top: 10px;">
                    <i class="fa-solid fa-wand-magic-sparkles"></i>
                    <span>Bánh có chỉnh sửa cần đặt trước giờ hẹn ít nhất <strong>${modifyLeadHours} giờ</strong> để bếp làm lại theo yêu cầu.</span>
                </div>
                <div class="lead-warn js-lead-warn" hidden style="margin-top: 10px;"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
                <button type="submit" class="btn btn-primary js-submit"><i class="fa-solid fa-check"></i> Thêm vào đơn</button>
            </div>
        </form>
    </div>
</div>

<script>
    const SIZE_FEE = {<c:forEach var="e" items="${cakeSizeFees}" varStatus="st">'${e.key}': ${e.value.longValue()}${st.last ? '' : ','}</c:forEach>};
    const SIZE_LABEL = {<c:forEach var="e" items="${cakeSizeLabels}" varStatus="st">'${e.key}': '${e.value}'${st.last ? '' : ','}</c:forEach>};
    const CUSTOM_BASE = ${customBasePrice.longValue()};
    let modalCake = null;

    function vnd(n) { return (n < 0 ? '−' : '') + Math.abs(n).toLocaleString('vi-VN') + 'đ'; }
    /** Cac co cua mau ("16cm, 18cm") -> khoa bang phu thu, giong CakeGiftOptions.cakeSizes; co dau = co tinh gia goc */
    function cakeSizes(s) {
        const out = [];
        String(s || '').split(',').forEach(function (p) {
            const v = p.toLowerCase().replace(/\s/g, '');
            const k = (v.includes('2tầng') || v.includes('2tang')) ? '2 tầng' : (['14cm', '16cm', '18cm'].find(function (x) { return v.includes(x); }) || null);
            if (k && out.indexOf(k) < 0) out.push(k);
        });
        return out;
    }
    function sizeKey(s) { return cakeSizes(s)[0] || null; }

    // ---- Loc nhanh (pill + o tu khoa + 3 o chon): loc ngay tren danh sach da tai, khong tai lai trang.
    // Danh sach da bi may chu loc theo 1 tieu chi (vd. ?category=BIRTHDAY) ma khach doi sang gia tri khac -> gui form de lay lai tu may chu.
    const FILTER_SELECT = { category: 'selectCategory', flavor: 'selectFlavor', size: 'selectSize' };
    const pillBox = document.getElementById('pillFilters');
    const filterState = {
        category: pillBox.dataset.serverCategory || '',
        flavor: pillBox.dataset.serverFlavor || '',
        size: pillBox.dataset.serverSize || ''
    };
    function syncSelect(dim) {
        const sel = document.getElementById(FILTER_SELECT[dim]);
        const v = filterState[dim];
        if (v && !Array.from(sel.options).some(function (o) { return o.value === v; })) sel.add(new Option(v, v));
        sel.value = v;
    }
    function setFilter(dim, value) {
        const server = pillBox.dataset['server' + dim.charAt(0).toUpperCase() + dim.slice(1)] || '';
        filterState[dim] = value;
        syncSelect(dim);
        if (server && value !== server) { document.getElementById('quickSelectForm').submit(); return; }
        applyCakeFilter();
        if (dim === 'category' && value === 'CUSTOM') focusCustomForm();
    }
    function applyCakeFilter() {
        const kwInput = document.querySelector('#quickSelectForm input[name="keyword"]');
        const kw = (kwInput ? kwInput.value : '').trim().toLowerCase();
        const cards = Array.from(document.querySelectorAll('#cakeGrid .cake-card'));
        let shown = 0;
        cards.forEach(function (c) {
            const d = c.dataset, flavor = (d.flavor || '').toLowerCase();
            const ok = (!filterState.category || d.category === filterState.category)
                && (!filterState.flavor || flavor.indexOf(filterState.flavor.toLowerCase()) >= 0)
                && (!filterState.size || cakeSizes(d.size).indexOf(filterState.size) >= 0)
                && (!kw || (d.name || '').toLowerCase().indexOf(kw) >= 0 || flavor.indexOf(kw) >= 0);
            c.hidden = !ok;
            if (ok) shown++;
        });
        document.getElementById('cakeCount').textContent = shown;
        document.getElementById('cakeEmpty').hidden = shown > 0 || cards.length === 0;
        pillBox.querySelectorAll('.btn-choice-pill').forEach(function (p) {
            const on = filterState[p.dataset.dim] === p.dataset.value;
            p.classList.toggle('active', on);
            p.setAttribute('aria-pressed', on ? 'true' : 'false');
        });
    }
    function focusCustomForm() {
        const card = document.getElementById('customCake');
        card.scrollIntoView({ behavior: 'smooth', block: 'start' });
        card.classList.add('is-highlight');
        clearTimeout(card._hl);
        card._hl = setTimeout(function () { card.classList.remove('is-highlight'); }, 1800);
    }
    pillBox.querySelectorAll('.btn-choice-pill').forEach(function (p) {
        p.addEventListener('click', function () {
            setFilter(p.dataset.dim, filterState[p.dataset.dim] === p.dataset.value ? '' : p.dataset.value);
        });
    });
    Object.keys(FILTER_SELECT).forEach(function (dim) {
        document.getElementById(FILTER_SELECT[dim]).addEventListener('change', function (e) { setFilter(dim, e.target.value); });
    });
    (function () {
        const kwInput = document.querySelector('#quickSelectForm input[name="keyword"]');
        if (kwInput) kwInput.addEventListener('input', applyCakeFilter);
    })();

    function openOrderModal(btn) {
        const d = btn.dataset;
        modalCake = { base: Number(d.base || 0), sizeKey: sizeKey(d.size), sizes: cakeSizes(d.size), flavor: d.flavor };
        const form = document.querySelector('#orderCakeModal form');
        form.reset();
        document.getElementById('modalCakeId').value = d.id;
        document.getElementById('modalCakeName').textContent = d.name;
        document.getElementById('modalCakeMeta').textContent = 'Mẫu: ' + d.flavor + ' · ' + d.size + ' · ' + vnd(modalCake.base);
        // Kích cỡ: cỡ gốc hoặc đổi sang cỡ khác mà mẫu có bán (chênh lệch theo bảng phụ thu)
        const sel = document.getElementById('modalSize');
        sel.innerHTML = '';
        sel.add(new Option(modalCake.sizeKey ? (SIZE_LABEL[modalCake.sizeKey] || modalCake.sizeKey) + ' (giá niêm yết)' : 'Giữ nguyên ' + d.size, ''));
        if (modalCake.sizeKey) {
            Object.keys(SIZE_FEE).forEach(function (k) {
                if (k === modalCake.sizeKey || modalCake.sizes.indexOf(k) < 0) return;
                const delta = SIZE_FEE[k] - SIZE_FEE[modalCake.sizeKey];
                sel.add(new Option('Đổi ' + SIZE_LABEL[k] + ' (' + (delta >= 0 ? '+' : '') + vnd(delta) + ')', k));
            });
        }
        // Không cho chọn lại đúng cốt của mẫu
        Array.from(document.getElementById('modalFlavor').options).forEach(function (o) {
            o.hidden = o.value !== '' && o.value.toLowerCase() === String(d.flavor).toLowerCase();
        });
        syncBooking();
        calcModalPrice();
        App.openModal('orderCakeModal');
    }

    function isModified() {
        return Array.from(document.querySelectorAll('#orderCakeModal .js-mod')).some(function (el) { return el.value.trim() !== ''; });
    }

    function calcModalPrice() {
        if (!modalCake) return;
        const size = document.getElementById('modalSize').value;
        let delta = size && modalCake.sizeKey ? SIZE_FEE[size] - SIZE_FEE[modalCake.sizeKey] : 0;
        const cake = Math.max(modalCake.base + delta, Math.round(modalCake.base * 0.5));
        delta = cake - modalCake.base;
        const candle = Number(document.getElementById('modalCandle').selectedOptions[0].dataset.fee || 0);
        document.getElementById('mBase').textContent = vnd(modalCake.base);
        document.getElementById('mSize').textContent = vnd(delta);
        document.getElementById('mCandle').textContent = vnd(candle);
        document.getElementById('mTotal').textContent = vnd(cake + candle);
        document.getElementById('modalModNote').hidden = !isModified();
        checkLead(document.querySelector('#orderCakeModal form'));
    }

    function calcCustomPrice() {
        const sizeFee = Number(document.getElementById('customSize').selectedOptions[0].dataset.fee || 0);
        const candleFee = Number(document.getElementById('customCandle').selectedOptions[0].dataset.fee || 0);
        document.getElementById('feeSize').textContent = vnd(sizeFee);
        document.getElementById('feeCandle').textContent = vnd(candleFee);
        document.getElementById('feeTotal').textContent = vnd(CUSTOM_BASE + sizeFee + candleFee);
    }

    // Đơn đặt bàn đang chọn: gắn vào form, giới hạn giờ mang bánh trong thời gian ngồi, cảnh báo đặt trước không kịp
    const picker = document.getElementById('bookingPicker');
    function currentBooking() {
        const o = picker && picker.selectedOptions.length ? picker.selectedOptions[0] : null;
        return o && !o.disabled ? { id: o.value, start: o.dataset.start, end: o.dataset.end, hours: Number(o.dataset.hours || 0) } : null;
    }
    function addMinutes(hhmm, mins) {
        const p = hhmm.split(':'); const t = Number(p[0]) * 60 + Number(p[1]) + mins;
        return String(Math.floor(t / 60) % 24).padStart(2, '0') + ':' + String(t % 60).padStart(2, '0');
    }
    function checkLead(form) {
        const b = currentBooking();
        const warn = form.querySelector('.js-lead-warn');
        const lead = Number(form.dataset.lead || 0);
        const needs = form.dataset.kind === 'custom' || isModified();
        const late = b && lead > 0 && needs && b.hours < lead;
        warn.hidden = !late;
        if (late) warn.innerHTML = '<i class="fa-solid fa-triangle-exclamation"></i> Đơn này hẹn lúc ' + b.start + ', còn chưa tới ' + lead
            + ' giờ nên bếp không kịp làm ' + (form.dataset.kind === 'custom' ? 'bánh thiết kế riêng' : 'bánh có chỉnh sửa')
            + '. Hãy chọn đơn hẹn muộn hơn' + (form.dataset.kind === 'custom' ? ' hoặc chọn bánh có sẵn.' : ', hoặc giữ nguyên mẫu.');
        form.querySelector('.js-submit').disabled = late || !b;
    }
    function syncBooking() {
        const b = currentBooking();
        document.querySelectorAll('.js-booking-id').forEach(function (i) { i.value = b ? b.id : ''; });
        document.querySelectorAll('.js-serve-time').forEach(function (t) {
            if (!b || !b.start) return;
            const end = b.end || addMinutes(b.start, 240);
            if (end > b.start) {
                t.min = b.start; t.max = end;
                // Gio mac dinh (20:00 / 20:30) nam ngoai gio ngoi cua don -> lay gio den + data-offset phut (khong vuot gio ve)
                if (!t.value || t.value < b.start || t.value > end) {
                    const want = addMinutes(b.start, Number(t.dataset.offset || 60));
                    t.value = want <= end ? want : (addMinutes(b.start, 60) <= end ? addMinutes(b.start, 60) : b.start);
                }
            } else {
                // Ngồi qua nửa đêm: bỏ min/max (input time không hỗ trợ khoảng vắt qua 0h), server vẫn kiểm tra
                t.removeAttribute('min'); t.removeAttribute('max');
                if (!t.value) t.value = addMinutes(b.start, 60);
            }
            const hint = t.parentElement.querySelector('.js-stay-hint');
            if (hint) hint.textContent = 'Trong giờ bạn ngồi: ' + b.start + ' – ' + end;
        });
        document.querySelectorAll('.js-booking-form').forEach(checkLead);
    }

    (function () {
        if (picker) {
            if (picker.selectedOptions.length === 0 || picker.selectedOptions[0].disabled) {
                const firstOk = Array.from(picker.options).find(function (o) { return !o.disabled; });
                if (firstOk) picker.value = firstOk.value;
            }
            picker.addEventListener('change', syncBooking);
        }
        syncBooking();
        document.querySelectorAll('.js-booking-form').forEach(function (f) {
            f.addEventListener('submit', function (e) {
                syncBooking();
                if (!f.querySelector('.js-booking-id').value) {
                    e.preventDefault();
                    alert('Vui lòng chọn đơn đặt bàn (còn chưa có bánh) để gắn bánh.');
                }
            });
        });
        calcCustomPrice();
    })();
</script>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
