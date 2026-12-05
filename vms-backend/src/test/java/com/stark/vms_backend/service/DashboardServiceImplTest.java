package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.DashboardSummaryResponse;
import com.stark.vms_backend.entity.DocumentExpiryStatus;
import com.stark.vms_backend.entity.DocumentType;
import com.stark.vms_backend.entity.MaintenanceRecord;
import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleDocument;
import com.stark.vms_backend.entity.VehicleStatus;
import com.stark.vms_backend.repository.DriverRepository;
import com.stark.vms_backend.repository.MaintenanceRecordRepository;
import com.stark.vms_backend.repository.VehicleDocumentRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class DashboardServiceImplTest {

    @Mock
    private VehicleRepository vehicleRepository;

    @Mock
    private DriverRepository driverRepository;

    @Mock
    private VehicleDocumentRepository documentRepository;

    @Mock
    private MaintenanceRecordRepository maintenanceRecordRepository;

    private DashboardServiceImpl dashboardService;

    @BeforeEach
    void setUp() {
        dashboardService = new DashboardServiceImpl(
                vehicleRepository,
                driverRepository,
                documentRepository,
                maintenanceRecordRepository,
                new DocumentExpiryEvaluator());
    }

    @Test
    void getSummary_aggregatesCountsTotalsAndTopLists() {
        Vehicle vehicle = new Vehicle(1L, "ABC-123", "Stark", "Truck", "Volvo", "FH16", VehicleStatus.ACTIVE);

        VehicleDocument expiredDoc = new VehicleDocument();
        expiredDoc.setId(10L);
        expiredDoc.setVehicle(vehicle);
        expiredDoc.setDocumentType(DocumentType.INSURANCE);
        expiredDoc.setTitle("Policy");
        expiredDoc.setFileName("policy.pdf");
        expiredDoc.setContentType("application/pdf");
        expiredDoc.setFileSize(2048L);
        expiredDoc.setExpiryDate(LocalDate.now().minusDays(2));
        expiredDoc.setUploadedAt(Instant.now());

        VehicleDocument soonDoc = new VehicleDocument();
        soonDoc.setId(11L);
        soonDoc.setVehicle(vehicle);
        soonDoc.setDocumentType(DocumentType.REGISTRATION);
        soonDoc.setFileName("reg.pdf");
        soonDoc.setContentType("application/pdf");
        soonDoc.setFileSize(1024L);
        soonDoc.setExpiryDate(LocalDate.now().plusDays(10));
        soonDoc.setUploadedAt(Instant.now());

        MaintenanceRecord record = new MaintenanceRecord();
        record.setId(20L);
        record.setVehicle(vehicle);
        record.setServiceDate(LocalDate.now().minusDays(1));
        record.setMaintenanceType("Oil Change");
        record.setCost(new BigDecimal("150.50"));
        record.setWorkshop("AutoCare");
        record.setNotes("Synthetic");

        when(vehicleRepository.count()).thenReturn(10L);
        when(vehicleRepository.countByStatus(VehicleStatus.ACTIVE)).thenReturn(6L);
        when(vehicleRepository.countByStatus(VehicleStatus.MAINTENANCE)).thenReturn(3L);
        when(vehicleRepository.countByStatus(VehicleStatus.INACTIVE)).thenReturn(1L);
        when(driverRepository.count()).thenReturn(5L);
        when(documentRepository.countByExpiryDateBefore(any(LocalDate.class))).thenReturn(1L);
        when(documentRepository.countByExpiryDateBetween(any(LocalDate.class), any(LocalDate.class))).thenReturn(2L);
        when(maintenanceRecordRepository.count()).thenReturn(4L);
        when(maintenanceRecordRepository.sumTotalCost()).thenReturn(new BigDecimal("1250.75"));
        when(documentRepository.findTop5ByExpiryDateLessThanEqualOrderByExpiryDateAsc(any(LocalDate.class)))
                .thenReturn(List.of(expiredDoc, soonDoc));
        when(maintenanceRecordRepository.findTop5ByOrderByServiceDateDescIdDesc())
                .thenReturn(List.of(record));

        DashboardSummaryResponse summary = dashboardService.getSummary();

        assertEquals(10L, summary.totalVehicles());
        assertEquals(6L, summary.activeVehicles());
        assertEquals(3L, summary.maintenanceVehicles());
        assertEquals(1L, summary.inactiveVehicles());
        assertEquals(5L, summary.totalDrivers());
        assertEquals(1L, summary.expiredDocuments());
        assertEquals(2L, summary.expiringSoonDocuments());
        assertEquals(4L, summary.totalMaintenanceRecords());
        assertEquals(new BigDecimal("1250.75"), summary.totalMaintenanceCost());

        assertEquals(2, summary.urgentDocuments().size());
        assertEquals(DocumentExpiryStatus.EXPIRED, summary.urgentDocuments().get(0).expiryStatus());
        assertEquals("ABC-123", summary.urgentDocuments().get(0).vehicleNumber());
        assertEquals(DocumentExpiryStatus.EXPIRING_SOON, summary.urgentDocuments().get(1).expiryStatus());

        assertEquals(1, summary.recentMaintenance().size());
        assertEquals("Oil Change", summary.recentMaintenance().get(0).maintenanceType());
        assertEquals(new BigDecimal("150.50"), summary.recentMaintenance().get(0).cost());
    }

    @Test
    void getSummary_nullSumCost_defaultsToZeroAndEmptyLists() {
        when(vehicleRepository.count()).thenReturn(0L);
        when(vehicleRepository.countByStatus(any())).thenReturn(0L);
        when(driverRepository.count()).thenReturn(0L);
        when(documentRepository.countByExpiryDateBefore(any())).thenReturn(0L);
        when(documentRepository.countByExpiryDateBetween(any(), any())).thenReturn(0L);
        when(maintenanceRecordRepository.count()).thenReturn(0L);
        when(maintenanceRecordRepository.sumTotalCost()).thenReturn(null);
        when(documentRepository.findTop5ByExpiryDateLessThanEqualOrderByExpiryDateAsc(any())).thenReturn(List.of());
        when(maintenanceRecordRepository.findTop5ByOrderByServiceDateDescIdDesc()).thenReturn(List.of());

        DashboardSummaryResponse summary = dashboardService.getSummary();

        assertEquals(BigDecimal.ZERO, summary.totalMaintenanceCost());
        assertTrue(summary.urgentDocuments().isEmpty());
        assertTrue(summary.recentMaintenance().isEmpty());
    }
}

