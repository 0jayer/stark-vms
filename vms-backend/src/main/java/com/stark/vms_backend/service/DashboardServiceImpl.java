package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.DashboardSummaryResponse;
import com.stark.vms_backend.dto.MaintenanceRecordResponse;
import com.stark.vms_backend.dto.VehicleDocumentResponse;
import com.stark.vms_backend.entity.MaintenanceRecord;
import com.stark.vms_backend.entity.VehicleDocument;
import com.stark.vms_backend.entity.VehicleStatus;
import com.stark.vms_backend.repository.DriverRepository;
import com.stark.vms_backend.repository.MaintenanceRecordRepository;
import com.stark.vms_backend.repository.VehicleDocumentRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

@Service
@Transactional(readOnly = true)
public class DashboardServiceImpl implements DashboardService {

    private final VehicleRepository vehicleRepository;
    private final DriverRepository driverRepository;
    private final VehicleDocumentRepository documentRepository;
    private final MaintenanceRecordRepository maintenanceRecordRepository;
    private final DocumentExpiryEvaluator expiryEvaluator;

    public DashboardServiceImpl(
            VehicleRepository vehicleRepository,
            DriverRepository driverRepository,
            VehicleDocumentRepository documentRepository,
            MaintenanceRecordRepository maintenanceRecordRepository,
            DocumentExpiryEvaluator expiryEvaluator) {
        this.vehicleRepository = vehicleRepository;
        this.driverRepository = driverRepository;
        this.documentRepository = documentRepository;
        this.maintenanceRecordRepository = maintenanceRecordRepository;
        this.expiryEvaluator = expiryEvaluator;
    }

    @Override
    public DashboardSummaryResponse getSummary() {
        LocalDate today = LocalDate.now();
        LocalDate soonCutoff = today.plusDays(DocumentExpiryEvaluator.EXPIRING_SOON_DAYS);

        long totalVehicles = vehicleRepository.count();
        long activeVehicles = vehicleRepository.countByStatus(VehicleStatus.ACTIVE);
        long maintenanceVehicles = vehicleRepository.countByStatus(VehicleStatus.MAINTENANCE);
        long inactiveVehicles = vehicleRepository.countByStatus(VehicleStatus.INACTIVE);
        long totalDrivers = driverRepository.count();

        long expiredDocuments = documentRepository.countByExpiryDateBefore(today);
        long expiringSoonDocuments = documentRepository.countByExpiryDateBetween(today, soonCutoff);

        long totalMaintenanceRecords = maintenanceRecordRepository.count();
        BigDecimal totalCost = maintenanceRecordRepository.sumTotalCost();
        BigDecimal safeTotalCost = totalCost != null ? totalCost : BigDecimal.ZERO;

        List<VehicleDocumentResponse> urgentDocuments = documentRepository
                .findTop5ByExpiryDateLessThanEqualOrderByExpiryDateAsc(soonCutoff)
                .stream()
                .map(doc -> toDocumentResponse(doc, today))
                .toList();

        List<MaintenanceRecordResponse> recentMaintenance = maintenanceRecordRepository
                .findTop5ByOrderByServiceDateDescIdDesc()
                .stream()
                .map(this::toMaintenanceResponse)
                .toList();

        return new DashboardSummaryResponse(
                totalVehicles,
                activeVehicles,
                maintenanceVehicles,
                inactiveVehicles,
                totalDrivers,
                expiredDocuments,
                expiringSoonDocuments,
                totalMaintenanceRecords,
                safeTotalCost,
                urgentDocuments,
                recentMaintenance);
    }

    private VehicleDocumentResponse toDocumentResponse(VehicleDocument doc, LocalDate today) {
        return new VehicleDocumentResponse(
                doc.getId(),
                doc.getVehicle().getId(),
                doc.getVehicle().getVehicleNumber(),
                doc.getDocumentType(),
                doc.getTitle(),
                doc.getFileName(),
                doc.getContentType(),
                doc.getFileSize(),
                doc.getExpiryDate(),
                expiryEvaluator.evaluate(doc.getExpiryDate(), today),
                doc.getUploadedAt());
    }

    private MaintenanceRecordResponse toMaintenanceResponse(MaintenanceRecord record) {
        return new MaintenanceRecordResponse(
                record.getId(),
                record.getVehicle().getId(),
                record.getVehicle().getVehicleNumber(),
                record.getServiceDate(),
                record.getMaintenanceType(),
                record.getCost(),
                record.getWorkshop(),
                record.getNotes());
    }
}

