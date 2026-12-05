package com.stark.vms_backend.service;

/**
 * Abstraction for delivering password reset codes (console log in dev, SMTP in production).
 */
public interface ResetCodeSender {

    void sendResetCode(String email, String code);
}

