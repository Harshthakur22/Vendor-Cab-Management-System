#!/bin/bash

echo "════════════════════════════════════════════════════════════"
echo "🧪 COMPREHENSIVE RBAC TESTING SCRIPT"
echo "════════════════════════════════════════════════════════════"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get tokens
echo "🔐 Getting authentication tokens..."
REGIONAL_TOKEN=$(curl -s -X POST http://localhost:8081/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"regionaladmin","password":"admin123"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

CITY_TOKEN=$(curl -s -X POST http://localhost:8081/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"cityoperator","password":"admin123"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

if [ -z "$REGIONAL_TOKEN" ] || [ -z "$CITY_TOKEN" ]; then
    echo -e "${RED}❌ Failed to get tokens. Is the backend running?${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Tokens obtained${NC}"
echo ""

# Test function
test_endpoint() {
    local name=$1
    local method=$2
    local url=$3
    local token=$4
    local expected_status=$5
    local data=$6
    
    if [ -n "$data" ]; then
        response=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X "$method" "$url" \
            -H "Authorization: Bearer $token" \
            -H "Content-Type: application/json" \
            -d "$data")
    else
        response=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X "$method" "$url" \
            -H "Authorization: Bearer $token")
    fi
    
    http_status=$(echo "$response" | grep "HTTP_STATUS" | cut -d: -f2)
    body=$(echo "$response" | grep -v "HTTP_STATUS")
    
    if [ "$http_status" == "$expected_status" ]; then
        echo -e "${GREEN}✅ $name: Status $http_status (Expected: $expected_status)${NC}"
        return 0
    else
        echo -e "${RED}❌ $name: Status $http_status (Expected: $expected_status)${NC}"
        echo "   Response: $(echo "$body" | head -c 150)"
        return 1
    fi
}

# Test results
PASSED=0
FAILED=0

echo "════════════════════════════════════════════════════════════"
echo "REGIONAL ADMIN (ROLE_VENDOR_ADMIN) TESTS"
echo "════════════════════════════════════════════════════════════"
echo ""

# Regional Admin - Should Work
echo "Testing ALLOWED actions (should return 200/201):"
if test_endpoint "Dashboard Summary" "GET" "http://localhost:8081/api/dashboard/summary?vendorId=2" "$REGIONAL_TOKEN" "200"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "View Reports" "GET" "http://localhost:8081/api/reports/fleet-performance?vendorId=2" "$REGIONAL_TOKEN" "200"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "View Audit Logs" "GET" "http://localhost:8081/api/audit-logs" "$REGIONAL_TOKEN" "200"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "View Vendors" "GET" "http://localhost:8081/api/vendors" "$REGIONAL_TOKEN" "200"; then ((PASSED++)); else ((FAILED++)); fi

echo ""
echo "Testing RESTRICTED actions (should return 403):"
if test_endpoint "Create Delegation" "POST" "http://localhost:8081/api/delegations?superVendorId=1&delegatedVendorId=2" "$REGIONAL_TOKEN" "403" '["CAN_MANAGE_DRIVERS"]'; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "Override Action" "POST" "http://localhost:8081/api/override/vehicle/1/activate?reason=test" "$REGIONAL_TOKEN" "403"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "View Full Hierarchy" "GET" "http://localhost:8081/api/vendors/1/hierarchy" "$REGIONAL_TOKEN" "403"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "Disable Vendor" "DELETE" "http://localhost:8081/api/vendors/2" "$REGIONAL_TOKEN" "403"; then ((PASSED++)); else ((FAILED++)); fi

echo ""
echo "════════════════════════════════════════════════════════════"
echo "CITY OPERATOR (ROLE_VENDOR_OPERATOR) TESTS"
echo "════════════════════════════════════════════════════════════"
echo ""

# City Operator - Should Work
echo "Testing ALLOWED actions (should return 200/201):"
if test_endpoint "View Reports" "GET" "http://localhost:8081/api/reports/fleet-performance?vendorId=3" "$CITY_TOKEN" "200"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "View Vendors" "GET" "http://localhost:8081/api/vendors" "$CITY_TOKEN" "200"; then ((PASSED++)); else ((FAILED++)); fi

echo ""
echo "Testing RESTRICTED actions (should return 403):"
if test_endpoint "Dashboard Summary" "GET" "http://localhost:8081/api/dashboard/summary?vendorId=3" "$CITY_TOKEN" "403"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "View Audit Logs" "GET" "http://localhost:8081/api/audit-logs" "$CITY_TOKEN" "403"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "Approve Document" "PATCH" "http://localhost:8081/api/documents/1/status?status=APPROVED" "$CITY_TOKEN" "403"; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "Create Delegation" "POST" "http://localhost:8081/api/delegations?superVendorId=1&delegatedVendorId=3" "$CITY_TOKEN" "403" '["CAN_MANAGE_DRIVERS"]'; then ((PASSED++)); else ((FAILED++)); fi
if test_endpoint "Override Action" "POST" "http://localhost:8081/api/override/vehicle/1/activate?reason=test" "$CITY_TOKEN" "403"; then ((PASSED++)); else ((FAILED++)); fi

echo ""
echo "════════════════════════════════════════════════════════════"
echo "📊 TEST RESULTS SUMMARY"
echo "════════════════════════════════════════════════════════════"
echo ""
echo -e "${GREEN}✅ Passed: $PASSED${NC}"
echo -e "${RED}❌ Failed: $FAILED${NC}"
echo ""
total=$((PASSED + FAILED))
if [ $total -gt 0 ]; then
    percentage=$((PASSED * 100 / total))
    echo "Success Rate: $percentage%"
fi
echo ""
echo "════════════════════════════════════════════════════════════"

