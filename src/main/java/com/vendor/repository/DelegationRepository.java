package com.vendor.repository;

import com.vendor.entity.Delegation;
import com.vendor.entity.DelegationScope;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface DelegationRepository extends JpaRepository<Delegation, Long> {
    
    List<Delegation> findBySuperVendorId(Long superVendorId);
    
    List<Delegation> findByDelegatedVendorId(Long delegatedVendorId);
    
    Optional<Delegation> findBySuperVendorIdAndDelegatedVendorId(Long superVendorId, Long delegatedVendorId);
    
    @Query("SELECT d FROM Delegation d WHERE d.superVendor.id = :superVendorId AND d.active = true")
    List<Delegation> findActiveDelegationsBySuperVendor(@Param("superVendorId") Long superVendorId);
    
    @Query("SELECT d FROM Delegation d WHERE d.delegatedVendor.id = :delegatedVendorId AND d.active = true")
    List<Delegation> findActiveDelegationsByDelegatedVendor(@Param("delegatedVendorId") Long delegatedVendorId);
}

