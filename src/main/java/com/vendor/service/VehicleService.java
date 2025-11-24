package com.vendor.service;

import com.vendor.entity.DelegationScope;
import com.vendor.entity.User;
import com.vendor.entity.Vehicle;
import com.vendor.entity.VehicleStatus;
import com.vendor.entity.Vendor;
import com.vendor.repository.VehicleRepository;
import com.vendor.repository.VendorRepository;
import com.vendor.util.SecurityUtil;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class VehicleService {
    
    private final VehicleRepository vehicleRepository;
    private final VendorRepository vendorRepository;
    private final ComplianceService complianceService;
    private final SecurityUtil securityUtil;
    private final AuditLogService auditLogService;
    private final DelegationService delegationService;
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Vehicle createVehicle(Vehicle vehicle, Long vendorId, HttpServletRequest request) {
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        // Check delegation permission
        if (!securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
            // ROLE_VENDOR_ADMIN and ROLE_VENDOR_OPERATOR can manage vehicles for their own vendor
            boolean isOwnVendor = currentUser.getVendor() != null && currentUser.getVendor().getId().equals(vendorId);
            boolean isChildVendor = currentUser.getVendor() != null && 
                vendor.getParentVendor() != null && 
                vendor.getParentVendor().getId().equals(currentUser.getVendor().getId());
            
            if (!isOwnVendor && !isChildVendor) {
                // For other vendors, delegation is required
                if (!securityUtil.hasPermission(DelegationScope.CAN_MANAGE_VEHICLES)) {
                    throw new RuntimeException("You do not have permission to manage vehicles for this vendor. Delegation required.");
                }
            }
        }
        
        vehicle.setVendor(vendor);
        
        // Check if registration number already exists
        vehicleRepository.findByRegistrationNumber(vehicle.getRegistrationNumber())
            .ifPresent(v -> {
                throw new RuntimeException("Vehicle with registration number already exists");
            });
        
        // Compliance check before activation
        if (vehicle.getStatus() == VehicleStatus.ACTIVE) {
            vehicle.setCompliant(complianceService.checkVehicleCompliance(vehicle));
            if (!vehicle.getCompliant()) {
                throw new RuntimeException("Cannot activate non-compliant vehicle");
            }
        }
        
        Vehicle saved = vehicleRepository.save(vehicle);
        
        // Audit log
        boolean isDelegated = delegationService.hasDelegationForScope(vendorId, DelegationScope.CAN_MANAGE_VEHICLES);
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        if (isDelegated) {
            Vendor superVendor = delegationService.getSuperVendorForDelegation(vendorId, DelegationScope.CAN_MANAGE_VEHICLES);
            auditLogService.logDelegatedAction("CREATE_VEHICLE", "Vehicle", saved.getId(),
                    currentUser, vendor, superVendor,
                    "Created vehicle: " + saved.getRegistrationNumber(), ipAddress);
        } else {
            auditLogService.logAction("CREATE_VEHICLE", "Vehicle", saved.getId(),
                    currentUser, vendor, "Created vehicle: " + saved.getRegistrationNumber(),
                    false, ipAddress);
        }
        
        return saved;
    }
    
    public Vehicle getVehicleById(Long id) {
        return vehicleRepository.findById(id)
            .orElseThrow(() -> new RuntimeException("Vehicle not found"));
    }
    
    public List<Vehicle> getVehiclesByVendor(Long vendorId) {
        return vehicleRepository.findByVendorId(vendorId);
    }
    
    public List<Vehicle> getAllVehicles() {
        return vehicleRepository.findAll();
    }
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Vehicle updateVehicle(Long id, Vehicle vehicleDetails, HttpServletRequest request) {
        Vehicle vehicle = getVehicleById(id);
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = vehicle.getVendor();
        
        // Check delegation permission
        if (!securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
            // ROLE_VENDOR_ADMIN and ROLE_VENDOR_OPERATOR can update vehicles for their own vendor
            boolean isOwnVendor = currentUser != null && currentUser.getVendor() != null && 
                currentUser.getVendor().getId().equals(vehicle.getVendor().getId());
            boolean isChildVendor = currentUser != null && currentUser.getVendor() != null && 
                vehicle.getVendor().getParentVendor() != null && 
                vehicle.getVendor().getParentVendor().getId().equals(currentUser.getVendor().getId());
            
            if (!isOwnVendor && !isChildVendor) {
                // For other vendors, delegation is required
                if (!securityUtil.hasPermission(DelegationScope.CAN_MANAGE_VEHICLES)) {
                    throw new RuntimeException("You do not have permission to manage vehicles for this vendor. Delegation required.");
                }
            }
        }
        
        vehicle.setModel(vehicleDetails.getModel());
        vehicle.setSeatingCapacity(vehicleDetails.getSeatingCapacity());
        vehicle.setFuelType(vehicleDetails.getFuelType());
        Vehicle saved = vehicleRepository.save(vehicle);
        
        // Audit log
        boolean isDelegated = delegationService.hasDelegationForScope(vendor.getId(), DelegationScope.CAN_MANAGE_VEHICLES);
        String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
        if (isDelegated) {
            Vendor superVendor = delegationService.getSuperVendorForDelegation(vendor.getId(), DelegationScope.CAN_MANAGE_VEHICLES);
            auditLogService.logDelegatedAction("UPDATE_VEHICLE", "Vehicle", saved.getId(),
                    currentUser, vendor, superVendor,
                    "Updated vehicle: " + saved.getRegistrationNumber(), ipAddress);
        } else {
            auditLogService.logAction("UPDATE_VEHICLE", "Vehicle", saved.getId(),
                    currentUser, vendor, "Updated vehicle: " + saved.getRegistrationNumber(),
                    false, ipAddress);
        }
        
        return saved;
    }
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Vehicle updateVehicleStatus(Long id, VehicleStatus status) {
        Vehicle vehicle = getVehicleById(id);
        
        if (status == VehicleStatus.ACTIVE) {
            vehicle.setCompliant(complianceService.checkVehicleCompliance(vehicle));
            if (!vehicle.getCompliant()) {
                throw new RuntimeException("Cannot activate non-compliant vehicle");
            }
        }
        
        vehicle.setStatus(status);
        return vehicleRepository.save(vehicle);
    }
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public void disableVehicle(Long id) {
        Vehicle vehicle = getVehicleById(id);
        vehicle.setStatus(VehicleStatus.INACTIVE);
        vehicleRepository.save(vehicle);
    }
    
    public List<Vehicle> getNonCompliantVehicles(Long vendorId) {
        List<Vehicle> vehicles = getVehiclesByVendor(vendorId);
        return vehicles.stream()
            .filter(v -> !v.getCompliant())
            .toList();
    }
}

