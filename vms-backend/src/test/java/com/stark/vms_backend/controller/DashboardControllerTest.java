package com.stark.vms_backend.controller;

import com.stark.vms_backend.config.SecurityConfig;
import com.stark.vms_backend.dto.DashboardSummaryResponse;
import com.stark.vms_backend.dto.MaintenanceRecordResponse;
import com.stark.vms_backend.dto.VehicleDocumentResponse;
import com.stark.vms_backend.entity.DocumentExpiryStatus;
import com.stark.vms_backend.entity.DocumentType;
import com.stark.vms_backend.exception.GlobalExceptionHandler;
import com.stark.vms_backend.service.DashboardService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.test.context.support.WithAnonymousUser;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(DashboardController.class)
@Import({GlobalExceptionHandler.class, SecurityConfig.class})
@TestPropertySource(properties = "app.jwt.secret=test-only-secret-key-at-least-32-chars-long")
class DashboardControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private DashboardService dashboardService;

    @Test
    @WithMockUser
    void getSummary_authenticated_returns200WithJsonShape() throws Exception {
        VehicleDocumentResponse doc = new VehicleDocumentResponse(
                10L, 1L, "ABC-123", DocumentType.INSURANCE, "Policy",
                "policy.pdf", "application/pdf", 2048L,
                LocalDate.of(2026, 12, 1), DocumentExpiryStatus.EXPIRED,
                Instant.parse("2026-01-01T00:00:00Z"));
        MaintenanceRecordResponse maint = new MaintenanceRecordResponse(
                20L, 1L, "ABC-123", LocalDate.of(2026, 11, 20),
                "Oil Change", new BigDecimal("150.50"), "AutoCare", "Synthetic");

        DashboardSummaryResponse summary = new DashboardSummaryResponse(
                10L, 6L, 3L, 1L, 5L, 1L, 2L, 4L,
                new BigDecimal("1250.75"),
                List.of(doc),
                List.of(maint));

        when(dashboardService.getSummary()).thenReturn(summary);

        mockMvc.perform(get("/api/dashboard/summary"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalVehicles", is(10)))
                .andExpect(jsonPath("$.activeVehicles", is(6)))
                .andExpect(jsonPath("$.maintenanceVehicles", is(3)))
                .andExpect(jsonPath("$.inactiveVehicles", is(1)))
                .andExpect(jsonPath("$.totalDrivers", is(5)))
                .andExpect(jsonPath("$.expiredDocuments", is(1)))
                .andExpect(jsonPath("$.expiringSoonDocuments", is(2)))
                .andExpect(jsonPath("$.totalMaintenanceRecords", is(4)))
                .andExpect(jsonPath("$.totalMaintenanceCost", is(1250.75)))
                .andExpect(jsonPath("$.urgentDocuments", hasSize(1)))
                .andExpect(jsonPath("$.urgentDocuments[0].vehicleNumber", is("ABC-123")))
                .andExpect(jsonPath("$.urgentDocuments[0].expiryStatus", is("EXPIRED")))
                .andExpect(jsonPath("$.recentMaintenance", hasSize(1)))
                .andExpect(jsonPath("$.recentMaintenance[0].maintenanceType", is("Oil Change")));
    }

    @Test
    @WithAnonymousUser
    void getSummary_unauthenticated_returns401() throws Exception {
        mockMvc.perform(get("/api/dashboard/summary"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.status", is(401)));
    }
}

