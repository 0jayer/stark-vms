package com.stark.vms_backend.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Component;

/**
 * SMTP implementation of {@link ResetCodeSender} activated when {@code spring.mail.host} is configured.
 */
@Component
@ConditionalOnExpression("!'${spring.mail.host:}'.isBlank()")
public class SmtpResetCodeSender implements ResetCodeSender {

    private final JavaMailSender mailSender;
    private final String fromAddress;

    public SmtpResetCodeSender(
            JavaMailSender mailSender,
            @Value("${app.mail.from:no-reply@stark-vms.local}") String fromAddress) {
        this.mailSender = mailSender;
        this.fromAddress = fromAddress;
    }

    @Override
    public void sendResetCode(String email, String code) {
        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(fromAddress);
        message.setTo(email);
        message.setSubject("Stark Group VMS - Password Reset Code");
        message.setText(
                "Your password reset code is: " + code + "\n\n"
                        + "This code expires in 15 minutes. "
                        + "If you did not request a password reset, please ignore this email.");
        mailSender.send(message);
    }
}

