package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.MaintenanceRecordRequest;
import com.stark.vms_backend.dto.MaintenanceRecordResponse;

import java.util.List;

public interface MaintenanceService {

    MaintenanceRecordResponse createForVehicle(Long vehicleId, MaintenanceRecordRequest request);

    List<MaintenanceRecordResponse> listByVehicle(Long vehicleId);

    MaintenanceRecordResponse update(Long id, MaintenanceRecordRequest request);

    void delete(Long id);
}

