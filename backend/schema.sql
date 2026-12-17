-- ============================================================
-- YJS Work Order Monitor - Database Schema
-- 原始資料存於各業務表；比率與健康／績效分數由 monitoring.py 計算
-- ============================================================

CREATE TABLE IF NOT EXISTS factory (
    factory_id INT NOT NULL AUTO_INCREMENT, factory_name VARCHAR(100) NOT NULL,
    manager_name VARCHAR(100), allocated_manpower INT NOT NULL DEFAULT 0,
    PRIMARY KEY (factory_id), UNIQUE KEY uq_factory_name (factory_name)
);

CREATE TABLE IF NOT EXISTS department (
    department_id INT NOT NULL AUTO_INCREMENT, department_name VARCHAR(100) NOT NULL, factory_id INT NOT NULL,
    PRIMARY KEY (department_id), CONSTRAINT fk_department_factory FOREIGN KEY (factory_id) REFERENCES factory(factory_id),
    UNIQUE KEY uq_department_factory_name (factory_id, department_name)
);

CREATE TABLE IF NOT EXISTS unit (
    unit_id INT NOT NULL AUTO_INCREMENT, unit_name VARCHAR(100) NOT NULL, manager_id INT,
    allocated_manpower INT NOT NULL DEFAULT 0, allocated_equipment INT NOT NULL DEFAULT 0, department_id INT NOT NULL,
    PRIMARY KEY (unit_id), CONSTRAINT fk_unit_department FOREIGN KEY (department_id) REFERENCES department(department_id),
    UNIQUE KEY uq_unit_department_name (department_id, unit_name)
);

CREATE TABLE IF NOT EXISTS work_station (
    work_station_id INT NOT NULL AUTO_INCREMENT, work_station_name VARCHAR(100) NOT NULL, unit_id INT NOT NULL,
    PRIMARY KEY (work_station_id), CONSTRAINT fk_work_station_unit FOREIGN KEY (unit_id) REFERENCES unit(unit_id),
    UNIQUE KEY uq_work_station_unit_name (unit_id, work_station_name)
);

CREATE TABLE IF NOT EXISTS equipment (
    equipment_id INT NOT NULL AUTO_INCREMENT, equipment_name VARCHAR(200) NOT NULL, hourly_rate DECIMAL(14,2) NOT NULL DEFAULT 200,
    PRIMARY KEY (equipment_id), UNIQUE KEY uq_equipment_name (equipment_name)
);

CREATE TABLE IF NOT EXISTS employee (
    employee_id INT NOT NULL AUTO_INCREMENT, employee_name VARCHAR(100) NOT NULL, gender VARCHAR(20), country VARCHAR(100),
    department_id INT, unit_id INT, hourly_rate DECIMAL(14,2) NOT NULL DEFAULT 250, identity VARCHAR(50),
    PRIMARY KEY (employee_id), CONSTRAINT fk_employee_department FOREIGN KEY (department_id) REFERENCES department(department_id),
    CONSTRAINT fk_employee_unit FOREIGN KEY (unit_id) REFERENCES unit(unit_id),
    UNIQUE KEY uq_employee_department_unit_name (department_id, unit_id, employee_name)
);

CREATE TABLE IF NOT EXISTS user_account (
    user_id INT NOT NULL AUTO_INCREMENT, employee_id INT NOT NULL, email VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL, role VARCHAR(50) NOT NULL DEFAULT 'employee', is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id), CONSTRAINT fk_user_account_employee FOREIGN KEY (employee_id) REFERENCES employee(employee_id),
    UNIQUE KEY uq_user_account_employee (employee_id), UNIQUE KEY uq_user_account_email (email)
);

CREATE TABLE IF NOT EXISTS equipment_status_log (
    equipment_status_log_id INT NOT NULL AUTO_INCREMENT, equipment_id INT NOT NULL, department_id INT NOT NULL, unit_id INT NOT NULL, work_station_id INT NOT NULL, work_order_id INT, operation_parameter_id INT NULL,
    status_date DATE NOT NULL, status_start_at DATETIME NOT NULL, status_end_at DATETIME NULL,equipment_status VARCHAR(20) NOT NULL, status_note VARCHAR(200),
    PRIMARY KEY (equipment_status_log_id), CONSTRAINT fk_equipment_status_equipment FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id),
    INDEX idx_equipment_status_filters (status_date, department_id, unit_id, work_station_id), INDEX idx_equipment_status_work_order_operation (work_order_id, operation_parameter_id)
);

