-- Existing-database upgrade: run once after migration 013.
-- Preserve the legacy product/material rows as V1 BOM headers and details.
RENAME TABLE bom TO bom_legacy;

CREATE TABLE bom (
    bom_id INT NOT NULL AUTO_INCREMENT, product_id INT NOT NULL,
    version_no VARCHAR(30) NOT NULL, output_qty DECIMAL(14,3) NOT NULL,
    output_unit VARCHAR(50) NOT NULL, effective_from DATETIME NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE, remark VARCHAR(500), PRIMARY KEY (bom_id),
    CONSTRAINT fk_bom_header_product FOREIGN KEY (product_id) REFERENCES product(product_id),
    UNIQUE KEY uq_bom_product_version (product_id, version_no),
    INDEX idx_bom_product_effective (product_id, is_active, effective_from)
);

CREATE TABLE bom_detail (
    bom_detail_id INT NOT NULL AUTO_INCREMENT, bom_id INT NOT NULL, material_id INT NOT NULL,
    standard_qty DECIMAL(14,3) NOT NULL, unit VARCHAR(50) NOT NULL,
    base_unit VARCHAR(50) NOT NULL, conversion_to_base DECIMAL(14,6) NOT NULL DEFAULT 1,
    remark VARCHAR(500), PRIMARY KEY (bom_detail_id),
    CONSTRAINT fk_bom_detail_bom FOREIGN KEY (bom_id) REFERENCES bom(bom_id),
    CONSTRAINT fk_bom_detail_material FOREIGN KEY (material_id) REFERENCES material(material_id),
    UNIQUE KEY uq_bom_detail_material (bom_id, material_id)
);

INSERT INTO bom (product_id, version_no, output_qty, output_unit, effective_from, is_active, remark)
SELECT DISTINCT legacy.product_id, 'V1', 1, 'PCS', '1970-01-01 00:00:00', TRUE, '由舊版 BOM 遷移'
FROM bom_legacy legacy;

INSERT INTO bom_detail (bom_id, material_id, standard_qty, unit, base_unit, conversion_to_base, remark)
SELECT bom.bom_id, legacy.material_id, legacy.required_material_qty,
       material.unit, material.unit, 1, '由舊版 BOM 遷移'
FROM bom_legacy legacy
JOIN bom ON bom.product_id = legacy.product_id AND bom.version_no = 'V1'
JOIN material ON material.material_id = legacy.material_id;

DROP TABLE bom_legacy;
