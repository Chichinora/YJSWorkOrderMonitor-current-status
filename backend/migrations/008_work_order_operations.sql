-- Add direct work-order -> workstation ownership and multi-operation support.
ALTER TABLE work_order ADD COLUMN work_station_id INT NULL AFTER work_item_id;
UPDATE work_order wo JOIN work_item wi ON wi.work_item_id = wo.work_item_id
SET wo.work_station_id = wi.work_station_id WHERE wo.work_station_id IS NULL;
ALTER TABLE work_order MODIFY work_station_id INT NOT NULL,
    ADD CONSTRAINT fk_work_order_work_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id);

CREATE TABLE IF NOT EXISTS work_order_operation (
    work_order_operation_id INT NOT NULL AUTO_INCREMENT,
    work_order_id INT NOT NULL,
    operation_seq INT NOT NULL,
    operation_name VARCHAR(200) NOT NULL,
    equipment_id INT,
    operation_status ENUM('pending', 'normal', 'waiting', 'abnormal', 'completed') NOT NULL DEFAULT 'pending',
    planned_start_at DATETIME, planned_end_at DATETIME,
    actual_start_at DATETIME, actual_end_at DATETIME,
    PRIMARY KEY (work_order_operation_id),
    CONSTRAINT fk_work_order_operation_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    CONSTRAINT fk_work_order_operation_equipment FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id),
    UNIQUE KEY uq_work_order_operation_seq (work_order_id, operation_seq)
);
