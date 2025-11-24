#!/bin/bash

# Vendor Management System - Run Script

echo "=========================================="
echo "Vendor Management System"
echo "=========================================="
echo ""

# Check if Java is installed
if ! command -v java &> /dev/null; then
    echo "❌ Java is not installed!"
    echo "Please install Java 17 or higher:"
    echo "  macOS: brew install openjdk@17"
    echo "  Or download from: https://adoptium.net/"
    exit 1
fi

# Check Java version
JAVA_VERSION=$(java -version 2>&1 | awk -F '"' '/version/ {print $2}' | cut -d'.' -f1)
if [ "$JAVA_VERSION" -lt 17 ]; then
    echo "❌ Java version is too old! Need Java 17 or higher."
    echo "Current version: $(java -version 2>&1 | head -n 1)"
    exit 1
fi

echo "✅ Java found: $(java -version 2>&1 | head -n 1)"
echo ""

# Check if Maven is installed
if ! command -v mvn &> /dev/null; then
    echo "❌ Maven is not installed!"
    echo "Please install Maven:"
    echo "  macOS: brew install maven"
    echo "  Or download from: https://maven.apache.org/download.cgi"
    exit 1
fi

echo "✅ Maven found: $(mvn -version | head -n 1)"
echo ""

# Build the project
echo "Building project..."
mvn clean package -DskipTests

if [ $? -ne 0 ]; then
    echo "❌ Build failed!"
    exit 1
fi

echo ""
echo "✅ Build successful!"
echo ""

# Run the application
echo "Starting application..."
echo "Access points:"
echo "  - API: http://localhost:8080/api"
echo "  - Swagger: http://localhost:8080/swagger-ui.html"
echo "  - Health: http://localhost:8080/api/actuator/health"
echo ""
echo "Default login: superadmin / admin123"
echo ""
echo "Press Ctrl+C to stop the application"
echo ""

mvn spring-boot:run

