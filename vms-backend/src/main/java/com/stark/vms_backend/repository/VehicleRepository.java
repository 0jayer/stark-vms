package com.stark.vms_backend.repository;

import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface VehicleRepository
        extends JpaRepository<Vehicle, Long>, JpaSpecificationExecutor<Vehicle> {

    boolean existsByVehicleNumber(String vehicleNumber);

    boolean existsByVehicleNumberAndIdNot(String vehicleNumber, Long id);

    List<Vehicle> findByDriverId(Long driverId);

    long countByStatus(VehicleStatus status);
}

