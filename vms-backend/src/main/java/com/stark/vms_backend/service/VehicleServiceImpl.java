package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.PagedResponse;
import com.stark.vms_backend.dto.VehicleRequest;
import com.stark.vms_backend.dto.VehicleResponse;
import com.stark.vms_backend.entity.Driver;
import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleStatus;
import com.stark.vms_backend.exception.DriverNotFoundException;
import com.stark.vms_backend.exception.DuplicateVehicleNumberException;
import com.stark.vms_backend.exception.VehicleNotFoundException;
import com.stark.vms_backend.repository.DriverRepository;
import com.stark.vms_backend.repository.MaintenanceRecordRepository;
import com.stark.vms_backend.repository.VehicleDocumentRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import com.stark.vms_backend.repository.VehicleSpecifications;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Set;

/**
 * SRP: sole responsibility is CRUD orchestration and business-rule enforcement
 *      (uniqueness checks and not-found guards). Normalization and DTO mapping
 *      are delegated to VehicleNumberNormalizer and VehicleMapper.
 * DIP/OCP: depends on abstractions rather than concrete implementations.
 */
@Service
@Transactional
public class VehicleServiceImpl implements VehicleService {

    private static final Set<String> ALLOWED_SORT_FIELDS = Set.of(
            "id", "vehicleNumber", "company", "type", "brand", "model", "status");

    private final VehicleRepository vehicleRepository;
    private final VehicleNumberNormalizer vehicleNumberNormalizer;
    private final VehicleMapper vehicleMapper;
    private final DriverRepository driverRepository;
    private final MaintenanceRecordRepository maintenanceRecordRepository;
    private final VehicleDocumentRepository vehicleDocumentRepository;

    @Autowired
    public VehicleServiceImpl(VehicleRepository vehicleRepository,
                              VehicleNumberNormalizer vehicleNumberNormalizer,
                              VehicleMapper vehicleMapper,
                              DriverRepository driverRepository,
                              MaintenanceRecordRepository maintenanceRecordRepository,
                              VehicleDocumentRepository vehicleDocumentRepository) {
        this.vehicleRepository = vehicleRepository;
        this.vehicleNumberNormalizer = vehicleNumberNormalizer;
        this.vehicleMapper = vehicleMapper;
        this.driverRepository = driverRepository;
        this.maintenanceRecordRepository = maintenanceRecordRepository;
        this.vehicleDocumentRepository = vehicleDocumentRepository;
    }

    VehicleServiceImpl(VehicleRepository vehicleRepository,
                       VehicleNumberNormalizer vehicleNumberNormalizer,
                       VehicleMapper vehicleMapper,
                       DriverRepository driverRepository) {
        this(vehicleRepository, vehicleNumberNormalizer, vehicleMapper, driverRepository, null, null);
    }

    VehicleServiceImpl(VehicleRepository vehicleRepository,
                       VehicleNumberNormalizer vehicleNumberNormalizer,
                       VehicleMapper vehicleMapper) {
        this(vehicleRepository, vehicleNumberNormalizer, vehicleMapper, null, null, null);
    }

    @Override
    public VehicleResponse create(VehicleRequest request) {
        String normalizedNumber = vehicleNumberNormalizer.normalize(request.getVehicleNumber());
        if (vehicleRepository.existsByVehicleNumber(normalizedNumber)) {
            throw new DuplicateVehicleNumberException(normalizedNumber);
        }

        Vehicle vehicle = vehicleMapper.toEntity(request, normalizedNumber);
        vehicle.setDriver(resolveDriver(request.getDriverId()));
        Vehicle saved = vehicleRepository.save(vehicle);
        return vehicleMapper.toResponse(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public List<VehicleResponse> list() {
        return vehicleRepository.findAll().stream()
                .map(vehicleMapper::toResponse)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public PagedResponse<VehicleResponse> listPaged(
            String search,
            VehicleStatus status,
            String type,
            int page,
            int size,
            String sortBy,
            String sortDir) {
        int safePage = Math.max(0, page);
        int safeSize = Math.min(100, Math.max(1, size));
        String safeSortBy = (sortBy != null && ALLOWED_SORT_FIELDS.contains(sortBy)) ? sortBy : "id";
        Sort.Direction direction = "asc".equalsIgnoreCase(sortDir)
                ? Sort.Direction.ASC
                : Sort.Direction.DESC;

        PageRequest pageable = PageRequest.of(safePage, safeSize, Sort.by(direction, safeSortBy));
        Page<VehicleResponse> mapped = vehicleRepository
                .findAll(VehicleSpecifications.build(search, status, type), pageable)
                .map(vehicleMapper::toResponse);
        return PagedResponse.of(mapped);
    }

    @Override
    @Transactional(readOnly = true)
    public VehicleResponse getById(Long id) {
        return vehicleRepository.findById(id)
                .map(vehicleMapper::toResponse)
                .orElseThrow(() -> new VehicleNotFoundException(id));
    }

    @Override
    public VehicleResponse update(Long id, VehicleRequest request) {
        Vehicle vehicle = vehicleRepository.findById(id)
                .orElseThrow(() -> new VehicleNotFoundException(id));

        String normalizedNumber = vehicleNumberNormalizer.normalize(request.getVehicleNumber());
        if (vehicleRepository.existsByVehicleNumberAndIdNot(normalizedNumber, id)) {
            throw new DuplicateVehicleNumberException(normalizedNumber);
        }

        vehicleMapper.updateEntity(vehicle, request, normalizedNumber);
        vehicle.setDriver(resolveDriver(request.getDriverId()));
        Vehicle saved = vehicleRepository.save(vehicle);
        return vehicleMapper.toResponse(saved);
    }

    @Override
    public VehicleResponse assignDriver(Long vehicleId, Long driverId) {
        Vehicle vehicle = vehicleRepository.findById(vehicleId)
                .orElseThrow(() -> new VehicleNotFoundException(vehicleId));
        vehicle.setDriver(resolveDriver(driverId));
        return vehicleMapper.toResponse(vehicleRepository.save(vehicle));
    }

    private Driver resolveDriver(Long driverId) {
        if (driverId == null) return null;
        return driverRepository.findById(driverId)
                .orElseThrow(() -> new DriverNotFoundException(driverId));
    }

    @Override
    public void delete(Long id) {
        if (!vehicleRepository.existsById(id)) {
            throw new VehicleNotFoundException(id);
        }
        if (maintenanceRecordRepository != null) {
            maintenanceRecordRepository.deleteByVehicleId(id);
        }
        if (vehicleDocumentRepository != null) {
            vehicleDocumentRepository.deleteByVehicleId(id);
        }
        vehicleRepository.deleteById(id);
    }
}
