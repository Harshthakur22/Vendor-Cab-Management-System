package com.vendor.service;

import com.vendor.entity.Vendor;
import com.vendor.entity.VendorType;
import com.vendor.repository.*;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class DashboardService {
    
    private final VendorRepository vendorRepository;
    private final VehicleRepository vehicleRepository;
    private final DriverRepository driverRepository;
    private final DocumentRepository documentRepository;
    private final VendorHierarchyService hierarchyService;
    
    /**
     * Time Complexity: O(n) where n is the number of vendors in hierarchy
     * Space Complexity: O(n) for the result map
     */
    @Cacheable(value = "dashboard", key = "'summary-' + #vendorId")
    public Map<String, Object> getDashboardSummary(Long vendorId) {
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        Map<String, Object> summary = new HashMap<>();
        
        if (vendor.getType() == VendorType.SUPER) {
            // Super Vendor sees everything
            summary.put("totalVendors", vendorRepository.count());
            summary.put("totalVehicles", vehicleRepository.count());
            summary.put("totalDrivers", driverRepository.count());
            summary.put("nonCompliantVehicles", vehicleRepository.countNonCompliant());
            summary.put("nonCompliantDrivers", driverRepository.countNonCompliant());
            summary.put("pendingDocuments", documentRepository.countPendingDocuments());
            
            // Vendors by type
            Map<String, Long> vendorsByType = new HashMap<>();
            for (VendorType type : VendorType.values()) {
                vendorsByType.put(type.name(), vendorRepository.countByType(type));
            }
            summary.put("vendorsByType", vendorsByType);
            
            // Vehicles by status
            Map<String, Long> vehiclesByStatus = new HashMap<>();
            for (com.vendor.entity.VehicleStatus status : com.vendor.entity.VehicleStatus.values()) {
                vehiclesByStatus.put(status.name(), vehicleRepository.countByStatus(status));
            }
            summary.put("vehiclesByStatus", vehiclesByStatus);
            
            // Drivers by status
            Map<String, Long> driversByStatus = new HashMap<>();
            for (com.vendor.entity.DriverStatus status : com.vendor.entity.DriverStatus.values()) {
                driversByStatus.put(status.name(), driverRepository.countByStatus(status));
            }
            summary.put("driversByStatus", driversByStatus);
        } else {
            // Sub-vendor sees only their subtree
            Set<Long> subtreeIds = hierarchyService.getSubtreeVendorIds(vendorId);
            
            long totalVendors = subtreeIds.size();
            long totalVehicles = subtreeIds.stream()
                .mapToLong(vid -> vehicleRepository.findByVendorId(vid).size())
                .sum();
            long totalDrivers = subtreeIds.stream()
                .mapToLong(vid -> driverRepository.findByVendorId(vid).size())
                .sum();
            
            summary.put("totalVendors", totalVendors);
            summary.put("totalVehicles", totalVehicles);
            summary.put("totalDrivers", totalDrivers);
        }
        
        return summary;
    }
    
    public List<com.vendor.entity.Vehicle> getNonCompliantVehicles(Long vendorId) {
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        if (vendor.getType() == VendorType.SUPER) {
            return vehicleRepository.findAll().stream()
                .filter(v -> !v.getCompliant())
                .toList();
        } else {
            Set<Long> subtreeIds = hierarchyService.getSubtreeVendorIds(vendorId);
            return subtreeIds.stream()
                .flatMap(vid -> vehicleRepository.findByVendorId(vid).stream())
                .filter(v -> !v.getCompliant())
                .toList();
        }
    }
    
    public List<com.vendor.entity.Driver> getNonCompliantDrivers(Long vendorId) {
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        if (vendor.getType() == VendorType.SUPER) {
            return driverRepository.findAll().stream()
                .filter(d -> !d.getCompliant())
                .toList();
        } else {
            Set<Long> subtreeIds = hierarchyService.getSubtreeVendorIds(vendorId);
            return subtreeIds.stream()
                .flatMap(vid -> driverRepository.findByVendorId(vid).stream())
                .filter(d -> !d.getCompliant())
                .toList();
        }
    }
}

