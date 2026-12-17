-- Existing-database upgrade: run once after migrations 001 through 012.
ALTER TABLE work_order
    ADD COLUMN work_order_type VARCHAR(50) NULL AFTER work_order_no,
    ADD COLUMN work_date DATE NULL AFTER budget_cost,
    ADD COLUMN updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER created_at;

UPDATE work_order
SET work_order_type = CASE
        WHEN SUBSTRING_INDEX(work_order_no, '-', 1) = 'WO' THEN NULL
        ELSE SUBSTRING_INDEX(work_order_no, '-', 1)
    END,
    work_date = COALESCE(DATE(planned_start_at), DATE(created_at));

CREATE TABLE work_order_execution (
    execution_id INT NOT NULL AUTO_INCREMENT, work_order_id INT NOT NULL,
    actual_start_at DATETIME, actual_completion_at DATETIME,
    input_quantity INT NOT NULL DEFAULT 0, actual_output_quantity INT NOT NULL DEFAULT 0,
    good_quantity INT NOT NULL DEFAULT 0, defect_quantity INT NOT NULL DEFAULT 0,
    scrap_quantity INT NOT NULL DEFAULT 0, rework_quantity INT NOT NULL DEFAULT 0,
    abnormal_quantity INT NOT NULL DEFAULT 0, actual_cost DECIMAL(14,2) NOT NULL DEFAULT 0,
    quality_inspection_result VARCHAR(100), recorded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (execution_id),
    CONSTRAINT fk_work_order_execution_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    INDEX idx_work_order_execution_order (work_order_id, recorded_at)
);

INSERT INTO work_order_execution
    (work_order_id, actual_start_at, actual_completion_at, input_quantity,
     actual_output_quantity, good_quantity, defect_quantity, scrap_quantity,
     rework_quantity, abnormal_quantity, actual_cost)
SELECT work_order_id, actual_start_at, actual_completion_at, input_quantity,
       output_quantity,
       GREATEST(0, output_quantity - defect_quantity - scrap_quantity - rework_quantity),
       defect_quantity, scrap_quantity, rework_quantity, abnormal_quantity, actual_cost
FROM work_order;

ALTER TABLE work_order
    DROP COLUMN input_quantity,
    DROP COLUMN output_quantity,
    DROP COLUMN defect_quantity,
    DROP COLUMN scrap_quantity,
    DROP COLUMN rework_quantity,
    DROP COLUMN abnormal_quantity,
    DROP COLUMN actual_start_at,
    DROP COLUMN actual_completion_at,
    DROP COLUMN actual_cost;
