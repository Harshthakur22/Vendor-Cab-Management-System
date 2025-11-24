package com.vendor.service;

import com.vendor.entity.DelegationScope;
import com.vendor.entity.Document;
import com.vendor.entity.DocumentStatus;
import com.vendor.entity.Driver;
import com.vendor.entity.User;
import com.vendor.entity.Vehicle;
import com.vendor.entity.Vendor;
import com.vendor.repository.DocumentRepository;
import com.vendor.repository.DriverRepository;
import com.vendor.repository.VehicleRepository;
import com.vendor.util.SecurityUtil;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;

@Service
@RequiredArgsConstructor
public class DocumentService {
    
    private final DocumentRepository documentRepository;
    private final DriverRepository driverRepository;
    private final VehicleRepository vehicleRepository;
    private final ComplianceService complianceService;
    private final SecurityUtil securityUtil;
    private final AuditLogService auditLogService;
    private final DelegationService delegationService;
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Document uploadDocument(Document document, Long driverId, Long vehicleId, HttpServletRequest request) {
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = null;
        
        if (driverId != null) {
            Driver driver = driverRepository.findById(driverId)
                .orElseThrow(() -> new RuntimeException("Driver not found"));
            document.setDriver(driver);
            vendor = driver.getVendor();
            
            // Check delegation permission for driver documents
            if (!securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
                boolean isOwnVendor = currentUser.getVendor() != null && 
                    currentUser.getVendor().getId().equals(driver.getVendor().getId());
                boolean isChildVendor = currentUser.getVendor() != null && 
                    driver.getVendor().getParentVendor() != null && 
                    driver.getVendor().getParentVendor().getId().equals(currentUser.getVendor().getId());
                
                if (!isOwnVendor && !isChildVendor) {
                    // For other vendors, delegation is required
                    if (!securityUtil.hasPermission(DelegationScope.CAN_MANAGE_DRIVERS)) {
                        throw new RuntimeException("You do not have permission to manage driver documents for this vendor. Delegation required.");
                    }
                }
            }
        }
        
        if (vehicleId != null) {
            Vehicle vehicle = vehicleRepository.findById(vehicleId)
                .orElseThrow(() -> new RuntimeException("Vehicle not found"));
            document.setVehicle(vehicle);
            vendor = vehicle.getVendor();
            
            // Check delegation permission for vehicle documents
            if (!securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
                boolean isOwnVendor = currentUser.getVendor() != null && 
                    currentUser.getVendor().getId().equals(vehicle.getVendor().getId());
                boolean isChildVendor = currentUser.getVendor() != null && 
                    vehicle.getVendor().getParentVendor() != null && 
                    vehicle.getVendor().getParentVendor().getId().equals(currentUser.getVendor().getId());
                
                if (!isOwnVendor && !isChildVendor) {
                    // For other vendors, delegation is required
                    if (!securityUtil.hasPermission(DelegationScope.CAN_MANAGE_VEHICLES)) {
                        throw new RuntimeException("You do not have permission to manage vehicle documents for this vendor. Delegation required.");
                    }
                }
            }
        }
        
        if (document.getDriver() == null && document.getVehicle() == null) {
            throw new RuntimeException("Document must be associated with either driver or vehicle");
        }
        
        // Check if document already exists for this type
        if (document.getDriver() != null) {
            documentRepository.findByDriverIdAndType(document.getDriver().getId(), document.getType())
                .ifPresent(d -> {
                    throw new RuntimeException("Document of this type already exists for driver");
                });
        }
        
        if (document.getVehicle() != null) {
            documentRepository.findByVehicleIdAndType(document.getVehicle().getId(), document.getType())
                .ifPresent(d -> {
                    throw new RuntimeException("Document of this type already exists for vehicle");
                });
        }
        
        Document saved = documentRepository.save(document);
        
        // Update compliance status
        if (saved.getDriver() != null) {
            complianceService.updateComplianceStatus(saved.getDriver());
            driverRepository.save(saved.getDriver());
        }
        if (saved.getVehicle() != null) {
            complianceService.updateComplianceStatus(saved.getVehicle());
            vehicleRepository.save(saved.getVehicle());
        }
        
        // Audit log
        if (vendor != null) {
            boolean isDelegated = (saved.getDriver() != null && delegationService.hasDelegationForScope(vendor.getId(), DelegationScope.CAN_MANAGE_DRIVERS)) ||
                                 (saved.getVehicle() != null && delegationService.hasDelegationForScope(vendor.getId(), DelegationScope.CAN_MANAGE_VEHICLES));
            String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
            String entityType = saved.getDriver() != null ? "Driver" : "Vehicle";
            Long entityId = saved.getDriver() != null ? saved.getDriver().getId() : saved.getVehicle().getId();
            
            if (isDelegated) {
                DelegationScope scope = saved.getDriver() != null ? DelegationScope.CAN_MANAGE_DRIVERS : DelegationScope.CAN_MANAGE_VEHICLES;
                Vendor superVendor = delegationService.getSuperVendorForDelegation(vendor.getId(), scope);
                auditLogService.logDelegatedAction("UPLOAD_DOCUMENT", entityType, entityId,
                        currentUser, vendor, superVendor,
                        "Uploaded document: " + saved.getType() + " for " + entityType.toLowerCase(), ipAddress);
            } else {
                auditLogService.logAction("UPLOAD_DOCUMENT", entityType, entityId,
                        currentUser, vendor, "Uploaded document: " + saved.getType() + " for " + entityType.toLowerCase(),
                        false, ipAddress);
            }
        }
        
        return saved;
    }
    
