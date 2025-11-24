#!/bin/bash

echo "════════════════════════════════════════════════════════════"
echo "🧪 Testing Compliance Status Update Fix"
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

# Step 1: Create a vehicle (will be non-compliant initially)
echo "════════════════════════════════════════════════════════════"
echo "Step 1: Create a vehicle (will be non-compliant)"
echo "════════════════════════════════════════════════════════════"
echo ""

VEHICLE_RESPONSE=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "TEST-COMP-001",
    "model": "Test Model",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "INACTIVE"
  }')

VEHICLE_ID=$(echo "$VEHICLE_RESPONSE" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
VEHICLE_COMPLIANT=$(echo "$VEHICLE_RESPONSE" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
VEHICLE_STATUS=$(echo "$VEHICLE_RESPONSE" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "Vehicle ID: $VEHICLE_ID"
echo "Compliant: $VEHICLE_COMPLIANT"
echo "Status: $VEHICLE_STATUS"
echo ""

if [ "$VEHICLE_COMPLIANT" == "false" ]; then
    echo -e "${GREEN}✅ Vehicle created as non-compliant (expected)${NC}"
else
    echo -e "${YELLOW}⚠️  Vehicle created as compliant (unexpected)${NC}"
fi
echo ""

# Step 2: Upload Vehicle Registration document
echo "════════════════════════════════════════════════════════════"
echo "Step 2: Upload Vehicle Registration document"
echo "════════════════════════════════════════════════════════════"
echo ""

DOC1_RESPONSE=$(curl -s -X POST "http://localhost:8081/api/documents?vehicleId=$VEHICLE_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "VEHICLE_REGISTRATION",
    "fileName": "registration.pdf",
    "expiryDate": "2026-12-31",
    "status": "PENDING"
  }')

DOC1_ID=$(echo "$DOC1_RESPONSE" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Document 1 ID: $DOC1_ID (Vehicle Registration)"
echo ""

# Step 3: Upload Pollution Certificate document
echo "════════════════════════════════════════════════════════════"
echo "Step 3: Upload Pollution Certificate document"
echo "════════════════════════════════════════════════════════════"
echo ""

DOC2_RESPONSE=$(curl -s -X POST "http://localhost:8081/api/documents?vehicleId=$VEHICLE_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "POLLUTION_CERTIFICATE",
    "fileName": "pollution.pdf",
    "expiryDate": "2026-12-31",
    "status": "PENDING"
  }')

DOC2_ID=$(echo "$DOC2_RESPONSE" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Document 2 ID: $DOC2_ID (Pollution Certificate)"
echo ""

# Step 4: Check vehicle status before approval (should be non-compliant)
echo "════════════════════════════════════════════════════════════"
echo "Step 4: Check vehicle status before approval"
echo "════════════════════════════════════════════════════════════"
echo ""

BEFORE_RESPONSE=$(curl -s -X GET "http://localhost:8081/api/vehicles/$VEHICLE_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")

BEFORE_COMPLIANT=$(echo "$BEFORE_RESPONSE" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
BEFORE_STATUS=$(echo "$BEFORE_RESPONSE" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "Before Approval:"
echo "  Compliant: $BEFORE_COMPLIANT"
echo "  Status: $BEFORE_STATUS"
echo ""

# Step 5: Approve Vehicle Registration document
echo "════════════════════════════════════════════════════════════"
echo "Step 5: Approve Vehicle Registration document"
echo "════════════════════════════════════════════════════════════"
echo ""

APPROVE1_RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X PATCH "http://localhost:8081/api/documents/$DOC1_ID/status?status=APPROVED" \
  -H "Authorization: Bearer $SUPER_TOKEN")

HTTP_STATUS1=$(echo "$APPROVE1_RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
echo "Approval Status: $HTTP_STATUS1"
echo ""

# Step 6: Check vehicle status after first approval (should still be non-compliant - missing pollution cert)
echo "════════════════════════════════════════════════════════════"
echo "Step 6: Check vehicle status after first approval"
echo "════════════════════════════════════════════════════════════"
echo ""

AFTER1_RESPONSE=$(curl -s -X GET "http://localhost:8081/api/vehicles/$VEHICLE_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")

AFTER1_COMPLIANT=$(echo "$AFTER1_RESPONSE" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
AFTER1_STATUS=$(echo "$AFTER1_RESPONSE" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "After First Approval:"
echo "  Compliant: $AFTER1_COMPLIANT"
echo "  Status: $AFTER1_STATUS"
echo ""

# Step 7: Approve Pollution Certificate document
echo "════════════════════════════════════════════════════════════"
echo "Step 7: Approve Pollution Certificate document"
echo "════════════════════════════════════════════════════════════"
echo ""

APPROVE2_RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X PATCH "http://localhost:8081/api/documents/$DOC2_ID/status?status=APPROVED" \
  -H "Authorization: Bearer $SUPER_TOKEN")

HTTP_STATUS2=$(echo "$APPROVE2_RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)
echo "Approval Status: $HTTP_STATUS2"
echo ""

# Step 8: Check vehicle status after second approval (should be compliant and INACTIVE)
echo "════════════════════════════════════════════════════════════"
echo "Step 8: Check vehicle status after second approval (FIX TEST)"
echo "════════════════════════════════════════════════════════════"
echo ""

AFTER2_RESPONSE=$(curl -s -X GET "http://localhost:8081/api/vehicles/$VEHICLE_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")

AFTER2_COMPLIANT=$(echo "$AFTER2_RESPONSE" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
AFTER2_STATUS=$(echo "$AFTER2_RESPONSE" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "After Second Approval (Both documents approved):"
echo "  Compliant: $AFTER2_COMPLIANT"
echo "  Status: $AFTER2_STATUS"
echo ""

# Test Results
echo "════════════════════════════════════════════════════════════"
echo "📊 Test Results"
echo "════════════════════════════════════════════════════════════"
echo ""

if [ "$AFTER2_COMPLIANT" == "true" ] && [ "$AFTER2_STATUS" == "INACTIVE" ]; then
    echo -e "${GREEN}✅ PASSED: Vehicle compliance status updated correctly!${NC}"
    echo "   - Vehicle is now compliant: $AFTER2_COMPLIANT"
    echo "   - Status changed from NON_COMPLIANT to: $AFTER2_STATUS"
elif [ "$AFTER2_COMPLIANT" == "true" ] && [ "$AFTER2_STATUS" == "NON_COMPLIANT" ]; then
    echo -e "${RED}❌ FAILED: Vehicle is compliant but status is still NON_COMPLIANT${NC}"
    echo "   - This is the bug we're fixing!"
    echo "   - Expected: Status should be INACTIVE when compliant"
elif [ "$AFTER2_COMPLIANT" == "false" ]; then
    echo -e "${YELLOW}⚠️  WARNING: Vehicle is still non-compliant${NC}"
    echo "   - Check if both documents were approved correctly"
else
    echo -e "${YELLOW}⚠️  UNEXPECTED: Compliant=$AFTER2_COMPLIANT, Status=$AFTER2_STATUS${NC}"
fi
echo ""
echo "════════════════════════════════════════════════════════════"

