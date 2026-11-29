package com.stark.vms_backend.service;

/**
 * OCP: new health probes can be added as Spring beans implementing this interface
 * without modifying HealthServiceImpl or HealthController.
 */
public interface HealthCheck {

    String name();

    boolean isHealthy();
}

