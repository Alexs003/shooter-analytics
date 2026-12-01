package lab3;

import lab3.pipeline.LabLoader;
import lab3.postgres.PostgresPublisher;

import java.nio.file.Path;

public final class Main {
    public static void main(String[] args) throws Exception {
        var postgres = new PostgresPublisher(
                System.getenv("POSTGRES_JDBC_URL"),
                System.getenv("POSTGRES_USER"),
                System.getenv("PGPASSWORD"));
        var loader = new LabLoader(postgres, Path.of("sql"), Path.of("results"));
        loader.run(System.getenv("TRINO_JDBC_URL"), System.getenv("TRINO_USER"));
        System.out.println("Dashboards are ready at http://localhost:13003.");
    }
}