    public Document getDocumentById(Long id) {
        return documentRepository.findById(id)
            .orElseThrow(() -> new RuntimeException("Document not found"));
    }
    
    public List<Document> getDocumentsByDriver(Long driverId) {
        return documentRepository.findByDriverId(driverId);
    }
    
    public List<Document> getDocumentsByVehicle(Long vehicleId) {
        return documentRepository.findByVehicleId(vehicleId);
    }
    
    @Transactional
    @CacheEvict(value = "dashboard", allEntries = true)
    public Document updateDocumentStatus(Long id, DocumentStatus status, HttpServletRequest request) {
        Document document = getDocumentById(id);
        User currentUser = securityUtil.getCurrentUser();
        Vendor vendor = null;
        
        if (document.getDriver() != null) {
            vendor = document.getDriver().getVendor();
            // Check delegation permission for approving driver documents
            if (status == DocumentStatus.APPROVED && !securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
                boolean isOwnVendor = currentUser.getVendor() != null && 
                    currentUser.getVendor().getId().equals(vendor.getId());
                boolean isChildVendor = currentUser.getVendor() != null && 
                    vendor.getParentVendor() != null && 
                    vendor.getParentVendor().getId().equals(currentUser.getVendor().getId());
                
                if (!isOwnVendor && !isChildVendor) {
                    // For other vendors, delegation is required
                    if (!securityUtil.hasPermission(DelegationScope.CAN_APPROVE_DOCUMENTS)) {
                        throw new RuntimeException("You do not have permission to approve documents for this vendor. Delegation required.");
                    }
                }
            }
        }
        
        if (document.getVehicle() != null) {
            vendor = document.getVehicle().getVendor();
            // Check delegation permission for approving vehicle documents
            if (status == DocumentStatus.APPROVED && !securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
                boolean isOwnVendor = currentUser.getVendor() != null && 
                    currentUser.getVendor().getId().equals(vendor.getId());
                boolean isChildVendor = currentUser.getVendor() != null && 
                    vendor.getParentVendor() != null && 
                    vendor.getParentVendor().getId().equals(currentUser.getVendor().getId());
                
                if (!isOwnVendor && !isChildVendor) {
                    // For other vendors, delegation is required
                    if (!securityUtil.hasPermission(DelegationScope.CAN_APPROVE_DOCUMENTS)) {
                        throw new RuntimeException("You do not have permission to approve documents for this vendor. Delegation required.");
                    }
                }
            }
        }
        
        document.setStatus(status);
        Document saved = documentRepository.save(document);
        
        // Update compliance status
        if (saved.getDriver() != null) {
            complianceService.updateComplianceStatus(saved.getDriver());
            driverRepository.save(saved.getDriver());
        }
        if (saved.getVehicle() != null) {
            complianceService.updateComplianceStatus(saved.getVehicle());
            vehicleRepository.save(saved.getVehicle());
        }
        
        // Audit log
        if (vendor != null) {
            boolean isDelegated = delegationService.hasDelegationForScope(vendor.getId(), DelegationScope.CAN_APPROVE_DOCUMENTS);
            String ipAddress = request != null ? auditLogService.getClientIpAddress(request) : "unknown";
            String entityType = saved.getDriver() != null ? "Driver" : "Vehicle";
            Long entityId = saved.getDriver() != null ? saved.getDriver().getId() : saved.getVehicle().getId();
            
            if (isDelegated && status == DocumentStatus.APPROVED) {
                Vendor superVendor = delegationService.getSuperVendorForDelegation(vendor.getId(), DelegationScope.CAN_APPROVE_DOCUMENTS);
                auditLogService.logDelegatedAction("APPROVE_DOCUMENT", entityType, entityId,
                        currentUser, vendor, superVendor,
                        "Approved document: " + saved.getType() + " for " + entityType.toLowerCase(), ipAddress);
            } else {
                auditLogService.logAction("UPDATE_DOCUMENT_STATUS", entityType, entityId,
                        currentUser, vendor, "Updated document status to " + status + " for " + saved.getType(),
                        false, ipAddress);
            }
        }
        
        return saved;
    }
    
    @Transactional
    public void markExpiredDocuments() {
        LocalDate today = LocalDate.now();
        List<Document> expiredDocs = documentRepository.findExpiredDocuments(today);
        
        for (Document doc : expiredDocs) {
            doc.setStatus(DocumentStatus.EXPIRED);
            documentRepository.save(doc);
            
            // Update compliance status
            if (doc.getDriver() != null) {
                complianceService.updateComplianceStatus(doc.getDriver());
                driverRepository.save(doc.getDriver());
            }
            if (doc.getVehicle() != null) {
                complianceService.updateComplianceStatus(doc.getVehicle());
                vehicleRepository.save(doc.getVehicle());
            }
        }
    }
    
    public List<Document> getPendingDocuments() {
        return documentRepository.findByStatus(DocumentStatus.PENDING);
    }
}

