package com.romanticdining.hibernate;

import com.romanticdining.config.AppConfig;
import com.romanticdining.entity.cakes_gift.Booking_cake_orders;
import com.romanticdining.entity.cakes_gift.Booking_gift_orders;
import com.romanticdining.entity.cakes_gift.Cake_catalog;
import com.romanticdining.entity.cakes_gift.Gift_catalog;
import com.romanticdining.entity.reviews_claims.Booking_reviews;
import com.romanticdining.entity.reviews_claims.Complaint_compensations;
import com.romanticdining.entity.reviews_claims.Customer_complaints;
import com.romanticdining.entity.reviews_claims.Review_photos;
import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import org.hibernate.Session;
import org.hibernate.SessionFactory;
import org.hibernate.Transaction;
import org.hibernate.boot.registry.StandardServiceRegistryBuilder;
import org.hibernate.cfg.AvailableSettings;
import org.hibernate.cfg.Configuration;
import org.hibernate.service.ServiceRegistry;

import java.util.HashMap;
import java.util.Map;
import java.util.function.Function;

/**
 * Ket noi Hibernate (module gop tu "son": banh, hoa &amp; qua, danh gia &amp; khieu nai).
 * <p>
 * Du an dung 2 kieu ket noi CSDL song song:
 * <ul>
 *   <li>JDBC thuan: {@link com.romanticdining.config.DBContext} (HikariCP) cho luong dat ban, thu ngan, so do ban...</li>
 *   <li>Hibernate ORM: lop nay, cho cac chuc nang cua module son (repository trong package {@code com.romanticdining.repository}).</li>
 * </ul>
 * Ca 2 doc chung thong tin ket noi trong {@code db.properties} (khong ghi cung mat khau trong code),
 * moi ben co pool ket noi rieng. SessionFactory duoc tao lan dau khi can (lazy) va dong khi tat ung dung.
 */
public final class HibernateUtils {

    private static volatile SessionFactory factory;
    private static volatile HikariDataSource dataSource;

    /** Chi dung khi kiem thu: neu dat, {@link #inTransaction} chay tren session nay va KHONG commit (de rollback sau). */
    static final ThreadLocal<Session> TEST_SESSION = new ThreadLocal<>();

    private HibernateUtils() {}

    public static SessionFactory getFACTORY() {
        SessionFactory f = factory;
        if (f == null) {
            synchronized (HibernateUtils.class) {
                if (factory == null) factory = build();
                f = factory;
            }
        }
        return f;
    }

    private static SessionFactory build() {
        // Hibernate ghi log qua SLF4J giong phan con lai cua du an (tranh canh bao "Log4j2 could not find a logging implementation")
        if (System.getProperty("org.jboss.logging.provider") == null) System.setProperty("org.jboss.logging.provider", "slf4j");
        HikariConfig hc = new HikariConfig();
        hc.setDriverClassName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
        hc.setJdbcUrl(AppConfig.getJdbcUrl());
        hc.setUsername(AppConfig.getDbUsername());
        hc.setPassword(AppConfig.getDbPassword());
        hc.setPoolName("RomanticDiningStore-Hibernate-Pool");
        hc.setMaximumPoolSize(AppConfig.getInt("hibernate.pool.maxSize", "HIBERNATE_POOL_MAX_SIZE", 6));
        hc.setMinimumIdle(0);
        hc.setConnectionTimeout(AppConfig.getPoolConnectionTimeoutMs());
        hc.setIdleTimeout(AppConfig.getPoolIdleTimeoutMs());
        hc.setMaxLifetime(AppConfig.getPoolMaxLifetimeMs());
        hc.setAutoCommit(false);
        hc.setInitializationFailTimeout(-1);
        dataSource = new HikariDataSource(hc);

        Map<String, Object> settings = new HashMap<>();
        settings.put(AvailableSettings.DATASOURCE, dataSource);
        settings.put(AvailableSettings.DIALECT, "org.hibernate.dialect.SQLServerDialect");
        settings.put(AvailableSettings.SHOW_SQL, AppConfig.get("hibernate.show_sql", "HIBERNATE_SHOW_SQL", "false"));
        settings.put(AvailableSettings.FORMAT_SQL, "false");
        // Khong de Hibernate tu sua cau truc bang: cot moi do SchemaUpgrader them (an toan, chay nhieu lan duoc)
        settings.put(AvailableSettings.HBM2DDL_AUTO, "none");
        settings.put(AvailableSettings.CONNECTION_PROVIDER_DISABLES_AUTOCOMMIT, "true");

        Configuration conf = new Configuration();
        /// CAKES & GIFTS
        conf.addAnnotatedClass(Booking_gift_orders.class);
        conf.addAnnotatedClass(Booking_cake_orders.class);
        conf.addAnnotatedClass(Cake_catalog.class);
        conf.addAnnotatedClass(Gift_catalog.class);
        /// REVIEWS & CLAIMS
        conf.addAnnotatedClass(Booking_reviews.class);
        conf.addAnnotatedClass(Complaint_compensations.class);
        conf.addAnnotatedClass(Customer_complaints.class);
        conf.addAnnotatedClass(Review_photos.class);

        ServiceRegistry registry = new StandardServiceRegistryBuilder().applySettings(settings).build();
        return conf.buildSessionFactory(registry);
    }

    /** Doc du lieu: mo session ngan, dong ngay sau khi xong (khong giu session lau trong servlet). */
    public static <T> T read(Function<Session, T> work) {
        Session test = TEST_SESSION.get();
        if (test != null) return work.apply(test);
        try (Session s = getFACTORY().openSession()) {
            return work.apply(s);
        }
    }

    /** Ghi du lieu trong 1 transaction: loi thi rollback va nem lai loi cho servlet bao nguoi dung. */
    public static <T> T inTransaction(Function<Session, T> work) {
        Session test = TEST_SESSION.get();
        if (test != null) {
            T r = work.apply(test);
            test.flush();
            return r;
        }
        try (Session s = getFACTORY().openSession()) {
            Transaction tx = s.beginTransaction();
            try {
                T r = work.apply(s);
                tx.commit();
                return r;
            } catch (RuntimeException ex) {
                if (tx.isActive()) tx.rollback();
                throw ex;
            }
        }
    }

    public static void shutdown() {
        synchronized (HibernateUtils.class) {
            if (factory != null) {
                factory.close();
                factory = null;
            }
            if (dataSource != null) {
                dataSource.close();
                dataSource = null;
            }
        }
    }

    public static void main(String[] args) {
        System.out.println(getFACTORY());
        shutdown();
    }
}
