package com.stark.vms_backend.dto;

import java.math.BigDecimal;
import java.util.List;

public record DashboardSummaryResponse(
        long totalVehicles,
        long activeVehicles,
        long maintenanceVehicles,
        long inactiveVehicles,
        long totalDrivers,
        long expiredDocuments,
        long expiringSoonDocuments,
        long totalMaintenanceRecords,
        BigDecimal totalMaintenanceCost,
        List<VehicleDocumentResponse> urgentDocuments,
        List<MaintenanceRecordResponse> recentMaintenance
) {
}

