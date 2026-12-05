package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.DriverRequest;
import com.stark.vms_backend.dto.DriverResponse;
import com.stark.vms_backend.entity.Driver;
import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleStatus;
import com.stark.vms_backend.exception.DriverNotFoundException;
import com.stark.vms_backend.exception.DuplicateLicenseNumberException;
import com.stark.vms_backend.repository.DriverRepository;
import com.stark.vms_backend.repository.VehicleRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class DriverServiceImplTest {

    @Mock
    private DriverRepository driverRepository;

    @Mock
    private VehicleRepository vehicleRepository;

    @InjectMocks
    private DriverServiceImpl driverService;

    @Test
    void create_normalizesLicenseAndSaves() {
        DriverRequest request = new DriverRequest(
                " Alice Smith ",
                " 555-0101 ",
                " dl-12345 ",
                LocalDate.of(2028, 5, 1),
                " Night shift ");
        when(driverRepository.existsByLicenseNumber("DL-12345")).thenReturn(false);
        when(driverRepository.save(any(Driver.class))).thenAnswer(inv -> {
            Driver d = inv.getArgument(0);
            d.setId(1L);
            return d;
        });

        DriverResponse response = driverService.create(request);

        assertThat(response.id()).isEqualTo(1L);
        assertThat(response.name()).isEqualTo("Alice Smith");
        assertThat(response.licenseNumber()).isEqualTo("DL-12345");
        assertThat(response.notes()).isEqualTo("Night shift");
    }

    @Test
    void create_duplicateLicense_throwsConflict() {
        DriverRequest request = new DriverRequest(
                "Alice", "555-0101", "dl-12345", LocalDate.of(2028, 5, 1), null);
        when(driverRepository.existsByLicenseNumber("DL-12345")).thenReturn(true);

        assertThatThrownBy(() -> driverService.create(request))
                .isInstanceOf(DuplicateLicenseNumberException.class);
    }

    @Test
    void getById_missing_throwsNotFound() {
        when(driverRepository.findById(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> driverService.getById(99L))
                .isInstanceOf(DriverNotFoundException.class);
    }

    @Test
    void delete_unassignsVehiclesAndDeletesDriver() {
        Driver driver = new Driver(3L, "Bob", "555-0202", "DL-999", LocalDate.of(2029, 1, 1), null);
        Vehicle vehicle = new Vehicle(10L, "TRK-1", "Stark", "Truck", "Volvo", "FH", VehicleStatus.ACTIVE);
        vehicle.setDriver(driver);

        when(driverRepository.existsById(3L)).thenReturn(true);
        when(vehicleRepository.findByDriverId(3L)).thenReturn(List.of(vehicle));

        driverService.delete(3L);

        assertThat(vehicle.getDriver()).isNull();
        verify(vehicleRepository).saveAll(List.of(vehicle));
        verify(driverRepository).deleteById(3L);
    }
}

