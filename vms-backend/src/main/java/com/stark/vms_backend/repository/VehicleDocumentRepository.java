package com.stark.vms_backend.repository;

import com.stark.vms_backend.entity.VehicleDocument;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;

@Repository
public interface VehicleDocumentRepository extends JpaRepository<VehicleDocument, Long> {

    List<VehicleDocument> findByVehicleIdOrderByExpiryDateAscIdDesc(Long vehicleId);

    void deleteByVehicleId(Long vehicleId);

    long countByExpiryDateBefore(LocalDate date);

    long countByExpiryDateBetween(LocalDate start, LocalDate end);

    List<VehicleDocument> findTop5ByExpiryDateLessThanEqualOrderByExpiryDateAsc(LocalDate cutoff);
}

