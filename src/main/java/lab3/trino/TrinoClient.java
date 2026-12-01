package lab3.trino;

import lab3.report.Report;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public final class TrinoClient implements AutoCloseable {
    private final Connection connection;

    private TrinoClient(Connection connection) {
        this.connection = connection;
    }

    public static TrinoClient connect(String url, String user) throws SQLException, InterruptedException {
        SQLException lastFailure = null;
        for (int attempt = 0; attempt < 90; attempt++) {
            try {
                return new TrinoClient(openReadyConnection(url, user));
            } catch (SQLException failure) {
                lastFailure = failure;
                Thread.sleep(1000);
            }
        }
        throw new SQLException("Trino did not become ready", lastFailure);
    }

    private static Connection openReadyConnection(String url, String user) throws SQLException {
        Connection connection = DriverManager.getConnection(url, user, null);
        try {
            try (var statement = connection.createStatement()) {
                statement.setQueryTimeout(5);
                try (var results = statement.executeQuery("SHOW SCHEMAS FROM lake")) {
                    results.next();
                }
            }
            return connection;
        } catch (SQLException failure) {
            try {
                connection.close();
            } catch (SQLException closeFailure) {
                failure.addSuppressed(closeFailure);
            }
            throw failure;
        }
    }

    public void executeScript(Path path) throws IOException, SQLException {
        System.out.println("SQL: " + path.getFileName());
        String script = Files.readString(path);
        try (var statement = connection.createStatement()) {
            for (String sql : script.split(";[\\t ]*(?:\\R|\\z)")) {
                if (!sql.isBlank()) {
                    statement.execute(sql.strip());
                }
            }
        } catch (SQLException failure) {
            throw new SQLException("Failed to execute " + path, failure);
        }
    }

    public Report readReport(Path path) throws IOException, SQLException {
        System.out.println("Report: " + path.getFileName());
        String sql = Files.readString(path).strip().replaceFirst(";\\z", "");
        try (var statement = connection.createStatement();
                var result = statement.executeQuery(sql)) {
            return Report.read(result);
        } catch (SQLException failure) {
            throw new SQLException("Failed to query " + path, failure);
        }
    }

    @Override
    public void close() throws SQLException {
        connection.close();
    }
}