CREATE TABLE IF NOT EXISTS product (
    product_id INT NOT NULL AUTO_INCREMENT, product_name VARCHAR(200) NOT NULL,
    PRIMARY KEY (product_id), UNIQUE KEY uq_product_name (product_name)
);

CREATE TABLE IF NOT EXISTS material (
    material_id INT NOT NULL AUTO_INCREMENT, material_name VARCHAR(200) NOT NULL, unit VARCHAR(50), unit_price DECIMAL(14,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (material_id), UNIQUE KEY uq_material_name (material_name)
);

CREATE TABLE IF NOT EXISTS bom (
    bom_id INT NOT NULL AUTO_INCREMENT, product_id INT NOT NULL,
    version_no VARCHAR(30) NOT NULL, output_qty DECIMAL(14,3) NOT NULL,
    output_unit VARCHAR(50) NOT NULL, effective_from DATETIME NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE, remark VARCHAR(500), PRIMARY KEY (bom_id),
    CONSTRAINT fk_bom_product FOREIGN KEY (product_id) REFERENCES product(product_id),
    UNIQUE KEY uq_bom_product_version (product_id, version_no),
    INDEX idx_bom_product_effective (product_id, is_active, effective_from)
);

CREATE TABLE IF NOT EXISTS bom_detail (
    bom_detail_id INT NOT NULL AUTO_INCREMENT, bom_id INT NOT NULL, material_id INT NOT NULL,
    standard_qty DECIMAL(14,3) NOT NULL, unit VARCHAR(50) NOT NULL,
    base_unit VARCHAR(50) NOT NULL, conversion_to_base DECIMAL(14,6) NOT NULL DEFAULT 1,
    remark VARCHAR(500), PRIMARY KEY (bom_detail_id),
    CONSTRAINT fk_bom_detail_bom FOREIGN KEY (bom_id) REFERENCES bom(bom_id),
    CONSTRAINT fk_bom_detail_material FOREIGN KEY (material_id) REFERENCES material(material_id),
    UNIQUE KEY uq_bom_detail_material (bom_id, material_id)
);

CREATE TABLE IF NOT EXISTS work_order (
    work_order_id INT NOT NULL AUTO_INCREMENT, work_order_no VARCHAR(50) NOT NULL UNIQUE,
    work_order_type VARCHAR(50), work_station_id INT NOT NULL, product_id INT NOT NULL, status VARCHAR(20) NOT NULL DEFAULT '待處理',
    planned_quantity INT NOT NULL DEFAULT 0,
    planned_runtime_minutes DECIMAL(14,2) NOT NULL DEFAULT 0, planned_start_at DATETIME, planned_completion_at DATETIME,
    budget_cost DECIMAL(14,2) NOT NULL DEFAULT 0, work_date DATE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (work_order_id), CONSTRAINT fk_work_order_work_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id),
    CONSTRAINT fk_work_order_product FOREIGN KEY (product_id) REFERENCES product(product_id)
);

CREATE TABLE IF NOT EXISTS work_order_execution (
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

CREATE TABLE IF NOT EXISTS work_order_operation (
    work_order_operation_id INT NOT NULL AUTO_INCREMENT,
    work_order_id INT NOT NULL,
    operation_seq INT NOT NULL,
    operation_name VARCHAR(200) NOT NULL,
    equipment_id INT NOT NULL,
    operation_status ENUM('pending', 'normal', 'waiting', 'abnormal', 'completed') NOT NULL DEFAULT 'pending',
    planned_start_at DATETIME,
    planned_end_at DATETIME,
    actual_start_at DATETIME,
    actual_end_at DATETIME,
    PRIMARY KEY (work_order_operation_id),
    CONSTRAINT fk_work_order_operation_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    CONSTRAINT fk_work_order_operation_equipment FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id),
    UNIQUE KEY uq_work_order_operation_seq (work_order_id, operation_seq)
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

CREATE TABLE IF NOT EXISTS person_attendance (
    person_attendance_id INT NOT NULL AUTO_INCREMENT, employee_id INT NOT NULL,
    department_id INT NOT NULL, unit_id INT NOT NULL, attendance_date DATE NOT NULL,
    attendance_status VARCHAR(20) NOT NULL, work_station_id INT, work_order_id INT,
    clock_in_at DATETIME, clock_out_at DATETIME,
    PRIMARY KEY (person_attendance_id),
    CONSTRAINT fk_person_attendance_employee FOREIGN KEY (employee_id) REFERENCES employee(employee_id),
    CONSTRAINT fk_person_attendance_department FOREIGN KEY (department_id) REFERENCES department(department_id),
    CONSTRAINT fk_person_attendance_unit FOREIGN KEY (unit_id) REFERENCES unit(unit_id),
    CONSTRAINT fk_person_attendance_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id),
    CONSTRAINT fk_person_attendance_work_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    UNIQUE KEY uq_person_attendance_date (employee_id, attendance_date),
    INDEX idx_person_attendance_filters (attendance_date, department_id, unit_id)
);

