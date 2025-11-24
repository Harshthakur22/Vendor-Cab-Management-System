package com.vendor.service;

import com.vendor.entity.DelegationScope;
import com.vendor.entity.Driver;
import com.vendor.entity.DriverStatus;
import com.vendor.entity.User;
import com.vendor.entity.Vehicle;
import com.vendor.entity.Vendor;
import com.vendor.repository.DriverRepository;
import com.vendor.repository.VehicleRepository;
import com.vendor.repository.VendorRepository;
import com.vendor.util.SecurityUtil;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

@Service
@RequiredArgsConstructor
public class DriverService {
    
    private final DriverRepository driverRepository;
    private final VendorRepository vendorRepository;
    private final VehicleRepository vehicleRepository;
    private final ComplianceService complianceService;
    private final VendorHierarchyService hierarchyService;
    private final SecurityUtil securityUtil;
    private final AuditLogService auditLogService;
    private final DelegationService delegationService;
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Driver createDriver(Driver driver, Long vendorId, HttpServletRequest request) {
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        // Check delegation permission
        if (!securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
            // ROLE_VENDOR_ADMIN and ROLE_VENDOR_OPERATOR can manage drivers for their own vendor
            boolean isOwnVendor = currentUser.getVendor() != null && currentUser.getVendor().getId().equals(vendorId);
            boolean isChildVendor = currentUser.getVendor() != null && 
                vendor.getParentVendor() != null && 
                vendor.getParentVendor().getId().equals(currentUser.getVendor().getId());
            
            if (!isOwnVendor && !isChildVendor) {
                // For other vendors, delegation is required
                if (!securityUtil.hasPermission(DelegationScope.CAN_MANAGE_DRIVERS)) {
                    throw new RuntimeException("You do not have permission to manage drivers for this vendor. Delegation required.");
                }
            }
        }
        
        driver.setVendor(vendor);
        
        // Check if license number already exists
        driverRepository.findByLicenseNumber(driver.getLicenseNumber())
            .ifPresent(d -> {
                throw new RuntimeException("Driver with license number already exists");
            });
        
        // Compliance check before activation
        if (driver.getStatus() == DriverStatus.AVAILABLE) {
            driver.setCompliant(complianceService.checkDriverCompliance(driver));
            if (!driver.getCompliant()) {
                throw new RuntimeException("Cannot activate non-compliant driver");
            }
        }
        
        Driver saved = driverRepository.save(driver);
        
        // Audit log
        boolean isDelegated = delegationService.hasDelegationForScope(vendorId, DelegationScope.CAN_MANAGE_DRIVERS);
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        if (isDelegated) {
            Vendor superVendor = delegationService.getSuperVendorForDelegation(vendorId, DelegationScope.CAN_MANAGE_DRIVERS);
            auditLogService.logDelegatedAction("CREATE_DRIVER", "Driver", saved.getId(),
                    currentUser, vendor, superVendor,
                    "Created driver: " + saved.getName(), ipAddress);
        } else {
            auditLogService.logAction("CREATE_DRIVER", "Driver", saved.getId(),
                    currentUser, vendor, "Created driver: " + saved.getName(),
                    false, ipAddress);
        }
        
        return saved;
    }
    
    public Driver getDriverById(Long id) {
        return driverRepository.findById(id)
            .orElseThrow(() -> new RuntimeException("Driver not found"));
    }
    
    public List<Driver> getDriversByVendor(Long vendorId) {
        return driverRepository.findByVendorId(vendorId);
    }
    
    public List<Driver> getAllDrivers() {
        return driverRepository.findAll();
    }
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Driver assignDriverToVehicle(Long driverId, Long vehicleId) {
        Driver driver = getDriverById(driverId);
        Vehicle vehicle = vehicleRepository.findById(vehicleId)
            .orElseThrow(() -> new RuntimeException("Vehicle not found"));
        
        // Business rule: Driver and vehicle must be under same vendor subtree
        if (!driver.getVendor().getId().equals(vehicle.getVendor().getId())) {
            // Check if they're in the same subtree
            // Method 1: Check if one is in the other's subtree (parent-child relationship)
            boolean inSameSubtree = hierarchyService.isVendorInSubtree(driver.getVendor().getId(), vehicle.getVendor().getId()) ||
                                   hierarchyService.isVendorInSubtree(vehicle.getVendor().getId(), driver.getVendor().getId());
            
            // Method 2: Check if they share a common ancestor (siblings or cousins)
            // Get all ancestors including the vendor itself
            List<Vendor> driverAncestors = new ArrayList<>(hierarchyService.getAncestors(driver.getVendor().getId()));
            driverAncestors.add(driver.getVendor());
            
            List<Vendor> vehicleAncestors = new ArrayList<>(hierarchyService.getAncestors(vehicle.getVendor().getId()));
            vehicleAncestors.add(vehicle.getVendor());
            
            // Check if any ancestor of driver vendor has a subtree that contains vehicle vendor
            boolean shareCommonSubtree = false;
            for (Vendor ancestor : driverAncestors) {
                if (hierarchyService.isVendorInSubtree(ancestor.getId(), vehicle.getVendor().getId())) {
                    shareCommonSubtree = true;
                    break;
                }
            }
            
            // Also check if any ancestor of vehicle vendor has a subtree that contains driver vendor
            if (!shareCommonSubtree) {
                for (Vendor ancestor : vehicleAncestors) {
                    if (hierarchyService.isVendorInSubtree(ancestor.getId(), driver.getVendor().getId())) {
                        shareCommonSubtree = true;
                        break;
                    }
                }
            }
            
            if (!inSameSubtree && !shareCommonSubtree) {
                throw new RuntimeException("Driver and vehicle must be under the same vendor hierarchy");
            }
        }
        
        // Business rule: Vehicle must be active
        if (vehicle.getStatus() != com.vendor.entity.VehicleStatus.ACTIVE) {
            throw new RuntimeException("Cannot assign driver to inactive vehicle");
        }
        
        // Business rule: Unassign driver from previous vehicle if any
        if (driver.getVehicle() != null) {
            driver.getVehicle().getDrivers().remove(driver);
        }
        
        driver.setVehicle(vehicle);
        return driverRepository.save(driver);
    }
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Driver updateDriverStatus(Long id, DriverStatus status) {
        Driver driver = getDriverById(id);
        
        if (status == DriverStatus.AVAILABLE) {
            driver.setCompliant(complianceService.checkDriverCompliance(driver));
            if (!driver.getCompliant()) {
                throw new RuntimeException("Cannot activate non-compliant driver");
            }
        }
        
        driver.setStatus(status);
        return driverRepository.save(driver);
    }
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public void disableDriver(Long id) {
        Driver driver = getDriverById(id);
        driver.setStatus(DriverStatus.UNAVAILABLE);
        driverRepository.save(driver);
    }
    
    public List<Driver> getNonCompliantDrivers(Long vendorId) {
        List<Driver> drivers = getDriversByVendor(vendorId);
        return drivers.stream()
            .filter(d -> !d.getCompliant())
            .toList();
    }
}

