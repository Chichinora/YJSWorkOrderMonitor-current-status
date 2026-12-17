from extensions import db


class Factory(db.Model):
    __tablename__ = 'factory'
    factory_id = db.Column(db.Integer, primary_key=True)
    factory_name = db.Column(db.String(100), nullable=False, unique=True)


class Department(db.Model):
    __tablename__ = 'department'
    department_id = db.Column(db.Integer, primary_key=True)
    department_name = db.Column(db.String(100), nullable=False)
    factory_id = db.Column(db.Integer, db.ForeignKey('factory.factory_id'), nullable=False)


class Unit(db.Model):
    __tablename__ = 'unit'
    unit_id = db.Column(db.Integer, primary_key=True)
    unit_name = db.Column(db.String(100), nullable=False)
    manager_id = db.Column(db.Integer)
    department_id = db.Column(db.Integer, db.ForeignKey('department.department_id'), nullable=False)
    allocated_manpower = db.Column(db.Integer, nullable=False, default=0)
    department = db.relationship('Department')


class WorkStation(db.Model):
    __tablename__ = 'work_station'
    work_station_id = db.Column(db.Integer, primary_key=True)
    work_station_name = db.Column(db.String(100), nullable=False)
    unit_id = db.Column(db.Integer, db.ForeignKey('unit.unit_id'), nullable=False)
    unit = db.relationship('Unit')


class Product(db.Model):
    __tablename__ = 'product'
    product_id = db.Column(db.Integer, primary_key=True)
    product_name = db.Column(db.String(200), nullable=False)


class Material(db.Model):
    __tablename__ = 'material'
    material_id = db.Column(db.Integer, primary_key=True)
    material_name = db.Column(db.String(200), nullable=False)
    unit = db.Column(db.String(50))
    unit_price = db.Column(db.Numeric(14, 2), nullable=False, default=0)


class Employee(db.Model):
    __tablename__ = 'employee'
    employee_id = db.Column(db.Integer, primary_key=True)
    employee_name = db.Column(db.String(100), nullable=False)
    gender = db.Column(db.String(20))
    country = db.Column(db.String(100))
    department_id = db.Column(db.Integer, db.ForeignKey('department.department_id'))
    unit_id = db.Column(db.Integer, db.ForeignKey('unit.unit_id'))
    hourly_rate = db.Column(db.Numeric(14, 2), nullable=False, default=250)
    identity = db.Column(db.String(50))


class UserAccount(db.Model):
    __tablename__ = 'user_account'
    user_id = db.Column(db.Integer, primary_key=True)
    employee_id = db.Column(db.Integer, db.ForeignKey('employee.employee_id'), nullable=False)
    email = db.Column(db.String(255), nullable=False, unique=True)
    password_hash = db.Column(db.String(255), nullable=False)
    role = db.Column(db.String(50), nullable=False, default='employee')
    is_active = db.Column(db.Boolean, nullable=False, default=True)
    created_at = db.Column(db.DateTime, nullable=False, server_default=db.func.current_timestamp())
    updated_at = db.Column(db.DateTime, nullable=False, server_default=db.func.current_timestamp(), onupdate=db.func.current_timestamp())


class PersonAttendance(db.Model):
    __tablename__ = 'person_attendance'
    person_attendance_id = db.Column(db.Integer, primary_key=True)
    employee_id = db.Column(db.Integer, db.ForeignKey('employee.employee_id'), nullable=False)
    department_id = db.Column(db.Integer, db.ForeignKey('department.department_id'), nullable=False)
    unit_id = db.Column(db.Integer, db.ForeignKey('unit.unit_id'), nullable=False)
    attendance_date = db.Column(db.Date, nullable=False)
    attendance_status = db.Column(db.String(20), nullable=False)
    work_station_id = db.Column(db.Integer, db.ForeignKey('work_station.work_station_id'))
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'))
    clock_in_at = db.Column(db.DateTime)
    clock_out_at = db.Column(db.DateTime)


class PersonWorkLog(db.Model):
    __tablename__ = 'person_work_log'
    person_work_log_id = db.Column(db.Integer, primary_key=True)
    employee_id = db.Column(db.Integer, db.ForeignKey('employee.employee_id'), nullable=False)
    log_date = db.Column(db.Date, nullable=False)
    activity_type = db.Column(db.String(20), nullable=False)
    started_at = db.Column(db.DateTime, nullable=False)
    ended_at = db.Column(db.DateTime, nullable=False)
    work_station_id = db.Column(db.Integer, db.ForeignKey('work_station.work_station_id'))
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'))
    is_abnormal = db.Column(db.Boolean, nullable=False, default=False)
    note = db.Column(db.String(200))


