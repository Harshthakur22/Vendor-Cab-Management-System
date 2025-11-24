package com.vendor.repository;

import com.vendor.entity.Vendor;
import com.vendor.entity.VendorType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface VendorRepository extends JpaRepository<Vendor, Long> {
    
    Optional<Vendor> findByName(String name);
    
    List<Vendor> findByParentVendorId(Long parentVendorId);
    
    List<Vendor> findByType(VendorType type);
    
    List<Vendor> findByActiveTrue();
    
    @Query("SELECT v FROM Vendor v WHERE v.parentVendor.id = :parentId")
    List<Vendor> findChildrenByParentId(@Param("parentId") Long parentId);
    
    @Query("SELECT v FROM Vendor v WHERE v.type = 'SUPER'")
    List<Vendor> findAllSuperVendors();
    
    @Query("SELECT COUNT(v) FROM Vendor v WHERE v.type = :type")
    Long countByType(@Param("type") VendorType type);
}

