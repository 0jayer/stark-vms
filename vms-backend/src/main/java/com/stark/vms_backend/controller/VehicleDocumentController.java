package com.stark.vms_backend.controller;

import com.stark.vms_backend.dto.VehicleDocumentResponse;
import com.stark.vms_backend.entity.DocumentType;
import com.stark.vms_backend.service.VehicleDocumentService;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api")
public class VehicleDocumentController {

    private final VehicleDocumentService documentService;

    public VehicleDocumentController(VehicleDocumentService documentService) {
        this.documentService = documentService;
    }

    @PostMapping(value = "/vehicles/{vehicleId}/documents", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<VehicleDocumentResponse> upload(
            @PathVariable Long vehicleId,
            @RequestParam DocumentType documentType,
            @RequestParam LocalDate expiryDate,
            @RequestParam(required = false) String title,
            @RequestPart("file") MultipartFile file) {
        VehicleDocumentResponse response = documentService.upload(vehicleId, documentType, expiryDate, title, file);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @GetMapping("/vehicles/{vehicleId}/documents")
    public ResponseEntity<List<VehicleDocumentResponse>> listByVehicle(@PathVariable Long vehicleId) {
        return ResponseEntity.ok(documentService.listByVehicle(vehicleId));
    }

    @GetMapping("/documents/{id}/download")
    public ResponseEntity<byte[]> download(@PathVariable Long id) {
        VehicleDocumentService.DocumentDownload download = documentService.getFileForDownload(id);
        MediaType mediaType = MediaType.parseMediaType(download.contentType());
        ContentDisposition disposition = ContentDisposition.attachment()
                .filename(download.fileName(), StandardCharsets.UTF_8)
                .build();

        return ResponseEntity.ok()
                .contentType(mediaType)
                .header(HttpHeaders.CONTENT_DISPOSITION, disposition.toString())
                .body(download.data());
    }

    @DeleteMapping("/documents/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        documentService.delete(id);
        return ResponseEntity.noContent().build();
    }
}

