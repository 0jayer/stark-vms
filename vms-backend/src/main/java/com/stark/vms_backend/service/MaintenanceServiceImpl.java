package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.MaintenanceRecordRequest;
import com.stark.vms_backend.dto.MaintenanceRecordResponse;
import com.stark.vms_backend.entity.MaintenanceRecord;
import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.exception.MaintenanceRecordNotFoundException;
import com.stark.vms_backend.exception.VehicleNotFoundException;
import com.stark.vms_backend.repository.MaintenanceRecordRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Transactional
public class MaintenanceServiceImpl implements MaintenanceService {

    private final MaintenanceRecordRepository maintenanceRecordRepository;
    private final VehicleRepository vehicleRepository;

    public MaintenanceServiceImpl(
            MaintenanceRecordRepository maintenanceRecordRepository,
            VehicleRepository vehicleRepository) {
        this.maintenanceRecordRepository = maintenanceRecordRepository;
        this.vehicleRepository = vehicleRepository;
    }

    @Override
    public MaintenanceRecordResponse createForVehicle(Long vehicleId, MaintenanceRecordRequest request) {
        Vehicle vehicle = vehicleRepository.findById(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));

        MaintenanceRecord record = new MaintenanceRecord();
        record.setVehicle(vehicle);
        applyRequest(record, request);

        return toResponse(maintenanceRecordRepository.save(record));
    }

    @Override
    @Transactional(readOnly = true)
    public List<MaintenanceRecordResponse> listByVehicle(Long vehicleId) {
        if (!vehicleRepository.existsById(vehicleId)) {
            throw new VehicleNotFoundException(vehicleId);
        }
        return maintenanceRecordRepository
                .findByVehicleIdOrderByServiceDateDescIdDesc(vehicleId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Override
    public MaintenanceRecordResponse update(Long id, MaintenanceRecordRequest request) {
        MaintenanceRecord record = maintenanceRecordRepository.findById(id)
                .orElseThrow(() -> new MaintenanceRecordNotFoundException(id));

        applyRequest(record, request);
        return toResponse(maintenanceRecordRepository.save(record));
    }

    @Override
    public void delete(Long id) {
        if (!maintenanceRecordRepository.existsById(id)) {
            throw new MaintenanceRecordNotFoundException(id);
        }
        maintenanceRecordRepository.deleteById(id);
    }

    private void applyRequest(MaintenanceRecord record, MaintenanceRecordRequest request) {
        record.setServiceDate(request.serviceDate());
        record.setMaintenanceType(request.maintenanceType().trim());
        record.setCost(request.cost());
        record.setWorkshop(request.workshop().trim());
        record.setNotes(request.notes() != null ? request.notes().trim() : null);
    }

    private MaintenanceRecordResponse toResponse(MaintenanceRecord record) {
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

