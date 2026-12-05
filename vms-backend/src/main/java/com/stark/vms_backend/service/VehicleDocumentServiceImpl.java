package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.VehicleDocumentResponse;
import com.stark.vms_backend.entity.DocumentType;
import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleDocument;
import com.stark.vms_backend.exception.InvalidFileUploadException;
import com.stark.vms_backend.exception.VehicleDocumentNotFoundException;
import com.stark.vms_backend.exception.VehicleNotFoundException;
import com.stark.vms_backend.repository.VehicleDocumentRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;

@Service
@Transactional
public class VehicleDocumentServiceImpl implements VehicleDocumentService {

    public static final long MAX_FILE_SIZE_BYTES = 10L * 1024 * 1024;
    private static final Set<String> ALLOWED_CONTENT_TYPES = Set.of(
            "application/pdf",
            "image/png",
            "image/jpeg",
            "image/jpg",
            "image/webp");

    private final VehicleDocumentRepository documentRepository;
    private final VehicleRepository vehicleRepository;
    private final DocumentExpiryEvaluator expiryEvaluator;

    public VehicleDocumentServiceImpl(
            VehicleDocumentRepository documentRepository,
            VehicleRepository vehicleRepository,
            DocumentExpiryEvaluator expiryEvaluator) {
        this.documentRepository = documentRepository;
        this.vehicleRepository = vehicleRepository;
        this.expiryEvaluator = expiryEvaluator;
    }

    @Override
    public VehicleDocumentResponse upload(
            Long vehicleId,
            DocumentType documentType,
            LocalDate expiryDate,
            String title,
            MultipartFile file) {
        if (documentType == null) {
            throw new InvalidFileUploadException("Document type is required");
        }
        if (expiryDate == null) {
            throw new InvalidFileUploadException("Expiry date is required");
        }
        if (file == null || file.isEmpty()) {
            throw new InvalidFileUploadException("Uploaded file must not be empty");
        }
        if (file.getSize() > MAX_FILE_SIZE_BYTES) {
            throw new InvalidFileUploadException("File size must not exceed 10 MB");
        }

        String contentType = resolveContentType(file);
        if (!ALLOWED_CONTENT_TYPES.contains(contentType)) {
            throw new InvalidFileUploadException("Only PDF, PNG, JPG, and WEBP files are allowed");
        }

        Vehicle vehicle = vehicleRepository.findById(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        byte[] bytes;
        try {
            bytes = file.getBytes();
        } catch (IOException e) {
            throw new InvalidFileUploadException("Failed to read uploaded file");
        }

        VehicleDocument doc = new VehicleDocument();
        doc.setVehicle(vehicle);
        doc.setDocumentType(documentType);
        doc.setTitle(title != null && !title.isBlank() ? title.trim() : null);
        doc.setFileName(sanitizeFileName(file.getOriginalFilename()));
        doc.setContentType(contentType);
        doc.setFileSize(file.getSize());
        doc.setFileData(bytes);
        doc.setExpiryDate(expiryDate);
        doc.setUploadedAt(Instant.now());

        return toResponse(documentRepository.save(doc));
    }

    @Override
    @Transactional(readOnly = true)
    public List<VehicleDocumentResponse> listByVehicle(Long vehicleId) {
        if (!vehicleRepository.existsById(vehicleId)) {
            throw new VehicleNotFoundException(vehicleId);
        }
        return documentRepository.findByVehicleIdOrderByExpiryDateAscIdDesc(vehicleId).stream()
                .map(this::toResponse)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public DocumentDownload getFileForDownload(Long id) {
        VehicleDocument doc = documentRepository.findById(id)
                .orElseThrow(() -> new VehicleDocumentNotFoundException(id));
        return new DocumentDownload(doc.getFileName(), doc.getContentType(), doc.getFileData());
    }

    @Override
    public void delete(Long id) {
        if (!documentRepository.existsById(id)) {
            throw new VehicleDocumentNotFoundException(id);
        }
        documentRepository.deleteById(id);
    }

    private String resolveContentType(MultipartFile file) {
        String raw = file.getContentType();
        if (raw != null && !raw.isBlank()) {
            String normalized = raw.trim().toLowerCase();
            if (ALLOWED_CONTENT_TYPES.contains(normalized)) {
                return normalized;
            }
        }
        String name = file.getOriginalFilename();
        if (name != null) {
            String lower = name.toLowerCase();
            if (lower.endsWith(".pdf")) return "application/pdf";
            if (lower.endsWith(".png")) return "image/png";
            if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return "image/jpeg";
            if (lower.endsWith(".webp")) return "image/webp";
        }
        return raw != null ? raw.trim().toLowerCase() : "application/octet-stream";
    }

    private String sanitizeFileName(String original) {
        if (original == null || original.isBlank()) {
            return "document";
        }
        String normalized = original.replace('\\', '/');
        int idx = normalized.lastIndexOf('/');
        String base = idx >= 0 ? normalized.substring(idx + 1) : normalized;
        return base.isBlank() ? "document" : base.trim();
    }

    private VehicleDocumentResponse toResponse(VehicleDocument doc) {
        return new VehicleDocumentResponse(
                doc.getId(),
                doc.getVehicle().getId(),
                doc.getVehicle().getVehicleNumber(),
                doc.getDocumentType(),
                doc.getTitle(),
                doc.getFileName(),
                doc.getContentType(),
                doc.getFileSize(),
                doc.getExpiryDate(),
                expiryEvaluator.evaluate(doc.getExpiryDate()),
                doc.getUploadedAt());
    }
}

