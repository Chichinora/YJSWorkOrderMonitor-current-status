-- Existing-database upgrade for the material-detail scatter plot.
-- After applying this schema change, rerun ../seed.sql to load the demo points.
CREATE TABLE IF NOT EXISTS material_status_log (
    material_status_log_id INT NOT NULL AUTO_INCREMENT, material_id INT NOT NULL,
    department_id INT NOT NULL, unit_id INT NOT NULL, work_station_id INT NOT NULL, work_order_id INT NOT NULL,
    status_date DATE NOT NULL, remaining_shelf_life_days INT NOT NULL,
    inspection_abnormal_count INT NOT NULL DEFAULT 0,
    PRIMARY KEY (material_status_log_id),
    CONSTRAINT fk_material_status_material FOREIGN KEY (material_id) REFERENCES material(material_id),
    CONSTRAINT fk_material_status_department FOREIGN KEY (department_id) REFERENCES department(department_id),
    CONSTRAINT fk_material_status_unit FOREIGN KEY (unit_id) REFERENCES unit(unit_id),
    CONSTRAINT fk_material_status_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id),
    CONSTRAINT fk_material_status_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    INDEX idx_material_status_filters (status_date, department_id, unit_id, work_station_id, work_order_id)
);
