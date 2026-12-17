-- Equipment is owned by work_order_operation only.
ALTER TABLE work_order_operation MODIFY equipment_id INT NOT NULL;
ALTER TABLE work_order DROP FOREIGN KEY fk_work_order_equipment;
ALTER TABLE work_order DROP COLUMN equipment_id;
DROP TABLE IF EXISTS work_order_equipment;
DROP TABLE IF EXISTS product_equipment;
