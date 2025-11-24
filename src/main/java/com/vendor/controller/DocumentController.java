package com.vendor.controller;

import com.vendor.entity.Document;
import com.vendor.entity.DocumentStatus;
import com.vendor.service.DocumentService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/documents")
@RequiredArgsConstructor
public class DocumentController {
    
    private final DocumentService documentService;
    
    @PostMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<Document> uploadDocument(@Valid @RequestBody Document document,
                                                    @RequestParam(required = false) Long driverId,
                                                    @RequestParam(required = false) Long vehicleId,
                                                    HttpServletRequest request) {
        Document saved = documentService.uploadDocument(document, driverId, vehicleId, request);
        return ResponseEntity.ok(saved);
    }
    
    @GetMapping("/{id}")
    public ResponseEntity<Document> getDocument(@PathVariable Long id) {
        Document document = documentService.getDocumentById(id);
        return ResponseEntity.ok(document);
    }
    
    @GetMapping("/driver/{driverId}")
    public ResponseEntity<List<Document>> getDocumentsByDriver(@PathVariable Long driverId) {
        List<Document> documents = documentService.getDocumentsByDriver(driverId);
        return ResponseEntity.ok(documents);
    }
    
    @GetMapping("/vehicle/{vehicleId}")
    public ResponseEntity<List<Document>> getDocumentsByVehicle(@PathVariable Long vehicleId) {
        List<Document> documents = documentService.getDocumentsByVehicle(vehicleId);
        return ResponseEntity.ok(documents);
    }
    
    @PatchMapping("/{id}/status")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<Document> updateDocumentStatus(@PathVariable Long id, 
                                                          @RequestParam DocumentStatus status,
                                                          HttpServletRequest request) {
        Document updated = documentService.updateDocumentStatus(id, status, request);
        return ResponseEntity.ok(updated);
    }
    
    @GetMapping("/pending")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<List<Document>> getPendingDocuments() {
        List<Document> documents = documentService.getPendingDocuments();
        return ResponseEntity.ok(documents);
    }
}