class EquipmentStatusLog(db.Model):
    __tablename__ = 'equipment_status_log'
    equipment_status_log_id = db.Column(db.Integer, primary_key=True)
    equipment_id = db.Column(db.Integer, db.ForeignKey('equipment.equipment_id'), nullable=False)
    department_id = db.Column(db.Integer, db.ForeignKey('department.department_id'), nullable=False)
    unit_id = db.Column(db.Integer, db.ForeignKey('unit.unit_id'), nullable=False)
    work_station_id = db.Column(db.Integer, db.ForeignKey('work_station.work_station_id'), nullable=False)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'))
    operation_parameter_id = db.Column(db.Integer, db.ForeignKey('operation_parameter.operation_parameter_id'))
    status_date = db.Column(db.Date, nullable=False)
    status_start_at = db.Column(db.DateTime, nullable=False)
    status_end_at = db.Column(db.DateTime)
    equipment_status = db.Column(db.String(20), nullable=False)
    status_note = db.Column(db.String(200))
    work_order = db.relationship('WorkOrder')


class MaterialStatusLog(db.Model):
    __tablename__ = 'material_status_log'
    material_status_log_id = db.Column(db.Integer, primary_key=True)
    material_id = db.Column(db.Integer, db.ForeignKey('material.material_id'), nullable=False)
    department_id = db.Column(db.Integer, db.ForeignKey('department.department_id'), nullable=False)
    unit_id = db.Column(db.Integer, db.ForeignKey('unit.unit_id'), nullable=False)
    work_station_id = db.Column(db.Integer, db.ForeignKey('work_station.work_station_id'), nullable=False)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'), nullable=False)
    status_date = db.Column(db.Date, nullable=False)
    recorded_at = db.Column(db.DateTime, nullable=False)
    remaining_shelf_life_days = db.Column(db.Integer, nullable=False)
    inspection_abnormal_count = db.Column(db.Integer, nullable=False, default=0)


class Equipment(db.Model):
    __tablename__ = 'equipment'
    equipment_id = db.Column(db.Integer, primary_key=True)
    equipment_name = db.Column(db.String(200), nullable=False)
    hourly_rate = db.Column(db.Numeric(14, 2), nullable=False, default=200)


class WorkOrder(db.Model):
    __tablename__ = 'work_order'
    work_order_id = db.Column(db.Integer, primary_key=True)
    work_order_no = db.Column(db.String(50), nullable=False, unique=True)
    work_order_type = db.Column(db.String(50))
    work_station_id = db.Column(db.Integer, db.ForeignKey('work_station.work_station_id'), nullable=False)
    status = db.Column(db.String(20), nullable=False)
    planned_quantity = db.Column(db.Integer, nullable=False, default=0)
    planned_runtime_minutes = db.Column(db.Numeric(14, 2), nullable=False, default=0)
    planned_start_at = db.Column(db.DateTime)
    planned_completion_at = db.Column(db.DateTime)
    budget_cost = db.Column(db.Numeric(14, 2), nullable=False, default=0)
    work_date = db.Column(db.Date)
    product_id = db.Column(db.Integer, db.ForeignKey('product.product_id'), nullable=False)
    created_at = db.Column(db.DateTime, server_default=db.func.current_timestamp())
    updated_at = db.Column(db.DateTime, server_default=db.func.current_timestamp(), onupdate=db.func.current_timestamp())
    product = db.relationship('Product')
    work_station = db.relationship('WorkStation')

    def to_dict(self):
        return {
            'work_order_id': self.work_order_id,
            'work_order_no': self.work_order_no,
            'work_order_type': self.work_order_type,
            'product_id': self.product_id,
            'work_station_id': self.work_station_id,
            'planned_quantity': self.planned_quantity,
            'planned_start_at': self.planned_start_at.isoformat() if self.planned_start_at else None,
            'planned_completion_at': self.planned_completion_at.isoformat() if self.planned_completion_at else None,
            'budget_cost': float(self.budget_cost or 0),
            'status': self.status,
            'work_date': self.work_date.isoformat() if self.work_date else None,
            'created_at': self.created_at.isoformat() if self.created_at else None,
            'updated_at': self.updated_at.isoformat() if self.updated_at else None,
        }


