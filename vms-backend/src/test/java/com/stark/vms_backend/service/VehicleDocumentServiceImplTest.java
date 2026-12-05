package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.VehicleDocumentResponse;
import com.stark.vms_backend.entity.DocumentExpiryStatus;
import com.stark.vms_backend.entity.DocumentType;
import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleDocument;
import com.stark.vms_backend.entity.VehicleStatus;
import com.stark.vms_backend.exception.InvalidFileUploadException;
import com.stark.vms_backend.exception.VehicleDocumentNotFoundException;
import com.stark.vms_backend.exception.VehicleNotFoundException;
import com.stark.vms_backend.repository.VehicleDocumentRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mock.web.MockMultipartFile;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class VehicleDocumentServiceImplTest {

    @Mock
    private VehicleDocumentRepository documentRepository;

    @Mock
    private VehicleRepository vehicleRepository;

    private VehicleDocumentServiceImpl documentService;
    private Vehicle sampleVehicle;

    @BeforeEach
    void setUp() {
        documentService = new VehicleDocumentServiceImpl(
                documentRepository, vehicleRepository, new DocumentExpiryEvaluator());
        sampleVehicle = new Vehicle(1L, "ABC-123", "Stark", "Truck", "Volvo", "FH16", VehicleStatus.ACTIVE);
    }

    @Test
    void upload_validPdf_savesAndReturnsResponse() {
        MockMultipartFile file = new MockMultipartFile(
                "file", "C:\\fakepath\\insurance.pdf", "application/pdf", new byte[] {1, 2, 3, 4});
        LocalDate expiry = LocalDate.now().plusDays(60);

        when(vehicleRepository.findById(1L)).thenReturn(Optional.of(sampleVehicle));
        when(documentRepository.save(any(VehicleDocument.class))).thenAnswer(inv -> {
            VehicleDocument d = inv.getArgument(0);
            d.setId(10L);
            return d;
        });

        VehicleDocumentResponse res = documentService.upload(
                1L, DocumentType.INSURANCE, expiry, " Annual Policy ", file);

        assertEquals(10L, res.id());
        assertEquals("insurance.pdf", res.fileName());
        assertEquals("Annual Policy", res.title());
        assertEquals(DocumentExpiryStatus.VALID, res.expiryStatus());
    }

    @Test
    void upload_emptyFile_throwsInvalidFileUploadException() {
        MockMultipartFile empty = new MockMultipartFile("file", "empty.pdf", "application/pdf", new byte[0]);

        assertThrows(InvalidFileUploadException.class, () ->
                documentService.upload(1L, DocumentType.REGISTRATION, LocalDate.now().plusDays(10), null, empty));
    }

    @Test
    void upload_unsupportedType_throwsInvalidFileUploadException() {
        MockMultipartFile exe = new MockMultipartFile("file", "run.exe", "application/octet-stream", new byte[] {1});

        assertThrows(InvalidFileUploadException.class, () ->
                documentService.upload(1L, DocumentType.OTHER, LocalDate.now().plusDays(10), null, exe));
    }

    @Test
    void upload_missingVehicle_throwsVehicleNotFoundException() {
        MockMultipartFile file = new MockMultipartFile("file", "reg.pdf", "application/pdf", new byte[] {1});
        when(vehicleRepository.findById(99L)).thenReturn(Optional.empty());

        assertThrows(VehicleNotFoundException.class, () ->
                documentService.upload(99L, DocumentType.REGISTRATION, LocalDate.now().plusDays(10), null, file));
    }

    @Test
    void listByVehicle_returnsMappedDocuments() {
        VehicleDocument doc = new VehicleDocument();
        doc.setId(5L);
        doc.setVehicle(sampleVehicle);
        doc.setDocumentType(DocumentType.TAX_TOKEN);
        doc.setFileName("tax.png");
        doc.setContentType("image/png");
        doc.setFileSize(128);
        doc.setExpiryDate(LocalDate.now().minusDays(2));
        doc.setUploadedAt(Instant.now());

        when(vehicleRepository.existsById(1L)).thenReturn(true);
        when(documentRepository.findByVehicleIdOrderByExpiryDateAscIdDesc(1L)).thenReturn(List.of(doc));

        List<VehicleDocumentResponse> list = documentService.listByVehicle(1L);

        assertEquals(1, list.size());
        assertEquals(DocumentExpiryStatus.EXPIRED, list.get(0).expiryStatus());
    }

    @Test
    void getFileForDownload_missing_throwsNotFound() {
        when(documentRepository.findById(88L)).thenReturn(Optional.empty());

        assertThrows(VehicleDocumentNotFoundException.class, () -> documentService.getFileForDownload(88L));
    }

    @Test
    void delete_existing_deletesById() {
        when(documentRepository.existsById(5L)).thenReturn(true);

        documentService.delete(5L);

        verify(documentRepository).deleteById(5L);
    }
}

