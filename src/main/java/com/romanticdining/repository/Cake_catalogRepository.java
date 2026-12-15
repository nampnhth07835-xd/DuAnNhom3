package com.romanticdining.repository;

import com.romanticdining.entity.cakes_gift.Cake_catalog;
import com.romanticdining.hibernate.HibernateUtils;
import org.hibernate.query.Query;

import java.math.BigDecimal;
import java.util.List;

/** Quan ly mau banh kem bang Hibernate (module son). Moi thao tac mo session rieng, an toan khi nhieu nguoi dung. */
public class Cake_catalogRepository {

    public List<Cake_catalog> getAll() {
        return HibernateUtils.read(s -> s.createQuery("FROM Cake_catalog c ORDER BY c.cakeId", Cake_catalog.class).list());
    }

    public Cake_catalog getOne(Integer id) {
        if (id == null) return null;
        return HibernateUtils.read(s -> s.find(Cake_catalog.class, id));
    }

    public void add(Cake_catalog cakeCatalog) {
        validate(cakeCatalog);
        HibernateUtils.inTransaction(s -> { s.persist(cakeCatalog); return null; });
    }

    public void update(Cake_catalog cakeCatalog) {
        validate(cakeCatalog);
        HibernateUtils.inTransaction(s -> s.merge(cakeCatalog));
    }

    /** Xoa mau banh; mau da co don dat thi khong xoa (giu lich su hoa don). */
    public void delete(Integer cakeId) {
        HibernateUtils.inTransaction(s -> {
            Cake_catalog c = s.find(Cake_catalog.class, cakeId);
            if (c == null) throw new IllegalArgumentException("Không tìm thấy mẫu bánh #" + cakeId + ".");
            Integer used = SonSql.toInt(SonSql.one(s, "SELECT COUNT(*) FROM [booking_cake_orders] WHERE [cake_id] = ?1", cakeId));
            if (used != null && used > 0) {
                throw new IllegalArgumentException("Mẫu bánh \"" + c.getCakeName() + "\" đã có " + used
                        + " đơn đặt nên không xóa được (giữ lịch sử hóa đơn). Có thể sửa tên / giá thay vì xóa.");
            }
            s.remove(c);
            return null;
        });
    }

    public List<Cake_catalog> phanTrang(int pageNumber, int pageSize) {
        return HibernateUtils.read(s -> {
            Query<Cake_catalog> query = s.createQuery("FROM Cake_catalog c ORDER BY c.cakeId", Cake_catalog.class);
            query.setMaxResults(pageSize);
            query.setFirstResult(pageNumber * pageSize);
            return query.list();
        });
    }

    public long count() {
        return HibernateUtils.read(s -> s.createQuery("SELECT COUNT(c) FROM Cake_catalog c", Long.class).uniqueResult());
    }

    public List<Cake_catalog> searchAndFilter(String keyword, String category, String flavor, String size, String priceRange) {
        return HibernateUtils.read(s -> {
            StringBuilder hql = new StringBuilder("FROM Cake_catalog c WHERE 1=1");
            // 1. Tim kiem theo tu khoa (ten banh, huong vi)
            if (notBlank(keyword)) hql.append(" AND (LOWER(c.cakeName) LIKE :keyword OR LOWER(c.flavor) LIKE :keyword)");
            // 2. Loc theo danh muc
            if (notBlank(category)) hql.append(" AND c.category = :category");
            // 3. Loc theo huong vi
            if (notBlank(flavor)) hql.append(" AND c.flavor = :flavor");
            // 4. Loc theo kich co
            if (notBlank(size)) hql.append(" AND c.size LIKE :size"); // mau co the co nhieu co "16cm, 18cm"
            // 5. Loc theo khoang gia
            if ("under500".equals(priceRange)) {
                hql.append(" AND c.basePrice < 500000");
            } else if ("500to800".equals(priceRange)) {
                hql.append(" AND c.basePrice BETWEEN 500000 AND 800000");
            } else if ("above800".equals(priceRange)) {
                hql.append(" AND c.basePrice > 800000");
            }
            hql.append(" ORDER BY c.cakeId");
            Query<Cake_catalog> query = s.createQuery(hql.toString(), Cake_catalog.class);
            if (notBlank(keyword)) query.setParameter("keyword", "%" + keyword.trim().toLowerCase() + "%");
            if (notBlank(category)) query.setParameter("category", category.trim());
            if (notBlank(flavor)) query.setParameter("flavor", flavor.trim());
            if (notBlank(size)) query.setParameter("size", "%" + size.trim() + "%");
            return query.list();
        });
    }

    /** Danh sach gia tri khac nhau cua 1 cot (de do bo loc huong vi / kich co theo du lieu that). */
    public List<String> distinctValues(String field) {
        // Co banh luu nhieu gia tri "16cm, 18cm": bo loc dung bang co chuan
        if ("size".equals(field)) return new java.util.ArrayList<>(com.romanticdining.service.CakeGiftOptions.CAKE_SIZE_FEE.keySet());
        String f = switch (field) {
            case "flavor" -> "c.flavor";
            case "size" -> "c.size";
            default -> "c.category";
        };
        return HibernateUtils.read(s -> s.createQuery("SELECT DISTINCT " + f + " FROM Cake_catalog c ORDER BY " + f, String.class).list());
    }

    private static void validate(Cake_catalog c) {
        if (c.getCakeName() == null || c.getCakeName().isBlank()) throw new IllegalArgumentException("Vui lòng nhập tên bánh.");
        if (c.getCategory() == null || c.getCategory().isBlank()) throw new IllegalArgumentException("Vui lòng nhập danh mục bánh.");
        if (c.getFlavor() == null || c.getFlavor().isBlank()) throw new IllegalArgumentException("Vui lòng nhập hương vị bánh.");
        if (c.getSize() == null || c.getSize().isBlank()) throw new IllegalArgumentException("Vui lòng chọn ít nhất 1 kích cỡ bánh.");
        if (c.getBasePrice() == null || c.getBasePrice().compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Giá bánh phải lớn hơn 0.");
        }
        c.setCakeName(c.getCakeName().trim());
        c.setCategory(c.getCategory().trim().toUpperCase());
        c.setFlavor(c.getFlavor().trim());
        c.setSize(c.getSize().trim());
        if (c.getImageUrl() != null && c.getImageUrl().isBlank()) c.setImageUrl(null);
    }

    private static boolean notBlank(String v) { return v != null && !v.trim().isEmpty(); }

    public static void main(String[] args) {
        System.out.println(new Cake_catalogRepository().getAll());
    }
}