CREATE TABLE IF NOT EXISTS person_work_log (
    person_work_log_id INT NOT NULL AUTO_INCREMENT, employee_id INT NOT NULL, log_date DATE NOT NULL,
    activity_type VARCHAR(20) NOT NULL, started_at DATETIME NULL, ended_at DATETIME NULL,
    work_station_id INT, work_order_id INT, is_abnormal BOOLEAN NOT NULL DEFAULT FALSE, note VARCHAR(200),
    PRIMARY KEY (person_work_log_id), CONSTRAINT fk_person_work_log_employee FOREIGN KEY (employee_id) REFERENCES employee(employee_id),
    CONSTRAINT fk_person_work_log_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id),
    CONSTRAINT fk_person_work_log_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    INDEX idx_person_work_log_date (employee_id, log_date)
);

CREATE TABLE IF NOT EXISTS material_status_log (
    material_status_log_id INT NOT NULL AUTO_INCREMENT, material_id INT NOT NULL,
    department_id INT NOT NULL, unit_id INT NOT NULL, work_station_id INT NOT NULL, work_order_id INT NOT NULL,
    status_date DATE NOT NULL, recorded_at DATETIME NOT NULL, remaining_shelf_life_days INT NOT NULL,
    inspection_abnormal_count INT NOT NULL DEFAULT 0,
    PRIMARY KEY (material_status_log_id),
    CONSTRAINT fk_material_status_material FOREIGN KEY (material_id) REFERENCES material(material_id),
    CONSTRAINT fk_material_status_department FOREIGN KEY (department_id) REFERENCES department(department_id),
    CONSTRAINT fk_material_status_unit FOREIGN KEY (unit_id) REFERENCES unit(unit_id),
    CONSTRAINT fk_material_status_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id),
    CONSTRAINT fk_material_status_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    INDEX idx_material_status_filters (status_date, department_id, unit_id, work_station_id, work_order_id),
    INDEX idx_material_status_recorded_at (recorded_at, department_id, unit_id, work_station_id, work_order_id)
);

CREATE TABLE IF NOT EXISTS operation_parameter (
    operation_parameter_id INT NOT NULL AUTO_INCREMENT, work_order_id INT NOT NULL, equipment_id INT,
    operation_start_at DATETIME NOT NULL, operation_end_at DATETIME,
    operation_status ENUM('normal', 'waiting', 'abnormal') NOT NULL DEFAULT 'normal',
    temperature DECIMAL(10,2), weight DECIMAL(14,3), PRIMARY KEY (operation_parameter_id),
    CONSTRAINT fk_operation_parameter_work_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    CONSTRAINT fk_operation_parameter_equipment FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id)
);

CREATE TABLE IF NOT EXISTS environment (
    environment_id INT NOT NULL AUTO_INCREMENT, work_order_id INT NOT NULL, work_station_id INT,
    record_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    temperature_actual DECIMAL(10,2) NOT NULL, temperature_target DECIMAL(10,2) NOT NULL, temperature_upper_limit DECIMAL(10,2) NOT NULL,
    humidity_actual DECIMAL(10,2) NOT NULL, humidity_target DECIMAL(10,2) NOT NULL, humidity_upper_limit DECIMAL(10,2) NOT NULL,
    dust_actual DECIMAL(10,2) NOT NULL, dust_target DECIMAL(10,2) NOT NULL, dust_upper_limit DECIMAL(10,2) NOT NULL,
    pressure_actual DECIMAL(10,2) NOT NULL, pressure_target DECIMAL(10,2) NOT NULL, pressure_upper_limit DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (environment_id), CONSTRAINT fk_environment_work_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    CONSTRAINT fk_environment_work_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id)
);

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

