package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.VehicleDocumentResponse;
import com.stark.vms_backend.entity.DocumentType;
import org.springframework.web.multipart.MultipartFile;

import java.time.LocalDate;
import java.util.List;

public interface VehicleDocumentService {

    record DocumentDownload(String fileName, String contentType, byte[] data) {
    }

    VehicleDocumentResponse upload(
            Long vehicleId,
            DocumentType documentType,
            LocalDate expiryDate,
            String title,
            MultipartFile file);

    List<VehicleDocumentResponse> listByVehicle(Long vehicleId);

    DocumentDownload getFileForDownload(Long id);

    void delete(Long id);
}

