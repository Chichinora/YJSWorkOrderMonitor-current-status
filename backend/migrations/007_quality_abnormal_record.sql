-- Existing databases: add the database-backed quality Pareto source.
CREATE TABLE IF NOT EXISTS quality_abnormal_record (
    quality_abnormal_record_id INT NOT NULL AUTO_INCREMENT,
    record_date DATE NOT NULL,
    department_id INT NOT NULL,
    unit_id INT NOT NULL,
    work_station_id INT NOT NULL,
    work_order_id INT NOT NULL,
    reason VARCHAR(100) NOT NULL,
    occurrence_count INT NOT NULL DEFAULT 0,
    PRIMARY KEY (quality_abnormal_record_id),
    UNIQUE KEY uq_quality_abnormal_scope (record_date, work_order_id, reason),
    CONSTRAINT fk_quality_abnormal_department FOREIGN KEY (department_id) REFERENCES department(department_id),
    CONSTRAINT fk_quality_abnormal_unit FOREIGN KEY (unit_id) REFERENCES unit(unit_id),
    CONSTRAINT fk_quality_abnormal_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id),
    CONSTRAINT fk_quality_abnormal_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id)
);

INSERT IGNORE INTO quality_abnormal_record
    (record_date, department_id, unit_id, work_station_id, work_order_id, reason, occurrence_count)
SELECT mr.record_date, mr.department_id, mr.unit_id, mr.work_station_id, mr.work_order_id,
       reasons.reason,
       CASE reasons.reason_no
           WHEN 1 THEN MOD(mr.abnormal_quantity + DAY(mr.record_date), 7) + 3
           WHEN 2 THEN MOD(mr.defect_quantity, 5) + 2
           WHEN 3 THEN MOD(mr.scrap_quantity, 4) + 1
           WHEN 4 THEN MOD(mr.rework_quantity, 3) + 1
           ELSE MOD(mr.abnormal_quantity, 2)
       END
FROM monitoring_record mr
JOIN (SELECT 1 AS reason_no, '外觀破損（NG Pattern）' AS reason UNION ALL
      SELECT 2, '重量不符（品質異常）' UNION ALL
      SELECT 3, '雜物包入（客訴）' UNION ALL
      SELECT 4, '包裝錯誤（NG Pattern）' UNION ALL
      SELECT 5, '烘焙不均（品質異常）') reasons
WHERE mr.record_date BETWEEN '2026-08-18' AND '2026-08-21';
