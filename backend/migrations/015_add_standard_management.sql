-- 將標準管理與異常流程資料表安全加入既有資料庫。
-- 此 migration 只新增資料表與可為 NULL 的欄位，不會刪除或覆寫既有資料。

SET @current_schema = DATABASE();
SET @has_handling_notified_at = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = @current_schema
      AND table_name = 'exception'
      AND column_name = 'handling_notified_at'
);
SET @add_handling_notified_at_sql = IF(
    @has_handling_notified_at = 0,
    'ALTER TABLE exception ADD COLUMN handling_notified_at DATETIME NULL AFTER occurrence_time',
    'SELECT 1'
);
PREPARE add_handling_notified_at_statement FROM @add_handling_notified_at_sql;
EXECUTE add_handling_notified_at_statement;
DEALLOCATE PREPARE add_handling_notified_at_statement;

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
        FOREIGN KEY (exception_id) REFERENCES exception (exception_id) ON DELETE CASCADE,
    CONSTRAINT fk_exception_approval_approved_by
        FOREIGN KEY (approved_by) REFERENCES employee (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
        FOREIGN KEY (exception_id) REFERENCES exception (exception_id) ON DELETE CASCADE,
    CONSTRAINT fk_exception_status_history_changed_by
        FOREIGN KEY (changed_by) REFERENCES employee (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
        FOREIGN KEY (updated_by) REFERENCES employee (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
        FOREIGN KEY (statistic_id) REFERENCES statistical_standard (statistic_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
        FOREIGN KEY (work_order_id) REFERENCES work_order (work_order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
        FOREIGN KEY (updated_by) REFERENCES employee (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
