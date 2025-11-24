package com.vendor.repository;

import com.vendor.entity.Driver;
import com.vendor.entity.DriverStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface DriverRepository extends JpaRepository<Driver, Long> {
    
    Optional<Driver> findByLicenseNumber(String licenseNumber);
    
    List<Driver> findByVendorId(Long vendorId);
    
    List<Driver> findByStatus(DriverStatus status);
    
    List<Driver> findByVehicleId(Long vehicleId);
    
    @Query("SELECT d FROM Driver d WHERE d.vendor.id = :vendorId AND d.status = :status")
    List<Driver> findByVendorIdAndStatus(@Param("vendorId") Long vendorId, @Param("status") DriverStatus status);
    
    @Query("SELECT COUNT(d) FROM Driver d WHERE d.status = :status")
    Long countByStatus(@Param("status") DriverStatus status);
    
    @Query("SELECT COUNT(d) FROM Driver d WHERE d.compliant = false")
    Long countNonCompliant();
}

