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

# Helper function to extract ID from JSON
extract_id() {
    echo "$1" | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null || \
    echo "$1" | grep -oE '"id"\s*:\s*[0-9]+' | head -1 | grep -oE '[0-9]+'
}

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
    "licenseNumber": "DL-SAME-'$(date +%s)'",
    "contactNumber": "+1234567890",
    "email": "driver1@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER1_ID=$(extract_id "$DRIVER1")
echo "Driver 1 ID: $DRIVER1_ID"
echo ""

echo "Creating vehicle under Regional Vendor ($REGIONAL_ID)..."
VEHICLE1=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-SAME-'$(date +%s)'",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "INACTIVE"
  }')

VEHICLE1_ID=$(extract_id "$VEHICLE1")
echo "Vehicle 1 ID: $VEHICLE1_ID"
echo ""

# Activate vehicle using override (since it's non-compliant)
echo "Activating vehicle (using override for testing)..."
ACTIVATE1=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/override/vehicle/$VEHICLE1_ID/activate?reason=Testing" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_ACTIVATE1=$(echo "$ACTIVATE1" | grep "HTTP:" | cut -d: -f2)
echo "Activation Status: $HTTP_ACTIVATE1"
echo ""

echo "Assigning driver to vehicle..."
ASSIGN1=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER1_ID/assign-vehicle?vehicleId=$VEHICLE1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE1=$(echo "$ASSIGN1" | grep "HTTP:" | cut -d: -f2)
BODY1=$(echo "$ASSIGN1" | grep -v "HTTP")

if [ "$HTTP_CODE1" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Driver assigned to vehicle from same vendor${NC}"
else
    echo -e "${RED}❌ FAILED: Assignment should work for same vendor${NC}"
    echo "   HTTP Status: $HTTP_CODE1"
    echo "   Response: $(echo "$BODY1" | head -c 200)"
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
    "licenseNumber": "DL-PARENT-'$(date +%s)'",
    "contactNumber": "+1234567891",
    "email": "driver2@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER2_ID=$(extract_id "$DRIVER2")
echo "Driver 2 ID: $DRIVER2_ID (Regional Vendor)"
echo ""

echo "Creating vehicle under City Vendor ($CITY_ID)..."
VEHICLE2=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$CITY_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-CHILD-'$(date +%s)'",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "INACTIVE"
  }')

VEHICLE2_ID=$(extract_id "$VEHICLE2")
echo "Vehicle 2 ID: $VEHICLE2_ID (City Vendor - child of Regional)"
echo ""

# Activate vehicle
echo "Activating vehicle..."
ACTIVATE2=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/override/vehicle/$VEHICLE2_ID/activate?reason=Testing" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_ACTIVATE2=$(echo "$ACTIVATE2" | grep "HTTP:" | cut -d: -f2)
echo "Activation Status: $HTTP_ACTIVATE2"
echo ""

echo "Assigning driver (Regional) to vehicle (City)..."
ASSIGN2=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER2_ID/assign-vehicle?vehicleId=$VEHICLE2_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE2=$(echo "$ASSIGN2" | grep "HTTP:" | cut -d: -f2)
BODY2=$(echo "$ASSIGN2" | grep -v "HTTP")

if [ "$HTTP_CODE2" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Driver from parent vendor can be assigned to vehicle from child vendor${NC}"
else
    echo -e "${RED}❌ FAILED: Assignment should work for parent-child relationship${NC}"
    echo "   HTTP Status: $HTTP_CODE2"
    echo "   Response: $(echo "$BODY2" | head -c 200)"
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
    "licenseNumber": "DL-CHILD-'$(date +%s)'",
    "contactNumber": "+1234567892",
    "email": "driver3@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER3_ID=$(extract_id "$DRIVER3")
echo "Driver 3 ID: $DRIVER3_ID (City Vendor)"
echo ""

echo "Creating vehicle under Regional Vendor ($REGIONAL_ID)..."
VEHICLE3=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-PARENT-'$(date +%s)'",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "INACTIVE"
  }')

VEHICLE3_ID=$(extract_id "$VEHICLE3")
echo "Vehicle 3 ID: $VEHICLE3_ID (Regional Vendor - parent of City)"
echo ""

# Activate vehicle
echo "Activating vehicle..."
ACTIVATE3=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/override/vehicle/$VEHICLE3_ID/activate?reason=Testing" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_ACTIVATE3=$(echo "$ACTIVATE3" | grep "HTTP:" | cut -d: -f2)
echo "Activation Status: $HTTP_ACTIVATE3"
echo ""

echo "Assigning driver (City) to vehicle (Regional)..."
ASSIGN3=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/drivers/$DRIVER3_ID/assign-vehicle?vehicleId=$VEHICLE3_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE3=$(echo "$ASSIGN3" | grep "HTTP:" | cut -d: -f2)
BODY3=$(echo "$ASSIGN3" | grep -v "HTTP")

if [ "$HTTP_CODE3" == "200" ]; then
    echo -e "${GREEN}✅ PASSED: Driver from child vendor can be assigned to vehicle from parent vendor${NC}"
else
    echo -e "${RED}❌ FAILED: Assignment should work for child-parent relationship${NC}"
    echo "   HTTP Status: $HTTP_CODE3"
    echo "   Response: $(echo "$BODY3" | head -c 200)"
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
    "email": "regionalsouth'$(date +%s)'@vendor.com",
    "active": true
  }')

NEW_REGIONAL_ID=$(extract_id "$NEW_REGIONAL")
echo "New Regional Vendor ID: $NEW_REGIONAL_ID"
echo ""

echo "Creating driver under Regional Vendor North ($REGIONAL_ID)..."
DRIVER4=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=$REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Driver Different",
    "licenseNumber": "DL-DIFF-'$(date +%s)'",
    "contactNumber": "+1234567893",
    "email": "driver4@test.com",
    "status": "UNAVAILABLE"
  }')

DRIVER4_ID=$(extract_id "$DRIVER4")
echo "Driver 4 ID: $DRIVER4_ID (Regional Vendor North)"
echo ""

echo "Creating vehicle under Regional Vendor South ($NEW_REGIONAL_ID)..."
VEHICLE4=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=$NEW_REGIONAL_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "VEH-DIFF-'$(date +%s)'",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "INACTIVE"
  }')

VEHICLE4_ID=$(extract_id "$VEHICLE4")
echo "Vehicle 4 ID: $VEHICLE4_ID (Regional Vendor South - different subtree)"
echo ""

# Activate vehicle
echo "Activating vehicle..."
ACTIVATE4=$(curl -s -w "\nHTTP:%{http_code}" -X POST "http://localhost:8081/api/override/vehicle/$VEHICLE4_ID/activate?reason=Testing" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_ACTIVATE4=$(echo "$ACTIVATE4" | grep "HTTP:" | cut -d: -f2)
echo "Activation Status: $HTTP_ACTIVATE4"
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
echo ""
echo "════════════════════════════════════════════════════════════"

