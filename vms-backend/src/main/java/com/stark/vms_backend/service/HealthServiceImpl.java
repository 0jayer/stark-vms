package com.stark.vms_backend.service;

import org.springframework.stereotype.Service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * SRP: aggregates registered HealthCheck probes into an overall HealthReport.
 * OCP/DIP: depends on List<HealthCheck> rather than concrete probe classes.
 */
@Service
public class HealthServiceImpl implements HealthService {

    private final List<HealthCheck> healthChecks;

    public HealthServiceImpl(List<HealthCheck> healthChecks) {
        this.healthChecks = healthChecks;
    }

    @Override
    public HealthReport check() {
        Map<String, String> details = new LinkedHashMap<>();
        boolean allHealthy = true;

        for (HealthCheck check : healthChecks) {
            boolean up = check.isHealthy();
            if (!up) {
                allHealthy = false;
            }
            details.put(check.name(), up ? "UP" : "DOWN");
        }

        Map<String, String> body = new LinkedHashMap<>();
        body.put("status", allHealthy ? "UP" : "DOWN");
        body.putAll(details);

        return new HealthReport(allHealthy, Map.copyOf(body));
    }
}

