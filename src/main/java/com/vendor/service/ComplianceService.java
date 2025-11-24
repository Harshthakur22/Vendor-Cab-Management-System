package com.vendor.service;

import com.vendor.entity.Document;
import com.vendor.entity.DocumentStatus;
import com.vendor.entity.DocumentType;
import com.vendor.entity.Driver;
import com.vendor.entity.Vehicle;
import com.vendor.repository.DocumentRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.List;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class ComplianceService {
    
    private final DocumentRepository documentRepository;
    
    private static final Set<DocumentType> MANDATORY_DRIVER_DOCS = Set.of(
        DocumentType.DRIVING_LICENSE
    );
    
    private static final Set<DocumentType> MANDATORY_VEHICLE_DOCS = Set.of(
        DocumentType.VEHICLE_REGISTRATION,
        DocumentType.POLLUTION_CERTIFICATE
    );
    
    /**
     * Time Complexity: O(n) where n is the number of documents
     * Space Complexity: O(1)
     */
    public boolean checkDriverCompliance(Driver driver) {
        List<Document> documents = documentRepository.findByDriverId(driver.getId());
        
        // Check all mandatory documents are present
        for (DocumentType requiredType : MANDATORY_DRIVER_DOCS) {
            boolean found = documents.stream()
                .anyMatch(doc -> doc.getType() == requiredType && 
                               doc.getStatus() == DocumentStatus.APPROVED &&
                               !doc.isExpired());
            if (!found) {
                return false;
            }
        }
        
        return true;
    }
    
    /**
     * Time Complexity: O(n) where n is the number of documents
     * Space Complexity: O(1)
     */
    public boolean checkVehicleCompliance(Vehicle vehicle) {
        List<Document> documents = documentRepository.findByVehicleId(vehicle.getId());
        
        // Check all mandatory documents are present
        for (DocumentType requiredType : MANDATORY_VEHICLE_DOCS) {
            boolean found = documents.stream()
                .anyMatch(doc -> doc.getType() == requiredType && 
                               doc.getStatus() == DocumentStatus.APPROVED &&
                               !doc.isExpired());
            if (!found) {
                return false;
            }
        }
        
        return true;
    }
    
    public void updateComplianceStatus(Driver driver) {
        boolean compliant = checkDriverCompliance(driver);
        driver.setCompliant(compliant);
        if (!compliant) {
            driver.setStatus(com.vendor.entity.DriverStatus.NON_COMPLIANT);
        } else {
            // When driver becomes compliant, change status from NON_COMPLIANT to UNAVAILABLE
            if (driver.getStatus() == com.vendor.entity.DriverStatus.NON_COMPLIANT) {
                driver.setStatus(com.vendor.entity.DriverStatus.UNAVAILABLE);
            }
        }
    }
    
    public void updateComplianceStatus(Vehicle vehicle) {
        boolean compliant = checkVehicleCompliance(vehicle);
        vehicle.setCompliant(compliant);
        if (!compliant) {
            vehicle.setStatus(com.vendor.entity.VehicleStatus.NON_COMPLIANT);
        } else {
            // When vehicle becomes compliant, change status from NON_COMPLIANT to INACTIVE
            if (vehicle.getStatus() == com.vendor.entity.VehicleStatus.NON_COMPLIANT) {
                vehicle.setStatus(com.vendor.entity.VehicleStatus.INACTIVE);
            }
        }
    }
}

