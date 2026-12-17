-- Product resource requirements and per-order resource usage.
CREATE TABLE IF NOT EXISTS product_equipment (
    product_equipment_id INT NOT NULL AUTO_INCREMENT,
    product_id INT NOT NULL,
    equipment_id INT NOT NULL,
    required_equipment_qty INT NOT NULL DEFAULT 1,
    PRIMARY KEY (product_equipment_id),
    CONSTRAINT fk_product_equipment_product FOREIGN KEY (product_id) REFERENCES product(product_id),
    CONSTRAINT fk_product_equipment_equipment FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id),
    UNIQUE KEY uq_product_equipment (product_id, equipment_id)
);

CREATE TABLE IF NOT EXISTS work_order_material (
    work_order_material_id INT NOT NULL AUTO_INCREMENT,
    work_order_id INT NOT NULL,
    material_id INT NOT NULL,
    planned_quantity DECIMAL(14,3) NOT NULL DEFAULT 0,
    actual_quantity DECIMAL(14,3) NOT NULL DEFAULT 0,
    PRIMARY KEY (work_order_material_id),
    CONSTRAINT fk_work_order_material_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    CONSTRAINT fk_work_order_material_material FOREIGN KEY (material_id) REFERENCES material(material_id),
    UNIQUE KEY uq_work_order_material (work_order_id, material_id)
);

CREATE TABLE IF NOT EXISTS work_order_equipment (
    work_order_equipment_id INT NOT NULL AUTO_INCREMENT,
    work_order_id INT NOT NULL,
    equipment_id INT NOT NULL,
    usage_role VARCHAR(100),
    PRIMARY KEY (work_order_equipment_id),
    CONSTRAINT fk_work_order_equipment_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    CONSTRAINT fk_work_order_equipment_equipment FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id),
    UNIQUE KEY uq_work_order_equipment (work_order_id, equipment_id)
);
