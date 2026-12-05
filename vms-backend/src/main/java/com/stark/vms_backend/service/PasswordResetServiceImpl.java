package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.ForgotPasswordRequest;
import com.stark.vms_backend.dto.ResetPasswordRequest;
import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.entity.PasswordResetToken;
import com.stark.vms_backend.exception.InvalidResetTokenException;
import com.stark.vms_backend.repository.AppUserRepository;
import com.stark.vms_backend.repository.PasswordResetTokenRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.HexFormat;
import java.util.Locale;

/**
 * Generates, hashes, and verifies single-use 6-digit password reset codes.
 */
@Service
public class PasswordResetServiceImpl implements PasswordResetService {

    private static final Duration TOKEN_TTL = Duration.ofMinutes(15);

    private final AppUserRepository users;
    private final PasswordResetTokenRepository tokens;
    private final PasswordEncoder passwordEncoder;
    private final ResetCodeSender resetCodeSender;
    private final Clock clock;
    private final SecureRandom secureRandom = new SecureRandom();

    @Autowired
    public PasswordResetServiceImpl(
            AppUserRepository users,
            PasswordResetTokenRepository tokens,
            PasswordEncoder passwordEncoder,
            ResetCodeSender resetCodeSender) {
        this(users, tokens, passwordEncoder, resetCodeSender, Clock.systemUTC());
    }

    PasswordResetServiceImpl(
            AppUserRepository users,
            PasswordResetTokenRepository tokens,
            PasswordEncoder passwordEncoder,
            ResetCodeSender resetCodeSender,
            Clock clock) {
        this.users = users;
        this.tokens = tokens;
        this.passwordEncoder = passwordEncoder;
        this.resetCodeSender = resetCodeSender;
        this.clock = clock;
    }

    @Override
    @Transactional
    public void requestReset(ForgotPasswordRequest request) {
        String email = request.email().trim().toLowerCase(Locale.ROOT);
        users.findByEmail(email).ifPresent(user -> {
            String code = String.format("%06d", secureRandom.nextInt(1_000_000));
            Instant expiresAt = clock.instant().plus(TOKEN_TTL);
            tokens.save(new PasswordResetToken(user, sha256(code), expiresAt));
            resetCodeSender.sendResetCode(email, code);
        });
    }

    @Override
    @Transactional
    public void resetPassword(ResetPasswordRequest request) {
        String email = request.email().trim().toLowerCase(Locale.ROOT);
        AppUser user = users.findByEmail(email)
                .orElseThrow(InvalidResetTokenException::new);

        PasswordResetToken token = tokens
                .findTopByUserAndUsedFalseOrderByExpiresAtDesc(user)
                .orElseThrow(InvalidResetTokenException::new);

        if (token.isExpired(clock.instant())) {
            throw new InvalidResetTokenException();
        }

        String providedHash = sha256(request.code().trim());
        if (!MessageDigest.isEqual(
                providedHash.getBytes(StandardCharsets.UTF_8),
                token.getTokenHash().getBytes(StandardCharsets.UTF_8))) {
            throw new InvalidResetTokenException();
        }

        user.updatePasswordHash(passwordEncoder.encode(request.newPassword()));
        token.markUsed();
        users.save(user);
        tokens.save(token);
    }

    private static String sha256(String value) {
        try {
            byte[] digest = MessageDigest.getInstance("SHA-256")
                    .digest(value.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(digest);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 not available", e);
        }
    }
}

