package com.stark.vms_backend.service;

import java.util.Map;

public interface HealthService {

    HealthReport check();

    record HealthReport(boolean healthy, Map<String, String> details) {
    }
}

