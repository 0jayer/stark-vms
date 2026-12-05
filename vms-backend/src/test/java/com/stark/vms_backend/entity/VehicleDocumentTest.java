package com.stark.vms_backend.entity;

import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.LocalDate;

import static org.assertj.core.api.Assertions.assertThat;

class VehicleDocumentTest {

    @Test
    void gettersAndSettersStoreDocumentMetadataAndBytes() {
        Vehicle vehicle = new Vehicle(1L, "ABC-123", "Stark", "Truck", "Volvo", "FH16", VehicleStatus.ACTIVE);
        byte[] bytes = new byte[] {1, 2, 3};
        LocalDate expiry = LocalDate.of(2027, 3, 15);
        Instant now = Instant.now();

        VehicleDocument doc = new VehicleDocument();
        doc.setId(5L);
        doc.setVehicle(vehicle);
        doc.setDocumentType(DocumentType.INSURANCE);
        doc.setTitle("Annual Policy");
        doc.setFileName("insurance.pdf");
        doc.setContentType("application/pdf");
        doc.setFileSize(bytes.length);
        doc.setFileData(bytes);
        doc.setExpiryDate(expiry);
        doc.setUploadedAt(now);

        assertThat(doc.getId()).isEqualTo(5L);
        assertThat(doc.getVehicle()).isSameAs(vehicle);
        assertThat(doc.getDocumentType()).isEqualTo(DocumentType.INSURANCE);
        assertThat(doc.getTitle()).isEqualTo("Annual Policy");
        assertThat(doc.getFileName()).isEqualTo("insurance.pdf");
        assertThat(doc.getContentType()).isEqualTo("application/pdf");
        assertThat(doc.getFileSize()).isEqualTo(3L);
        assertThat(doc.getFileData()).isEqualTo(bytes);
        assertThat(doc.getExpiryDate()).isEqualTo(expiry);
        assertThat(doc.getUploadedAt()).isEqualTo(now);
    }
}

