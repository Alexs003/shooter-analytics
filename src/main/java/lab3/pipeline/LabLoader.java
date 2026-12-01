package lab3.pipeline;

import lab3.postgres.PostgresPublisher;
import lab3.report.CsvReports;
import lab3.report.Report;
import lab3.report.ReportChecks;
import lab3.trino.TrinoClient;

import java.nio.file.Path;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public final class LabLoader {
    private static final ZoneId REPORT_ZONE = ZoneId.of("Europe/Moscow");

    private final PostgresPublisher postgres;
    private final Path sql;
    private final Path results;

    public LabLoader(PostgresPublisher postgres, Path sql, Path results) {
        this.postgres = postgres;
        this.sql = sql;
        this.results = results;
    }

    public void run(String trinoUrl, String trinoUser) throws Exception {
        try (var trino = TrinoClient.connect(trinoUrl, trinoUser);
             var publication = postgres.begin()) {
            trino.executeScript(sql.resolve("01-schema.sql"));
            LocalDate generationDay = LocalDate.now(REPORT_ZONE);
            trino.executeScript(sql.resolve("02-generate.sql"));
            trino.executeScript(sql.resolve("03-aggregate.sql"));

            Map<String, Report> reports = new LinkedHashMap<>();
            for (String name : List.of("audience", "daily", "retention", "cohort_monetization",
                    "playtime_histogram", "checks")) {
                reports.put(name, trino.readReport(sql.resolve(name + ".sql")));
            }
            ReportChecks.verify(reports, generationDay, LocalDate.now(REPORT_ZONE));
            CsvReports.write(results, reports);
            publication.commit(reports);
        }
    }
}
