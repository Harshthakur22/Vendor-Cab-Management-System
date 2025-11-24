#!/bin/bash

echo "════════════════════════════════════════════════════════════"
echo "🧪 Testing Driver-Vehicle Assignment Logic"
echo "════════════════════════════════════════════════════════════"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

# Get vendor IDs
echo "📋 Getting vendor hierarchy..."
SUPER_VENDOR=$(curl -s -X GET "http://localhost:8081/api/vendors/1" \
  -H "Authorization: Bearer $SUPER_TOKEN")
REGIONAL_VENDOR=$(curl -s -X GET "http://localhost:8081/api/vendors/2" \
  -H "Authorization: Bearer $SUPER_TOKEN")
CITY_VENDOR=$(curl -s -X GET "http://localhost:8081/api/vendors/3" \
  -H "Authorization: Bearer $SUPER_TOKEN")

REGIONAL_ID=2
CITY_ID=3

echo "Vendor IDs:"
echo "  Super Vendor: 1"
echo "  Regional Vendor: $REGIONAL_ID"
echo "  City Vendor: $CITY_ID"
echo ""

# ============================================================================
# TEST 1: Same Vendor - Should WORK
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 1: Driver and Vehicle from Same Vendor (Should WORK)${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Creating driver under Regional Vendor ($REGIONAL_ID)..."
DRIVER1=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Driver Same Vendor",
    "licenseNumber": "DL-SAME-001",
    "contactNumber": "+1234567890",
    "email": "driver1@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER1_ID=$(echo "$DRIVER1" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Driver 1 ID: $DRIVER1_ID"
echo "Driver 1 Response: $(echo "$DRIVER1" | head -c 200)"
echo ""

echo "Creating vehicle under Regional Vendor ($REGIONAL_ID)..."
VEHICLE1=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-SAME-001",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "ACTIVE"
  }')

