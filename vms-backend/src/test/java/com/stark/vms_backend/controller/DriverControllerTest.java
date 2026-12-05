package com.stark.vms_backend.controller;

import com.stark.vms_backend.config.SecurityConfig;
import com.stark.vms_backend.dto.DriverRequest;
import com.stark.vms_backend.dto.DriverResponse;
import com.stark.vms_backend.exception.DriverNotFoundException;
import com.stark.vms_backend.exception.DuplicateLicenseNumberException;
import com.stark.vms_backend.exception.GlobalExceptionHandler;
import com.stark.vms_backend.service.DriverService;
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

import java.time.LocalDate;
import java.util.List;

import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;
import static org.hamcrest.Matchers.notNullValue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(DriverController.class)
@Import({GlobalExceptionHandler.class, SecurityConfig.class})
@TestPropertySource(properties = "app.jwt.secret=test-only-secret-key-at-least-32-chars-long")
class DriverControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private DriverService driverService;

    @Test
    @WithMockUser
    void create_validDriver_returns201() throws Exception {
        DriverRequest request = new DriverRequest(
                "Alice Smith", "555-0101", "DL-12345", LocalDate.of(2028, 5, 1), null);
        when(driverService.create(any(DriverRequest.class)))
                .thenReturn(new DriverResponse(1L, "Alice Smith", "555-0101", "DL-12345", LocalDate.of(2028, 5, 1), null));

        mockMvc.perform(post("/api/drivers")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id", is(1)))
                .andExpect(jsonPath("$.name", is("Alice Smith")));
    }

    @Test
    @WithMockUser
    void create_blankFields_returns400WithFieldErrors() throws Exception {
        mockMvc.perform(post("/api/drivers")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fieldErrors.name", notNullValue()))
                .andExpect(jsonPath("$.fieldErrors.phone", notNullValue()))
                .andExpect(jsonPath("$.fieldErrors.licenseNumber", notNullValue()))
                .andExpect(jsonPath("$.fieldErrors.licenseExpiry", notNullValue()));
    }

    @Test
    @WithMockUser
    void create_duplicateLicense_returns409() throws Exception {
        DriverRequest request = new DriverRequest(
                "Alice", "555-0101", "DL-12345", LocalDate.of(2028, 5, 1), null);
        when(driverService.create(any(DriverRequest.class)))
                .thenThrow(new DuplicateLicenseNumberException("DL-12345"));

        mockMvc.perform(post("/api/drivers")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.status", is(409)));
    }

    @Test
    @WithMockUser
    void list_returnsDriversArray() throws Exception {
        when(driverService.list()).thenReturn(List.of(
                new DriverResponse(1L, "Alice", "555-0101", "DL-1", LocalDate.of(2028, 5, 1), null)
        ));

        mockMvc.perform(get("/api/drivers"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].licenseNumber", is("DL-1")));
    }

    @Test
    @WithMockUser
    void getById_missing_returns404() throws Exception {
        when(driverService.getById(42L)).thenThrow(new DriverNotFoundException(42L));

        mockMvc.perform(get("/api/drivers/42"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.status", is(404)));
    }

    @Test
    @WithMockUser
    void delete_existing_returns204() throws Exception {
        mockMvc.perform(delete("/api/drivers/1"))
                .andExpect(status().isNoContent());
    }

    @Test
    void list_unauthenticated_returns401() throws Exception {
        mockMvc.perform(get("/api/drivers"))
                .andExpect(status().isUnauthorized());
    }
}

