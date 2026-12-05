package com.stark.vms_backend.repository;

import com.stark.vms_backend.entity.AppUser;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.test.context.TestPropertySource;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

@DataJpaTest
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:vms-jpa-test",
        "spring.datasource.username=sa",
        "spring.datasource.password=",
        "spring.datasource.driver-class-name=org.h2.Driver",
        "spring.jpa.hibernate.ddl-auto=create-drop"
})
class AppUserRepositoryTest {

    @Autowired
    private AppUserRepository users;

    @Test
    void findByUsernameAndFindByEmail_returnMatchingUser() {
        users.save(new AppUser("alice", "alice@gmail.com", "hashed-pw"));

        assertEquals("alice@gmail.com", users.findByUsername("alice").orElseThrow().getEmail());
        assertEquals("alice", users.findByEmail("alice@gmail.com").orElseThrow().getUsername());
        assertTrue(users.findByEmail("unknown@gmail.com").isEmpty());
    }

    @Test
    void existsByUsernameAndExistsByEmail_reflectPersistedUsers() {
        users.save(new AppUser("bob", "bob@gmail.com", "hashed-pw"));

        assertTrue(users.existsByUsername("bob"));
        assertFalse(users.existsByUsername("charlie"));
        assertTrue(users.existsByEmail("bob@gmail.com"));
        assertFalse(users.existsByEmail("charlie@gmail.com"));
    }
}

