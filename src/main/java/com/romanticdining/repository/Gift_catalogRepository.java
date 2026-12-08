package com.romanticdining.repository;

import com.romanticdining.entity.cakes_gift.Gift_catalog;
import com.romanticdining.hibernate.HibernateUtils;
import org.hibernate.query.Query;

import java.math.BigDecimal;
import java.util.List;

/** Quan ly hoa tuoi &amp; qua tang bang Hibernate (module son). */
public class Gift_catalogRepository {

    public List<Gift_catalog> getAll() {
        return HibernateUtils.read(s -> s.createQuery("FROM Gift_catalog g ORDER BY g.giftId", Gift_catalog.class).list());
    }

    public Gift_catalog getOne(Integer id) {
        if (id == null) return null;
        return HibernateUtils.read(s -> s.find(Gift_catalog.class, id));
    }

    public void delete(Integer giftId) {
        HibernateUtils.inTransaction(s -> {
            Gift_catalog g = s.find(Gift_catalog.class, giftId);
            if (g == null) throw new IllegalArgumentException("Không tìm thấy hoa / quà #" + giftId + ".");
            Integer used = SonSql.toInt(SonSql.one(s, "SELECT COUNT(*) FROM [booking_gift_orders] WHERE [gift_id] = ?1", giftId));
            if (used != null && used > 0) {
                throw new IllegalArgumentException("\"" + g.getGiftName() + "\" đã có " + used
                        + " đơn đặt nên không xóa được (giữ lịch sử hóa đơn). Có thể sửa tên / giá thay vì xóa.");
            }
            s.remove(g);
            return null;
        });
    }

    public List<Gift_catalog> search(String keyword, String category, String priceRange) {
        return HibernateUtils.read(s -> {
            StringBuilder hql = new StringBuilder("FROM Gift_catalog g WHERE 1=1");
            if (notBlank(keyword)) hql.append(" AND (LOWER(g.giftName) LIKE :keyword OR LOWER(g.description) LIKE :keyword)");
            if (notBlank(category)) hql.append(" AND g.category = :category");
            if ("under500".equals(priceRange)) {
                hql.append(" AND g.price < 500000");
            } else if ("500to800".equals(priceRange)) {
                hql.append(" AND g.price >= 500000 AND g.price <= 800000");
            } else if ("above800".equals(priceRange)) {
                hql.append(" AND g.price > 800000");
            }
            hql.append(" ORDER BY g.giftId");
            Query<Gift_catalog> query = s.createQuery(hql.toString(), Gift_catalog.class);
            if (notBlank(keyword)) query.setParameter("keyword", "%" + keyword.trim().toLowerCase() + "%");
            if (notBlank(category)) query.setParameter("category", category.trim());
            return query.list();
        });
    }

    public void add(Gift_catalog giftCatalog) {
        validate(giftCatalog);
        HibernateUtils.inTransaction(s -> { s.persist(giftCatalog); return null; });
    }

    public void update(Gift_catalog giftCatalog) {
        validate(giftCatalog);
        HibernateUtils.inTransaction(s -> s.merge(giftCatalog));
    }

    public List<Gift_catalog> phanTrang(int pageNumber, int pageSize) {
        return HibernateUtils.read(s -> {
            Query<Gift_catalog> query = s.createQuery("FROM Gift_catalog g ORDER BY g.giftId", Gift_catalog.class);
            query.setMaxResults(pageSize);
            query.setFirstResult(pageNumber * pageSize);
            return query.list();
        });
    }

    public long count() {
        return HibernateUtils.read(s -> s.createQuery("SELECT COUNT(g) FROM Gift_catalog g", Long.class).uniqueResult());
    }

    private static void validate(Gift_catalog g) {
        if (g.getGiftName() == null || g.getGiftName().isBlank()) throw new IllegalArgumentException("Vui lòng nhập tên hoa / quà.");
        if (g.getCategory() == null || g.getCategory().isBlank()) throw new IllegalArgumentException("Vui lòng chọn nhóm quà.");
        if (g.getPrice() == null || g.getPrice().compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Giá hoa / quà phải lớn hơn 0.");
        }
        if (g.getDescription() != null && g.getDescription().length() > 255) {
            throw new IllegalArgumentException("Mô tả tối đa 255 ký tự.");
        }
        g.setGiftName(g.getGiftName().trim());
        g.setCategory(g.getCategory().trim().toUpperCase());
        if (g.getImageUrl() != null && g.getImageUrl().isBlank()) g.setImageUrl(null);
    }

    private static boolean notBlank(String v) { return v != null && !v.trim().isEmpty(); }

    public static void main(String[] args) {
        System.out.println(new Gift_catalogRepository().getAll());
    }
}
