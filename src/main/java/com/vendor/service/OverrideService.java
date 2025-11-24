package com.vendor.service;

import com.vendor.entity.Driver;
import com.vendor.entity.DriverStatus;
import com.vendor.entity.User;
import com.vendor.entity.Vehicle;
import com.vendor.entity.VehicleStatus;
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

@Service
@RequiredArgsConstructor
public class OverrideService {
    
    private final VendorRepository vendorRepository;
    private final VehicleRepository vehicleRepository;
    private final DriverRepository driverRepository;
    private final SecurityUtil securityUtil;
    private final AuditLogService auditLogService;
    
    /**
     * Override: Disable a vendor (Super Vendor only)
     */
    @Transactional
    @CacheEvict(value = "vendorHierarchy", allEntries = true)
    public Vendor overrideDisableVendor(Long vendorId, String reason, HttpServletRequest request) {
        if (!securityUtil.canOverrideActions()) {
            throw new RuntimeException("Only Super Vendor Admin can override actions");
        }
        
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        vendor.setActive(false);
        Vendor saved = vendorRepository.save(vendor);
        
        // Audit log
        User currentUser = securityUtil.getCurrentUser();
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        auditLogService.logOverrideAction("OVERRIDE_DISABLE_VENDOR", "Vendor", saved.getId(),
                currentUser, vendor, "DISABLE_VENDOR",
                "Override disabled vendor: " + vendor.getName() + ". Reason: " + reason, ipAddress);
        
        return saved;
    }
    
    /**
     * Override: Enable a vendor (Super Vendor only)
     */
    @Transactional
    @CacheEvict(value = "vendorHierarchy", allEntries = true)
    public Vendor overrideEnableVendor(Long vendorId, String reason, HttpServletRequest request) {
        if (!securityUtil.canOverrideActions()) {
            throw new RuntimeException("Only Super Vendor Admin can override actions");
        }
        
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        vendor.setActive(true);
        Vendor saved = vendorRepository.save(vendor);
        
        // Audit log
        User currentUser = securityUtil.getCurrentUser();
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        auditLogService.logOverrideAction("OVERRIDE_ENABLE_VENDOR", "Vendor", saved.getId(),
                currentUser, vendor, "ENABLE_VENDOR",
                "Override enabled vendor: " + vendor.getName() + ". Reason: " + reason, ipAddress);
        
        return saved;
    }
    
    /**
     * Override: Disable a vehicle (Super Vendor only)
     */
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Vehicle overrideDisableVehicle(Long vehicleId, String reason, HttpServletRequest request) {
        if (!securityUtil.canOverrideActions()) {
            throw new RuntimeException("Only Super Vendor Admin can override actions");
        }
        
        Vehicle vehicle = vehicleRepository.findById(vehicleId)
            .orElseThrow(() -> new RuntimeException("Vehicle not found"));
        
        vehicle.setStatus(VehicleStatus.INACTIVE);
        Vehicle saved = vehicleRepository.save(vehicle);
        
        // Audit log
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = vehicle.getVendor();
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        auditLogService.logOverrideAction("OVERRIDE_DISABLE_VEHICLE", "Vehicle", saved.getId(),
                currentUser, vendor, "DISABLE_VEHICLE",
                "Override disabled vehicle: " + saved.getRegistrationNumber() + ". Reason: " + reason, ipAddress);
        
        return saved;
    }
    
    /**
     * Override: Activate a vehicle (bypassing compliance) (Super Vendor only)
     */
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Vehicle overrideActivateVehicle(Long vehicleId, String reason, HttpServletRequest request) {
        if (!securityUtil.canOverrideActions()) {
            throw new RuntimeException("Only Super Vendor Admin can override actions");
        }
        
        Vehicle vehicle = vehicleRepository.findById(vehicleId)
            .orElseThrow(() -> new RuntimeException("Vehicle not found"));
        
        vehicle.setStatus(VehicleStatus.ACTIVE);
        // Note: We're bypassing compliance check here as it's an override
        Vehicle saved = vehicleRepository.save(vehicle);
        
        // Audit log
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = vehicle.getVendor();
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        auditLogService.logOverrideAction("OVERRIDE_ACTIVATE_VEHICLE", "Vehicle", saved.getId(),
                currentUser, vendor, "ACTIVATE_VEHICLE",
                "Override activated vehicle: " + saved.getRegistrationNumber() + " (bypassed compliance). Reason: " + reason, ipAddress);
        
        return saved;
    }
    
    /**
     * Override: Disable a driver (Super Vendor only)
     */
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Driver overrideDisableDriver(Long driverId, String reason, HttpServletRequest request) {
        if (!securityUtil.canOverrideActions()) {
            throw new RuntimeException("Only Super Vendor Admin can override actions");
        }
        
        Driver driver = driverRepository.findById(driverId)
            .orElseThrow(() -> new RuntimeException("Driver not found"));
        
        driver.setStatus(DriverStatus.UNAVAILABLE);
        Driver saved = driverRepository.save(driver);
        
        // Audit log
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = driver.getVendor();
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        auditLogService.logOverrideAction("OVERRIDE_DISABLE_DRIVER", "Driver", saved.getId(),
                currentUser, vendor, "DISABLE_DRIVER",
                "Override disabled driver: " + saved.getName() + ". Reason: " + reason, ipAddress);
        
        return saved;
    }
    
    /**
     * Override: Activate a driver (bypassing compliance) (Super Vendor only)
     */
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Driver overrideActivateDriver(Long driverId, String reason, HttpServletRequest request) {
        if (!securityUtil.canOverrideActions()) {
            throw new RuntimeException("Only Super Vendor Admin can override actions");
        }
        
        Driver driver = driverRepository.findById(driverId)
            .orElseThrow(() -> new RuntimeException("Driver not found"));
        
        driver.setStatus(DriverStatus.AVAILABLE);
        // Note: We're bypassing compliance check here as it's an override
        Driver saved = driverRepository.save(driver);
        
        // Audit log
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = driver.getVendor();
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        auditLogService.logOverrideAction("OVERRIDE_ACTIVATE_DRIVER", "Driver", saved.getId(),
                currentUser, vendor, "ACTIVATE_DRIVER",
                "Override activated driver: " + saved.getName() + " (bypassed compliance). Reason: " + reason, ipAddress);
        
        return saved;
    }
}

