package com.vendor.repository;

import com.vendor.entity.Vehicle;
import com.vendor.entity.VehicleStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface VehicleRepository extends JpaRepository<Vehicle, Long> {
    
    Optional<Vehicle> findByRegistrationNumber(String registrationNumber);
    
    List<Vehicle> findByVendorId(Long vendorId);
    
    List<Vehicle> findByStatus(VehicleStatus status);
    
    @Query("SELECT v FROM Vehicle v WHERE v.vendor.id = :vendorId AND v.status = :status")
    List<Vehicle> findByVendorIdAndStatus(@Param("vendorId") Long vendorId, @Param("status") VehicleStatus status);
    
    @Query("SELECT COUNT(v) FROM Vehicle v WHERE v.status = :status")
    Long countByStatus(@Param("status") VehicleStatus status);
    
    @Query("SELECT COUNT(v) FROM Vehicle v WHERE v.compliant = false")
    Long countNonCompliant();
}

