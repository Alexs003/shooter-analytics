package lab3.report;

import lab3.report.Report.Row;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

public final class ReportChecks {
    private ReportChecks() {}

    public static void verify(Map<String, Report> reports, LocalDate generationDay, LocalDate today) {
        List<Row> audience = reports.get("audience").rows();
        List<Row> daily = reports.get("daily").rows();
        LocalDate first = audience.getFirst().date("dt");
        LocalDate last = audience.getLast().date("dt");
        require(first.equals(LocalDate.of(2025, 1, 1)), "report starts on 2025-01-01");
        require(!last.isBefore(generationDay) && !last.isAfter(today),
                "report includes the day of generation");
        require(audience.size() == ChronoUnit.DAYS.between(first, last) + 1
                && daily.size() == audience.size(), "complete daily calendar");
        require(audience.get(1).date("dt").equals(first.plusDays(1)) && audience.get(1).count("dau") == 0,
                "calendar includes empty day");
        require(daily.get(1).get("arpdau") == null, "ARPDAU undefined on empty day");

        for (int i = 0; i < daily.size(); i++) {
            Row a = audience.get(i);
            Row d = daily.get(i);
            require(a.date("dt").equals(first.plusDays(i)), "consecutive calendar dates");
            long dau = a.count("dau");
            require(a.get("dt").equals(d.get("dt")) && dau == d.count("dau"), "daily DAU agrees");
            require(a.count("new_active") + a.count("returning_active") == dau, "active breakdown");
            require(dau <= a.count("wau") && a.count("wau") <= a.count("mau"), "DAU <= WAU <= MAU");
            require(d.count("payers") <= dau, "payers <= DAU");
            if (d.count("payers") > 0) {
                checkClose(d.number("arpdau"), d.number("paying_share") * d.number("arppu"), "ARPDAU");
            }
            if (d.count("sessions") > 0) {
                checkClose(d.number("playtime_per_dau_sec"),
                        d.number("sessions_per_dau") * d.number("avg_session_length_sec"), "playtime");
            }
        }
        for (Row row : reports.get("retention").rows()) {
            double classic = row.number("classic_retention");
            double rolling = row.number("rolling_retention");
            require(0 <= classic && classic <= rolling && rolling <= 1, "retention bounds");
            checkClose(rolling + row.number("rolling_churn"), 1, "rolling churn");
        }
        Row previous = null;
        for (Row row : reports.get("cohort_monetization").rows()) {
            double conversion = row.number("conversion");
            require(0 <= conversion && conversion <= 1, "conversion bounds");
            if (row.count("payers") > 0) {
                checkClose(row.number("ltv"), conversion * row.number("arppu"), "cohort LTV");
            }
            if (previous != null && previous.get("cohort_date").equals(row.get("cohort_date"))) {
                require(row.number("ltv") >= previous.number("ltv"), "cumulative LTV");
            }
            previous = row;
        }
        Map<LocalDate, Long> histogram = new HashMap<>();
        for (Row row : reports.get("playtime_histogram").rows()) {
            histogram.merge(row.date("dt"), row.count("players"), Long::sum);
        }
        for (Row row : daily) {
            require(Objects.equals(histogram.get(row.date("dt")), row.count("dau")), "histogram covers DAU");
        }
        for (Row row : reports.get("checks").rows()) {
            require(Boolean.TRUE.equals(row.get("passed")), (String) row.get("check_name"));
        }
    }

    private static void checkClose(double first, double second, String label) {
        require(Math.abs(first - second) <= 1e-9 * Math.max(Math.abs(first), Math.abs(second)), label);
    }

    private static void require(boolean condition, String check) {
        if (!condition) throw new IllegalStateException("Check failed: " + check);
    }
}
