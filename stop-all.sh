#!/bin/bash

# Stop All Components

echo "🛑 Stopping Vendor Management System..."
echo ""

echo "Stopping Backend..."
pkill -f "vendor-management-system"
sleep 2

echo "Stopping Frontend..."
pkill -f "server.py"
sleep 1

echo ""
echo "✅ All components stopped!"
echo ""

# Check if anything is still running
if lsof -ti:8080 > /dev/null 2>&1; then
    echo "⚠️  Port 8080 still in use. Force killing..."
    lsof -ti:8080 | xargs kill -9 2>/dev/null
fi

if lsof -ti:3000 > /dev/null 2>&1; then
    echo "⚠️  Port 3000 still in use. Force killing..."
    lsof -ti:3000 | xargs kill -9 2>/dev/null
fi

echo "✅ All ports cleared!"

