package com.stark.vms_backend.service;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class HealthServiceImplTest {

    @Test
    void check_allProbesHealthy_returnsUpReport() {
        HealthCheck dbCheck = stubCheck("database", true);
        HealthCheck cacheCheck = stubCheck("cache", true);
        HealthServiceImpl service = new HealthServiceImpl(List.of(dbCheck, cacheCheck));

        HealthService.HealthReport report = service.check();

        assertTrue(report.healthy());
        assertEquals("UP", report.details().get("status"));
        assertEquals("UP", report.details().get("database"));
        assertEquals("UP", report.details().get("cache"));
    }

    @Test
    void check_anyProbeUnhealthy_returnsDownReport() {
        HealthCheck dbCheck = stubCheck("database", false);
        HealthCheck cacheCheck = stubCheck("cache", true);
        HealthServiceImpl service = new HealthServiceImpl(List.of(dbCheck, cacheCheck));

        HealthService.HealthReport report = service.check();

        assertFalse(report.healthy());
        assertEquals("DOWN", report.details().get("status"));
        assertEquals("DOWN", report.details().get("database"));
        assertEquals("UP", report.details().get("cache"));
    }

    private static HealthCheck stubCheck(String name, boolean healthy) {
        return new HealthCheck() {
            @Override
            public String name() {
                return name;
            }

            @Override
            public boolean isHealthy() {
                return healthy;
            }
        };
    }
}

