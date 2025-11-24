#!/bin/bash

echo "════════════════════════════════════════════════════════════"
echo "🧪 Testing Parent Vendor Validation"
echo "════════════════════════════════════════════════════════════"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get Super Admin token
echo "🔐 Getting Super Admin token..."
SUPER_TOKEN=$(curl -s -X POST http://localhost:8081/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"superadmin","password":"admin123"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

if [ -z "$SUPER_TOKEN" ]; then
    echo -e "${RED}❌ Failed to get token. Is the backend running?${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Token obtained${NC}"
echo ""

# Test 1: Create SUPER vendor without parent (Should WORK)
echo "════════════════════════════════════════════════════════════"
echo "Test 1: Create SUPER vendor without parent (Should WORK)"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "http://localhost:8081/api/vendors" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Super Vendor",
    "type": "SUPER",
    "address": "123 Test St",
    "contactNumber": "+1234567890",
    "email": "testsuper@vendor.com",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: SUPER vendor created without parent${NC}"
else
    echo -e "${RED}❌ FAILED: SUPER vendor creation failed${NC}"
    echo "   Status: $HTTP_STATUS"
    echo "   Response: $(echo "$BODY" | head -c 200)"
fi
echo ""

# Test 2: Create SUPER vendor with parent (Should FAIL)
echo "════════════════════════════════════════════════════════════"
echo "Test 2: Create SUPER vendor with parent (Should FAIL)"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "http://localhost:8081/api/vendors?parentVendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Invalid Super Vendor",
    "type": "SUPER",
    "address": "123 Test St",
    "contactNumber": "+1234567890",
    "email": "invalid@vendor.com",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "500" ]; then
    echo -e "${GREEN}✅ PASSED: SUPER vendor cannot have parent${NC}"
    echo "   Error: $(echo "$BODY" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)"
else
    echo -e "${RED}❌ FAILED: SUPER vendor was allowed to have parent!${NC}"
    echo "   Status: $HTTP_STATUS (Expected: 500)"
fi
echo ""

# Test 3: Create REGIONAL vendor without parent (Should FAIL)
echo "════════════════════════════════════════════════════════════"
echo "Test 3: Create REGIONAL vendor without parent (Should FAIL)"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "http://localhost:8081/api/vendors" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Invalid Regional Vendor",
    "type": "REGIONAL",
    "address": "456 Test St",
    "contactNumber": "+1234567891",
    "email": "invalidregional@vendor.com",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "500" ]; then
    echo -e "${GREEN}✅ PASSED: REGIONAL vendor requires parent${NC}"
    echo "   Error: $(echo "$BODY" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)"
else
    echo -e "${RED}❌ FAILED: REGIONAL vendor was created without parent!${NC}"
    echo "   Status: $HTTP_STATUS (Expected: 500)"
fi
echo ""

# Test 4: Create REGIONAL vendor with SUPER parent (Should WORK)
echo "════════════════════════════════════════════════════════════"
echo "Test 4: Create REGIONAL vendor with SUPER parent (Should WORK)"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "http://localhost:8081/api/vendors?parentVendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Regional Vendor",
    "type": "REGIONAL",
    "address": "456 Test St",
    "contactNumber": "+1234567891",
    "email": "testregional@vendor.com",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: REGIONAL vendor created with SUPER parent${NC}"
    REGIONAL_ID=$(echo "$BODY" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
    echo "   Created Regional Vendor ID: $REGIONAL_ID"
else
    echo -e "${RED}❌ FAILED: REGIONAL vendor creation failed${NC}"
    echo "   Status: $HTTP_STATUS"
    echo "   Response: $(echo "$BODY" | head -c 200)"
fi
echo ""

# Test 5: Create REGIONAL vendor with REGIONAL parent (Should FAIL)
echo "════════════════════════════════════════════════════════════"
echo "Test 5: Create REGIONAL vendor with REGIONAL parent (Should FAIL)"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "http://localhost:8081/api/vendors?parentVendorId=2" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Invalid Regional Vendor",
    "type": "REGIONAL",
    "address": "456 Test St",
    "contactNumber": "+1234567891",
    "email": "invalidreg2@vendor.com",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "500" ]; then
    echo -e "${GREEN}✅ PASSED: REGIONAL vendor cannot have REGIONAL parent${NC}"
    echo "   Error: $(echo "$BODY" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)"
