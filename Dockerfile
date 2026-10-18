# Stage 1: Build the Maven application
FROM maven:3-eclipse-temurin-8 AS build
WORKDIR /app

# Copy pom.xml and download dependencies for caching
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Copy source code and build the WAR file
COPY src ./src
RUN mvn clean package -DskipTests -B

# Stage 2: Package the application into Apache Tomcat
FROM tomcat:9.0-jdk8-corretto

# Optional: Clean up default Tomcat webapps to prevent conflict
RUN rm -rf /usr/local/tomcat/webapps/*

# Copy the compiled war from the build stage to Tomcat's webapps directory
# Renaming to ROOT.war deploys it at the root context path (http://localhost:8080/)
COPY --from=build /app/target/HostelManagementSystem.war /usr/local/tomcat/webapps/ROOT.war

EXPOSE 8080

CMD ["catalina.sh", "run"]