CREATE TABLE IF NOT EXISTS monitoring_record (
    monitoring_record_id INT NOT NULL AUTO_INCREMENT, work_order_id INT NOT NULL, department_id INT NOT NULL,
    unit_id INT NOT NULL, work_station_id INT NOT NULL, product_id INT NOT NULL, equipment_id INT,
    operation_parameter_id INT, environment_id INT, record_date DATE NOT NULL,
    stations_meeting_standard INT NOT NULL DEFAULT 0, total_stations INT NOT NULL DEFAULT 0,
    total_production_quantity INT NOT NULL DEFAULT 0, defect_quantity INT NOT NULL DEFAULT 0,
    scrap_quantity INT NOT NULL DEFAULT 0, rework_quantity INT NOT NULL DEFAULT 0, abnormal_quantity INT NOT NULL DEFAULT 0,
    actual_material_qty DECIMAL(14,3) NOT NULL DEFAULT 0, required_material_qty DECIMAL(14,3) NOT NULL DEFAULT 0,
    out_of_plan_material_qty DECIMAL(14,3) NOT NULL DEFAULT 0, material_consumed_qty DECIMAL(14,3) NOT NULL DEFAULT 0,
    material_loss_qty DECIMAL(14,3) NOT NULL DEFAULT 0, recycled_material_qty DECIMAL(14,3) NOT NULL DEFAULT 0,
    abnormal_downtime_minutes DECIMAL(14,2) NOT NULL DEFAULT 0, overspeed_minutes DECIMAL(14,2) NOT NULL DEFAULT 0,
    scheduled_runtime_minutes DECIMAL(14,2) NOT NULL DEFAULT 0, actual_runtime_minutes DECIMAL(14,2) NOT NULL DEFAULT 0,
    abnormal_footprint_minutes DECIMAL(14,2) NOT NULL DEFAULT 0, no_order_minutes DECIMAL(14,2) NOT NULL DEFAULT 0,
    total_input_minutes DECIMAL(14,2) NOT NULL DEFAULT 0, manpower_count INT NOT NULL DEFAULT 0,
    standard_output_quantity DECIMAL(14,3) NOT NULL DEFAULT 0, standard_output_per_person DECIMAL(14,3) NOT NULL DEFAULT 0,
    standard_labor_hours DECIMAL(14,2) NOT NULL DEFAULT 0, actual_labor_hours DECIMAL(14,2) NOT NULL DEFAULT 0,
    planned_quantity INT NOT NULL DEFAULT 0, actual_output_quantity INT NOT NULL DEFAULT 0,
    planned_completion_at DATETIME, actual_completion_at DATETIME,
    budget_cost DECIMAL(14,2) NOT NULL DEFAULT 0, actual_cost DECIMAL(14,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (monitoring_record_id),
    CONSTRAINT fk_monitoring_record_work_order FOREIGN KEY (work_order_id) REFERENCES work_order(work_order_id),
    CONSTRAINT fk_monitoring_record_department FOREIGN KEY (department_id) REFERENCES department(department_id),
    CONSTRAINT fk_monitoring_record_unit FOREIGN KEY (unit_id) REFERENCES unit(unit_id),
    CONSTRAINT fk_monitoring_record_work_station FOREIGN KEY (work_station_id) REFERENCES work_station(work_station_id),
    CONSTRAINT fk_monitoring_record_product FOREIGN KEY (product_id) REFERENCES product(product_id),
    CONSTRAINT fk_monitoring_record_equipment FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id),
    CONSTRAINT fk_monitoring_record_operation_parameter FOREIGN KEY (operation_parameter_id) REFERENCES operation_parameter(operation_parameter_id),
    CONSTRAINT fk_monitoring_record_environment FOREIGN KEY (environment_id) REFERENCES environment(environment_id),
    INDEX idx_monitoring_record_filters (department_id, unit_id, work_station_id, record_date),
    INDEX idx_monitoring_record_work_order_date (work_order_id, record_date)
);

-- ============================================================
-- 人員權限、異常與工單績效模組
-- ============================================================

