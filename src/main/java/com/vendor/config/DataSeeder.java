package com.vendor.config;

import com.vendor.entity.*;
import com.vendor.repository.*;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.HashSet;
import java.util.Set;

@Component
@RequiredArgsConstructor
public class DataSeeder implements CommandLineRunner {
    
    private final VendorRepository vendorRepository;
    private final UserRepository userRepository;
    private final RoleRepository roleRepository;
    private final PermissionRepository permissionRepository;
    private final PasswordEncoder passwordEncoder;
    
    @Override
    @Transactional
    public void run(String... args) {
        if (roleRepository.count() > 0) {
            return; // Data already seeded
        }
        
        // Create Permissions
        Permission permManageVendors = createPermission("MANAGE_VENDORS", "Manage vendors");
        Permission permManageDrivers = createPermission("MANAGE_DRIVERS", "Manage drivers");
        Permission permManageVehicles = createPermission("MANAGE_VEHICLES", "Manage vehicles");
        Permission permViewReports = createPermission("VIEW_REPORTS", "View reports");
        Permission permApproveDocuments = createPermission("APPROVE_DOCUMENTS", "Approve documents");
        Permission permManageUsers = createPermission("MANAGE_USERS", "Manage users");
        Permission permViewDashboard = createPermission("VIEW_DASHBOARD", "View dashboard");
        Permission permOverrideActions = createPermission("OVERRIDE_ACTIONS", "Override actions");
        
        // Create Roles
        Role superVendorAdmin = createRole("ROLE_SUPER_VENDOR_ADMIN", "Super Vendor Administrator");
        superVendorAdmin.getPermissions().addAll(Set.of(
            permManageVendors, permManageDrivers, permManageVehicles, 
            permViewReports, permApproveDocuments, permManageUsers, 
            permViewDashboard, permOverrideActions
        ));
        roleRepository.save(superVendorAdmin);
        
        Role vendorAdmin = createRole("ROLE_VENDOR_ADMIN", "Vendor Administrator");
        vendorAdmin.getPermissions().addAll(Set.of(
            permManageDrivers, permManageVehicles, permViewReports, 
            permApproveDocuments, permManageUsers, permViewDashboard
        ));
        roleRepository.save(vendorAdmin);
        
        Role vendorOperator = createRole("ROLE_VENDOR_OPERATOR", "Vendor Operator");
        vendorOperator.getPermissions().addAll(Set.of(
            permManageDrivers, permManageVehicles, permViewReports
        ));
        roleRepository.save(vendorOperator);
        
        Role auditor = createRole("ROLE_AUDITOR", "Auditor");
        auditor.getPermissions().addAll(Set.of(permViewReports, permViewDashboard));
        roleRepository.save(auditor);
        
        // Create Super Vendor
        Vendor superVendor = new Vendor();
        superVendor.setName("Super Vendor Corp");
        superVendor.setType(VendorType.SUPER);
        superVendor.setActive(true);
        superVendor.setAddress("123 Main St, City");
        superVendor.setContactNumber("+1234567890");
        superVendor.setEmail("super@vendor.com");
        vendorRepository.save(superVendor);
        
        // Create Super Vendor Admin User
        User superAdmin = new User();
        superAdmin.setUsername("superadmin");
        superAdmin.setPassword(passwordEncoder.encode("admin123"));
        superAdmin.setEmail("superadmin@vendor.com");
        superAdmin.setFirstName("Super");
        superAdmin.setLastName("Admin");
        superAdmin.setActive(true);
        superAdmin.setVendor(superVendor);
        superAdmin.addRole(superVendorAdmin);
        userRepository.save(superAdmin);
        
        // Create Regional Vendor
        Vendor regionalVendor = new Vendor();
        regionalVendor.setName("Regional Vendor North");
        regionalVendor.setType(VendorType.REGIONAL);
        regionalVendor.setParentVendor(superVendor);
        regionalVendor.setActive(true);
        regionalVendor.setAddress("456 North St");
        regionalVendor.setContactNumber("+1234567891");
        regionalVendor.setEmail("regional@vendor.com");
        vendorRepository.save(regionalVendor);
        
        // Create Regional Vendor Admin
        User regionalAdmin = new User();
        regionalAdmin.setUsername("regionaladmin");
        regionalAdmin.setPassword(passwordEncoder.encode("admin123"));
        regionalAdmin.setEmail("regionaladmin@vendor.com");
        regionalAdmin.setFirstName("Regional");
        regionalAdmin.setLastName("Admin");
        regionalAdmin.setActive(true);
        regionalAdmin.setVendor(regionalVendor);
        regionalAdmin.addRole(vendorAdmin);
        userRepository.save(regionalAdmin);
        
        // Create City Vendor
        Vendor cityVendor = new Vendor();
        cityVendor.setName("City Vendor A");
        cityVendor.setType(VendorType.CITY);
        cityVendor.setParentVendor(regionalVendor);
        cityVendor.setActive(true);
        cityVendor.setAddress("789 City St");
        cityVendor.setContactNumber("+1234567892");
        cityVendor.setEmail("city@vendor.com");
        vendorRepository.save(cityVendor);
        
        // Create City Vendor Operator
        User cityOperator = new User();
        cityOperator.setUsername("cityoperator");
        cityOperator.setPassword(passwordEncoder.encode("admin123"));
        cityOperator.setEmail("cityoperator@vendor.com");
        cityOperator.setFirstName("City");
        cityOperator.setLastName("Operator");
        cityOperator.setActive(true);
        cityOperator.setVendor(cityVendor);
        cityOperator.addRole(vendorOperator);
        userRepository.save(cityOperator);
    }
    
    private Permission createPermission(String name, String description) {
        Permission permission = new Permission();
        permission.setName(name);
        permission.setDescription(description);
        return permissionRepository.save(permission);
    }
    
    private Role createRole(String name, String description) {
        Role role = new Role();
        role.setName(name);
        role.setDescription(description);
        return role;
    }
}

