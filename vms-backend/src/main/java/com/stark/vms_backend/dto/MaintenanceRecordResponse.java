package com.stark.vms_backend.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record MaintenanceRecordResponse(
        Long id,
        Long vehicleId,
        String vehicleNumber,
        LocalDate serviceDate,
        String maintenanceType,
        BigDecimal cost,
        String workshop,
        String notes) {
}

