#!/bin/bash

# Vendor Management System - Start All Components
# This script starts both backend and frontend

echo "════════════════════════════════════════════════════════════"
echo "   Vendor Management System - Starting All Components"
echo "════════════════════════════════════════════════════════════"
echo ""

# Check Java
if ! command -v java &> /dev/null; then
    echo "❌ Java not found. Please install Java 17+"
    exit 1
fi

# Check Python
if ! command -v python3 &> /dev/null; then
    echo "❌ Python3 not found. Please install Python 3"
    exit 1
fi

# Set Java path
export JAVA_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home" 2>/dev/null
export PATH="/opt/homebrew/opt/openjdk@17/bin:/opt/homebrew/bin:$PATH"

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

# Kill existing processes
echo "🔧 Cleaning up existing processes..."
pkill -f "vendor-management-system" 2>/dev/null
pkill -f "server.py" 2>/dev/null
sleep 2

# Check if JAR exists
if [ ! -f "target/vendor-management-system-1.0.0.jar" ]; then
    echo "📦 Building backend..."
    mvn clean package -DskipTests -q
    if [ $? -ne 0 ]; then
        echo "❌ Build failed!"
        exit 1
    fi
    echo "✅ Build successful"
    echo ""
fi

# Start Backend
echo "🚀 Starting Backend Server (Port 8080)..."
nohup java -jar target/vendor-management-system-1.0.0.jar > backend.log 2>&1 &
BACKEND_PID=$!
echo "   Backend PID: $BACKEND_PID"
echo "   Waiting for backend to initialize..."

# Wait for backend
for i in {1..30}; do
    if curl -s http://localhost:8080/api/actuator/health > /dev/null 2>&1; then
        echo "   ✅ Backend is UP!"
        break
    fi
    sleep 1
    echo -n "."
done
echo ""

# Start Frontend
echo "🌐 Starting Frontend Server (Port 3000)..."
cd frontend
nohup python3 server.py > ../frontend.log 2>&1 &
FRONTEND_PID=$!
cd ..
echo "   Frontend PID: $FRONTEND_PID"
sleep 3

# Verify everything
echo ""
echo "════════════════════════════════════════════════════════════"
echo "📊 System Status"
echo "════════════════════════════════════════════════════════════"
echo ""

# Check Backend
if curl -s http://localhost:8080/api/actuator/health > /dev/null 2>&1; then
    HEALTH=$(curl -s http://localhost:8080/api/actuator/health | python3 -c "import sys, json; print(json.load(sys.stdin)['status'])" 2>/dev/null)
    echo "✅ Backend:  RUNNING (Health: $HEALTH)"
else
    echo "❌ Backend:  NOT RUNNING"
fi

# Check Frontend
if curl -s http://localhost:3000 > /dev/null 2>&1; then
    echo "✅ Frontend: RUNNING"
else
    echo "⏳ Frontend: Starting..."
fi

echo ""
echo "════════════════════════════════════════════════════════════"
echo "🌐 Access Points"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "   📱 Frontend UI:     http://localhost:3000"
echo "   🔌 Backend API:     http://localhost:8080/api"
echo "   📚 Swagger UI:       http://localhost:8080/swagger-ui.html"
echo "   🗄️  H2 Console:       http://localhost:8080/h2-console"
echo "   🏥 Health Check:     http://localhost:8080/api/actuator/health"
echo ""
echo "════════════════════════════════════════════════════════════"
echo "🔐 Login Credentials"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "   Username: superadmin"
echo "   Password: admin123"
echo ""
echo "════════════════════════════════════════════════════════════"
echo ""
echo "💡 Opening browsers..."
open http://localhost:3000 2>/dev/null
sleep 1
open http://localhost:8080/swagger-ui.html 2>/dev/null
echo ""
echo "✅ All components started!"
echo ""
echo "📝 Logs:"
echo "   Backend:  backend.log"
echo "   Frontend: frontend.log"
echo ""
echo "🛑 To stop all components:"
echo "   ./stop-all.sh"
echo "   or"
echo "   pkill -f vendor-management-system"
echo "   pkill -f server.py"
echo ""

