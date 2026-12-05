package com.stark.vms_backend.dto;

import com.stark.vms_backend.entity.VehicleStatus;

public record VehicleResponse(
        Long id,
        String vehicleNumber,
        String company,
        String type,
        String brand,
        String model,
        VehicleStatus status,
        Long driverId,
        String driverName) {

    public VehicleResponse(
            Long id,
            String vehicleNumber,
            String company,
            String type,
            String brand,
            String model,
            VehicleStatus status) {
        this(id, vehicleNumber, company, type, brand, model, status, null, null);
    }
}