CREATE TABLE IF NOT EXISTS identity (
    identity_id INT NOT NULL AUTO_INCREMENT,
    identity_name VARCHAR(50) NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (identity_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS identity_user (
    identity_user_id INT NOT NULL AUTO_INCREMENT,
    identity_id INT NOT NULL,
    employee_id INT NOT NULL,
    start_time DATETIME DEFAULT NULL,
    end_time DATETIME DEFAULT NULL,
    approved_by INT DEFAULT NULL,
    approved_at DATETIME DEFAULT NULL,
    PRIMARY KEY (identity_user_id),
    KEY identity_id (identity_id),
    KEY identity_user_ibfk_2 (employee_id),
    KEY fk_identity_user_approved_by (approved_by),
    CONSTRAINT fk_identity_user_approved_by
        FOREIGN KEY (approved_by)
        REFERENCES employee (employee_id),
    CONSTRAINT identity_user_ibfk_1
        FOREIGN KEY (identity_id)
        REFERENCES identity (identity_id),
    CONSTRAINT identity_user_ibfk_2
        FOREIGN KEY (employee_id)
        REFERENCES employee (employee_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS identity_permission (
    identity_permission_id INT NOT NULL AUTO_INCREMENT,
    identity_id INT NOT NULL,
    permission_code VARCHAR(50) NOT NULL,
    PRIMARY KEY (identity_permission_id),
    UNIQUE KEY identity_id (identity_id, permission_code),
    CONSTRAINT identity_permission_ibfk_1
        FOREIGN KEY (identity_id)
        REFERENCES identity (identity_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS identity_data_range (
    identity_data_range_id INT NOT NULL AUTO_INCREMENT,
    identity_id INT NOT NULL,
    module_code VARCHAR(50) NOT NULL,
    data_range TINYINT NOT NULL DEFAULT 0,
    PRIMARY KEY (identity_data_range_id),
    UNIQUE KEY uk_identity_module (identity_id, module_code),
    CONSTRAINT fk_identity_data_range_identity
        FOREIGN KEY (identity_id)
        REFERENCES identity (identity_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT chk_data_range
        CHECK (data_range BETWEEN 0 AND 4)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS exception (
    exception_id INT NOT NULL AUTO_INCREMENT,
    work_order_id INT NOT NULL,
    exception_type VARCHAR(30) NOT NULL,
    priority VARCHAR(10) NOT NULL,
    description TEXT NOT NULL,
    report_type VARCHAR(20) DEFAULT NULL,
    reporter_id INT DEFAULT NULL,
    reporter_role VARCHAR(20) DEFAULT NULL,
    reporter VARCHAR(100) DEFAULT NULL,
    occurrence_time DATETIME NOT NULL,
    handling_notified_at DATETIME DEFAULT NULL,
    status VARCHAR(40) NOT NULL DEFAULT 'pending_record',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (exception_id),
    KEY idx_exception_work_order (work_order_id),
    KEY idx_exception_type (exception_type),
    KEY idx_exception_priority (priority),
    KEY idx_exception_status (status),
    KEY idx_exception_occurrence_time (occurrence_time),
    KEY idx_exception_reporter_id (reporter_id),
    CONSTRAINT fk_exception_reporter
        FOREIGN KEY (reporter_id)
        REFERENCES employee (employee_id),
    CONSTRAINT fk_exceptions_work_order
        FOREIGN KEY (work_order_id)
        REFERENCES work_order (work_order_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS exception_record (
    record_id INT NOT NULL AUTO_INCREMENT,
    exception_id INT NOT NULL,
    record_content TEXT NOT NULL,
    handling_result TEXT DEFAULT NULL,
    created_by INT DEFAULT NULL,
    recorded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (record_id),
    KEY fk_exception_record_exception (exception_id),
    KEY idx_exception_record_created_by (created_by),
    CONSTRAINT fk_exception_record_created_by
        FOREIGN KEY (created_by)
        REFERENCES employee (employee_id),
    CONSTRAINT fk_exception_record_exception
        FOREIGN KEY (exception_id)
        REFERENCES exception (exception_id)
        ON DELETE CASCADE
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS exception_approval (
    approval_id INT NOT NULL AUTO_INCREMENT,
    exception_id INT NOT NULL,
    approval_type VARCHAR(20) NOT NULL,
    result VARCHAR(20) NOT NULL DEFAULT 'pending',
    comment TEXT DEFAULT NULL,
    approved_by INT DEFAULT NULL,
    approved_at DATETIME DEFAULT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (approval_id),
    UNIQUE KEY uq_exception_approval_type (exception_id, approval_type),
    KEY idx_exception_approval_result (result),
    KEY idx_exception_approval_approved_by (approved_by),
    CONSTRAINT fk_exception_approval_exception
        FOREIGN KEY (exception_id)
        REFERENCES exception (exception_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_exception_approval_approved_by
        FOREIGN KEY (approved_by)
        REFERENCES employee (employee_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS exception_status_history (
    history_id INT NOT NULL AUTO_INCREMENT,
    exception_id INT NOT NULL,
    from_status VARCHAR(40) DEFAULT NULL,
    to_status VARCHAR(40) NOT NULL,
    changed_by INT DEFAULT NULL,
    changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    comment TEXT DEFAULT NULL,
    PRIMARY KEY (history_id),
    KEY idx_exception_status_history_exception (exception_id),
    KEY idx_exception_status_history_changed_at (changed_at),
    KEY idx_exception_status_history_changed_by (changed_by),
    CONSTRAINT fk_exception_status_history_exception
        FOREIGN KEY (exception_id)
        REFERENCES exception (exception_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_exception_status_history_changed_by
        FOREIGN KEY (changed_by)
        REFERENCES employee (employee_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS institutional_standard (
    standard_id INT NOT NULL AUTO_INCREMENT,
    scope VARCHAR(50) NOT NULL,
    standard_key VARCHAR(100) NOT NULL,
    label VARCHAR(200) NOT NULL,
    enabled TINYINT(1) NOT NULL DEFAULT 1,
    deleted TINYINT(1) NOT NULL DEFAULT 0,
    value DECIMAL(12,4) NOT NULL,
    unit VARCHAR(30) NOT NULL,
    min_value DECIMAL(12,4) DEFAULT NULL,
    updated_by INT DEFAULT NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (standard_id),
    UNIQUE KEY uq_institutional_scope_key (scope, standard_key),
    KEY idx_institutional_scope (scope),
    KEY idx_institutional_updated_by (updated_by),
    CONSTRAINT fk_institutional_standard_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES employee (employee_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS monitoring_abnormal_event (
    abnormal_event_id INT NOT NULL AUTO_INCREMENT,
    monitoring_record_id INT NOT NULL,
    standard_id INT DEFAULT NULL,
    category VARCHAR(30) NOT NULL,
    metric_key VARCHAR(100) NOT NULL,
    actual_value DECIMAL(16,4) DEFAULT NULL,
    standard_value DECIMAL(16,4) DEFAULT NULL,
    status ENUM('active', 'resolved') NOT NULL DEFAULT 'active',
    detected_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at DATETIME DEFAULT NULL,
    PRIMARY KEY (abnormal_event_id),
    UNIQUE KEY uq_monitoring_abnormal_metric (monitoring_record_id, metric_key),
    KEY idx_monitoring_abnormal_status (status, detected_at),
    KEY idx_monitoring_abnormal_category (category),
    KEY fk_monitoring_abnormal_standard (standard_id),
    CONSTRAINT fk_monitoring_abnormal_record
        FOREIGN KEY (monitoring_record_id)
        REFERENCES monitoring_record (monitoring_record_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_monitoring_abnormal_standard
        FOREIGN KEY (standard_id)
        REFERENCES institutional_standard (standard_id)
        ON DELETE SET NULL
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS statistical_standard (
    statistic_id INT NOT NULL AUTO_INCREMENT,
    standard_key VARCHAR(100) NOT NULL,
    name VARCHAR(200) NOT NULL,
    category VARCHAR(50) NOT NULL,
    average DECIMAL(16,4) DEFAULT NULL,
    deviation DECIMAL(16,4) DEFAULT NULL,
    median DECIMAL(16,4) DEFAULT NULL,
    sample_count INT NOT NULL DEFAULT 0,
    unit VARCHAR(30) NOT NULL DEFAULT '',
    source_date DATE DEFAULT NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (statistic_id),
    UNIQUE KEY uq_statistical_standard_key (standard_key),
    KEY idx_statistical_category (category)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS statistical_standard_history (
    history_id INT NOT NULL AUTO_INCREMENT,
    statistic_id INT NOT NULL,
    standard_key VARCHAR(100) NOT NULL,
    average DECIMAL(16,4) DEFAULT NULL,
    deviation DECIMAL(16,4) DEFAULT NULL,
    median DECIMAL(16,4) DEFAULT NULL,
    sample_count INT NOT NULL DEFAULT 0,
    unit VARCHAR(30) NOT NULL DEFAULT '',
    source_start_date DATE DEFAULT NULL,
    source_end_date DATE DEFAULT NULL,
    source_note VARCHAR(500) DEFAULT NULL,
    calculated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (history_id),
    KEY idx_statistical_history_statistic (statistic_id),
    KEY idx_statistical_history_key (standard_key),
    KEY idx_statistical_history_calculated_at (calculated_at),
    CONSTRAINT fk_statistical_history_statistic
        FOREIGN KEY (statistic_id)
        REFERENCES statistical_standard (statistic_id)
        ON DELETE CASCADE
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS standard_metric_definition (
    definition_id INT NOT NULL AUTO_INCREMENT,
    standard_key VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    name VARCHAR(200) NOT NULL,
    source_fields JSON NOT NULL,
    formula TEXT DEFAULT NULL,
    notes TEXT DEFAULT NULL,
    enabled TINYINT(1) NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (definition_id),
    UNIQUE KEY uq_standard_metric_definition_key (standard_key),
    KEY idx_standard_metric_definition_category (category)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS standard_timing_event (
    timing_event_id INT NOT NULL AUTO_INCREMENT,
    event_code VARCHAR(100) NOT NULL,
    standard_key VARCHAR(100) NOT NULL,
    work_order_id INT DEFAULT NULL,
    started_at DATETIME NOT NULL,
    ended_at DATETIME NOT NULL,
    is_demo TINYINT(1) NOT NULL DEFAULT 0,
    notes VARCHAR(255) DEFAULT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (timing_event_id),
    UNIQUE KEY uq_standard_timing_event (event_code, work_order_id, started_at),
    KEY idx_standard_timing_event_key (standard_key),
    KEY idx_standard_timing_event_work_order (work_order_id),
    CONSTRAINT fk_standard_timing_event_work_order
        FOREIGN KEY (work_order_id)
        REFERENCES work_order (work_order_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS exception_scoring_rule (
    rule_id INT NOT NULL AUTO_INCREMENT,
    rule_key VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    name VARCHAR(200) NOT NULL,
    enabled TINYINT(1) NOT NULL DEFAULT 1,
    priority VARCHAR(10) NOT NULL,
    exception_deduction DECIMAL(10,2) NOT NULL,
    hourly_overdue_deduction DECIMAL(10,2) NOT NULL,
    max_overdue_deduction DECIMAL(10,2) NOT NULL,
    updated_by INT DEFAULT NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (rule_id),
    UNIQUE KEY uq_exception_scoring_rule_key (rule_key),
    KEY idx_exception_scoring_category (category),
    KEY idx_exception_scoring_updated_by (updated_by),
    CONSTRAINT fk_exception_scoring_rule_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES employee (employee_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS work_order_performance_weight (
    weight_id INT NOT NULL AUTO_INCREMENT,
    metric_code VARCHAR(50) NOT NULL,
    metric_name VARCHAR(100) NOT NULL,
    weight DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    is_enabled TINYINT(1) NOT NULL DEFAULT 1,
    created_at DATETIME DEFAULT NULL,
    updated_at DATETIME DEFAULT NULL,
    PRIMARY KEY (weight_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS work_order_performance_deduction (
    deduction_id INT NOT NULL AUTO_INCREMENT,
    anomaly_code VARCHAR(50) NOT NULL,
    anomaly_name VARCHAR(100) NOT NULL,
    deduction_score DECIMAL(8,2) NOT NULL DEFAULT 0.00,
    enabled TINYINT(1) NOT NULL DEFAULT 1,
    description TEXT DEFAULT NULL,
    created_at DATETIME DEFAULT NULL,
    updated_at DATETIME DEFAULT NULL,
    PRIMARY KEY (deduction_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS work_order_performance_anomaly (
    anomaly_id INT NOT NULL AUTO_INCREMENT,
    work_order_id INT NOT NULL,
    deduction_id INT NOT NULL,
    anomaly_date DATE DEFAULT NULL,
    remark TEXT DEFAULT NULL,
    created_at DATETIME DEFAULT NULL,
    PRIMARY KEY (anomaly_id)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4
COLLATE=utf8mb4_general_ci;
