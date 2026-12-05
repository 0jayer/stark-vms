package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class MaintenanceRecordNotFoundException extends ApiException {

    public MaintenanceRecordNotFoundException(Long id) {
        super(HttpStatus.NOT_FOUND, "Maintenance record with ID " + id + " not found");
    }
}

