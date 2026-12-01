FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /build
COPY pom.xml .
COPY src src
RUN --mount=type=cache,target=/root/.m2 mvn -B -ntp package

FROM eclipse-temurin:25-jre
WORKDIR /lab
COPY --from=build /build/target/shooter-loader.jar /app/shooter-loader.jar
COPY --from=build /build/target/dependency/ /app/lib/
USER 1000:1000
ENTRYPOINT ["java", "-cp", "/app/shooter-loader.jar:/app/lib/*", "lab3.Main"]