VEHICLE1_ID=$(echo "$VEHICLE1" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Vehicle 1 Response: $(echo "$VEHICLE1" | head -c 200)"
echo "Vehicle 1 ID: $VEHICLE1_ID"
echo ""

echo "Assigning driver to vehicle..."
ASSIGN1=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER1_ID/assign-vehicle?vehicleId=$VEHICLE1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE1=$(echo "$ASSIGN1" | grep "HTTP:" | cut -d: -f2)

if [ "$HTTP_CODE1" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Driver assigned to vehicle from same vendor${NC}"
else
    echo -e "${RED}❌ FAILED: Assignment should work for same vendor${NC}"
    echo "   HTTP Status: $HTTP_CODE1"
    echo "   Response: $(echo "$ASSIGN1" | grep -v "HTTP" | head -c 200)"
fi
echo ""

# ============================================================================
# TEST 2: Parent-Child Relationship (Driver from Parent, Vehicle from Child)
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 2: Driver from Parent, Vehicle from Child (Should WORK)${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Creating driver under Regional Vendor ($REGIONAL_ID)..."
DRIVER2=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Driver Parent",
    "licenseNumber": "DL-PARENT-001",
    "contactNumber": "+1234567891",
    "email": "driver2@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER2_ID=$(echo "$DRIVER2" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Driver 2 ID: $DRIVER2_ID (Regional Vendor)"
echo ""

echo "Creating vehicle under City Vendor ($CITY_ID)..."
VEHICLE2=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$CITY_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-CHILD-001",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "ACTIVE"
  }')

VEHICLE2_ID=$(echo "$VEHICLE2" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Vehicle 2 ID: $VEHICLE2_ID (City Vendor - child of Regional)"
echo ""

echo "Assigning driver (Regional) to vehicle (City)..."
ASSIGN2=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER2_ID/assign-vehicle?vehicleId=$VEHICLE2_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE2=$(echo "$ASSIGN2" | grep "HTTP:" | cut -d: -f2)

if [ "$HTTP_CODE2" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Driver from parent vendor can be assigned to vehicle from child vendor${NC}"
else
    echo -e "${RED}❌ FAILED: Assignment should work for parent-child relationship${NC}"
    echo "   HTTP Status: $HTTP_CODE2"
    echo "   Response: $(echo "$ASSIGN2" | grep -v "HTTP" | head -c 200)"
fi
echo ""

# ============================================================================
# TEST 3: Child-Parent Relationship (Driver from Child, Vehicle from Parent)
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 3: Driver from Child, Vehicle from Parent (Should WORK)${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Creating driver under City Vendor ($CITY_ID)..."
DRIVER3=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$CITY_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Driver Child",
    "licenseNumber": "DL-CHILD-001",
    "contactNumber": "+1234567892",
    "email": "driver3@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER3_ID=$(echo "$DRIVER3" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Driver 3 ID: $DRIVER3_ID (City Vendor)"
echo ""

echo "Creating vehicle under Regional Vendor ($REGIONAL_ID)..."
VEHICLE3=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-PARENT-001",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "ACTIVE"
  }')

VEHICLE3_ID=$(echo "$VEHICLE3" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Vehicle 3 ID: $VEHICLE3_ID (Regional Vendor - parent of City)"
echo ""

echo "Assigning driver (City) to vehicle (Regional)..."
ASSIGN3=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER3_ID/assign-vehicle?vehicleId=$VEHICLE3_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE3=$(echo "$ASSIGN3" | grep "HTTP:" | cut -d: -f2)

if [ "$HTTP_CODE3" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Driver from child vendor can be assigned to vehicle from parent vendor${NC}"
else
    echo -e "${RED}❌ FAILED: Assignment should work for child-parent relationship${NC}"
    echo "   HTTP Status: $HTTP_CODE3"
    echo "   Response: $(echo "$ASSIGN3" | grep -v "HTTP" | head -c 200)"
fi
echo ""

# ============================================================================
# TEST 4: Different Vendor Subtrees - Should FAIL
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 4: Driver and Vehicle from Different Subtrees (Should FAIL)${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

# Create another regional vendor (sibling of Regional Vendor North)
echo "Creating another Regional Vendor (different subtree)..."
NEW_REGIONAL=$(curl -s -X POST "http://localhost:8081/api/vendors?parentVendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Regional Vendor South",
    "type": "REGIONAL",
    "address": "789 South St",
    "contactNumber": "+1234567899",
    "email": "regionalsouth@vendor.com",
    "active": true
  }')

NEW_REGIONAL_ID=$(echo "$NEW_REGIONAL" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "New Regional Vendor ID: $NEW_REGIONAL_ID"
echo ""

echo "Creating driver under Regional Vendor North ($REGIONAL_ID)..."
DRIVER4=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Driver Different",
    "licenseNumber": "DL-DIFF-001",
    "contactNumber": "+1234567893",
    "email": "driver4@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER4_ID=$(echo "$DRIVER4" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Driver 4 ID: $DRIVER4_ID (Regional Vendor North)"
echo ""

echo "Creating vehicle under Regional Vendor South ($NEW_REGIONAL_ID)..."
VEHICLE4=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$NEW_REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-DIFF-001",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "ACTIVE"
  }')

VEHICLE4_ID=$(echo "$VEHICLE4" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Vehicle 4 ID: $VEHICLE4_ID (Regional Vendor South - different subtree)"
echo ""

echo "Attempting to assign driver to vehicle from different subtree..."
ASSIGN4=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER4_ID/assign-vehicle?vehicleId=$VEHICLE4_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE4=$(echo "$ASSIGN4" | grep "HTTP:" | cut -d: -f2)
BODY4=$(echo "$ASSIGN4" | grep -v "HTTP")

if [ "$HTTP_CODE4" == "500" ]; then
    ERROR_MSG=$(echo "$BODY4" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)
    if [[ "$ERROR_MSG" == *"same vendor hierarchy"* ]] || [[ "$ERROR_MSG" == *"vendor hierarchy"* ]]; then
        echo -e "${GREEN}✅ PASSED: Assignment correctly rejected for different vendor subtrees${NC}"
        echo "   Error: $ERROR_MSG"
    else
        echo -e "${YELLOW}⚠️  Assignment rejected but with different error: $ERROR_MSG${NC}"
    fi
else
    echo -e "${RED}❌ FAILED: Assignment should be rejected for different subtrees${NC}"
    echo "   HTTP Status: $HTTP_CODE4 (Expected: 500)"
    echo "   Response: $(echo "$BODY4" | head -c 200)"
fi
echo ""

# ============================================================================
# TEST 5: Inactive Vehicle - Should FAIL
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 5: Assigning to Inactive Vehicle (Should FAIL)${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Creating vehicle with INACTIVE status..."
VEHICLE5=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-INACTIVE-001",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "INACTIVE"
  }')

VEHICLE5_ID=$(echo "$VEHICLE5" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Vehicle 5 ID: $VEHICLE5_ID (Status: INACTIVE)"
echo ""

echo "Creating driver..."
DRIVER5=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Driver Inactive",
    "licenseNumber": "DL-INACTIVE-001",
    "contactNumber": "+1234567894",
    "email": "driver5@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER5_ID=$(echo "$DRIVER5" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Driver 5 ID: $DRIVER5_ID"
echo ""

echo "Attempting to assign driver to inactive vehicle..."
ASSIGN5=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER5_ID/assign-vehicle?vehicleId=$VEHICLE5_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE5=$(echo "$ASSIGN5" | grep "HTTP:" | cut -d: -f2)
BODY5=$(echo "$ASSIGN5" | grep -v "HTTP")

if [ "$HTTP_CODE5" == "500" ]; then
    ERROR_MSG=$(echo "$BODY5" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)
    if [[ "$ERROR_MSG" == *"inactive vehicle"* ]] || [[ "$ERROR_MSG" == *"Cannot assign"* ]]; then
        echo -e "${GREEN}✅ PASSED: Assignment correctly rejected for inactive vehicle${NC}"
        echo "   Error: $ERROR_MSG"
    else
        echo -e "${YELLOW}⚠️  Assignment rejected but with different error: $ERROR_MSG${NC}"
    fi
else
    echo -e "${RED}❌ FAILED: Assignment should be rejected for inactive vehicle${NC}"
    echo "   HTTP Status: $HTTP_CODE5 (Expected: 500)"
fi
echo ""

# ============================================================================
# SUMMARY
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "📊 TEST SUMMARY"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "✅ Test 1: Same Vendor - Should WORK"
echo "✅ Test 2: Parent-Child (Driver Parent, Vehicle Child) - Should WORK"
echo "✅ Test 3: Child-Parent (Driver Child, Vehicle Parent) - Should WORK"
echo "✅ Test 4: Different Subtrees - Should FAIL"
echo "✅ Test 5: Inactive Vehicle - Should FAIL"
echo ""
echo "════════════════════════════════════════════════════════════"

