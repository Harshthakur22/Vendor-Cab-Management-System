package com.vendor.repository;

import com.vendor.entity.Document;
import com.vendor.entity.DocumentStatus;
import com.vendor.entity.DocumentType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

@Repository
public interface DocumentRepository extends JpaRepository<Document, Long> {
    
    List<Document> findByDriverId(Long driverId);
    
    List<Document> findByVehicleId(Long vehicleId);
    
    List<Document> findByStatus(DocumentStatus status);
    
    @Query("SELECT d FROM Document d WHERE d.expiryDate < :date AND d.status != 'EXPIRED'")
    List<Document> findExpiredDocuments(@Param("date") LocalDate date);
    
    @Query("SELECT d FROM Document d WHERE d.driver.id = :driverId AND d.type = :type")
    Optional<Document> findByDriverIdAndType(@Param("driverId") Long driverId, @Param("type") DocumentType type);
    
    @Query("SELECT d FROM Document d WHERE d.vehicle.id = :vehicleId AND d.type = :type")
    Optional<Document> findByVehicleIdAndType(@Param("vehicleId") Long vehicleId, @Param("type") DocumentType type);
    
    @Query("SELECT COUNT(d) FROM Document d WHERE d.status = 'PENDING'")
    Long countPendingDocuments();
}

