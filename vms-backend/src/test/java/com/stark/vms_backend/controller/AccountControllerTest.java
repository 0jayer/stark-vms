package com.stark.vms_backend.controller;

import com.stark.vms_backend.config.SecurityConfig;
import com.stark.vms_backend.dto.AccountResponse;
import com.stark.vms_backend.dto.ChangePasswordRequest;
import com.stark.vms_backend.exception.GlobalExceptionHandler;
import com.stark.vms_backend.exception.InvalidCurrentPasswordException;
import com.stark.vms_backend.service.AccountService;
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

import static org.hamcrest.Matchers.is;
import static org.hamcrest.Matchers.notNullValue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doNothing;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(AccountController.class)
@Import({GlobalExceptionHandler.class, SecurityConfig.class})
@TestPropertySource(properties = "app.jwt.secret=test-only-secret-key-at-least-32-chars-long")
class AccountControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private AccountService accountService;

    @Test
    @WithMockUser(username = "jdoe")
    void getCurrentUser_authenticated_returns200WithAccount() throws Exception {
        when(accountService.getCurrentUser("jdoe"))
                .thenReturn(new AccountResponse(7L, "jdoe", "jdoe@example.com"));

        mockMvc.perform(get("/api/account"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id", is(7)))
                .andExpect(jsonPath("$.username", is("jdoe")))
                .andExpect(jsonPath("$.email", is("jdoe@example.com")));
    }

    @Test
    void getCurrentUser_unauthenticated_returns401() throws Exception {
        mockMvc.perform(get("/api/account"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.status", is(401)));
    }

    @Test
    @WithMockUser(username = "jdoe")
    void changePassword_validRequest_returns200() throws Exception {
        doNothing().when(accountService).changePassword(eq("jdoe"), any(ChangePasswordRequest.class));

        mockMvc.perform(put("/api/account/password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ChangePasswordRequest("oldPass1", "newPass1"))))
                .andExpect(status().isOk());

        verify(accountService).changePassword(eq("jdoe"), any(ChangePasswordRequest.class));
    }

    @Test
    @WithMockUser(username = "jdoe")
    void changePassword_wrongCurrentPassword_returns400() throws Exception {
        doThrow(new InvalidCurrentPasswordException())
                .when(accountService).changePassword(eq("jdoe"), any(ChangePasswordRequest.class));

        mockMvc.perform(put("/api/account/password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ChangePasswordRequest("wrongPass", "newPass1"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status", is(400)))
                .andExpect(jsonPath("$.message", is("Current password is incorrect")));
    }

    @Test
    @WithMockUser(username = "jdoe")
    void changePassword_shortNewPassword_returns400WithFieldErrors() throws Exception {
        mockMvc.perform(put("/api/account/password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ChangePasswordRequest("oldPass1", "123"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fieldErrors.newPassword", notNullValue()));
    }
}

