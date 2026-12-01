package lab3.postgres;

import lab3.report.Report;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Collections;
import java.util.List;
import java.util.Map;

public final class PostgresPublisher {
    private final String url;
    private final String user;
    private final String password;

    public PostgresPublisher(String url, String user, String password) {
        this.url = url;
        this.user = user;
        this.password = password;
    }

    public Publication begin() throws SQLException {
        Connection connection = DriverManager.getConnection(url, user, password);
        try {
            connection.setAutoCommit(false);
            try (var statement = connection.createStatement()) {
                statement.execute("SELECT pg_advisory_xact_lock(3)");
            }
            return new Publication(connection);
        } catch (SQLException failure) {
            try {
                connection.close();
            } catch (SQLException closeFailure) {
                failure.addSuppressed(closeFailure);
            }
            throw failure;
        }
    }

    public static final class Publication implements AutoCloseable {
        private final Connection connection;
        private boolean committed;

        private Publication(Connection connection) {
            this.connection = connection;
        }

        public void commit(Map<String, Report> reports) throws SQLException {
            for (String name : List.of("audience", "daily", "retention", "cohort_monetization",
                    "playtime_histogram")) {
                replace(name, reports.get(name));
            }
            connection.commit();
            committed = true;
        }

        private void replace(String name, Report report) throws SQLException {
            String table = "reporting." + name;
            try (var statement = connection.createStatement()) {
                statement.executeUpdate("DELETE FROM " + table);
            }
            int width = report.columns().size();
            String columns = String.join(", ", report.columns());
            String parameters = String.join(", ", Collections.nCopies(width, "?"));
            try (var insert = connection.prepareStatement(
                    "INSERT INTO " + table + " (" + columns + ") VALUES (" + parameters + ")")) {
                for (var row : report.rows()) {
                    for (int index = 0; index < width; index++) {
                        insert.setObject(index + 1, row.value(index));
                    }
                    insert.addBatch();
                }
                insert.executeBatch();
            }
        }

        @Override
        public void close() throws SQLException {
            try (connection) {
                if (!committed) connection.rollback();
            }
        }
    }
}
