package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.DriverRequest;
import com.stark.vms_backend.dto.DriverResponse;

import java.util.List;

public interface DriverService {

    DriverResponse create(DriverRequest request);

    List<DriverResponse> list();

    DriverResponse getById(Long id);

    DriverResponse update(Long id, DriverRequest request);

    void delete(Long id);
}

