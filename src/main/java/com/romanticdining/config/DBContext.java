package com.romanticdining.config;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

public final class DBContext {

    private static final Logger LOGGER = LoggerFactory.getLogger(DBContext.class);
    private static final String DRIVER_CLASS = "com.microsoft.sqlserver.jdbc.SQLServerDriver";
    private static final ThreadLocal<Connection> JOINED_TX = new ThreadLocal<>();
    private static volatile HikariDataSource dataSource;

    static {
        try {
            Class.forName(DRIVER_CLASS);
        } catch (ClassNotFoundException e) {
            LOGGER.error("Microsoft SQL Server JDBC Driver not found on classpath", e);
        }
    }

    private DBContext() {}

    @FunctionalInterface
    public interface TransactionCallback<T> {
        T execute(Connection conn) throws SQLException;
    }

    @FunctionalInterface
    public interface TransactionVoidCallback {
        void execute(Connection conn) throws SQLException;
    }

    private static HikariDataSource getOrInitDataSource() {
        if (dataSource == null || dataSource.isClosed()) {
            synchronized (DBContext.class) {
                if (dataSource == null || dataSource.isClosed()) {
                    HikariConfig config = new HikariConfig();
                    config.setDriverClassName(DRIVER_CLASS);
                    config.setJdbcUrl(AppConfig.getJdbcUrl());
                    config.setUsername(AppConfig.getDbUsername());
                    config.setPassword(AppConfig.getDbPassword());
                    config.setPoolName("RomanticDiningStore-Pool");
                    config.setMaximumPoolSize(AppConfig.getPoolMaxSize());
                    config.setMinimumIdle(AppConfig.getPoolMinIdle());
                    config.setConnectionTimeout(AppConfig.getPoolConnectionTimeoutMs());
                    config.setIdleTimeout(AppConfig.getPoolIdleTimeoutMs());
                    config.setMaxLifetime(AppConfig.getPoolMaxLifetimeMs());
                    config.setConnectionTestQuery("SELECT 1");
                    config.setInitializationFailTimeout(-1);
                    dataSource = new HikariDataSource(config);
                }
            }
        }
        return dataSource;
    }

    public static Connection getConnection() throws SQLException {
        Connection joined = JOINED_TX.get();
        if (joined != null) {
            return nonClosingProxy(joined);
        }
        return openPhysicalConnection();
    }

    private static Connection openPhysicalConnection() throws SQLException {
        HikariDataSource ds;
        try {
            ds = getOrInitDataSource();
        } catch (Exception poolInitEx) {
            LOGGER.warn("HikariCP pool init failed ({}), falling back to DriverManager", poolInitEx.getMessage());
            return DriverManager.getConnection(AppConfig.getJdbcUrl(), AppConfig.getDbUsername(), AppConfig.getDbPassword());
        }
        return ds.getConnection();
    }

    /** Wrap connection so inner DAO try-with-resources / commit / rollback do not close or split a joined TX. */
    private static Connection nonClosingProxy(Connection target) {
        return (Connection) java.lang.reflect.Proxy.newProxyInstance(
                DBContext.class.getClassLoader(),
                new Class<?>[]{Connection.class},
                (proxy, method, args) -> switch (method.getName()) {
                    case "close", "commit", "rollback", "setAutoCommit" -> null;
                    case "equals" -> args != null && args.length == 1 && (proxy == args[0] || target.equals(args[0]));
                    case "hashCode" -> System.identityHashCode(proxy);
                    default -> {
                        try {
                            yield method.invoke(target, args);
                        } catch (java.lang.reflect.InvocationTargetException ite) {
                            throw ite.getCause();
                        }
                    }
                });
    }

    public static <T> T executeInTransaction(TransactionCallback<T> callback) throws SQLException {
        Connection joined = JOINED_TX.get();
        if (joined != null) {
            return callback.execute(joined);
        }
        Connection conn = null;
        boolean previousAutoCommit = true;
        try {
            conn = openPhysicalConnection();
            previousAutoCommit = conn.getAutoCommit();
            conn.setAutoCommit(false);
            T result = callback.execute(conn);
            conn.commit();
            return result;
        } catch (SQLException | RuntimeException ex) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException rollbackEx) {
                    ex.addSuppressed(rollbackEx);
                }
            }
            throw ex;
        } finally {
            if (conn != null) {
                try { conn.setAutoCommit(previousAutoCommit); } catch (SQLException ignored) {}
                closeQuietly(conn);
            }
        }
    }

    /** Run multi-service/DAO operations inside a single atomic commit/rollback boundary. */
    public static <T> T executeInJoinedTransaction(TransactionCallback<T> callback) throws SQLException {
        Connection existing = JOINED_TX.get();
        if (existing != null) {
            return callback.execute(existing);
        }
        Connection conn = null;
        boolean previousAutoCommit = true;
        try {
            conn = openPhysicalConnection();
            previousAutoCommit = conn.getAutoCommit();
            conn.setAutoCommit(false);
            JOINED_TX.set(conn);
            T result = callback.execute(conn);
            conn.commit();
            return result;
        } catch (SQLException | RuntimeException ex) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException rollbackEx) {
                    ex.addSuppressed(rollbackEx);
                }
            }
            throw ex;
        } finally {
            JOINED_TX.remove();
            if (conn != null) {
                try { conn.setAutoCommit(previousAutoCommit); } catch (SQLException ignored) {}
                closeQuietly(conn);
            }
        }
    }

    public static void executeInTransactionVoid(TransactionVoidCallback callback) throws SQLException {
        executeInTransaction(conn -> {
            callback.execute(conn);
            return null;
        });
    }

    public static boolean testConnection() {
        try (Connection conn = getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT 1");
             ResultSet rs = ps.executeQuery()) {
            return rs.next() && rs.getInt(1) == 1;
        } catch (SQLException e) {
            return false;
        }
    }

    public static int countDatabaseTables() throws SQLException {
        String sql = "SELECT COUNT(*) FROM sys.tables WHERE name <> 'sysdiagrams'";
        try (Connection conn = getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            return rs.next() ? rs.getInt(1) : 0;
        }
    }

    public static void closeQuietly(AutoCloseable... resources) {
        if (resources == null) return;
        for (AutoCloseable res : resources) {
            if (res != null) {
                try { res.close(); } catch (Exception ignored) {}
            }
        }
    }

    public static void shutdown() {
        synchronized (DBContext.class) {
            if (dataSource != null && !dataSource.isClosed()) {
                dataSource.close();
            }
        }
    }
}
