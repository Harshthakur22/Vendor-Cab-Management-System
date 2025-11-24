package com.vendor.service;

import com.vendor.entity.AuditLog;
import com.vendor.entity.User;
import com.vendor.entity.Vendor;
import com.vendor.repository.AuditLogRepository;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Service
@RequiredArgsConstructor
public class AuditLogService {
    
    private final AuditLogRepository auditLogRepository;
    
    @Transactional
    public AuditLog logAction(String action, String entityType, Long entityId, 
                             User performedBy, Vendor vendor, String details, 
                             boolean onBehalfOfSuperVendor, String ipAddress) {
        AuditLog auditLog = new AuditLog();
        auditLog.setAction(action);
        auditLog.setEntityType(entityType);
        auditLog.setEntityId(entityId);
        auditLog.setPerformedBy(performedBy);
        auditLog.setVendor(vendor);
        auditLog.setDetails(details);
        auditLog.setOnBehalfOfSuperVendor(onBehalfOfSuperVendor);
        auditLog.setIpAddress(ipAddress);
        auditLog.setTimestamp(LocalDateTime.now());
        
        return auditLogRepository.save(auditLog);
    }
    
    @Transactional
    public AuditLog logDelegatedAction(String action, String entityType, Long entityId,
                                       User performedBy, Vendor vendor, Vendor superVendor,
                                       String details, String ipAddress) {
        return logAction(action, entityType, entityId, performedBy, vendor, 
                       details + " (Delegated by: " + superVendor.getName() + ")", 
                       true, ipAddress);
    }
    
    @Transactional
    public AuditLog logOverrideAction(String action, String entityType, Long entityId,
                                      User performedBy, Vendor vendor, String originalAction,
                                      String details, String ipAddress) {
        return logAction(action, entityType, entityId, performedBy, vendor,
                       "OVERRIDE: " + originalAction + " - " + details,
                       false, ipAddress);
    }
    
    public List<AuditLog> getAuditLogsByUser(Long userId) {
        return auditLogRepository.findByUserId(userId);
    }
    
    public List<AuditLog> getAuditLogsByVendor(Long vendorId) {
        return auditLogRepository.findByVendorId(vendorId);
    }
    
    public List<AuditLog> getAuditLogsByDateRange(LocalDateTime startDate, LocalDateTime endDate) {
        return auditLogRepository.findByTimestampBetween(startDate, endDate);
    }
    
    public List<AuditLog> getDelegatedActions() {
        return auditLogRepository.findDelegatedActions();
    }
    
    public List<AuditLog> getAllAuditLogs() {
        return auditLogRepository.findAll();
    }
    
    public String getClientIpAddress(HttpServletRequest request) {
        String xForwardedFor = request.getHeader("X-Forwarded-For");
        if (xForwardedFor != null && !xForwardedFor.isEmpty()) {
            return xForwardedFor.split(",")[0].trim();
        }
        String xRealIp = request.getHeader("X-Real-IP");
        if (xRealIp != null && !xRealIp.isEmpty()) {
            return xRealIp;
        }
        return request.getRemoteAddr();
    }
}