class WorkOrderExecution(db.Model):
    __tablename__ = 'work_order_execution'
    execution_id = db.Column(db.Integer, primary_key=True)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'), nullable=False)
    actual_start_at = db.Column(db.DateTime)
    actual_completion_at = db.Column(db.DateTime)
    input_quantity = db.Column(db.Integer, nullable=False, default=0)
    actual_output_quantity = db.Column(db.Integer, nullable=False, default=0)
    good_quantity = db.Column(db.Integer, nullable=False, default=0)
    defect_quantity = db.Column(db.Integer, nullable=False, default=0)
    scrap_quantity = db.Column(db.Integer, nullable=False, default=0)
    rework_quantity = db.Column(db.Integer, nullable=False, default=0)
    abnormal_quantity = db.Column(db.Integer, nullable=False, default=0)
    actual_cost = db.Column(db.Numeric(14, 2), nullable=False, default=0)
    quality_inspection_result = db.Column(db.String(100))
    recorded_at = db.Column(db.DateTime, server_default=db.func.current_timestamp())
    updated_at = db.Column(db.DateTime, server_default=db.func.current_timestamp(), onupdate=db.func.current_timestamp())
    work_order = db.relationship('WorkOrder', backref=db.backref('executions', order_by=recorded_at))

class WorkOrderOperation(db.Model):
    __tablename__ = 'work_order_operation'
    work_order_operation_id = db.Column(db.Integer, primary_key=True)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'), nullable=False)
    operation_seq = db.Column(db.Integer, nullable=False)
    operation_name = db.Column(db.String(200), nullable=False)
    equipment_id = db.Column(db.Integer, db.ForeignKey('equipment.equipment_id'), nullable=False)
    operation_status = db.Column(db.String(20), nullable=False, default='pending')
    planned_start_at = db.Column(db.DateTime)
    planned_end_at = db.Column(db.DateTime)
    actual_start_at = db.Column(db.DateTime)
    actual_end_at = db.Column(db.DateTime)
    work_order = db.relationship('WorkOrder', backref=db.backref('operations', order_by=operation_seq))
    equipment = db.relationship('Equipment')


class WorkOrderMaterial(db.Model):
    __tablename__ = 'work_order_material'
    work_order_material_id = db.Column(db.Integer, primary_key=True)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'), nullable=False)
    material_id = db.Column(db.Integer, db.ForeignKey('material.material_id'), nullable=False)
    planned_quantity = db.Column(db.Numeric(14, 3), nullable=False, default=0)
    actual_quantity = db.Column(db.Numeric(14, 3), nullable=False, default=0)
    material = db.relationship('Material')


class Bom(db.Model):
    __tablename__ = 'bom'
    bom_id = db.Column(db.Integer, primary_key=True)
    product_id = db.Column(db.Integer, db.ForeignKey('product.product_id'), nullable=False)
    version_no = db.Column(db.String(30), nullable=False)
    output_qty = db.Column(db.Numeric(14, 3), nullable=False)
    output_unit = db.Column(db.String(50), nullable=False)
    effective_from = db.Column(db.DateTime, nullable=False)
    is_active = db.Column(db.Boolean, nullable=False, default=True)
    remark = db.Column(db.String(500))
    product = db.relationship('Product')
    details = db.relationship('BomDetail', backref='bom', cascade='all, delete-orphan')


class BomDetail(db.Model):
    __tablename__ = 'bom_detail'
    bom_detail_id = db.Column(db.Integer, primary_key=True)
    bom_id = db.Column(db.Integer, db.ForeignKey('bom.bom_id'), nullable=False)
    material_id = db.Column(db.Integer, db.ForeignKey('material.material_id'), nullable=False)
    standard_qty = db.Column(db.Numeric(14, 3), nullable=False)
    unit = db.Column(db.String(50), nullable=False)
    base_unit = db.Column(db.String(50), nullable=False)
    conversion_to_base = db.Column(db.Numeric(14, 6), nullable=False, default=1)
    remark = db.Column(db.String(500))
    material = db.relationship('Material')


class OperationParameter(db.Model):
    """既有 operation_parameter 表：每筆紀錄代表一段工序的實際執行時間。"""
    __tablename__ = 'operation_parameter'
    operation_parameter_id = db.Column(db.Integer, primary_key=True)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'), nullable=False)
    equipment_id = db.Column(db.Integer, db.ForeignKey('equipment.equipment_id'))
    operation_status = db.Column(db.String(20), nullable=False, default='normal')
    operation_start_at = db.Column(db.DateTime, nullable=False)
    operation_end_at = db.Column(db.DateTime)
    work_order = db.relationship('WorkOrder')


