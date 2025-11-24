package com.vendor.service;

import com.vendor.entity.Driver;
import com.vendor.entity.DriverStatus;
import com.vendor.entity.Vehicle;
import com.vendor.entity.VehicleStatus;
import com.vendor.entity.Vendor;
import com.vendor.entity.VendorType;
import com.vendor.repository.*;
import com.vendor.service.VendorHierarchyService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.*;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class ReportsService {
    
    private final VendorRepository vendorRepository;
    private final VehicleRepository vehicleRepository;
    private final DriverRepository driverRepository;
    private final DocumentRepository documentRepository;
    private final VendorHierarchyService hierarchyService;
    
    /**
     * Fleet Performance Report
     */
    public Map<String, Object> getFleetPerformanceReport(Long vendorId) {
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        Map<String, Object> report = new HashMap<>();
        
        Set<Long> vendorIds = vendor.getType() == VendorType.SUPER 
            ? new HashSet<>(vendorRepository.findAll().stream().map(Vendor::getId).toList())
            : hierarchyService.getSubtreeVendorIds(vendorId);
        
        List<Vehicle> allVehicles = vendorIds.stream()
            .flatMap(vid -> vehicleRepository.findByVendorId(vid).stream())
            .toList();
        
        List<Driver> allDrivers = vendorIds.stream()
            .flatMap(vid -> driverRepository.findByVendorId(vid).stream())
            .toList();
        
        // Utilization metrics
        long totalVehicles = allVehicles.size();
        long activeVehicles = allVehicles.stream()
            .filter(v -> v.getStatus() == VehicleStatus.ACTIVE)
            .count();
        long inactiveVehicles = allVehicles.stream()
            .filter(v -> v.getStatus() == VehicleStatus.INACTIVE)
            .count();
        long maintenanceVehicles = allVehicles.stream()
            .filter(v -> v.getStatus() == VehicleStatus.MAINTENANCE)
            .count();
        long nonCompliantVehicles = allVehicles.stream()
            .filter(v -> !v.getCompliant())
            .count();
        
        double utilizationRate = totalVehicles > 0 ? (double) activeVehicles / totalVehicles * 100 : 0;
        
        // Driver metrics
        long totalDrivers = allDrivers.size();
        long availableDrivers = allDrivers.stream()
            .filter(d -> d.getStatus() == DriverStatus.AVAILABLE)
            .count();
        long unavailableDrivers = allDrivers.stream()
            .filter(d -> d.getStatus() == DriverStatus.UNAVAILABLE)
            .count();
        long nonCompliantDrivers = allDrivers.stream()
            .filter(d -> !d.getCompliant())
            .count();
        
        // Vehicle-Driver ratio
        double vehicleDriverRatio = totalDrivers > 0 ? (double) totalVehicles / totalDrivers : 0;
        
        report.put("totalVehicles", totalVehicles);
        report.put("activeVehicles", activeVehicles);
        report.put("inactiveVehicles", inactiveVehicles);
        report.put("maintenanceVehicles", maintenanceVehicles);
        report.put("nonCompliantVehicles", nonCompliantVehicles);
        report.put("utilizationRate", Math.round(utilizationRate * 100.0) / 100.0);
        report.put("totalDrivers", totalDrivers);
        report.put("availableDrivers", availableDrivers);
        report.put("unavailableDrivers", unavailableDrivers);
        report.put("nonCompliantDrivers", nonCompliantDrivers);
        report.put("vehicleDriverRatio", Math.round(vehicleDriverRatio * 100.0) / 100.0);
        report.put("generatedAt", LocalDateTime.now());
        
        return report;
    }
    
    /**
     * Compliance Tracking Report
     */
    public Map<String, Object> getComplianceTrackingReport(Long vendorId) {
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        Map<String, Object> report = new HashMap<>();
        
        Set<Long> vendorIds = vendor.getType() == VendorType.SUPER 
            ? new HashSet<>(vendorRepository.findAll().stream().map(Vendor::getId).toList())
            : hierarchyService.getSubtreeVendorIds(vendorId);
        
        List<Vehicle> allVehicles = vendorIds.stream()
            .flatMap(vid -> vehicleRepository.findByVendorId(vid).stream())
            .toList();
        
        List<Driver> allDrivers = vendorIds.stream()
            .flatMap(vid -> driverRepository.findByVendorId(vid).stream())
            .toList();
        
        // Compliance statistics
        long compliantVehicles = allVehicles.stream().filter(Vehicle::getCompliant).count();
        long nonCompliantVehicles = allVehicles.stream().filter(v -> !v.getCompliant()).count();
        double vehicleComplianceRate = allVehicles.size() > 0 
            ? (double) compliantVehicles / allVehicles.size() * 100 : 0;
        
        long compliantDrivers = allDrivers.stream().filter(Driver::getCompliant).count();
        long nonCompliantDrivers = allDrivers.stream().filter(d -> !d.getCompliant()).count();
        double driverComplianceRate = allDrivers.size() > 0 
            ? (double) compliantDrivers / allDrivers.size() * 100 : 0;
        
        // Document statistics
        long totalDocuments = vendorIds.stream()
            .mapToLong(vid -> {
                long driverDocs = allDrivers.stream()
                    .filter(d -> d.getVendor().getId().equals(vid))
                    .mapToLong(d -> documentRepository.findByDriverId(d.getId()).size())
                    .sum();
                long vehicleDocs = allVehicles.stream()
                    .filter(v -> v.getVendor().getId().equals(vid))
                    .mapToLong(v -> documentRepository.findByVehicleId(v.getId()).size())
                    .sum();
                return driverDocs + vehicleDocs;
            })
            .sum();
        
        long pendingDocuments = documentRepository.countPendingDocuments();
        long expiredDocuments = vendorIds.stream()
            .mapToLong(vid -> {
                return allDrivers.stream()
                    .filter(d -> d.getVendor().getId().equals(vid))
                    .flatMap(d -> documentRepository.findByDriverId(d.getId()).stream())
                    .filter(doc -> doc.getExpiryDate().isBefore(LocalDate.now()))
                    .count() +
                    allVehicles.stream()
                    .filter(v -> v.getVendor().getId().equals(vid))
                    .flatMap(v -> documentRepository.findByVehicleId(v.getId()).stream())
                    .filter(doc -> doc.getExpiryDate().isBefore(LocalDate.now()))
                    .count();
            })
            .sum();
        
        report.put("vehicleCompliance", Map.of(
            "total", allVehicles.size(),
            "compliant", compliantVehicles,
            "nonCompliant", nonCompliantVehicles,
            "complianceRate", Math.round(vehicleComplianceRate * 100.0) / 100.0
        ));
        
        report.put("driverCompliance", Map.of(
            "total", allDrivers.size(),
            "compliant", compliantDrivers,
            "nonCompliant", nonCompliantDrivers,
            "complianceRate", Math.round(driverComplianceRate * 100.0) / 100.0
        ));
        
        report.put("documents", Map.of(
            "total", totalDocuments,
            "pending", pendingDocuments,
            "expired", expiredDocuments
        ));
        
        report.put("generatedAt", LocalDateTime.now());
        
        return report;
    }
    
    /**
     * Operational Insights Report
     */
    public Map<String, Object> getOperationalInsightsReport(Long vendorId) {
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        Map<String, Object> report = new HashMap<>();
        
        Set<Long> vendorIds = vendor.getType() == VendorType.SUPER 
            ? new HashSet<>(vendorRepository.findAll().stream().map(Vendor::getId).toList())
            : hierarchyService.getSubtreeVendorIds(vendorId);
        
        // Vendor hierarchy insights
        Map<String, Long> vendorsByType = new HashMap<>();
        for (VendorType type : VendorType.values()) {
            long count = vendorIds.stream()
                .map(vendorRepository::findById)
                .filter(Optional::isPresent)
                .map(Optional::get)
                .filter(v -> v.getType() == type)
                .count();
            vendorsByType.put(type.name(), count);
        }
        
        // Vehicle insights by fuel type
        List<Vehicle> allVehicles = vendorIds.stream()
            .flatMap(vid -> vehicleRepository.findByVendorId(vid).stream())
            .toList();
        
        Map<String, Long> vehiclesByFuelType = allVehicles.stream()
            .collect(Collectors.groupingBy(v -> v.getFuelType().name(), Collectors.counting()));
        
        // Average seating capacity
        double avgSeatingCapacity = allVehicles.stream()
            .mapToInt(Vehicle::getSeatingCapacity)
            .average()
            .orElse(0.0);
        
        // Driver insights
        List<Driver> allDrivers = vendorIds.stream()
            .flatMap(vid -> driverRepository.findByVendorId(vid).stream())
            .toList();
        
        Map<String, Long> driversByStatus = allDrivers.stream()
            .collect(Collectors.groupingBy(d -> d.getStatus().name(), Collectors.counting()));
        
        report.put("vendorsByType", vendorsByType);
        report.put("vehiclesByFuelType", vehiclesByFuelType);
        report.put("averageSeatingCapacity", Math.round(avgSeatingCapacity * 100.0) / 100.0);
        report.put("driversByStatus", driversByStatus);
        report.put("totalVendors", vendorIds.size());
        report.put("totalVehicles", allVehicles.size());
        report.put("totalDrivers", allDrivers.size());
        report.put("generatedAt", LocalDateTime.now());
        
        return report;
    }
    
    /**
     * Export report data as CSV format (returns as string)
     */
    public String exportFleetPerformanceAsCsv(Long vendorId) {
        Map<String, Object> report = getFleetPerformanceReport(vendorId);
        StringBuilder csv = new StringBuilder();
        
        csv.append("Metric,Value\n");
        csv.append("Total Vehicles,").append(report.get("totalVehicles")).append("\n");
        csv.append("Active Vehicles,").append(report.get("activeVehicles")).append("\n");
        csv.append("Inactive Vehicles,").append(report.get("inactiveVehicles")).append("\n");
        csv.append("Maintenance Vehicles,").append(report.get("maintenanceVehicles")).append("\n");
        csv.append("Non-Compliant Vehicles,").append(report.get("nonCompliantVehicles")).append("\n");
        csv.append("Utilization Rate %,").append(report.get("utilizationRate")).append("\n");
        csv.append("Total Drivers,").append(report.get("totalDrivers")).append("\n");
        csv.append("Available Drivers,").append(report.get("availableDrivers")).append("\n");
        csv.append("Unavailable Drivers,").append(report.get("unavailableDrivers")).append("\n");
        csv.append("Non-Compliant Drivers,").append(report.get("nonCompliantDrivers")).append("\n");
        csv.append("Vehicle-Driver Ratio,").append(report.get("vehicleDriverRatio")).append("\n");
        csv.append("Generated At,").append(report.get("generatedAt")).append("\n");
        
        return csv.toString();
    }
}

