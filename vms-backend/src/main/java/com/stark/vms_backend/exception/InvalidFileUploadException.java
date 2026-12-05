package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class InvalidFileUploadException extends ApiException {

    public InvalidFileUploadException(String message) {
        super(HttpStatus.BAD_REQUEST, message);
    }
}

