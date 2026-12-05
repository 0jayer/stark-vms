package com.stark.vms_backend.repository;

import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.entity.PasswordResetToken;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.test.context.TestPropertySource;

import java.time.Instant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

@DataJpaTest
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:vms-jpa-test",
        "spring.datasource.username=sa",
        "spring.datasource.password=",
        "spring.datasource.driver-class-name=org.h2.Driver",
        "spring.jpa.hibernate.ddl-auto=create-drop"
})
class PasswordResetTokenRepositoryTest {

    @Autowired
    private AppUserRepository users;

    @Autowired
    private PasswordResetTokenRepository tokens;

    @Test
    void findTopByUserAndUsedFalseOrderByExpiresAtDesc_returnsNewestUnusedToken() {
        AppUser user = users.save(new AppUser("alice", "alice@gmail.com", "hashed-pw"));
        Instant base = Instant.parse("2026-12-05T14:00:00Z");

        PasswordResetToken usedNewer = new PasswordResetToken(user, "used-hash", base.plusSeconds(900));
        usedNewer.markUsed();
        tokens.save(usedNewer);

        tokens.save(new PasswordResetToken(user, "older-hash", base.plusSeconds(300)));
        tokens.save(new PasswordResetToken(user, "latest-hash", base.plusSeconds(600)));

        PasswordResetToken found = tokens
                .findTopByUserAndUsedFalseOrderByExpiresAtDesc(user)
                .orElseThrow();

        assertEquals("latest-hash", found.getTokenHash());
    }

    @Test
    void findTopByUserAndUsedFalseOrderByExpiresAtDesc_returnsEmptyWhenAllUsed() {
        AppUser user = users.save(new AppUser("bob", "bob@gmail.com", "hashed-pw"));
        PasswordResetToken used = new PasswordResetToken(
                user, "used-hash", Instant.parse("2026-12-05T14:00:00Z"));
        used.markUsed();
        tokens.save(used);

        assertTrue(tokens.findTopByUserAndUsedFalseOrderByExpiresAtDesc(user).isEmpty());
    }
}

