-- Sample Database Data for Vendor Management System
-- This file contains sample data that can be used for testing

-- Note: This is for reference. The application uses H2 in-memory database
-- and data is seeded automatically via DataSeeder.java

-- Sample Vendors (Hierarchy)
-- Super Vendor (ID: 1) - Already seeded
-- Regional Vendor North (ID: 2) - Already seeded  
-- City Vendor A (ID: 3) - Already seeded

-- Additional Sample Vendors (if you want to add more)
INSERT INTO vendors (name, type, parent_vendor_id, active, address, contact_number, email, created_at, updated_at)
VALUES 
    ('Regional Vendor South', 'REGIONAL', 1, true, '789 South Avenue, City', '+1234567894', 'regionalsouth@vendor.com', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('City Vendor B', 'CITY', 2, true, '456 North Street, City', '+1234567895', 'cityb@vendor.com', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('Local Vendor 1', 'LOCAL', 3, true, '123 Local Road, City', '+1234567896', 'local1@vendor.com', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Sample Vehicles
INSERT INTO vehicles (registration_number, model, seating_capacity, fuel_type, status, vendor_id, compliant, created_at, updated_at)
VALUES 
    ('ABC123', 'Toyota Camry 2023', 4, 'PETROL', 'ACTIVE', 3, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('XYZ789', 'Honda Civic 2023', 4, 'PETROL', 'ACTIVE', 3, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('DEF456', 'Maruti Swift 2023', 4, 'PETROL', 'INACTIVE', 3, false, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('GHI789', 'Hyundai Creta 2023', 5, 'DIESEL', 'ACTIVE', 2, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('JKL012', 'Tata Nexon 2023', 5, 'ELECTRIC', 'ACTIVE', 2, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Sample Drivers
INSERT INTO drivers (name, license_number, contact_number, email, status, vendor_id, vehicle_id, compliant, created_at, updated_at)
VALUES 
    ('John Doe', 'DL123456789', '+1234567890', 'john.doe@example.com', 'AVAILABLE', 3, 1, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('Jane Smith', 'DL987654321', '+1234567891', 'jane.smith@example.com', 'AVAILABLE', 3, 2, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('Mike Johnson', 'DL456789123', '+1234567892', 'mike.johnson@example.com', 'UNAVAILABLE', 3, NULL, false, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('Sarah Williams', 'DL789123456', '+1234567893', 'sarah.williams@example.com', 'AVAILABLE', 2, 4, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('David Brown', 'DL321654987', '+1234567894', 'david.brown@example.com', 'ON_RIDE', 2, 5, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Sample Documents for Drivers
INSERT INTO documents (type, file_name, file_path, expiry_date, status, driver_id, remarks, created_at, updated_at)
VALUES 
    ('DRIVING_LICENSE', 'dl_john_doe.pdf', '/uploads/documents/dl_john_doe.pdf', DATEADD('YEAR', 5, CURRENT_DATE), 'APPROVED', 1, 'Valid driving license', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('DRIVING_LICENSE', 'dl_jane_smith.pdf', '/uploads/documents/dl_jane_smith.pdf', DATEADD('YEAR', 5, CURRENT_DATE), 'APPROVED', 2, 'Valid driving license', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('DRIVING_LICENSE', 'dl_mike_johnson.pdf', '/uploads/documents/dl_mike_johnson.pdf', DATEADD('YEAR', -1, CURRENT_DATE), 'EXPIRED', 3, 'Expired license', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Sample Documents for Vehicles
INSERT INTO documents (type, file_name, file_path, expiry_date, status, vehicle_id, remarks, created_at, updated_at)
VALUES 
    ('VEHICLE_REGISTRATION', 'rc_abc123.pdf', '/uploads/documents/rc_abc123.pdf', DATEADD('YEAR', 10, CURRENT_DATE), 'APPROVED', 1, 'Vehicle registration certificate', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('POLLUTION_CERTIFICATE', 'puc_abc123.pdf', '/uploads/documents/puc_abc123.pdf', DATEADD('MONTH', 6, CURRENT_DATE), 'APPROVED', 1, 'Valid PUC', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('INSURANCE', 'insurance_abc123.pdf', '/uploads/documents/insurance_abc123.pdf', DATEADD('YEAR', 1, CURRENT_DATE), 'APPROVED', 1, 'Vehicle insurance', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('VEHICLE_REGISTRATION', 'rc_xyz789.pdf', '/uploads/documents/rc_xyz789.pdf', DATEADD('YEAR', 10, CURRENT_DATE), 'APPROVED', 2, 'Vehicle registration certificate', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('POLLUTION_CERTIFICATE', 'puc_xyz789.pdf', '/uploads/documents/puc_xyz789.pdf', DATEADD('MONTH', 6, CURRENT_DATE), 'APPROVED', 2, 'Valid PUC', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('VEHICLE_REGISTRATION', 'rc_def456.pdf', '/uploads/documents/rc_def456.pdf', DATEADD('YEAR', 10, CURRENT_DATE), 'PENDING', 3, 'Pending approval', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Sample Delegations
INSERT INTO delegations (super_vendor_id, delegated_vendor_id, active, created_at, updated_at)
VALUES 
    (1, 2, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    (1, 3, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- Sample Delegation Scopes
INSERT INTO delegation_scopes (delegation_id, scope)
VALUES 
    (1, 'CAN_MANAGE_DRIVERS'),
    (1, 'CAN_MANAGE_VEHICLES'),
    (1, 'CAN_VIEW_REPORTS'),
    (2, 'CAN_MANAGE_DRIVERS'),
    (2, 'CAN_VIEW_REPORTS');