class Environment(db.Model):
    __tablename__ = 'environment'
    environment_id = db.Column(db.Integer, primary_key=True)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'), nullable=False)
    work_station_id = db.Column(db.Integer, db.ForeignKey('work_station.work_station_id'))
    record_time = db.Column(db.DateTime, nullable=False)
    temperature_actual = db.Column(db.Numeric(10, 2), nullable=False)
    temperature_target = db.Column(db.Numeric(10, 2), nullable=False)
    temperature_upper_limit = db.Column(db.Numeric(10, 2), nullable=False)
    humidity_actual = db.Column(db.Numeric(10, 2), nullable=False)
    humidity_target = db.Column(db.Numeric(10, 2), nullable=False)
    humidity_upper_limit = db.Column(db.Numeric(10, 2), nullable=False)
    dust_actual = db.Column(db.Numeric(10, 2), nullable=False)
    dust_target = db.Column(db.Numeric(10, 2), nullable=False)
    dust_upper_limit = db.Column(db.Numeric(10, 2), nullable=False)
    pressure_actual = db.Column(db.Numeric(10, 2), nullable=False)
    pressure_target = db.Column(db.Numeric(10, 2), nullable=False)
    pressure_upper_limit = db.Column(db.Numeric(10, 2), nullable=False)


class MonitoringRecord(db.Model):
    __tablename__ = 'monitoring_record'
    monitoring_record_id = db.Column(db.Integer, primary_key=True)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'), nullable=False)
    department_id = db.Column(db.Integer, db.ForeignKey('department.department_id'), nullable=False)
    unit_id = db.Column(db.Integer, db.ForeignKey('unit.unit_id'), nullable=False)
    work_station_id = db.Column(db.Integer, db.ForeignKey('work_station.work_station_id'), nullable=False)
    product_id = db.Column(db.Integer, db.ForeignKey('product.product_id'), nullable=False)
    equipment_id = db.Column(db.Integer, db.ForeignKey('equipment.equipment_id'))
    environment_id = db.Column(db.Integer, db.ForeignKey('environment.environment_id'))
    record_date = db.Column(db.Date, nullable=False)

    stations_meeting_standard = db.Column(db.Integer, nullable=False)
    total_stations = db.Column(db.Integer, nullable=False)
    total_production_quantity = db.Column(db.Integer, nullable=False)
    defect_quantity = db.Column(db.Integer, nullable=False)
    scrap_quantity = db.Column(db.Integer, nullable=False)
    rework_quantity = db.Column(db.Integer, nullable=False)
    abnormal_quantity = db.Column(db.Integer, nullable=False)
    actual_material_qty = db.Column(db.Numeric(14, 3), nullable=False)
    required_material_qty = db.Column(db.Numeric(14, 3), nullable=False)
    out_of_plan_material_qty = db.Column(db.Numeric(14, 3), nullable=False)
    material_consumed_qty = db.Column(db.Numeric(14, 3), nullable=False)
    material_loss_qty = db.Column(db.Numeric(14, 3), nullable=False)
    recycled_material_qty = db.Column(db.Numeric(14, 3), nullable=False)
    abnormal_downtime_minutes = db.Column(db.Numeric(14, 2), nullable=False)
    overspeed_minutes = db.Column(db.Numeric(14, 2), nullable=False)
    scheduled_runtime_minutes = db.Column(db.Numeric(14, 2), nullable=False)
    actual_runtime_minutes = db.Column(db.Numeric(14, 2), nullable=False)
    abnormal_footprint_minutes = db.Column(db.Numeric(14, 2), nullable=False)
    no_order_minutes = db.Column(db.Numeric(14, 2), nullable=False)
    total_input_minutes = db.Column(db.Numeric(14, 2), nullable=False)
    manpower_count = db.Column(db.Integer, nullable=False)
    standard_output_per_person = db.Column(db.Numeric(14, 3), nullable=False)
    standard_labor_hours = db.Column(db.Numeric(14, 2), nullable=False)
    actual_labor_hours = db.Column(db.Numeric(14, 2), nullable=False)
    planned_quantity = db.Column(db.Integer, nullable=False)
    actual_output_quantity = db.Column(db.Integer, nullable=False)
    planned_completion_at = db.Column(db.DateTime)
    actual_completion_at = db.Column(db.DateTime)
    budget_cost = db.Column(db.Numeric(14, 2), nullable=False)
    actual_cost = db.Column(db.Numeric(14, 2), nullable=False)

    work_order = db.relationship('WorkOrder')
    department = db.relationship('Department')
    unit = db.relationship('Unit')
    work_station = db.relationship('WorkStation')
    product = db.relationship('Product')
    environment = db.relationship('Environment')


