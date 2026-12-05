package com.stark.vms_backend.controller;

import com.stark.vms_backend.dto.MaintenanceRecordRequest;
import com.stark.vms_backend.dto.MaintenanceRecordResponse;
import com.stark.vms_backend.service.MaintenanceService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api")
public class MaintenanceController {

    private final MaintenanceService maintenanceService;

    public MaintenanceController(MaintenanceService maintenanceService) {
        this.maintenanceService = maintenanceService;
    }

    @PostMapping("/vehicles/{vehicleId}/maintenance")
    public ResponseEntity<MaintenanceRecordResponse> createForVehicle(
            @PathVariable Long vehicleId,
            @Valid @RequestBody MaintenanceRecordRequest request) {
        MaintenanceRecordResponse response = maintenanceService.createForVehicle(vehicleId, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @GetMapping("/vehicles/{vehicleId}/maintenance")
    public ResponseEntity<List<MaintenanceRecordResponse>> listByVehicle(@PathVariable Long vehicleId) {
        return ResponseEntity.ok(maintenanceService.listByVehicle(vehicleId));
    }

    @PutMapping("/maintenance/{id}")
    public ResponseEntity<MaintenanceRecordResponse> update(
            @PathVariable Long id,
            @Valid @RequestBody MaintenanceRecordRequest request) {
        return ResponseEntity.ok(maintenanceService.update(id, request));
    }

    @DeleteMapping("/maintenance/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        maintenanceService.delete(id);
        return ResponseEntity.noContent().build();
    }
}

