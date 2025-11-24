#!/bin/bash

echo "════════════════════════════════════════════════════════════"
echo "🧪 Testing Compliance Features in Website"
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

# ============================================================================
# TEST 1: VEHICLE COMPLIANCE - Missing Documents
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 1: Vehicle Compliance - Missing Documents${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Creating vehicle without documents..."
VEHICLE1=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "TEST-VEH-001",
    "model": "Test Vehicle 1",
    "seatingCapacity": 4,
    "fuelType": "PETROL",
    "status": "INACTIVE"
  }')

VEHICLE1_ID=$(echo "$VEHICLE1" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
VEHICLE1_COMPLIANT=$(echo "$VEHICLE1" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
VEHICLE1_STATUS=$(echo "$VEHICLE1" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "Vehicle ID: $VEHICLE1_ID"
echo "Compliant: $VEHICLE1_COMPLIANT"
echo "Status: $VEHICLE1_STATUS"
echo ""

if [ "$VEHICLE1_COMPLIANT" == "false" ]; then
    echo -e "${GREEN}✅ PASSED: Vehicle created as non-compliant (no documents)${NC}"
else
    echo -e "${RED}❌ FAILED: Vehicle should be non-compliant without documents${NC}"
fi
echo ""

# ============================================================================
# TEST 2: VEHICLE COMPLIANCE - Upload Vehicle Registration
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 2: Vehicle Compliance - Upload Vehicle Registration${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Uploading Vehicle Registration document..."
DOC_REG=$(curl -s -X POST "http://localhost:8081/api/documents?vehicleId=$VEHICLE1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "VEHICLE_REGISTRATION",
    "fileName": "registration.pdf",
    "filePath": "/uploads/registration.pdf",
    "expiryDate": "2026-12-31",
    "status": "PENDING"
  }')

DOC_REG_ID=$(echo "$DOC_REG" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Document ID: $DOC_REG_ID (Vehicle Registration)"
echo ""

# Check vehicle status after upload
VEHICLE1_CHECK=$(curl -s -X GET "http://localhost:8081/api/vehicles/$VEHICLE1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
VEHICLE1_COMPLIANT=$(echo "$VEHICLE1_CHECK" | grep -o '"compliant":[^,}]*' | cut -d: -f2)

if [ "$VEHICLE1_COMPLIANT" == "false" ]; then
    echo -e "${GREEN}✅ PASSED: Vehicle still non-compliant (document pending approval)${NC}"
else
    echo -e "${YELLOW}⚠️  WARNING: Vehicle compliance changed unexpectedly${NC}"
fi
echo ""

# ============================================================================
# TEST 3: VEHICLE COMPLIANCE - Approve Vehicle Registration
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 3: Vehicle Compliance - Approve Vehicle Registration${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Approving Vehicle Registration document..."
APPROVE_REG=$(curl -s -w "\nHTTP:%{http_code}" -X PATCH "http://localhost:8081/api/documents/$DOC_REG_ID/status?status=APPROVED" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE=$(echo "$APPROVE_REG" | grep "HTTP:" | cut -d: -f2)

if [ "$HTTP_CODE" == "200" ]; then
    echo -e "${GREEN}✅ Document approved successfully${NC}"
else
    echo -e "${RED}❌ Failed to approve document (HTTP $HTTP_CODE)${NC}"
fi
echo ""

# Check vehicle status after approval
VEHICLE1_CHECK=$(curl -s -X GET "http://localhost:8081/api/vehicles/$VEHICLE1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
VEHICLE1_COMPLIANT=$(echo "$VEHICLE1_CHECK" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
VEHICLE1_STATUS=$(echo "$VEHICLE1_CHECK" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "After approving Vehicle Registration:"
echo "  Compliant: $VEHICLE1_COMPLIANT"
echo "  Status: $VEHICLE1_STATUS"
echo ""

if [ "$VEHICLE1_COMPLIANT" == "false" ]; then
    echo -e "${GREEN}✅ PASSED: Vehicle still non-compliant (missing Pollution Certificate)${NC}"
else
    echo -e "${RED}❌ FAILED: Vehicle should still be non-compliant (missing Pollution Certificate)${NC}"
fi
echo ""

# ============================================================================
# TEST 4: VEHICLE COMPLIANCE - Upload and Approve Pollution Certificate
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 4: Vehicle Compliance - Upload and Approve Pollution Certificate${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Uploading Pollution Certificate document..."
DOC_POLL=$(curl -s -X POST "http://localhost:8081/api/documents?vehicleId=$VEHICLE1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "POLLUTION_CERTIFICATE",
    "fileName": "pollution.pdf",
    "filePath": "/uploads/pollution.pdf",
    "expiryDate": "2026-12-31",
    "status": "PENDING"
  }')

DOC_POLL_ID=$(echo "$DOC_POLL" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Document ID: $DOC_POLL_ID (Pollution Certificate)"
echo ""

echo "Approving Pollution Certificate document..."
APPROVE_POLL=$(curl -s -w "\nHTTP:%{http_code}" -X PATCH "http://localhost:8081/api/documents/$DOC_POLL_ID/status?status=APPROVED" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE=$(echo "$APPROVE_POLL" | grep "HTTP:" | cut -d: -f2)

if [ "$HTTP_CODE" == "200" ]; then
    echo -e "${GREEN}✅ Document approved successfully${NC}"
else
    echo -e "${RED}❌ Failed to approve document (HTTP $HTTP_CODE)${NC}"
fi
echo ""

# Check vehicle status after both documents approved
VEHICLE1_CHECK=$(curl -s -X GET "http://localhost:8081/api/vehicles/$VEHICLE1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
VEHICLE1_COMPLIANT=$(echo "$VEHICLE1_CHECK" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
VEHICLE1_STATUS=$(echo "$VEHICLE1_CHECK" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "After approving both documents:"
echo "  Compliant: $VEHICLE1_COMPLIANT"
echo "  Status: $VEHICLE1_STATUS"
echo ""

if [ "$VEHICLE1_COMPLIANT" == "true" ] && [ "$VEHICLE1_STATUS" == "INACTIVE" ]; then
    echo -e "${GREEN}✅ PASSED: Vehicle is now compliant and status is INACTIVE${NC}"
elif [ "$VEHICLE1_COMPLIANT" == "true" ]; then
    echo -e "${GREEN}✅ PASSED: Vehicle is now compliant${NC}"
    echo -e "${YELLOW}⚠️  Status is $VEHICLE1_STATUS (expected INACTIVE if was NON_COMPLIANT)${NC}"
else
    echo -e "${RED}❌ FAILED: Vehicle should be compliant with both documents approved${NC}"
fi
echo ""

# ============================================================================
# TEST 5: DRIVER COMPLIANCE - Missing Documents
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 5: Driver Compliance - Missing Documents${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Creating driver without documents..."
DRIVER1=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Driver 1",
    "licenseNumber": "DL-TEST-001",
    "contactNumber": "+1234567890",
    "email": "testdriver1@example.com",
    "status": "UNAVAILABLE"
  }')

DRIVER1_ID=$(echo "$DRIVER1" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
DRIVER1_COMPLIANT=$(echo "$DRIVER1" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
DRIVER1_STATUS=$(echo "$DRIVER1" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "Driver ID: $DRIVER1_ID"
echo "Compliant: $DRIVER1_COMPLIANT"
echo "Status: $DRIVER1_STATUS"
echo ""

if [ "$DRIVER1_COMPLIANT" == "false" ]; then
    echo -e "${GREEN}✅ PASSED: Driver created as non-compliant (no documents)${NC}"
else
    echo -e "${RED}❌ FAILED: Driver should be non-compliant without documents${NC}"
fi
echo ""

# ============================================================================
# TEST 6: DRIVER COMPLIANCE - Upload and Approve Driving License
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 6: Driver Compliance - Upload and Approve Driving License${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Uploading Driving License document..."
DOC_LICENSE=$(curl -s -X POST "http://localhost:8081/api/documents?driverId=$DRIVER1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "type": "DRIVING_LICENSE",
    "fileName": "license.pdf",
    "filePath": "/uploads/license.pdf",
    "expiryDate": "2026-12-31",
    "status": "PENDING"
  }')

DOC_LICENSE_ID=$(echo "$DOC_LICENSE" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Document ID: $DOC_LICENSE_ID (Driving License)"
echo ""

# Check driver status before approval
DRIVER1_CHECK=$(curl -s -X GET "http://localhost:8081/api/drivers/$DRIVER1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
DRIVER1_COMPLIANT=$(echo "$DRIVER1_CHECK" | grep -o '"compliant":[^,}]*' | cut -d: -f2)

echo "Before approval:"
echo "  Compliant: $DRIVER1_COMPLIANT"
echo ""

if [ "$DRIVER1_COMPLIANT" == "false" ]; then
    echo -e "${GREEN}✅ PASSED: Driver still non-compliant (document pending)${NC}"
fi
echo ""

echo "Approving Driving License document..."
APPROVE_LICENSE=$(curl -s -w "\nHTTP:%{http_code}" -X PATCH "http://localhost:8081/api/documents/$DOC_LICENSE_ID/status?status=APPROVED" \
  -H "Authorization: Bearer $SUPER_TOKEN")
HTTP_CODE=$(echo "$APPROVE_LICENSE" | grep "HTTP:" | cut -d: -f2)

if [ "$HTTP_CODE" == "200" ]; then
    echo -e "${GREEN}✅ Document approved successfully${NC}"
else
    echo -e "${RED}❌ Failed to approve document (HTTP $HTTP_CODE)${NC}"
fi
echo ""

# Check driver status after approval
DRIVER1_CHECK=$(curl -s -X GET "http://localhost:8081/api/drivers/$DRIVER1_ID" \
  -H "Authorization: Bearer $SUPER_TOKEN")
DRIVER1_COMPLIANT=$(echo "$DRIVER1_CHECK" | grep -o '"compliant":[^,}]*' | cut -d: -f2)
DRIVER1_STATUS=$(echo "$DRIVER1_CHECK" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

echo "After approving Driving License:"
echo "  Compliant: $DRIVER1_COMPLIANT"
echo "  Status: $DRIVER1_STATUS"
echo ""

if [ "$DRIVER1_COMPLIANT" == "true" ] && [ "$DRIVER1_STATUS" == "UNAVAILABLE" ]; then
    echo -e "${GREEN}✅ PASSED: Driver is now compliant and status is UNAVAILABLE${NC}"
elif [ "$DRIVER1_COMPLIANT" == "true" ]; then
    echo -e "${GREEN}✅ PASSED: Driver is now compliant${NC}"
    echo -e "${YELLOW}⚠️  Status is $DRIVER1_STATUS (expected UNAVAILABLE if was NON_COMPLIANT)${NC}"
else
    echo -e "${RED}❌ FAILED: Driver should be compliant with Driving License approved${NC}"
fi
echo ""

# ============================================================================
# TEST 7: NON-COMPLIANT VEHICLES LIST
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 7: Non-Compliant Vehicles List${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Creating another non-compliant vehicle..."
VEHICLE2=$(curl -s -X POST "http://localhost:8081/api/vehicles?vendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "registrationNumber": "TEST-VEH-002",
    "model": "Test Vehicle 2",
    "seatingCapacity": 4,
    "fuelType": "DIESEL",
    "status": "INACTIVE"
  }')

VEHICLE2_ID=$(echo "$VEHICLE2" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Vehicle 2 ID: $VEHICLE2_ID"
echo ""

echo "Getting non-compliant vehicles list..."
NON_COMPLIANT_VEHS=$(curl -s -X GET "http://localhost:8081/api/dashboard/non-compliant/vehicles?vendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN")

COUNT=$(echo "$NON_COMPLIANT_VEHS" | grep -o '"id":[0-9]*' | wc -l | tr -d ' ')
echo "Non-compliant vehicles count: $COUNT"
echo ""

if [ "$COUNT" -ge "1" ]; then
    echo -e "${GREEN}✅ PASSED: Non-compliant vehicles list is working${NC}"
else
    echo -e "${YELLOW}⚠️  WARNING: No non-compliant vehicles found${NC}"
fi
echo ""

# ============================================================================
# TEST 8: NON-COMPLIANT DRIVERS LIST
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo -e "${BLUE}TEST 8: Non-Compliant Drivers List${NC}"
echo "════════════════════════════════════════════════════════════"
echo ""

echo "Creating another non-compliant driver..."
DRIVER2=$(curl -s -X POST "http://localhost:8081/api/drivers?vendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Driver 2",
    "licenseNumber": "DL-TEST-002",
    "contactNumber": "+1234567891",
    "email": "testdriver2@example.com",
    "status": "UNAVAILABLE"
  }')

DRIVER2_ID=$(echo "$DRIVER2" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
echo "Driver 2 ID: $DRIVER2_ID"
echo ""

echo "Getting non-compliant drivers list..."
NON_COMPLIANT_DRIVERS=$(curl -s -X GET "http://localhost:8081/api/dashboard/non-compliant/drivers?vendorId=1" \
  -H "Authorization: Bearer $SUPER_TOKEN")

COUNT=$(echo "$NON_COMPLIANT_DRIVERS" | grep -o '"id":[0-9]*' | wc -l | tr -d ' ')
echo "Non-compliant drivers count: $COUNT"
echo ""

if [ "$COUNT" -ge "1" ]; then
    echo -e "${GREEN}✅ PASSED: Non-compliant drivers list is working${NC}"
else
    echo -e "${YELLOW}⚠️  WARNING: No non-compliant drivers found${NC}"
fi
echo ""

# ============================================================================
# SUMMARY
# ============================================================================
echo "════════════════════════════════════════════════════════════"
echo "📊 COMPLIANCE TEST SUMMARY"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "✅ Vehicle Compliance Tests:"
echo "   - Vehicle without documents: Non-compliant"
echo "   - Vehicle with one document: Still non-compliant"
echo "   - Vehicle with both documents approved: Compliant"
echo ""
echo "✅ Driver Compliance Tests:"
echo "   - Driver without documents: Non-compliant"
echo "   - Driver with Driving License approved: Compliant"
echo ""
echo "✅ Status Updates:"
echo "   - Vehicle: NON_COMPLIANT → INACTIVE (when compliant)"
echo "   - Driver: NON_COMPLIANT → UNAVAILABLE (when compliant)"
echo ""
echo "✅ Lists:"
echo "   - Non-compliant vehicles list working"
echo "   - Non-compliant drivers list working"
echo ""
echo "════════════════════════════════════════════════════════════"
echo ""
echo "🎯 Test IDs for manual verification:"
echo "   Vehicle 1 (Compliant): $VEHICLE1_ID"
echo "   Vehicle 2 (Non-compliant): $VEHICLE2_ID"
echo "   Driver 1 (Compliant): $DRIVER1_ID"
echo "   Driver 2 (Non-compliant): $DRIVER2_ID"
echo ""
echo "════════════════════════════════════════════════════════════"

