ALTER TABLE person_attendance
    ADD COLUMN work_station_id INT NULL,
    ADD COLUMN work_order_id INT NULL,
    ADD COLUMN clock_in_at DATETIME NULL,
    ADD COLUMN clock_out_at DATETIME NULL;

UPDATE person_attendance pa
JOIN person p ON p.user_id = pa.person_id
JOIN work_station ws ON ws.work_station_name = '酥餅製作'
JOIN work_order wo ON wo.work_order_no = 'WO-20260815-101'
SET pa.work_station_id = CASE WHEN pa.attendance_status IN ('production', 'on_duty') THEN ws.work_station_id ELSE NULL END,
    pa.work_order_id = CASE WHEN pa.attendance_status = 'production' THEN wo.work_order_id ELSE NULL END,
    pa.clock_in_at = CASE pa.attendance_status WHEN 'production' THEN '2026-08-15 08:00:00' WHEN 'on_duty' THEN '2026-08-15 08:30:00' WHEN 'resting' THEN '2026-08-15 08:00:00' ELSE NULL END,
    pa.clock_out_at = CASE WHEN pa.attendance_status = 'resting' THEN '2026-08-15 12:00:00' ELSE NULL END
WHERE pa.attendance_date = '2026-08-15';

CREATE TABLE IF NOT EXISTS person_work_log (
    person_work_log_id INT NOT NULL AUTO_INCREMENT, person_id INT NOT NULL, log_date DATE NOT NULL, activity_type VARCHAR(20) NOT NULL,
    started_at DATETIME NOT NULL, ended_at DATETIME NOT NULL, work_station_id INT, work_order_id INT, is_abnormal BOOLEAN NOT NULL DEFAULT FALSE, note VARCHAR(200),
    PRIMARY KEY (person_work_log_id), INDEX idx_person_work_log_date (person_id, log_date)
);

INSERT INTO person_work_log (person_id, log_date, activity_type, started_at, ended_at, work_station_id, work_order_id, is_abnormal, note)
SELECT p.user_id, '2026-08-15', activity_type, started_at, ended_at, ws.work_station_id, wo.work_order_id, abnormal, note
FROM person p JOIN work_station ws ON ws.work_station_name = '酥餅製作' JOIN work_order wo ON wo.work_order_no = 'WO-20260815-101'
JOIN (SELECT '工單生產' activity_type, '2026-08-15 08:00:00' started_at, '2026-08-15 10:20:00' ended_at, FALSE abnormal, NULL note UNION ALL SELECT '換料／準備', '2026-08-15 10:20:00', '2026-08-15 10:45:00', FALSE, '換料準備' UNION ALL SELECT '工單生產', '2026-08-15 10:45:00', '2026-08-15 12:00:00', TRUE, '設備異常處理' UNION ALL SELECT '休息／下崗', '2026-08-15 12:00:00', '2026-08-15 13:00:00', FALSE, NULL UNION ALL SELECT '工單生產', '2026-08-15 13:00:00', '2026-08-15 17:00:00', FALSE, NULL) logs
WHERE p.user_name = '王小明' AND NOT EXISTS (SELECT 1 FROM person_work_log existing WHERE existing.person_id = p.user_id AND existing.log_date = '2026-08-15');
