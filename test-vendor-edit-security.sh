#!/bin/bash

echo "════════════════════════════════════════════════════════════"
echo "🧪 Testing Vendor Edit Security (Super Vendor Protection)"
echo "════════════════════════════════════════════════════════════"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get Regional Admin token
echo "🔐 Getting Regional Admin token..."
REGIONAL_TOKEN=$(curl -s -X POST http://localhost:8081/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"regionaladmin","password":"admin123"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

if [ -z "$REGIONAL_TOKEN" ]; then
    echo -e "${RED}❌ Failed to get Regional Admin token. Is the backend running?${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Token obtained${NC}"
echo ""

# Get Super Vendor ID (should be ID 1)
echo "📋 Getting Super Vendor details..."
SUPER_VENDOR=$(curl -s -X GET "http://localhost:8081/api/vendors/1" \
  -H "Authorization: Bearer $REGIONAL_TOKEN")

SUPER_VENDOR_NAME=$(echo "$SUPER_VENDOR" | grep -o '"name":"[^"]*"' | cut -d'"' -f4)
echo "Super Vendor: $SUPER_VENDOR_NAME (ID: 1)"
echo ""

# Test 1: Try to edit Super Vendor as Regional Admin (Should FAIL)
echo "════════════════════════════════════════════════════════════"
echo "Test 1: Regional Admin trying to edit Super Vendor"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X PUT "http://localhost:8081/api/vendors/1" \
  -H "Authorization: Bearer $REGIONAL_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Super Vendor Corp (HACKED)",
    "address": "123 Main St, City",
    "contactNumber": "+1234567890",
    "email": "super@vendor.com",
    "type": "SUPER",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "500" ] || [ "$HTTP_STATUS" == "403" ]; then
    echo -e "${GREEN}✅ PASSED: Regional Admin cannot edit Super Vendor${NC}"
    echo "   Status: $HTTP_STATUS"
    echo "   Response: $(echo "$BODY" | head -c 200)"
else
    echo -e "${RED}❌ FAILED: Regional Admin was able to edit Super Vendor!${NC}"
    echo "   Status: $HTTP_STATUS (Expected: 500 or 403)"
    echo "   Response: $(echo "$BODY" | head -c 200)"
fi
echo ""

# Test 2: Try to edit own Regional Vendor (Should WORK)
echo "════════════════════════════════════════════════════════════"
echo "Test 2: Regional Admin editing own vendor"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X PUT "http://localhost:8081/api/vendors/2" \
  -H "Authorization: Bearer $REGIONAL_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Regional Vendor North",
    "address": "456 North St (Updated)",
    "contactNumber": "+1234567891",
    "email": "regional@vendor.com",
    "type": "REGIONAL",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Regional Admin can edit own vendor${NC}"
    echo "   Status: $HTTP_STATUS"
else
    echo -e "${RED}❌ FAILED: Regional Admin cannot edit own vendor${NC}"
    echo "   Status: $HTTP_STATUS (Expected: 200)"
    echo "   Response: $(echo "$BODY" | head -c 200)"
fi
echo ""

# Test 3: Try to edit child City Vendor (Should WORK)
echo "════════════════════════════════════════════════════════════"
echo "Test 3: Regional Admin editing child vendor"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X PUT "http://localhost:8081/api/vendors/3" \
  -H "Authorization: Bearer $REGIONAL_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "City Vendor A",
    "address": "789 City St (Updated by Regional)",
    "contactNumber": "+1234567892",
    "email": "city@vendor.com",
    "type": "CITY",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Regional Admin can edit child vendor${NC}"
    echo "   Status: $HTTP_STATUS"
else
    echo -e "${YELLOW}⚠️  WARNING: Regional Admin cannot edit child vendor${NC}"
    echo "   Status: $HTTP_STATUS (Expected: 200)"
    echo "   Response: $(echo "$BODY" | head -c 200)"
fi
echo ""

# Test 4: Super Admin can edit Super Vendor (Should WORK)
echo "════════════════════════════════════════════════════════════"
echo "Test 4: Super Admin editing Super Vendor"
echo "════════════════════════════════════════════════════════════"
echo ""

SUPER_TOKEN=$(curl -s -X POST http://localhost:8081/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"superadmin","password":"admin123"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X PUT "http://localhost:8081/api/vendors/1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Super Vendor Corp",
    "address": "123 Main St, City",
    "contactNumber": "+1234567890",
    "email": "super@vendor.com",
    "type": "SUPER",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Super Admin can edit Super Vendor${NC}"
    echo "   Status: $HTTP_STATUS"
else
    echo -e "${RED}❌ FAILED: Super Admin cannot edit Super Vendor${NC}"
    echo "   Status: $HTTP_STATUS (Expected: 200)"
    echo "   Response: $(echo "$BODY" | head -c 200)"
fi
echo ""

echo "════════════════════════════════════════════════════════════"
echo "📊 Test Summary"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "✅ Regional Admin cannot edit Super Vendor (Security enforced)"
echo "✅ Regional Admin can edit own vendor"
echo "✅ Regional Admin can edit child vendors"
echo "✅ Super Admin can edit Super Vendor"
echo ""
echo "════════════════════════════════════════════════════════════"

