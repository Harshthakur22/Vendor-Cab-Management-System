package com.vendor.service;

import com.vendor.entity.Delegation;
import com.vendor.entity.DelegationScope;
import com.vendor.entity.Vendor;
import com.vendor.entity.VendorType;
import com.vendor.repository.DelegationRepository;
import com.vendor.repository.VendorRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class DelegationService {
    
    private final DelegationRepository delegationRepository;
    private final VendorRepository vendorRepository;
    
    @Transactional
    public Delegation createDelegation(Long superVendorId, Long delegatedVendorId, Set<DelegationScope> scopes) {
        Vendor superVendor = vendorRepository.findById(superVendorId)
            .orElseThrow(() -> new RuntimeException("Super vendor not found"));
        
        if (superVendor.getType() != VendorType.SUPER) {
            throw new RuntimeException("Only Super Vendor can create delegations");
        }
        
        Vendor delegatedVendor = vendorRepository.findById(delegatedVendorId)
            .orElseThrow(() -> new RuntimeException("Delegated vendor not found"));
        
        // Check if delegation already exists
        Delegation existing = delegationRepository
            .findBySuperVendorIdAndDelegatedVendorId(superVendorId, delegatedVendorId)
            .orElse(null);
        
        if (existing != null) {
            existing.setActive(true);
            existing.getScopes().clear();
            existing.getScopes().addAll(scopes);
            return delegationRepository.save(existing);
        }
        
        Delegation delegation = new Delegation();
        delegation.setSuperVendor(superVendor);
        delegation.setDelegatedVendor(delegatedVendor);
        delegation.setScopes(scopes);
        delegation.setActive(true);
        
        return delegationRepository.save(delegation);
    }
    
    public List<Delegation> getDelegationsBySuperVendor(Long superVendorId) {
        return delegationRepository.findActiveDelegationsBySuperVendor(superVendorId);
    }
    
    public List<Delegation> getDelegationsByDelegatedVendor(Long delegatedVendorId) {
        return delegationRepository.findActiveDelegationsByDelegatedVendor(delegatedVendorId);
    }
    
    public List<Delegation> getAllDelegations() {
        return delegationRepository.findAll();
    }
    
    public boolean hasDelegation(Long superVendorId, Long delegatedVendorId, DelegationScope scope) {
        return delegationRepository
            .findBySuperVendorIdAndDelegatedVendorId(superVendorId, delegatedVendorId)
            .map(d -> d.hasScope(scope))
            .orElse(false);
    }
    
    /**
     * Check if a vendor has delegation from any super vendor for a specific scope
     */
    public boolean hasDelegationForScope(Long vendorId, DelegationScope scope) {
        List<Delegation> delegations = delegationRepository.findActiveDelegationsByDelegatedVendor(vendorId);
        return delegations.stream()
            .anyMatch(d -> d.hasScope(scope));
    }
    
    /**
     * Get the super vendor that has delegated a specific scope to the vendor
     */
    public Vendor getSuperVendorForDelegation(Long vendorId, DelegationScope scope) {
        List<Delegation> delegations = delegationRepository.findActiveDelegationsByDelegatedVendor(vendorId);
        return delegations.stream()
            .filter(d -> d.hasScope(scope))
            .map(Delegation::getSuperVendor)
            .findFirst()
            .orElse(null);
    }
    
    @Transactional
    public void revokeDelegation(Long delegationId) {
        Delegation delegation = delegationRepository.findById(delegationId)
            .orElseThrow(() -> new RuntimeException("Delegation not found"));
        delegation.setActive(false);
        delegationRepository.save(delegation);
    }
}

