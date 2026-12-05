package com.stark.vms_backend.controller;

import com.stark.vms_backend.config.SecurityConfig;
import com.stark.vms_backend.dto.MaintenanceRecordRequest;
import com.stark.vms_backend.dto.MaintenanceRecordResponse;
import com.stark.vms_backend.exception.GlobalExceptionHandler;
import com.stark.vms_backend.exception.MaintenanceRecordNotFoundException;
import com.stark.vms_backend.exception.VehicleNotFoundException;
import com.stark.vms_backend.service.MaintenanceService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.ObjectMapper;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;
import static org.hamcrest.Matchers.notNullValue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(MaintenanceController.class)
@Import({GlobalExceptionHandler.class, SecurityConfig.class})
@TestPropertySource(properties = "app.jwt.secret=test-only-secret-key-at-least-32-chars-long")
class MaintenanceControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private MaintenanceService maintenanceService;

    @Test
    void listByVehicle_unauthenticated_returns401() throws Exception {
        mockMvc.perform(get("/api/vehicles/1/maintenance"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @WithMockUser
    void createForVehicle_valid_returns201() throws Exception {
        var req = new MaintenanceRecordRequest(
                LocalDate.of(2026, 5, 10), "Oil Change", new BigDecimal("150.00"), "Apex Auto", "5W-30");
        var res = new MaintenanceRecordResponse(
                10L, 1L, "ABC-123", LocalDate.of(2026, 5, 10), "Oil Change", new BigDecimal("150.00"), "Apex Auto", "5W-30");

        when(maintenanceService.createForVehicle(eq(1L), any(MaintenanceRecordRequest.class))).thenReturn(res);

        mockMvc.perform(post("/api/vehicles/1/maintenance")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id", is(10)))
                .andExpect(jsonPath("$.vehicleId", is(1)))
                .andExpect(jsonPath("$.maintenanceType", is("Oil Change")));
    }

    @Test
    @WithMockUser
    void createForVehicle_invalid_returns400WithFieldErrors() throws Exception {
        var invalid = new MaintenanceRecordRequest(null, "", new BigDecimal("-1.00"), "", null);

        mockMvc.perform(post("/api/vehicles/1/maintenance")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(invalid)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fieldErrors.serviceDate", notNullValue()))
                .andExpect(jsonPath("$.fieldErrors.maintenanceType", notNullValue()))
                .andExpect(jsonPath("$.fieldErrors.cost", notNullValue()))
                .andExpect(jsonPath("$.fieldErrors.workshop", notNullValue()));
    }

    @Test
    @WithMockUser
    void listByVehicle_missingVehicle_returns404() throws Exception {
        when(maintenanceService.listByVehicle(99L)).thenThrow(new VehicleNotFoundException(99L));

        mockMvc.perform(get("/api/vehicles/99/maintenance"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.status", is(404)));
    }

    @Test
    @WithMockUser
    void listByVehicle_existing_returns200() throws Exception {
        var res = new MaintenanceRecordResponse(
                10L, 1L, "ABC-123", LocalDate.of(2026, 5, 10), "Oil Change", new BigDecimal("150.00"), "Apex Auto", null);
        when(maintenanceService.listByVehicle(1L)).thenReturn(List.of(res));

        mockMvc.perform(get("/api/vehicles/1/maintenance"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].id", is(10)));
    }

    @Test
    @WithMockUser
    void update_valid_returns200() throws Exception {
        var req = new MaintenanceRecordRequest(
                LocalDate.of(2026, 5, 12), "Brake Service", new BigDecimal("300.00"), "Apex Auto", null);
        var res = new MaintenanceRecordResponse(
                10L, 1L, "ABC-123", LocalDate.of(2026, 5, 12), "Brake Service", new BigDecimal("300.00"), "Apex Auto", null);
        when(maintenanceService.update(eq(10L), any(MaintenanceRecordRequest.class))).thenReturn(res);

        mockMvc.perform(put("/api/maintenance/10")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.maintenanceType", is("Brake Service")));
    }

    @Test
    @WithMockUser
    void delete_missing_returns404() throws Exception {
        doThrow(new MaintenanceRecordNotFoundException(99L)).when(maintenanceService).delete(99L);

        mockMvc.perform(delete("/api/maintenance/99"))
                .andExpect(status().isNotFound());
    }

    @Test
    @WithMockUser
    void delete_existing_returns204() throws Exception {
        mockMvc.perform(delete("/api/maintenance/10"))
                .andExpect(status().isNoContent());
    }
}

