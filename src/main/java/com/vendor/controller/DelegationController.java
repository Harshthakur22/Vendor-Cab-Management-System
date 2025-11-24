package com.vendor.controller;

import com.vendor.entity.Delegation;
import com.vendor.entity.DelegationScope;
import com.vendor.service.DelegationService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.Set;

@RestController
@RequestMapping("/delegations")
@RequiredArgsConstructor
public class DelegationController {
    
    private final DelegationService delegationService;
    
    @PostMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Delegation> createDelegation(@RequestParam Long superVendorId,
                                                          @RequestParam Long delegatedVendorId,
                                                          @RequestBody Set<DelegationScope> scopes) {
        Delegation delegation = delegationService.createDelegation(superVendorId, delegatedVendorId, scopes);
        return ResponseEntity.ok(delegation);
    }
    
    @GetMapping("/super-vendor/{superVendorId}")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<List<Delegation>> getDelegationsBySuperVendor(@PathVariable Long superVendorId) {
        List<Delegation> delegations = delegationService.getDelegationsBySuperVendor(superVendorId);
        return ResponseEntity.ok(delegations);
    }
    
    @GetMapping("/delegated-vendor/{delegatedVendorId}")
    public ResponseEntity<List<Delegation>> getDelegationsByDelegatedVendor(@PathVariable Long delegatedVendorId) {
        List<Delegation> delegations = delegationService.getDelegationsByDelegatedVendor(delegatedVendorId);
        return ResponseEntity.ok(delegations);
    }
    
    @GetMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<List<Delegation>> getAllDelegations() {
        List<Delegation> delegations = delegationService.getAllDelegations();
        return ResponseEntity.ok(delegations);
    }
    
    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Map<String, String>> revokeDelegation(@PathVariable Long id) {
        delegationService.revokeDelegation(id);
        return ResponseEntity.ok(Map.of("message", "Delegation revoked successfully"));
    }
}

