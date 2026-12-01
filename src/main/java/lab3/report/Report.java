package lab3.report;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

public record Report(List<String> columns, List<Row> rows) {
    public static Report read(ResultSet result) throws SQLException {
        var metadata = result.getMetaData();
        int width = metadata.getColumnCount();
        List<String> columnNames = new ArrayList<>(width);
        int[] columnTypes = new int[width];
        for (int index = 0; index < width; index++) {
            columnNames.add(metadata.getColumnLabel(index + 1));
            columnTypes[index] = metadata.getColumnType(index + 1);
        }
        List<String> columns = List.copyOf(columnNames);
        List<Row> rows = new ArrayList<>();
        while (result.next()) {
            Object[] values = new Object[width];
            for (int index = 0; index < width; index++) {
                if (columnTypes[index] == Types.DATE) {
                    var date = result.getDate(index + 1);
                    values[index] = date == null ? null : date.toLocalDate();
                } else {
                    values[index] = result.getObject(index + 1);
                }
            }
            rows.add(new Row(columns, values));
        }
        return new Report(columns, List.copyOf(rows));
    }

    public static final class Row {
        private final List<String> columns;
        private final Object[] values;

        private Row(List<String> columns, Object[] values) {
            this.columns = columns;
            this.values = values;
        }

        public Object value(int index) {
            return values[index];
        }

        Object get(String column) {
            int index = columns.indexOf(column);
            if (index < 0) throw new IllegalArgumentException("Unknown column: " + column);
            return value(index);
        }

        LocalDate date(String column) {
            return (LocalDate) get(column);
        }

        long count(String column) {
            return ((Number) get(column)).longValue();
        }

        double number(String column) {
            return ((Number) get(column)).doubleValue();
        }
    }
}
