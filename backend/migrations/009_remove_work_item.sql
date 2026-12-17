-- Remove the obsolete work_item layer after migration 008 has populated
-- work_order.work_station_id for every existing work order.
ALTER TABLE work_order DROP FOREIGN KEY fk_work_order_work_item;
ALTER TABLE work_order DROP COLUMN work_item_id;
DROP TABLE work_item;
