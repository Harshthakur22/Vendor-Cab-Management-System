#!/bin/bash

echo "════════════════════════════════════════════════════════════"
echo "🧪 Final Test: Driver-Vehicle Assignment Logic"
echo "════════════════════════════════════════════════════════════"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Get Super Admin token
SUPER_TOKEN=$(curl -s -X POST http://localhost:8081/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"superadmin","password":"admin123"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

if [ -z "$SUPER_TOKEN" ]; then
    echo -e "${RED}❌ Failed to get token${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Token obtained${NC}"
echo ""

# Helper to extract ID
extract_id() {
    echo "$1" | jq -r '.id' 2>/dev/null || \
    echo "$1" | grep -oE '"id"\s*:\s*[0-9]+' | head -1 | grep -oE '[0-9]+'
}

TIMESTAMP=$(date +%s)
REGIONAL_ID=2
CITY_ID=3

# Test 1: Same Vendor
echo -e "${BLUE}TEST 1: Same Vendor${NC}"
DRIVER1=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"D1\",\"licenseNumber\":\"DL1-$TIMESTAMP\",\"contactNumber\":\"+1\",\"email\":\"d1@t.com\",\"status\":\"UNAVAILABLE\"}")
DRIVER1_ID=$(extract_id "$DRIVER1")

VEHICLE1=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"registrationNumber\":\"V1-$TIMESTAMP\",\"model\":\"Test\",\"seatingCapacity\":4,\"fuelType\":\"PETROL\",\"status\":\"INACTIVE\"}")
VEHICLE1_ID=$(extract_id "$VEHICLE1")

curl -s -X POST "http://localhost:8081/api/override/vehicle/$VEHICLE1_ID/activate?reason=Test" \
  -H "Authorization: Bearer $SUPER_TOKEN" > /dev/null

ASSIGN1=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER1_ID/assign-vehicle?vehicleId=$VEHICLE1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP1=$(echo "$ASSIGN1" | grep "HTTP:" | cut -d: -f2)

if [ "$HTTP1" == "200" ]; then
    echo -e "${GREEN}✅ PASSED${NC}"
else
    echo -e "${RED}❌ FAILED${NC}"
fi
echo ""

# Test 2: Parent-Child
echo -e "${BLUE}TEST 2: Parent-Child (Driver: Regional, Vehicle: City)${NC}"
DRIVER2=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"D2\",\"licenseNumber\":\"DL2-$TIMESTAMP\",\"contactNumber\":\"+2\",\"email\":\"d2@t.com\",\"status\":\"UNAVAILABLE\"}")
DRIVER2_ID=$(extract_id "$DRIVER2")

VEHICLE2=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$CITY_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"registrationNumber\":\"V2-$TIMESTAMP\",\"model\":\"Test\",\"seatingCapacity\":4,\"fuelType\":\"PETROL\",\"status\":\"INACTIVE\"}")
VEHICLE2_ID=$(extract_id "$VEHICLE2")

curl -s -X POST "http://localhost:8081/api/override/vehicle/$VEHICLE2_ID/activate?reason=Test" \
  -H "Authorization: Bearer $SUPER_TOKEN" > /dev/null

ASSIGN2=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER2_ID/assign-vehicle?vehicleId=$VEHICLE2_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP2=$(echo "$ASSIGN2" | grep "HTTP:" | cut -d: -f2)

if [ "$HTTP2" == "200" ]; then
    echo -e "${GREEN}✅ PASSED${NC}"
else
    echo -e "${RED}❌ FAILED${NC}"
    echo "$ASSIGN2" | grep -v "HTTP" | head -c 200
fi
echo ""

# Test 3: Different Subtrees
echo -e "${BLUE}TEST 3: Different Subtrees (Should FAIL)${NC}"
NEW_REG=$(curl -s -X POST "http://localhost:8081/api/vendors?parentVendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"RegSouth\",\"type\":\"REGIONAL\",\"address\":\"S\",\"contactNumber\":\"+9\",\"email\":\"s$TIMESTAMP@t.com\",\"active\":true}")
NEW_REG_ID=$(extract_id "$NEW_REG")

DRIVER3=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"D3\",\"licenseNumber\":\"DL3-$TIMESTAMP\",\"contactNumber\":\"+3\",\"email\":\"d3@t.com\",\"status\":\"UNAVAILABLE\"}")
DRIVER3_ID=$(extract_id "$DRIVER3")

VEHICLE3=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$NEW_REG_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"registrationNumber\":\"V3-$TIMESTAMP\",\"model\":\"Test\",\"seatingCapacity\":4,\"fuelType\":\"PETROL\",\"status\":\"INACTIVE\"}")
VEHICLE3_ID=$(extract_id "$VEHICLE3")

curl -s -X POST "http://localhost:8081/api/override/vehicle/$VEHICLE3_ID/activate?reason=Test" \
  -H "Authorization: Bearer $SUPER_TOKEN" > /dev/null

ASSIGN3=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER3_ID/assign-vehicle?vehicleId=$VEHICLE3_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP3=$(echo "$ASSIGN3" | grep "HTTP:" | cut -d: -f2)
BODY3=$(echo "$ASSIGN3" | grep -v "HTTP")

if [ "$HTTP3" == "500" ]; then
    ERROR=$(echo "$BODY3" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)
    if [[ "$ERROR" == *"vendor hierarchy"* ]]; then
        echo -e "${GREEN}✅ PASSED: Correctly rejected${NC}"
    else
        echo -e "${YELLOW}⚠️  Different error: $ERROR${NC}"
    fi
else
    echo -e "${RED}❌ FAILED: Should reject${NC}"
fi
echo ""

echo "════════════════════════════════════════════════════════════"
echo "📊 Summary"
echo "════════════════════════════════════════════════════════════"

