package com.stark.vms_backend.dto;

import java.time.LocalDate;

public record DriverResponse(
        Long id,
        String name,
        String phone,
        String licenseNumber,
        LocalDate licenseExpiry,
        String notes) {
}

