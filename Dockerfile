# ── Stage 1: Build (handled by Jenkins, but kept lean here) ──
FROM openjdk:17-jdk-alpine

# Create a non-root user for security
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

WORKDIR /app

# Copy the JAR built by the Jenkins 'Build JAR' stage
COPY target/app.jar app.jar

# Switch to non-root user
USER appuser

# Expose the application port
EXPOSE 8080

# Health check — matches the /health endpoint in the Spring Boot app
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://localhost:8080/health || exit 1

# Run the application
CMD ["java", "-jar", "app.jar"]
