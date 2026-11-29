package com.stark.vms_backend.config;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

class JwtCryptoConfigTest {

    @Test
    void constructor_shortSecret_throwsIllegalStateException() {
        assertThrows(IllegalStateException.class, () -> new JwtCryptoConfig("too-short"));
    }

    @Test
    void beans_validSecret_createsEncoderDecoderAndPasswordEncoder() {
        JwtCryptoConfig config = new JwtCryptoConfig("test-only-secret-key-at-least-32-chars-long");

        assertNotNull(config.passwordEncoder());
        assertNotNull(config.jwtEncoder());
        assertNotNull(config.jwtDecoder());
    }
}

