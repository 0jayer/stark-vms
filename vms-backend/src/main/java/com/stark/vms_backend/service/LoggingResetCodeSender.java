package com.stark.vms_backend.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;
import org.springframework.stereotype.Component;

/**
 * Development implementation of ResetCodeSender that logs the reset code to the server console
 * when {@code spring.mail.host} is not configured.
 */
@Component
@ConditionalOnExpression("'${spring.mail.host:}'.isBlank()")
public class LoggingResetCodeSender implements ResetCodeSender {

    private static final Logger log = LoggerFactory.getLogger(LoggingResetCodeSender.class);

    @Override
    public void sendResetCode(String email, String code) {
        log.info("Password reset code for {}: {}", email, code);
    }
}

