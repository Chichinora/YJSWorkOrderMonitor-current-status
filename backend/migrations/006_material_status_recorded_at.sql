-- 既有資料庫升級：原料狀態需具備實際記錄時間，才能支援「今日 00:00 至目前」篩選。
ALTER TABLE material_status_log
    ADD COLUMN recorded_at DATETIME NULL AFTER status_date;

UPDATE material_status_log
SET recorded_at = TIMESTAMP(status_date, '12:00:00')
WHERE recorded_at IS NULL;

ALTER TABLE material_status_log
    MODIFY COLUMN recorded_at DATETIME NOT NULL,
    ADD INDEX idx_material_status_recorded_at (recorded_at, department_id, unit_id, work_station_id, work_order_id);
