package com.stark.vms_backend.dto;

import com.stark.vms_backend.entity.DocumentExpiryStatus;
import com.stark.vms_backend.entity.DocumentType;

import java.time.Instant;
import java.time.LocalDate;

public record VehicleDocumentResponse(
        Long id,
        Long vehicleId,
        String vehicleNumber,
        DocumentType documentType,
        String title,
        String fileName,
        String contentType,
        long fileSize,
        LocalDate expiryDate,
        DocumentExpiryStatus expiryStatus,
        Instant uploadedAt) {
}

