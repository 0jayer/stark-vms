package com.stark.vms_backend.dto;

import com.stark.vms_backend.entity.VehicleStatus;

public record VehicleResponse(
        Long id,
        String vehicleNumber,
        String company,
        String type,
        String brand,
        String model,
        VehicleStatus status) {
}
