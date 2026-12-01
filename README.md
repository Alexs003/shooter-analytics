# Аналитика онлайн-шутера

Проект продуктовой аналитики на синтетических данных. Trino рассчитывает метрики по таблицам Apache Iceberg, Java-загрузчик проверяет результаты и публикует их в PostgreSQL, а Grafana показывает отчёты.


![Обзор метрик онлайн-шутера в Grafana](docs/grafana-overview.png)

## Стек

| Компонент | Технологии |
| --- | --- |
| Загрузчик | Java 25, Maven, JDBC |
| Хранение и расчёты | Apache Iceberg, Parquet, Iceberg REST Catalog, SeaweedFS (S3), Trino 484 |
| Отчётность | PostgreSQL 16, Grafana 13 |
| Окружение | Docker Compose |

## Возможности

- Генерация регистраций, сессий, событий, матчей и платежей с 1 января 2025 года по дату запуска.
- Сборка дневной витрины по игрокам с исключением ботов и тестовых аккаунтов.
- Пять дашбордов Grafana с фильтром периода: обзор, аудитория, удержание, вовлечённость и монетизация.
- Расчёт DAU, WAU, MAU, stickiness, Classic и Rolling Retention, churn, ARPDAU, ARPPU и когортного LTV.
- Проверка метрик и экспорт результатов в [CSV](results).

## Пакетная структура

| Пакет | Назначение |
| --- | --- |
| [`lab3`](src/main/java/lab3/Main.java) | Читает настройки подключения и запускает загрузчик. |
| [`lab3.pipeline`](src/main/java/lab3/pipeline) | Управляет порядком генерации, расчётов, проверок и публикации. |
| [`lab3.trino`](src/main/java/lab3/trino) | Выполняет SQL и читает результаты через JDBC. |
| [`lab3.report`](src/main/java/lab3/report) | Хранит типизированные результаты, проверяет метрики и выгружает CSV. |
| [`lab3.postgres`](src/main/java/lab3/postgres) | Пакетно записывает отчёты в PostgreSQL через JDBC в одной транзакции. |

## Запуск

В каталоге с [`docker-compose.yml`](docker-compose.yml) при запущенном Docker:

```sh
docker compose up -d
docker compose run --rm --build loader
```

[Открыть Grafana](http://localhost:13003/d/shooter-overview). Для просмотра вход в аккаунт не нужен. Повторный запуск загрузчика обновляет данные по текущую дату.

[Подробный разбор архитектуры и формул](README-explained.md)
