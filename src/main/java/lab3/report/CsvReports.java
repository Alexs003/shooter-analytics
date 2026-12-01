package lab3.report;

import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Map;

public final class CsvReports {
    private CsvReports() {}

    public static void write(Path directory, Map<String, Report> reports) throws IOException {
        Files.createDirectories(directory);
        for (var entry : reports.entrySet()) {
            var report = entry.getValue();
            try (var writer = Files.newBufferedWriter(directory.resolve(entry.getKey() + ".csv"))) {
                int width = report.columns().size();
                for (int index = 0; index < width; index++) {
                    writeField(writer, index, report.columns().get(index));
                }
                writer.write('\n');
                for (var row : report.rows()) {
                    for (int index = 0; index < width; index++) {
                        writeField(writer, index, row.value(index));
                    }
                    writer.write('\n');
                }
            }
        }
    }

    private static void writeField(BufferedWriter writer, int index, Object value) throws IOException {
        if (index > 0) writer.write(',');
        writer.write('"');
        if (value != null) writer.write(value.toString().replace("\"", "\"\""));
        writer.write('"');
    }
}
