package com.stark.vms_backend.controller;

import com.stark.vms_backend.config.SecurityConfig;
import com.stark.vms_backend.dto.VehicleDocumentResponse;
import com.stark.vms_backend.entity.DocumentExpiryStatus;
import com.stark.vms_backend.entity.DocumentType;
import com.stark.vms_backend.exception.GlobalExceptionHandler;
import com.stark.vms_backend.exception.InvalidFileUploadException;
import com.stark.vms_backend.exception.VehicleDocumentNotFoundException;
import com.stark.vms_backend.service.VehicleDocumentService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(VehicleDocumentController.class)
@Import({GlobalExceptionHandler.class, SecurityConfig.class})
@TestPropertySource(properties = "app.jwt.secret=test-only-secret-key-at-least-32-chars-long")
class VehicleDocumentControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private VehicleDocumentService documentService;

    @Test
    void listByVehicle_unauthenticated_returns401() throws Exception {
        mockMvc.perform(get("/api/vehicles/1/documents"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @WithMockUser
    void upload_validMultipart_returns201() throws Exception {
        MockMultipartFile file = new MockMultipartFile(
                "file", "insurance.pdf", "application/pdf", new byte[] {1, 2, 3});
        var res = new VehicleDocumentResponse(
                10L, 1L, "ABC-123", DocumentType.INSURANCE, "Policy",
                "insurance.pdf", "application/pdf", 3L,
                LocalDate.of(2027, 5, 1), DocumentExpiryStatus.VALID, Instant.now());

        when(documentService.upload(
                eq(1L), eq(DocumentType.INSURANCE), eq(LocalDate.of(2027, 5, 1)), eq("Policy"), any()))
                .thenReturn(res);

        mockMvc.perform(multipart("/api/vehicles/1/documents")
                        .file(file)
                        .param("documentType", "INSURANCE")
                        .param("expiryDate", "2027-05-01")
                        .param("title", "Policy"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id", is(10)))
                .andExpect(jsonPath("$.documentType", is("INSURANCE")))
                .andExpect(jsonPath("$.expiryStatus", is("VALID")));
    }

    @Test
    @WithMockUser
    void upload_invalidFile_returns400() throws Exception {
        MockMultipartFile file = new MockMultipartFile(
                "file", "bad.exe", "application/octet-stream", new byte[] {1});
        when(documentService.upload(any(), any(), any(), any(), any()))
                .thenThrow(new InvalidFileUploadException("Only PDF, PNG, JPG, and WEBP files are allowed"));

        mockMvc.perform(multipart("/api/vehicles/1/documents")
                        .file(file)
                        .param("documentType", "OTHER")
                        .param("expiryDate", "2027-05-01"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status", is(400)));
    }

    @Test
    @WithMockUser
    void listByVehicle_returns200() throws Exception {
        var res = new VehicleDocumentResponse(
                10L, 1L, "ABC-123", DocumentType.TAX_TOKEN, null,
                "tax.png", "image/png", 50L,
                LocalDate.of(2026, 6, 1), DocumentExpiryStatus.EXPIRING_SOON, Instant.now());
        when(documentService.listByVehicle(1L)).thenReturn(List.of(res));

        mockMvc.perform(get("/api/vehicles/1/documents"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].expiryStatus", is("EXPIRING_SOON")));
    }

    @Test
    @WithMockUser
    void download_existing_returnsBytesAndDisposition() throws Exception {
        byte[] data = new byte[] {10, 20, 30};
        when(documentService.getFileForDownload(10L))
                .thenReturn(new VehicleDocumentService.DocumentDownload("insurance.pdf", "application/pdf", data));

        mockMvc.perform(get("/api/documents/10/download"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.APPLICATION_PDF))
                .andExpect(header().string(HttpHeaders.CONTENT_DISPOSITION, containsString("insurance.pdf")))
                .andExpect(content().bytes(data));
    }

    @Test
    @WithMockUser
    void download_missing_returns404() throws Exception {
        when(documentService.getFileForDownload(99L))
                .thenThrow(new VehicleDocumentNotFoundException(99L));

        mockMvc.perform(get("/api/documents/99/download"))
                .andExpect(status().isNotFound());
    }

    @Test
    @WithMockUser
    void delete_missing_returns404() throws Exception {
        doThrow(new VehicleDocumentNotFoundException(99L)).when(documentService).delete(99L);

        mockMvc.perform(delete("/api/documents/99"))
                .andExpect(status().isNotFound());
    }

    @Test
    @WithMockUser
    void delete_existing_returns204() throws Exception {
        mockMvc.perform(delete("/api/documents/10"))
                .andExpect(status().isNoContent());
    }
}