class QualityAbnormalRecord(db.Model):
    """品質異常原因明細，供品質 Pareto 圖使用。"""
    __tablename__ = 'quality_abnormal_record'
    quality_abnormal_record_id = db.Column(db.Integer, primary_key=True)
    record_date = db.Column(db.Date, nullable=False)
    department_id = db.Column(db.Integer, db.ForeignKey('department.department_id'), nullable=False)
    unit_id = db.Column(db.Integer, db.ForeignKey('unit.unit_id'), nullable=False)
    work_station_id = db.Column(db.Integer, db.ForeignKey('work_station.work_station_id'), nullable=False)
    work_order_id = db.Column(db.Integer, db.ForeignKey('work_order.work_order_id'), nullable=False)
    reason = db.Column(db.String(100), nullable=False)
    occurrence_count = db.Column(db.Integer, nullable=False, default=0)


class InstitutionalStandard(db.Model):
    __tablename__ = 'institutional_standard'
    standard_id = db.Column(db.Integer, primary_key=True)
    scope = db.Column(db.String(50), nullable=False)
    standard_key = db.Column(db.String(100), nullable=False)
    label = db.Column(db.String(200), nullable=False)
    enabled = db.Column(db.Boolean, nullable=False, default=True)
    deleted = db.Column(db.Boolean, nullable=False, default=False)
    value = db.Column(db.Numeric(12, 4), nullable=False)
    unit = db.Column(db.String(30), nullable=False)
    min_value = db.Column(db.Numeric(12, 4))
    updated_by = db.Column(db.Integer, db.ForeignKey('employee.employee_id'))
    updated_at = db.Column(db.DateTime, nullable=False, server_default=db.func.current_timestamp(), onupdate=db.func.current_timestamp())


class StatisticalStandard(db.Model):
    __tablename__ = 'statistical_standard'
    statistic_id = db.Column(db.Integer, primary_key=True)
    standard_key = db.Column(db.String(100), nullable=False, unique=True)
    name = db.Column(db.String(200), nullable=False)
    category = db.Column(db.String(50), nullable=False)
    average = db.Column(db.Numeric(16, 4))
    deviation = db.Column(db.Numeric(16, 4))
    median = db.Column(db.Numeric(16, 4))
    sample_count = db.Column(db.Integer, nullable=False, default=0)
    unit = db.Column(db.String(30), nullable=False, default='')
    source_date = db.Column(db.Date)
    updated_at = db.Column(db.DateTime, nullable=False, server_default=db.func.current_timestamp(), onupdate=db.func.current_timestamp())


class StandardMetricDefinition(db.Model):
    __tablename__ = 'standard_metric_definition'
    definition_id = db.Column(db.Integer, primary_key=True)
    standard_key = db.Column(db.String(100), nullable=False, unique=True)
    category = db.Column(db.String(50), nullable=False)
    name = db.Column(db.String(200), nullable=False)
    source_fields = db.Column(db.JSON, nullable=False)
    formula = db.Column(db.Text)
    notes = db.Column(db.Text)
    enabled = db.Column(db.Boolean, nullable=False, default=True)
    created_at = db.Column(db.DateTime, nullable=False, server_default=db.func.current_timestamp())
    updated_at = db.Column(db.DateTime, nullable=False, server_default=db.func.current_timestamp(), onupdate=db.func.current_timestamp())


class ExceptionScoringRule(db.Model):
    __tablename__ = 'exception_scoring_rule'
    rule_id = db.Column(db.Integer, primary_key=True)
    rule_key = db.Column(db.String(100), nullable=False, unique=True)
    category = db.Column(db.String(50), nullable=False)
    name = db.Column(db.String(200), nullable=False)
    enabled = db.Column(db.Boolean, nullable=False, default=True)
    priority = db.Column(db.String(10), nullable=False)
    exception_deduction = db.Column(db.Numeric(10, 2), nullable=False)
    hourly_overdue_deduction = db.Column(db.Numeric(10, 2), nullable=False)
    max_overdue_deduction = db.Column(db.Numeric(10, 2), nullable=False)
    updated_by = db.Column(db.Integer, db.ForeignKey('employee.employee_id'))
    updated_at = db.Column(db.DateTime, nullable=False, server_default=db.func.current_timestamp(), onupdate=db.func.current_timestamp())
