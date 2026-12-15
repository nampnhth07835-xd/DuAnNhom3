package com.romanticdining.controller.son;

import com.romanticdining.controller.BaseAdminServlet;
import com.romanticdining.entity.cakes_gift.Cake_catalog;
import com.romanticdining.repository.Cake_catalogRepository;
import com.romanticdining.service.CakeGiftOptions;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.List;

/**
 * Quan ly mau banh kem (module son, Hibernate). Thay cho trang /admin/cakes cu (JDBC).
 * <ul>
 *   <li>GET  /admin/cakes, /admin/cake_catalog/hien-thi : danh sach</li>
 *   <li>GET  /admin/cake_catalog/search : loc theo tu khoa, danh muc, huong vi, kich co, khoang gia</li>
 *   <li>GET  /admin/cake_catalog/phan-trang?page= : phan trang</li>
 *   <li>GET  /admin/cake_catalog/detail?cakeId= : xem chi tiet</li>
 *   <li>GET  /admin/cake_catalog/view-update?cakeId= : form cap nhat</li>
 *   <li>POST /admin/cake_catalog/add | update | delete</li>
 * </ul>
 */
@WebServlet(name = "Cake_catalogServlet", urlPatterns = {"/admin/cakes", "/admin/cake_catalog/*"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class Cake_catalogServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(Cake_catalogServlet.class);
    private static final String LIST_URL = "/admin/cake_catalog/hien-thi";
    private static final int PAGE_SIZE = 10;

    private final Cake_catalogRepository cakeCataRepo = new Cake_catalogRepository();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        prepareFlash(request);
        String action = SonPaths.action(request);
        try {
            switch (action) {
                case "search" -> searchCakeCataLog(request, response);
                case "phan-trang" -> phanTrangCakeCataLog(request, response);
                case "detail" -> detailCakeCataLog(request, response);
                case "view-update" -> viewUpdateCakeCataLog(request, response);
                case "", "hien-thi" -> hienThiCakeCataLog(request, response);
                default -> redirectTo(request, response, LIST_URL);
            }
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai danh muc banh", ex);
            FlashMessageUtil.setError(request, "Không thể tải danh mục bánh: " + SonPaths.rootMessage(ex));
            request.setAttribute("listCakeCata", List.of());
            forwardList(request, response);
        }
    }

    private void hienThiCakeCataLog(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setAttribute("listCakeCata", cakeCataRepo.getAll());
        forwardList(request, response);
    }

    private void searchCakeCataLog(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setAttribute("listCakeCata", cakeCataRepo.searchAndFilter(
                getStr(request, "keyword"), getStr(request, "category"), getStr(request, "flavor"),
                getStr(request, "size"), getStr(request, "priceRange")));
        request.setAttribute("isFiltering", true);
        forwardList(request, response);
    }

    private void phanTrangCakeCataLog(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        long total = cakeCataRepo.count();
        int totalPages = (int) Math.max(1, (total + PAGE_SIZE - 1) / PAGE_SIZE);
        int page = Math.min(Math.max(getInt(request, "page", 0), 0), totalPages - 1);
        request.setAttribute("listCakeCata", cakeCataRepo.phanTrang(page, PAGE_SIZE));
        request.setAttribute("page", page);
        request.setAttribute("totalPages", totalPages);
        request.setAttribute("totalCount", total);
        forwardList(request, response);
    }

    private void detailCakeCataLog(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        Cake_catalog cake = cakeCataRepo.getOne(getIntOrNull(request, "cakeId"));
        if (cake == null) {
            FlashMessageUtil.setError(request, "Không tìm thấy mẫu bánh.");
            redirectTo(request, response, LIST_URL);
            return;
        }
        request.setAttribute("cake_cata", cake);
        request.setAttribute("listCakeCata", cakeCataRepo.getAll());
        forwardList(request, response);
    }

    private void viewUpdateCakeCataLog(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        Cake_catalog cake = cakeCataRepo.getOne(getIntOrNull(request, "cakeId"));
        if (cake == null) {
            FlashMessageUtil.setError(request, "Không tìm thấy mẫu bánh.");
            redirectTo(request, response, LIST_URL);
            return;
        }
        request.setAttribute("cake_cata", cake);
        request.setAttribute("pickedSizes", CakeGiftOptions.cakeSizes(cake.getSize()));
        setFormOptions(request);
        forwardAdminView(request, response, "/WEB-INF/views/son/Update_CakeCataLog.jsp", "cakes",
                "Cập nhật mẫu bánh | L'Amour Ops",
                "Cập nhật mẫu bánh kem",
                "Chỉnh sửa thông tin, giá và ảnh của mẫu bánh");
    }

    private void forwardList(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        try {
            request.setAttribute("categories", cakeCataRepo.distinctValues("category"));
            request.setAttribute("flavors", cakeCataRepo.distinctValues("flavor"));
            request.setAttribute("sizes", cakeCataRepo.distinctValues("size"));
            setFormOptions(request);
        } catch (RuntimeException ex) {
            LOGGER.warn("Khong tai duoc gia tri bo loc banh", ex);
        }
        forwardAdminView(request, response, "/WEB-INF/views/son/Cake_catalog.jsp", "cakes",
                "Quản lý bánh | L'Amour Ops",
                "Quản lý bánh kem sự kiện",
                "Danh mục bánh kem cho đơn đặt bàn (Hibernate)");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String action = SonPaths.action(request);
        String back = LIST_URL;
        try {
            switch (action) {
                case "add" -> {
                    Cake_catalog c = readForm(request, new Cake_catalog());
                    cakeCataRepo.add(c);
                    FlashMessageUtil.setSuccess(request, "Đã thêm mẫu bánh \"" + c.getCakeName() + "\".");
                }
                case "update" -> {
                    Integer id = getIntOrNull(request, "cakeId");
                    back = "/admin/cake_catalog/view-update?cakeId=" + id;
                    Cake_catalog c = cakeCataRepo.getOne(id);
                    if (c == null) throw new IllegalArgumentException("Không tìm thấy mẫu bánh cần cập nhật.");
                    cakeCataRepo.update(readForm(request, c));
                    FlashMessageUtil.setSuccess(request, "Đã cập nhật mẫu bánh \"" + c.getCakeName() + "\".");
                    back = LIST_URL;
                }
                case "delete" -> {
                    cakeCataRepo.delete(getIntOrNull(request, "cakeId"));
                    FlashMessageUtil.setSuccess(request, "Đã xóa mẫu bánh.");
                }
                default -> { /* khong ro thao tac: quay ve danh sach */ }
            }
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi luu mau banh", ex);
            FlashMessageUtil.setError(request, "Lỗi lưu mẫu bánh: " + SonPaths.rootMessage(ex));
        }
        redirectTo(request, response, back);
    }

    /** Lua chon cho form them / sua: danh muc chuan + danh muc da co, cac co banh trong bang phu thu. */
    private void setFormOptions(HttpServletRequest request) {
        java.util.Set<String> cats = new java.util.LinkedHashSet<>(List.of("ANNIVERSARY", "VALENTINE", "BIRTHDAY", "CUSTOM"));
        cats.addAll(cakeCataRepo.distinctValues("category"));
        request.setAttribute("cakeCategories", cats);
        request.setAttribute("cakeSizeKeys", CakeGiftOptions.CAKE_SIZE_FEE.keySet());
        request.setAttribute("cakeSizeLabels", CakeGiftOptions.CAKE_SIZE_LABEL);
    }

    private Cake_catalog readForm(HttpServletRequest request, Cake_catalog c) throws IOException, ServletException {
        c.setCakeName(getStr(request, "cakeName"));
        c.setCategory(getStr(request, "category"));
        c.setFlavor(getStr(request, "flavor"));
        // Nhieu co tick chon, luu "16cm, 18cm" theo thu tu bang phu thu (co dau = co tinh gia co ban)
        List<String> picked = request.getParameterValues("size") != null ? List.of(request.getParameterValues("size")) : List.of();
        c.setSize(String.join(", ", CakeGiftOptions.CAKE_SIZE_FEE.keySet().stream().filter(picked::contains).toList()));
        c.setBasePrice(getDecimal(request, "basePrice"));
        c.setImageUrl(uploadImage(request, "imageFile", "cakes", "imageUrl"));
        return c;
    }
}
