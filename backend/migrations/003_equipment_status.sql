CREATE TABLE IF NOT EXISTS equipment_status_log (
    equipment_status_log_id INT NOT NULL AUTO_INCREMENT, equipment_id INT NOT NULL, department_id INT NOT NULL, unit_id INT NOT NULL, work_station_id INT NOT NULL, work_order_id INT,
    status_date DATE NOT NULL, equipment_status VARCHAR(20) NOT NULL, status_note VARCHAR(200), PRIMARY KEY (equipment_status_log_id),
    INDEX idx_equipment_status_filters (status_date, department_id, unit_id, work_station_id)
);

INSERT INTO equipment_status_log (equipment_id, department_id, unit_id, work_station_id, work_order_id, status_date, equipment_status)
SELECT mr.equipment_id, mr.department_id, mr.unit_id, mr.work_station_id, mr.work_order_id, mr.record_date,
       ELT(MOD(mr.equipment_id, 4) + 1, 'abnormal', 'normal', 'waiting', 'completed')
FROM monitoring_record mr
WHERE mr.record_date = '2026-08-15'
  AND NOT EXISTS (SELECT 1 FROM equipment_status_log log WHERE log.equipment_id = mr.equipment_id AND log.status_date = mr.record_date AND log.work_order_id = mr.work_order_id);
