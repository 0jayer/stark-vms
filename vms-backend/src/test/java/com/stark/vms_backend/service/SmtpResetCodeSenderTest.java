package com.stark.vms_backend.service;

import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;

class SmtpResetCodeSenderTest {

    @Test
    void sendResetCode_sendsSimpleMailMessageWithCodeAndMetadata() {
        JavaMailSender mailSender = mock(JavaMailSender.class);
        SmtpResetCodeSender sender = new SmtpResetCodeSender(mailSender, "noreply@stark-vms.test");

        sender.sendResetCode("user@example.com", "654321");

        ArgumentCaptor<SimpleMailMessage> captor = ArgumentCaptor.forClass(SimpleMailMessage.class);
        verify(mailSender).send(captor.capture());

        SimpleMailMessage sent = captor.getValue();
        assertThat(sent.getFrom()).isEqualTo("noreply@stark-vms.test");
        assertThat(sent.getTo()).containsExactly("user@example.com");
        assertThat(sent.getSubject()).contains("Password Reset Code");
        assertThat(sent.getText()).contains("654321").contains("15 minutes");
    }
}