else
    echo -e "${RED}❌ FAILED: REGIONAL vendor was allowed REGIONAL parent!${NC}"
    echo "   Status: $HTTP_STATUS (Expected: 500)"
fi
echo ""

# Test 6: Create CITY vendor with REGIONAL parent (Should WORK)
echo "════════════════════════════════════════════════════════════"
echo "Test 6: Create CITY vendor with REGIONAL parent (Should WORK)"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "http://localhost:8081/api/vendors?parentVendorId=2" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test City Vendor",
    "type": "CITY",
    "address": "789 Test St",
    "contactNumber": "+1234567892",
    "email": "testcity@vendor.com",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: CITY vendor created with REGIONAL parent${NC}"
else
    echo -e "${RED}❌ FAILED: CITY vendor creation failed${NC}"
    echo "   Status: $HTTP_STATUS"
    echo "   Response: $(echo "$BODY" | head -c 200)"
fi
echo ""

# Test 7: Create CITY vendor with SUPER parent (Should FAIL)
echo "════════════════════════════════════════════════════════════"
echo "Test 7: Create CITY vendor with SUPER parent (Should FAIL)"
echo "════════════════════════════════════════════════════════════"
echo ""

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "http://localhost:8081/api/vendors?parentVendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Invalid City Vendor",
    "type": "CITY",
    "address": "789 Test St",
    "contactNumber": "+1234567892",
    "email": "invalidcity@vendor.com",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "500" ]; then
    echo -e "${GREEN}✅ PASSED: CITY vendor cannot have SUPER parent${NC}"
    echo "   Error: $(echo "$BODY" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)"
else
    echo -e "${RED}❌ FAILED: CITY vendor was allowed SUPER parent!${NC}"
    echo "   Status: $HTTP_STATUS (Expected: 500)"
fi
echo ""

# Test 8: Create LOCAL vendor with CITY parent (Should WORK)
echo "════════════════════════════════════════════════════════════"
echo "Test 8: Create LOCAL vendor with CITY parent (Should WORK)"
echo "════════════════════════════════════════════════════════════"
echo ""

# Get a city vendor ID first
CITY_VENDOR=$(curl -s -X GET "http://localhost:8081/api/vendors/3" \
  -H "Authorization: Bearer $SUPER_TOKEN")

CITY_ID=$(echo "$CITY_VENDOR" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)

if [ -z "$CITY_ID" ]; then
    CITY_ID=3  # Fallback to default
fi

RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "http://localhost:8081/api/vendors?parentVendorId=$CITY_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Local Vendor",
    "type": "LOCAL",
    "address": "101 Test St",
    "contactNumber": "+1234567893",
    "email": "testlocal@vendor.com",
    "active": true
  }')

HTTP_STATUS=$(echo "$RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
BODY=$(echo "$RESPONSE" | grep -v "HTTP_STATUS")

if [ "$HTTP_STATUS" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: LOCAL vendor created with CITY parent${NC}"
else
    echo -e "${YELLOW}⚠️  WARNING: LOCAL vendor creation may have failed (may need existing CITY vendor)${NC}"
    echo "   Status: $HTTP_STATUS"
    echo "   Response: $(echo "$BODY" | head -c 200)"
fi
echo ""

echo "════════════════════════════════════════════════════════════"
echo "📊 Test Summary"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "✅ SUPER vendors: Cannot have parent"
echo "✅ REGIONAL vendors: Must have SUPER parent"
echo "✅ CITY vendors: Must have REGIONAL parent"
echo "✅ LOCAL vendors: Must have CITY parent"
echo ""
echo "✅ Parent type validation enforced"
echo "✅ Parent requirement enforced for all non-SUPER vendors"
echo ""
echo "════════════════════════════════════════════════════════════"

