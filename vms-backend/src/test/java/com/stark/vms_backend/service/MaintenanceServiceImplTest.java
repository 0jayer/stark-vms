package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.MaintenanceRecordRequest;
import com.stark.vms_backend.dto.MaintenanceRecordResponse;
import com.stark.vms_backend.entity.MaintenanceRecord;
import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleStatus;
import com.stark.vms_backend.exception.MaintenanceRecordNotFoundException;
import com.stark.vms_backend.exception.VehicleNotFoundException;
import com.stark.vms_backend.repository.MaintenanceRecordRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class MaintenanceServiceImplTest {

    @Mock
    private MaintenanceRecordRepository maintenanceRecordRepository;

    @Mock
    private VehicleRepository vehicleRepository;

    private MaintenanceServiceImpl maintenanceService;

    private Vehicle sampleVehicle;

    @BeforeEach
    void setUp() {
        maintenanceService = new MaintenanceServiceImpl(maintenanceRecordRepository, vehicleRepository);
        sampleVehicle = new Vehicle(1L, "ABC-123", "Stark", "Truck", "Volvo", "FH16", VehicleStatus.ACTIVE);
    }

    @Test
    void createForVehicle_validVehicle_savesAndReturnsResponse() {
        var request = new MaintenanceRecordRequest(
                LocalDate.of(2026, 5, 10), " Oil Change ", new BigDecimal("150.00"), " Apex Auto ", " 5W-30 ");
        when(vehicleRepository.findById(1L)).thenReturn(Optional.of(sampleVehicle));
        when(maintenanceRecordRepository.save(any(MaintenanceRecord.class))).thenAnswer(inv -> {
            MaintenanceRecord r = inv.getArgument(0);
            r.setId(10L);
            return r;
        });

        MaintenanceRecordResponse res = maintenanceService.createForVehicle(1L, request);

        assertEquals(10L, res.id());
        assertEquals(1L, res.vehicleId());
        assertEquals("ABC-123", res.vehicleNumber());
        assertEquals("Oil Change", res.maintenanceType());
        assertEquals("Apex Auto", res.workshop());
        assertEquals("5W-30", res.notes());
    }

    @Test
    void createForVehicle_missingVehicle_throwsVehicleNotFoundException() {
        var request = new MaintenanceRecordRequest(
                LocalDate.of(2026, 5, 10), "Oil Change", new BigDecimal("150.00"), "Apex Auto", null);
        when(vehicleRepository.findById(99L)).thenReturn(Optional.empty());

        assertThrows(VehicleNotFoundException.class, () -> maintenanceService.createForVehicle(99L, request));
        verify(maintenanceRecordRepository, never()).save(any());
    }

    @Test
    void listByVehicle_existingVehicle_returnsOrderedRecords() {
        MaintenanceRecord r1 = new MaintenanceRecord(
                2L, sampleVehicle, LocalDate.of(2026, 6, 1), "Tire", new BigDecimal("400.00"), "TireCo", null);
        when(vehicleRepository.existsById(1L)).thenReturn(true);
        when(maintenanceRecordRepository.findByVehicleIdOrderByServiceDateDescIdDesc(1L))
                .thenReturn(List.of(r1));

        List<MaintenanceRecordResponse> list = maintenanceService.listByVehicle(1L);

        assertEquals(1, list.size());
        assertEquals(2L, list.get(0).id());
    }

    @Test
    void update_missingRecord_throwsMaintenanceRecordNotFoundException() {
        var request = new MaintenanceRecordRequest(
                LocalDate.of(2026, 5, 10), "Brake", new BigDecimal("200.00"), "Apex", null);
        when(maintenanceRecordRepository.findById(50L)).thenReturn(Optional.empty());

        assertThrows(MaintenanceRecordNotFoundException.class, () -> maintenanceService.update(50L, request));
    }

    @Test
    void delete_existingRecord_deletesById() {
        when(maintenanceRecordRepository.existsById(10L)).thenReturn(true);

        maintenanceService.delete(10L);

        verify(maintenanceRecordRepository).deleteById(10L);
    }

    @Test
    void delete_missingRecord_throwsMaintenanceRecordNotFoundException() {
        when(maintenanceRecordRepository.existsById(99L)).thenReturn(false);

        assertThrows(MaintenanceRecordNotFoundException.class, () -> maintenanceService.delete(99L));
        verify(maintenanceRecordRepository, never()).deleteById(anyLong());
    }
}

