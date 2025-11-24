#!/bin/bash

# Script to add sample data to Vendor Management System
# Usage: ./add-sample-data.sh

echo "════════════════════════════════════════════════════════════"
echo "Adding Sample Data to Vendor Management System"
echo "════════════════════════════════════════════════════════════"
echo ""

# Check if backend is running
if ! curl -s http://localhost:8080/api/actuator/health > /dev/null; then
    echo "❌ Backend is not running. Please start it first."
    exit 1
fi

# Login and get token
echo "1. Logging in..."
TOKEN=$(curl -s -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"superadmin","password":"admin123"}' \
  | python3 -c "import sys, json; print(json.load(sys.stdin)['token'])" 2>/dev/null)

if [ -z "$TOKEN" ]; then
    echo "❌ Login failed. Please check credentials."
    exit 1
fi

echo "✅ Login successful"
echo ""

# Get vendor IDs
echo "2. Getting vendor information..."
VENDOR_1=$(curl -s http://localhost:8080/api/vendors/1 -H "Authorization: Bearer $TOKEN" | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null)
VENDOR_2=$(curl -s http://localhost:8080/api/vendors/2 -H "Authorization: Bearer $TOKEN" | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null)
VENDOR_3=$(curl -s http://localhost:8080/api/vendors/3 -H "Authorization: Bearer $TOKEN" | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null)

echo "   Super Vendor ID: $VENDOR_1"
echo "   Regional Vendor ID: $VENDOR_2"
echo "   City Vendor ID: $VENDOR_3"
echo ""

# Add Regional Vendor
echo "3. Adding Regional Vendor..."
REGIONAL_VENDOR=$(curl -s -X POST "http://localhost:8080/api/vendors?parentVendorId=$VENDOR_1" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Regional Vendor South",
    "type": "REGIONAL",
    "address": "789 South Avenue, Mumbai",
    "contactNumber": "+91234567890",
    "email": "regionalsouth@vendor.com"
  }' | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null)

echo "   ✅ Created Regional Vendor (ID: $REGIONAL_VENDOR)"
echo ""

# Add City Vendor
echo "4. Adding City Vendor..."
CITY_VENDOR=$(curl -s -X POST "http://localhost:8080/api/vendors?parentVendorId=$VENDOR_2" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "City Vendor B",
    "type": "CITY",
    "address": "456 North Street, Delhi",
    "contactNumber": "+91123456789",
    "email": "cityb@vendor.com"
  }' | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null)

echo "   ✅ Created City Vendor (ID: $CITY_VENDOR)"
echo ""

# Add Vehicles
echo "5. Adding Vehicles..."
VEHICLE_IDS=()
for i in {1..3}; do
  VEHICLE_ID=$(curl -s -X POST "http://localhost:8080/api/vehicles?vendorId=$VENDOR_3" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{
      \"registrationNumber\": \"MH0${i}AB${i}00${i}\",
      \"model\": \"Toyota Camry 202${i}\",
      \"seatingCapacity\": 4,
      \"fuelType\": \"PETROL\",
      \"status\": \"INACTIVE\"
    }" | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null)
  
  if [ ! -z "$VEHICLE_ID" ]; then
    VEHICLE_IDS+=($VEHICLE_ID)
    echo "   ✅ Created Vehicle $i (ID: $VEHICLE_ID)"
  fi
done
echo ""

# Add Drivers
echo "6. Adding Drivers..."
DRIVER_IDS=()
NAMES=("Rajesh Kumar" "Priya Sharma" "Amit Patel")
LICENSES=("DL123456789" "DL987654321" "DL456789123")
CONTACTS=("+919876543210" "+919876543211" "+919876543212")

for i in {0..2}; do
  DRIVER_ID=$(curl -s -X POST "http://localhost:8080/api/drivers?vendorId=$VENDOR_3" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{
      \"name\": \"${NAMES[$i]}\",
      \"licenseNumber\": \"${LICENSES[$i]}\",
      \"contactNumber\": \"${CONTACTS[$i]}\",
      \"email\": \"${NAMES[$i]// /\.}@example.com\",
      \"status\": \"UNAVAILABLE\"
    }" | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null)
  
  if [ ! -z "$DRIVER_ID" ]; then
    DRIVER_IDS+=($DRIVER_ID)
    echo "   ✅ Created Driver ${NAMES[$i]} (ID: $DRIVER_ID)"
  fi
done
echo ""

# Upload Documents
echo "7. Uploading Documents..."
if [ ${#VEHICLE_IDS[@]} -gt 0 ] && [ ${#DRIVER_IDS[@]} -gt 0 ]; then
  # Vehicle documents
  for vehicle_id in "${VEHICLE_IDS[@]}"; do
    # Registration
    curl -s -X POST "http://localhost:8080/api/documents?vehicleId=$vehicle_id" \
      -H "Authorization: Bearer $TOKEN" \
      -H "Content-Type: application/json" \
      -d "{
        \"type\": \"VEHICLE_REGISTRATION\",
        \"fileName\": \"rc_vehicle_${vehicle_id}.pdf\",
        \"filePath\": \"/uploads/rc_vehicle_${vehicle_id}.pdf\",
        \"expiryDate\": \"2034-12-31\",
        \"remarks\": \"Vehicle Registration\"
      }" > /dev/null
    
    # PUC
    curl -s -X POST "http://localhost:8080/api/documents?vehicleId=$vehicle_id" \
      -H "Authorization: Bearer $TOKEN" \
      -H "Content-Type: application/json" \
      -d "{
        \"type\": \"POLLUTION_CERTIFICATE\",
        \"fileName\": \"puc_vehicle_${vehicle_id}.pdf\",
        \"filePath\": \"/uploads/puc_vehicle_${vehicle_id}.pdf\",
        \"expiryDate\": \"2024-12-31\",
        \"remarks\": \"Pollution Certificate\"
      }" > /dev/null
    
    echo "   ✅ Added documents for Vehicle $vehicle_id"
  done
  
  # Driver licenses
  for driver_id in "${DRIVER_IDS[@]}"; do
    curl -s -X POST "http://localhost:8080/api/documents?driverId=$driver_id" \
      -H "Authorization: Bearer $TOKEN" \
      -H "Content-Type: application/json" \
      -d "{
        \"type\": \"DRIVING_LICENSE\",
        \"fileName\": \"dl_driver_${driver_id}.pdf\",
        \"filePath\": \"/uploads/dl_driver_${driver_id}.pdf\",
        \"expiryDate\": \"2029-12-31\",
        \"remarks\": \"Driving License\"
      }" > /dev/null
    
    echo "   ✅ Added license for Driver $driver_id"
  done
fi
echo ""

echo "════════════════════════════════════════════════════════════"
echo "✅ Sample Data Added Successfully!"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Summary:"
echo "  • Vendors: 2 new vendors added"
echo "  • Vehicles: ${#VEHICLE_IDS[@]} vehicles added"
echo "  • Drivers: ${#DRIVER_IDS[@]} drivers added"
echo "  • Documents: Multiple documents uploaded"
echo ""
echo "Next Steps:"
echo "  1. Approve documents via API or frontend"
echo "  2. Activate vehicles and drivers"
echo "  3. Assign drivers to vehicles"
echo "  4. View dashboard at http://localhost:3000"
echo ""

