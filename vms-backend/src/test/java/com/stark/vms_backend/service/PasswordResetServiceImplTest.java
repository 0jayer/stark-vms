package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.ForgotPasswordRequest;
import com.stark.vms_backend.dto.ResetPasswordRequest;
import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.entity.PasswordResetToken;
import com.stark.vms_backend.exception.InvalidResetTokenException;
import com.stark.vms_backend.repository.AppUserRepository;
import com.stark.vms_backend.repository.PasswordResetTokenRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class PasswordResetServiceImplTest {

    @Mock
    private AppUserRepository users;

    @Mock
    private PasswordResetTokenRepository tokens;

    @Mock
    private PasswordEncoder passwordEncoder;

    @Mock
    private ResetCodeSender resetCodeSender;

    private final Instant now = Instant.parse("2026-12-05T13:00:00Z");
    private PasswordResetServiceImpl service;

    @BeforeEach
    void setUp() {
        Clock fixedClock = Clock.fixed(now, ZoneOffset.UTC);
        service = new PasswordResetServiceImpl(users, tokens, passwordEncoder, resetCodeSender, fixedClock);
    }

    @Test
    void requestReset_knownEmail_savesHashedTokenAndSendsSixDigitCode() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "old-hash");
        when(users.findByEmail("alice@gmail.com")).thenReturn(Optional.of(user));

        service.requestReset(new ForgotPasswordRequest(" Alice@Gmail.com "));

        ArgumentCaptor<String> codeCaptor = ArgumentCaptor.forClass(String.class);
        verify(resetCodeSender).sendResetCode(eq("alice@gmail.com"), codeCaptor.capture());
        String code = codeCaptor.getValue();
        assertTrue(code.matches("\\d{6}"));

        ArgumentCaptor<PasswordResetToken> tokenCaptor = ArgumentCaptor.forClass(PasswordResetToken.class);
        verify(tokens).save(tokenCaptor.capture());
        assertEquals(now.plusSeconds(900), tokenCaptor.getValue().getExpiresAt());
    }

    @Test
    void requestReset_unknownEmail_doesNotSaveOrSend() {
        when(users.findByEmail("nobody@gmail.com")).thenReturn(Optional.empty());

        service.requestReset(new ForgotPasswordRequest("nobody@gmail.com"));

        verify(tokens, never()).save(any(PasswordResetToken.class));
        verify(resetCodeSender, never()).sendResetCode(any(), any());
    }

    @Test
    void resetPassword_validCode_updatesPasswordAndMarksTokenUsed() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "old-hash");
        when(users.findByEmail("alice@gmail.com")).thenReturn(Optional.of(user));

        service.requestReset(new ForgotPasswordRequest("alice@gmail.com"));

        ArgumentCaptor<String> codeCaptor = ArgumentCaptor.forClass(String.class);
        verify(resetCodeSender).sendResetCode(eq("alice@gmail.com"), codeCaptor.capture());
        ArgumentCaptor<PasswordResetToken> savedTokenCaptor = ArgumentCaptor.forClass(PasswordResetToken.class);
        verify(tokens).save(savedTokenCaptor.capture());

        PasswordResetToken storedToken = savedTokenCaptor.getValue();
        when(tokens.findTopByUserAndUsedFalseOrderByExpiresAtDesc(user))
                .thenReturn(Optional.of(storedToken));
        when(passwordEncoder.encode("newpass123")).thenReturn("new-hash");

        service.resetPassword(new ResetPasswordRequest("alice@gmail.com", codeCaptor.getValue(), "newpass123"));

        assertEquals("new-hash", user.getPasswordHash());
        assertTrue(storedToken.isUsed());
        verify(users).save(user);
    }

    @Test
    void resetPassword_wrongCode_throwsInvalidResetTokenException() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "old-hash");
        PasswordResetToken stored = new PasswordResetToken(user, "different-hash", now.plusSeconds(300));
        when(users.findByEmail("alice@gmail.com")).thenReturn(Optional.of(user));
        when(tokens.findTopByUserAndUsedFalseOrderByExpiresAtDesc(user))
                .thenReturn(Optional.of(stored));

        assertThrows(InvalidResetTokenException.class, () ->
                service.resetPassword(new ResetPasswordRequest("alice@gmail.com", "000000", "newpass123")));
        verify(users, never()).save(any(AppUser.class));
    }

    @Test
    void resetPassword_expiredToken_throwsInvalidResetTokenException() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "old-hash");
        PasswordResetToken expired = new PasswordResetToken(user, "any-hash", now.minusSeconds(1));
        when(users.findByEmail("alice@gmail.com")).thenReturn(Optional.of(user));
        when(tokens.findTopByUserAndUsedFalseOrderByExpiresAtDesc(user))
                .thenReturn(Optional.of(expired));

        assertThrows(InvalidResetTokenException.class, () ->
                service.resetPassword(new ResetPasswordRequest("alice@gmail.com", "123456", "newpass123")));
    }
}

