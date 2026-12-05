package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.DriverRequest;
import com.stark.vms_backend.dto.DriverResponse;
import com.stark.vms_backend.entity.Driver;
import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.exception.DriverNotFoundException;
import com.stark.vms_backend.exception.DuplicateLicenseNumberException;
import com.stark.vms_backend.repository.DriverRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Locale;

@Service
@Transactional
public class DriverServiceImpl implements DriverService {

    private final DriverRepository driverRepository;
    private final VehicleRepository vehicleRepository;

    public DriverServiceImpl(DriverRepository driverRepository, VehicleRepository vehicleRepository) {
        this.driverRepository = driverRepository;
        this.vehicleRepository = vehicleRepository;
    }

    @Override
    public DriverResponse create(DriverRequest request) {
        String normalizedLicense = normalizeLicense(request.licenseNumber());
        if (driverRepository.existsByLicenseNumber(normalizedLicense)) {
            throw new DuplicateLicenseNumberException(normalizedLicense);
        }
        Driver driver = new Driver(
                request.name().trim(),
                request.phone().trim(),
                normalizedLicense,
                request.licenseExpiry(),
                trimOrNull(request.notes())
        );
        return toResponse(driverRepository.save(driver));
    }

    @Override
    @Transactional(readOnly = true)
    public List<DriverResponse> list() {
        return driverRepository.findAll().stream()
                .map(DriverServiceImpl::toResponse)
                .toList();
    }

    @Override
    @Transactional(readOnly = true)
    public DriverResponse getById(Long id) {
        return driverRepository.findById(id)
                .map(DriverServiceImpl::toResponse)
                .orElseThrow(() -> new DriverNotFoundException(id));
    }

    @Override
    public DriverResponse update(Long id, DriverRequest request) {
        Driver driver = driverRepository.findById(id)
                .orElseThrow(() -> new DriverNotFoundException(id));

        String normalizedLicense = normalizeLicense(request.licenseNumber());
        if (driverRepository.existsByLicenseNumberAndIdNot(normalizedLicense, id)) {
            throw new DuplicateLicenseNumberException(normalizedLicense);
        }

        driver.setName(request.name().trim());
        driver.setPhone(request.phone().trim());
        driver.setLicenseNumber(normalizedLicense);
        driver.setLicenseExpiry(request.licenseExpiry());
        driver.setNotes(trimOrNull(request.notes()));

        return toResponse(driverRepository.save(driver));
    }

    @Override
    public void delete(Long id) {
        if (!driverRepository.existsById(id)) {
            throw new DriverNotFoundException(id);
        }
        List<Vehicle> assignedVehicles = vehicleRepository.findByDriverId(id);
        for (Vehicle vehicle : assignedVehicles) {
            vehicle.setDriver(null);
        }
        if (!assignedVehicles.isEmpty()) {
            vehicleRepository.saveAll(assignedVehicles);
        }
        driverRepository.deleteById(id);
    }

    private static String normalizeLicense(String licenseNumber) {
        return licenseNumber.trim().toUpperCase(Locale.ROOT);
    }

    private static String trimOrNull(String value) {
        if (value == null) return null;
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }

    private static DriverResponse toResponse(Driver driver) {
        return new DriverResponse(
                driver.getId(),
                driver.getName(),
                driver.getPhone(),
                driver.getLicenseNumber(),
                driver.getLicenseExpiry(),
                driver.getNotes()
        );
    }
}

