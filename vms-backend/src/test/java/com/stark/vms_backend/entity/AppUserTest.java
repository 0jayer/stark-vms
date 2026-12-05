package com.stark.vms_backend.entity;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class AppUserTest {

    @Test
    void twoArgConstructor_leavesEmailNullAndSetsUsernameAndHash() {
        AppUser user = new AppUser("admin", "hash-1");

        assertEquals("admin", user.getUsername());
        assertNull(user.getEmail());
        assertEquals("hash-1", user.getPasswordHash());
    }

    @Test
    void threeArgConstructor_setsUsernameEmailAndHash() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "hash-1");

        assertEquals("alice", user.getUsername());
        assertEquals("alice@gmail.com", user.getEmail());
        assertEquals("hash-1", user.getPasswordHash());
    }

    @Test
    void updatePasswordHash_replacesExistingHash() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "old-hash");

        user.updatePasswordHash("new-hash");

        assertEquals("new-hash", user.getPasswordHash());
    }
}

