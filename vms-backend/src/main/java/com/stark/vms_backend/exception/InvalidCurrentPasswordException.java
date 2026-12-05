package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class InvalidCurrentPasswordException extends ApiException {

    public InvalidCurrentPasswordException() {
        super(HttpStatus.BAD_REQUEST, "Current password is incorrect");
    }
}

