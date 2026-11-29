package com.stark.vms_backend.exception;

import com.stark.vms_backend.dto.ErrorResponse;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpInputMessage;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.mock.http.MockHttpInputMessage;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;

class GlobalExceptionHandlerTest {

    private final GlobalExceptionHandler handler = new GlobalExceptionHandler();

    @Test
    void handleApiException_usesExceptionStatusAndMessage() {
        ApiException customException = new ApiException(HttpStatus.FORBIDDEN, "Access denied") {
        };

        ResponseEntity<ErrorResponse> response = handler.handleApiException(customException);

        assertEquals(HttpStatus.FORBIDDEN, response.getStatusCode());
        assertNotNull(response.getBody());
        assertEquals(403, response.getBody().getStatus());
        assertEquals("Forbidden", response.getBody().getError());
        assertEquals("Access denied", response.getBody().getMessage());
    }

    @Test
    void handleDataIntegrityViolation_returnsGenericConflictMessage() {
        ResponseEntity<ErrorResponse> response =
                handler.handleDataIntegrityViolation(new DataIntegrityViolationException("constraint"));

        assertEquals(HttpStatus.CONFLICT, response.getStatusCode());
        assertNotNull(response.getBody());
        assertEquals("A resource with this unique identifier already exists", response.getBody().getMessage());
    }

    @Test
    void handleHttpMessageNotReadable_returns400() {
        HttpInputMessage input = new MockHttpInputMessage(new byte[0]);
        ResponseEntity<ErrorResponse> response =
                handler.handleHttpMessageNotReadable(new HttpMessageNotReadableException("bad json", input));

        assertEquals(HttpStatus.BAD_REQUEST, response.getStatusCode());
        assertNotNull(response.getBody());
        assertEquals("Malformed JSON request or invalid field value", response.getBody().getMessage());
    }

    @Test
    void handleGenericException_returns500() {
        ResponseEntity<ErrorResponse> response = handler.handleGenericException(new RuntimeException("boom"));

        assertEquals(HttpStatus.INTERNAL_SERVER_ERROR, response.getStatusCode());
        assertNotNull(response.getBody());
        assertEquals(500, response.getBody().getStatus());
        assertEquals("An unexpected internal server error occurred", response.getBody().getMessage());
    }
}

