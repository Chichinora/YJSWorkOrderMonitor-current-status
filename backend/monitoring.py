from datetime import date, datetime, time, timedelta
from math import ceil, floor

from flask import Blueprint, jsonify, request
from sqlalchemy import or_
from extensions import db
from models import Department, Employee, Equipment, Environment, EquipmentStatusLog, InstitutionalStandard, Material, MaterialStatusLog, MonitoringRecord, OperationParameter, PersonAttendance, PersonWorkLog, Product, QualityAbnormalRecord, Unit, UserAccount, WorkOrder, WorkStation

monitoring_bp = Blueprint('monitoring', __name__)


def n(value): return float(value or 0)
def safe_divide(numerator, denominator): return n(numerator) / n(denominator) if n(denominator) else 0
def score(value): return max(0, min(100, floor(n(value) + 0.5)))
def tone(value): return 'good' if value >= 85 else 'warning' if value >= 60 else 'danger'
def rate(numerator, denominator): return safe_divide(numerator, denominator) * 100


def environment_indicator(actual, target, upper_limit):
    allowed_deviation = n(upper_limit) - n(target)
    deviation = abs(n(actual) - n(target))
    if allowed_deviation <= 0:
        return 100 if deviation == 0 else 0
    ratio = deviation / allowed_deviation
    if ratio <= 1:
        # Within the limit, a quadratic curve distinguishes optimal from near-limit.
        return 100 - 40 * ratio ** 2
    if ratio <= 2:
        # After a breach, decrease linearly from 60 at the limit to 0 at twice the limit.
        return 60 * (2 - ratio)
    return 0


def active_environment_standards():
    keys = (
        'temperature', 'humidity', 'dust', 'pressure',
        'temperature_target', 'humidity_target', 'dust_target', 'pressure_target',
    )
    return {
        standard.standard_key: standard
        for standard in InstitutionalStandard.query.filter(
            InstitutionalStandard.scope == '環境',
            InstitutionalStandard.standard_key.in_(keys),
            InstitutionalStandard.enabled.is_(True),
            InstitutionalStandard.deleted.is_(False),
        ).all()
    }


def environment_values(record, field, standards):
    """Use active institutional values, falling back to the original sensor limits."""
    actual = n(getattr(record, f'{field}_actual'))
    stored_target = n(getattr(record, f'{field}_target'))
    stored_upper_limit = n(getattr(record, f'{field}_upper_limit'))
    target_standard = standards.get(f'{field}_target')
    deviation_standard = standards.get(field)
    target = n(target_standard.value) if target_standard else stored_target
    allowed_deviation = (
        n(deviation_standard.value)
        if deviation_standard
        else max(0, stored_upper_limit - stored_target)
    )
    return actual, target, allowed_deviation


def environment_score_for(record, field, standards):
    actual, target, allowed_deviation = environment_values(record, field, standards)
    return environment_indicator(actual, target, target + allowed_deviation)


def date_range_from_request():
    """取得摘要計算使用的日期區間；未指定時預設為今天。"""
    start_value = request.args.get('startDate')
    end_value = request.args.get('endDate')
    if not start_value and not end_value:
        today = date.today()
        return today, today
    if not (start_value and end_value):
        raise ValueError('請同時提供開始日期與結束日期。')
    try:
        start, end = date.fromisoformat(start_value[:10]), date.fromisoformat(end_value[:10])
    except ValueError as error:
        raise ValueError('日期格式必須為 YYYY-MM-DD。') from error
    if start > end:
        raise ValueError('開始日期不得晚於結束日期。')
    return start, end


def datetime_range_from_request():
    """取得明細時間區間：未指定時涵蓋今天完整一天；日期範圍亦涵蓋完整起訖日。"""
    start_value = request.args.get('start_time') or request.args.get('startDate')
    end_value = request.args.get('end_time') or request.args.get('endDate')

    if not start_value and not end_value:
        today = date.today()
        return datetime.combine(today, time.min), datetime.combine(today, time.max)
    if not (start_value and end_value):
        raise ValueError('請同時提供開始時間與結束時間。')

    def parse_boundary(value, is_end=False):
        if len(value) == 10:
            return datetime.combine(date.fromisoformat(value), time.max if is_end else time.min)
        return datetime.fromisoformat(value.replace('Z', '+00:00'))

    try:
        start = parse_boundary(start_value)
        end = parse_boundary(end_value, True)
    except ValueError as error:
        raise ValueError('時間格式必須為 YYYY-MM-DD 或 ISO 8601。') from error
    if start > end:
        raise ValueError('開始時間不得晚於結束時間。')
    return start, end


def records_in_date_range(query, start, end):
    """回傳指定日期區間的紀錄，供所有監控與績效公式共用。"""
    return query.filter(MonitoringRecord.record_date.between(start, end)).all()


def personnel_detail(query):
    """未指定日期時顯示最新人員資料；指定日期時只顯示當日資料。"""
    today = date.today()
    attendance_status_standard = InstitutionalStandard.query.filter_by(
        scope='人員', standard_key='attendance_status', enabled=True, deleted=False,
    ).first()
    labor_utilization_standard = InstitutionalStandard.query.filter_by(
        scope='人員', standard_key='labor_utilization', enabled=True, deleted=False,
    ).first()
    requested_date = request.args.get('personnelDate')
    selected_date = date.fromisoformat(requested_date) if requested_date else None
    attendance = PersonAttendance.query
    if request.args.get('department'):
        attendance = attendance.join(Department, PersonAttendance.department_id == Department.department_id).filter(Department.department_name == request.args['department'])
    if request.args.get('unit'):
        attendance = attendance.join(Unit, PersonAttendance.unit_id == Unit.unit_id).filter(Unit.unit_name == request.args['unit'])
    if request.args.get('station'):
        attendance = attendance.join(WorkStation, PersonAttendance.work_station_id == WorkStation.work_station_id).filter(WorkStation.work_station_name == request.args['station'])
    if request.args.get('workOrder'):
        attendance = attendance.join(WorkOrder, PersonAttendance.work_order_id == WorkOrder.work_order_id).filter(WorkOrder.work_order_no == request.args['workOrder'])
    if selected_date:
        latest_attendance = attendance.filter(
            PersonAttendance.attendance_date == selected_date
        ).first()
    else:
        latest_attendance = attendance.filter(PersonAttendance.attendance_date <= today).order_by(PersonAttendance.attendance_date.desc()).first()
        if not latest_attendance:
            latest_attendance = attendance.order_by(PersonAttendance.attendance_date.desc()).first()
    if not latest_attendance:
        return {
            'available': False,
            'date': (selected_date or today).isoformat(),
            'isFallback': False,
            'isDateSelected': bool(selected_date),
            'counts': {},
            'members': [],
            'workLogs': [],
        }
    source_date = latest_attendance.attendance_date
    attendance = attendance.filter(PersonAttendance.attendance_date == source_date)
    counts = dict.fromkeys(('production', 'on_duty', 'not_reported', 'resting'), 0)
    for record in attendance.all():
        if record.attendance_status in counts:
            counts[record.attendance_status] += 1
    total = sum(counts.values())
    expected_query = Employee.query.join(UserAccount, UserAccount.employee_id == Employee.employee_id).filter(UserAccount.is_active.is_(True))
    if request.args.get('department'):
        expected_query = expected_query.join(Department, Employee.department_id == Department.department_id).filter(Department.department_name == request.args['department'])
    if request.args.get('unit'):
        expected_query = expected_query.join(Unit, Employee.unit_id == Unit.unit_id).filter(Unit.unit_name == request.args['unit'])
    has_fixed_attendance_scope = not (request.args.get('station') or request.args.get('workOrder'))
    expected_attendance = expected_query.count() if has_fixed_attendance_scope else None
    actual_attendance = total - counts['not_reported']
    attendance_status_check = None
    if attendance_status_standard:
        threshold = n(attendance_status_standard.value)
        not_reported = counts['not_reported']
        attendance_status_check = {
            'label': attendance_status_standard.label,
            'value': threshold,
            'unit': attendance_status_standard.unit,
            'actual': not_reported,
            'isAbnormal': not_reported >= threshold,
        }
    source_records = records_in_date_range(query, source_date, source_date)
    total_input = sum(n(record.total_input_minutes) for record in source_records)
    unavailable = sum(n(record.abnormal_footprint_minutes) + n(record.no_order_minutes) for record in source_records)
    work_time_utilization = score(100 * (1 - safe_divide(unavailable, total_input)))
    labor_utilization_check = None
    if labor_utilization_standard:
        threshold = n(labor_utilization_standard.value)
        labor_utilization_check = {
            'label': labor_utilization_standard.label,
            'value': threshold,
            'unit': labor_utilization_standard.unit,
            'actual': work_time_utilization,
            'isAbnormal': work_time_utilization < threshold,
        }
    employees = {employee.employee_id: employee for employee in Employee.query.all()}
    stations = {station.work_station_id: station.work_station_name for station in WorkStation.query.all()}
    # 出勤資料的部門／單位可能未填完整；工作站是作業實際歸屬，優先沿其
    # work_station → unit → department 階層回填，避免秤料中心等跨資料來源
    # 的紀錄在只選部門時顯示成「—」。
    station_scopes = {
        station.work_station_id: {
            'department': station.unit.department.department_name,
            'unit': station.unit.unit_name,
        }
        for station in WorkStation.query.all()
    }
    departments = {department.department_id: department.department_name for department in Department.query.all()}
    units = {unit.unit_id: unit.unit_name for unit in Unit.query.all()}
    orders = {order.work_order_id: order.work_order_no for order in WorkOrder.query.all()}
    reference_time = datetime.now() if source_date == today else datetime.combine(source_date, time.max)
    members = []
    for record in attendance.all():
        employee = employees[record.employee_id]
        station_scope = station_scopes.get(record.work_station_id, {})
        end_time = record.clock_out_at or reference_time
        minutes = max(0, int((end_time - record.clock_in_at).total_seconds() / 60)) if record.clock_in_at else 0
        members.append({'id': employee.employee_id, 'name': employee.employee_name, 'status': record.attendance_status, 'department': station_scope.get('department', departments.get(record.department_id, request.args.get('department', '—'))), 'unit': station_scope.get('unit', units.get(record.unit_id, request.args.get('unit', '—'))), 'station': stations.get(record.work_station_id, '—'), 'workOrder': orders.get(record.work_order_id, '—'), 'totalMinutes': minutes})
    work_logs_query = PersonWorkLog.query.filter(PersonWorkLog.log_date == source_date)
    if request.args.get('station'):
        work_logs_query = work_logs_query.join(WorkStation, PersonWorkLog.work_station_id == WorkStation.work_station_id).filter(WorkStation.work_station_name == request.args['station'])
    if request.args.get('workOrder'):
        work_logs_query = work_logs_query.join(WorkOrder, PersonWorkLog.work_order_id == WorkOrder.work_order_id).filter(WorkOrder.work_order_no == request.args['workOrder'])
    work_logs = [{'personId': log.employee_id, 'type': log.activity_type, 'start': log.started_at.strftime('%H:%M'), 'end': log.ended_at.strftime('%H:%M'), 'station': stations.get(log.work_station_id, '—'), 'workOrder': orders.get(log.work_order_id, '—'), 'abnormal': log.is_abnormal, 'note': log.note} for log in work_logs_query.all()]
    return {
        'available': bool(total), 'date': source_date.isoformat(),
        'isFallback': not selected_date and source_date != today,
        'isDateSelected': bool(selected_date), 'counts': counts,
        'actualAttendance': actual_attendance, 'expectedAttendance': expected_attendance,
        'attendanceRate': score(rate(actual_attendance, expected_attendance)) if has_fixed_attendance_scope else None,
        'attendanceScopeNote': None if has_fixed_attendance_scope else '工作站／工單層級尚無排班資料，未計算應到人數與出勤率。',
        'attendanceStatusCheck': attendance_status_check,
        'laborUtilizationCheck': labor_utilization_check,
        'workTimeUtilization': work_time_utilization,
        'members': members,
        'workLogs': work_logs,
    }


def equipment_detail():
    today = date.today()
    requested_date = request.args.get('equipmentDate')
    selected_date = date.fromisoformat(requested_date) if requested_date else None
    start = selected_date or today
    end = selected_date or today

    logs = EquipmentStatusLog.query

    # 先套用目前篩選條件
    if request.args.get('department'):
        logs = logs.join(
            Department,
            EquipmentStatusLog.department_id == Department.department_id
        ).filter(
            Department.department_name == request.args['department']
        )

    if request.args.get('unit'):
        logs = logs.join(
            Unit,
            EquipmentStatusLog.unit_id == Unit.unit_id
        ).filter(
            Unit.unit_name == request.args['unit']
        )

    if request.args.get('station'):
        logs = logs.join(
            WorkStation,
            EquipmentStatusLog.work_station_id == WorkStation.work_station_id
        ).filter(
            WorkStation.work_station_name == request.args['station']
        )

    if request.args.get('workOrder'):
        logs = logs.join(
            WorkOrder,
            EquipmentStatusLog.work_order_id == WorkOrder.work_order_id
        ).filter(
            WorkOrder.work_order_no == request.args['workOrder']
        )

    # 未指定日期時查今天；今天沒資料才回退到目前篩選範圍的最新日期。
    if not selected_date:

        has_today_data = logs.filter(
            EquipmentStatusLog.status_date == today
        ).first()

        # 今天沒資料 → 找目前篩選條件下最新的資料日期
        if not has_today_data:

            latest_log = logs.order_by(
                EquipmentStatusLog.status_date.desc()
            ).first()

            if latest_log:
                start = latest_log.status_date
                end = latest_log.status_date

    # 套用最後決定的日期範圍
    logs = logs.filter(
        EquipmentStatusLog.status_date.between(start, end)
    )

    counts = dict.fromkeys(
        ('abnormal', 'normal', 'waiting', 'completed'),
        0
    )

    equipment_names = {
        equipment.equipment_id: equipment.equipment_name
        for equipment in Equipment.query.all()
    }

    departments = {
        department.department_id: department.department_name
        for department in Department.query.all()
    }

    units = {
        unit.unit_id: unit.unit_name
        for unit in Unit.query.all()
    }

    stations = {
        station.work_station_id: station.work_station_name
        for station in WorkStation.query.all()
    }

    work_orders = {
        work_order.work_order_id: work_order.work_order_no
        for work_order in WorkOrder.query.all()
    }

    details = []
    log_rows = logs.join(
        Equipment,
        EquipmentStatusLog.equipment_id == Equipment.equipment_id
    ).order_by(
        Equipment.equipment_name
    ).all()

    for log in log_rows:

        if log.equipment_status in counts:
            counts[log.equipment_status] += 1

            details.append({
                'id': log.equipment_id,
                'status': log.equipment_status,
                'equipmentName': equipment_names.get(
                    log.equipment_id, '—'
                ),
                'department': departments.get(
                    log.department_id, '—'
                ),
                'unit': units.get(
                    log.unit_id, '—'
                ),
                'station': stations.get(
                    log.work_station_id, '—'
                ),
                'workOrder': work_orders.get(
                    log.work_order_id, '—'
                ),
                'note': log.status_note or '—',
            })

    monitoring_records = scoped_query().filter(
        MonitoringRecord.record_date.between(start, end)
    ).all()
    def log_duration_minutes(log):
        reference_end = log.status_end_at or (
            datetime.now() if log.status_date == today else datetime.combine(log.status_date, time.max)
        )
        return max(0, (reference_end - log.status_start_at).total_seconds() / 60)

    abnormal_log_minutes = sum(
        log_duration_minutes(log) for log in log_rows if log.equipment_status == 'abnormal'
    )
    waiting_minutes = sum(
        log_duration_minutes(log) for log in log_rows if log.equipment_status == 'waiting'
    ) if log_rows else None
    abnormal_downtime = (
        sum(n(record.abnormal_downtime_minutes) for record in monitoring_records)
        if monitoring_records else abnormal_log_minutes if log_rows else None
    )
    overspeed = (
        sum(n(record.overspeed_minutes) for record in monitoring_records)
        if monitoring_records else None
    )
    scheduled_runtime = sum(n(record.scheduled_runtime_minutes) for record in monitoring_records)
    actual_runtime = sum(n(record.actual_runtime_minutes) for record in monitoring_records)
    runtime_rate = rate(actual_runtime, scheduled_runtime) if monitoring_records and scheduled_runtime else None
    availability_rate = (
        100 * (1 - safe_divide(abnormal_downtime + overspeed, scheduled_runtime))
        if monitoring_records and scheduled_runtime else None
    )
    standards = {
        standard.standard_key: standard
        for standard in InstitutionalStandard.query.filter(
            InstitutionalStandard.scope == '設備',
            InstitutionalStandard.standard_key.in_((
                'equipment_downtime', 'equipment_waiting', 'equipment_overspeed',
                'runtime_shortage', 'availability_rate',
            )),
            InstitutionalStandard.enabled.is_(True),
            InstitutionalStandard.deleted.is_(False),
        ).all()
    }
    definitions = [
        ('equipment_downtime', '異常停機', abnormal_downtime, '分鐘', 'high'),
        ('equipment_waiting', '等待時間', waiting_minutes, '分鐘', 'high'),
        ('equipment_overspeed', '超速時間', overspeed, '分鐘', 'high'),
        ('runtime_shortage', '實際運轉時間達成率', runtime_rate, '%', 'low'),
        ('availability_rate', '稼動率', availability_rate, '%', 'low'),
    ]
    standard_checks = []
    for key, label, actual, unit, direction in definitions:
        standard = standards.get(key)
        if not standard:
            continue
        threshold = n(standard.value)
        is_abnormal = actual >= threshold if direction == 'high' and actual is not None else actual < threshold if actual is not None else None
        standard_checks.append({
            'key': key,
            'label': label,
            'actual': round(actual, 1) if actual is not None else None,
            'unit': unit,
            'standardLabel': standard.label,
            'threshold': threshold,
            'standardUnit': standard.unit,
            'isAbnormal': is_abnormal,
        })

    return {
        'available': bool(sum(counts.values())),
        'date': start.isoformat(),
        'isFallback': not selected_date and start != today,
        'isDateSelected': bool(selected_date),
        'sourceNote': '今日尚未匯入資料，顯示最新一筆可用資料：' if not selected_date and start != today else '目前顯示指定日期資料：' if selected_date else '今日資料：',
        'counts': counts,
        'details': details,
        'standardChecks': standard_checks,
    }




def material_detail():
    """原料圖優先顯示今日資料；今日尚未匯入時使用最新可用日期。"""
    today = date.today()
    requested_date = request.args.get('materialDate')
    has_requested_range = bool(request.args.get('start_time') or request.args.get('end_time') or request.args.get('startDate') or request.args.get('endDate'))
    logs = MaterialStatusLog.query
    if request.args.get('department'):
        logs = logs.join(Department, MaterialStatusLog.department_id == Department.department_id).filter(Department.department_name == request.args['department'])
    if request.args.get('unit'):
        logs = logs.join(Unit, MaterialStatusLog.unit_id == Unit.unit_id).filter(Unit.unit_name == request.args['unit'])
    if request.args.get('station'):
        logs = logs.join(WorkStation, MaterialStatusLog.work_station_id == WorkStation.work_station_id).filter(WorkStation.work_station_name == request.args['station'])
    if request.args.get('workOrder'):
        logs = logs.join(WorkOrder, MaterialStatusLog.work_order_id == WorkOrder.work_order_id).filter(WorkOrder.work_order_no == request.args['workOrder'])
    if has_requested_range:
        start, end = datetime_range_from_request()
        logs = logs.filter(MaterialStatusLog.recorded_at.between(start, end))
        source_date = None
        is_fallback = False
    else:
        try:
            target_date = date.fromisoformat(requested_date[:10]) if requested_date else today
        except ValueError as error:
            raise ValueError('原料日期格式必須為 YYYY-MM-DD。') from error

        latest_log = logs.filter(MaterialStatusLog.status_date == target_date).order_by(MaterialStatusLog.recorded_at.desc()).first()
        # 只有預設的「今天」沒有資料時，才與人員相同回退至最近一筆資料。
        if not latest_log and target_date == today:
            latest_log = logs.filter(MaterialStatusLog.status_date < today).order_by(MaterialStatusLog.status_date.desc(), MaterialStatusLog.recorded_at.desc()).first()
        if not latest_log:
            return {'available': False, 'date': target_date.isoformat(), 'isFallback': False, 'points': []}
        source_date = latest_log.status_date
        is_fallback = target_date == today and source_date != today
        logs = logs.filter(MaterialStatusLog.status_date == source_date)

    materials = {material.material_id: material.material_name for material in Material.query.all()}
    departments = {department.department_id: department.department_name for department in Department.query.all()}
    units = {unit.unit_id: unit.unit_name for unit in Unit.query.all()}
    stations = {station.work_station_id: station.work_station_name for station in WorkStation.query.all()}
    work_orders = {work_order.work_order_id: work_order.work_order_no for work_order in WorkOrder.query.all()}
    points = [{
        'id': log.material_status_log_id,
        'materialName': materials.get(log.material_id, '—'),
        'date': log.status_date.isoformat(),
        'recordedAt': log.recorded_at.isoformat(sep=' '),
        'remainingShelfLifeDays': log.remaining_shelf_life_days,
        'inspectionAbnormalCount': log.inspection_abnormal_count,
        'department': departments.get(log.department_id, '—'),
        'unit': units.get(log.unit_id, '—'),
        'station': stations.get(log.work_station_id, '—'),
        'workOrder': work_orders.get(log.work_order_id, '—'),
    } for log in logs.join(Material, MaterialStatusLog.material_id == Material.material_id).order_by(MaterialStatusLog.status_date, Material.material_name).all()]
    material_logs = logs.all()
    if has_requested_range:
        monitoring_records = scoped_query().filter(
            MonitoringRecord.record_date.between(start.date(), end.date())
        ).all()
    else:
        monitoring_records = scoped_query().filter(
            MonitoringRecord.record_date == source_date
        ).all()

    required_material = sum(n(record.required_material_qty) for record in monitoring_records)
    actual_material = sum(n(record.actual_material_qty) for record in monitoring_records)
    consumed_material = sum(n(record.material_consumed_qty) for record in monitoring_records)
    overuse_rate = (
        max(0, rate(actual_material - required_material, required_material))
        if required_material else None
    )
    requirement_difference_rate = (
        rate(
            sum(abs(n(record.actual_material_qty) - n(record.required_material_qty)) for record in monitoring_records),
            required_material,
        ) if required_material else None
    )
    unplanned_rate = (
        rate(sum(n(record.out_of_plan_material_qty) for record in monitoring_records), required_material)
        if required_material else None
    )
    loss_rate = (
        rate(sum(n(record.material_loss_qty) for record in monitoring_records), consumed_material)
        if consumed_material else None
    )
    recycling_rate = (
        rate(sum(n(record.recycled_material_qty) for record in monitoring_records), consumed_material)
        if consumed_material else None
    )
    standards = {
        standard.standard_key: standard
        for standard in InstitutionalStandard.query.filter(
            InstitutionalStandard.scope == '原料',
            InstitutionalStandard.standard_key.in_((
                'material_inspection', 'shelf_life', 'material_overuse',
                'material_requirement_difference', 'unplanned_material',
                'material_loss', 'material_recycling',
            )),
            InstitutionalStandard.enabled.is_(True),
            InstitutionalStandard.deleted.is_(False),
        ).all()
    }
    definitions = [
        ('material_inspection', '品檢異常', sum(n(log.inspection_abnormal_count) for log in material_logs) if material_logs else None, '次', 'high'),
        ('shelf_life', '保存期限', min((n(log.remaining_shelf_life_days) for log in material_logs), default=None), '天', 'low'),
        ('material_overuse', '實際用量超標', overuse_rate, '%', 'high'),
        ('material_requirement_difference', '需求差異', requirement_difference_rate, '%', 'high'),
        ('unplanned_material', '計畫外領料', unplanned_rate, '%', 'high'),
        ('material_loss', '原料耗損率', loss_rate, '%', 'high'),
        ('material_recycling', '回收率', recycling_rate, '%', 'low'),
    ]
    standard_checks = []
    for key, label, actual, unit, direction in definitions:
        standard = standards.get(key)
        if not standard:
            continue
        threshold = n(standard.value)
        if actual is None:
            is_abnormal = None
        elif key == 'shelf_life':
            is_abnormal = actual < 0 or actual < threshold
        else:
            is_abnormal = actual >= threshold if direction == 'high' else actual < threshold
        standard_checks.append({
            'key': key,
            'label': label,
            'actual': round(actual, 2) if actual is not None else None,
            'unit': unit,
            'standardLabel': standard.label,
            'threshold': threshold,
            'standardUnit': standard.unit,
            'isAbnormal': is_abnormal,
        })

    result = {'available': bool(points), 'points': points, 'standardChecks': standard_checks}
    if has_requested_range:
        result.update({'startTime': start.isoformat(sep=' '), 'endTime': end.isoformat(sep=' '), 'isFallback': False})
    else:
        result.update({'date': source_date.isoformat(), 'isFallback': is_fallback})
    return result


def environment_detail():
    """優先顯示今日最後一筆環境讀值；今日未匯入時使用最新可用讀值。"""
    today = date.today()
    query = Environment.query.join(WorkOrder, Environment.work_order_id == WorkOrder.work_order_id).join(WorkStation, Environment.work_station_id == WorkStation.work_station_id).join(Unit, WorkStation.unit_id == Unit.unit_id).join(Department, Unit.department_id == Department.department_id)
    if request.args.get('department'):
        query = query.filter(Department.department_name == request.args['department'])
    if request.args.get('unit'):
        query = query.filter(Unit.unit_name == request.args['unit'])
    if request.args.get('station'):
        query = query.filter(WorkStation.work_station_name == request.args['station'])
    if request.args.get('workOrder'):
        query = query.filter(WorkOrder.work_order_no == request.args['workOrder'])
    start_value = request.args.get('startDate')
    end_value = request.args.get('endDate')
    has_requested_range = bool(start_value and end_value)
    if has_requested_range:
        try:
            start = datetime.combine(date.fromisoformat(start_value[:10]), time.min)
            end = datetime.combine(date.fromisoformat(end_value[:10]), time.max)
        except ValueError as error:
            raise ValueError('環境日期格式必須為 YYYY-MM-DD。') from error
        if start > end:
            raise ValueError('開始日期不得晚於結束日期。')
        records = query.filter(Environment.record_time.between(start, end)).order_by(Environment.record_time).all()
    else:
        today_start, tomorrow_start = datetime.combine(today, time.min), datetime.combine(today + timedelta(days=1), time.min)
        record = query.filter(Environment.record_time >= today_start, Environment.record_time < tomorrow_start).order_by(Environment.record_time.desc()).first()
        if not record:
            record = query.order_by(Environment.record_time.desc()).first()
        records = [record] if record else []
    if not records:
        return {'available': False, 'date': today.isoformat(), 'isFallback': False, 'items': []}

    definitions = (
        ('temperature', '環境溫度', 'temperature', '°C'),
        ('humidity', '相對溼度', 'humidity', '%'),
        ('dust', '潔淨度／粉塵', 'dust', 'μg/m³'),
        ('pressure', '區域壓差', 'pressure', 'Pa'),
    )
    standards = active_environment_standards()
    items = []
    for key, label, field, unit in definitions:
        observed_record = max(
            records,
            key=lambda candidate: abs(
                environment_values(candidate, field, standards)[0]
                - environment_values(candidate, field, standards)[1]
            ),
        )
        actual, target, allowed_deviation = environment_values(observed_record, field, standards)
        deviation_ratio = (
            abs(actual - target) / allowed_deviation
            if allowed_deviation > 0
            else 0 if actual == target else float('inf')
        )
        is_abnormal = deviation_ratio > 1
        current_score = score(environment_indicator(actual, target, target + allowed_deviation))
        items.append({
            'key': key, 'label': label,
            'score': current_score,
            'tone': 'good' if deviation_ratio <= .6 else 'warning' if deviation_ratio <= 1 else 'danger',
            'value': round(actual, 1), 'unit': unit,
            'actual': round(actual, 2),
            'target': round(target, 2),
            'threshold': round(allowed_deviation, 2),
            'isAbnormal': is_abnormal,
            'observedAt': observed_record.record_time.isoformat(sep=' ', timespec='minutes'),
        })
    latest_record = records[-1]
    return {
        'available': True,
        'date': latest_record.record_time.date().isoformat(),
        'updatedAt': latest_record.record_time.isoformat(sep=' ', timespec='minutes'),
        'isFallback': not has_requested_range and latest_record.record_time.date() != today,
        'items': items,
    }


def environment_trend(environment_type=None):
    """依最精確篩選層級取得環境趨勢，不會在查詢時建立測試資料。"""
    query = Environment.query.join(WorkOrder, Environment.work_order_id == WorkOrder.work_order_id).join(WorkStation, Environment.work_station_id == WorkStation.work_station_id).join(Unit, WorkStation.unit_id == Unit.unit_id).join(Department, Unit.department_id == Department.department_id)
    if request.args.get('department_id'):
        query = query.filter(Department.department_id == request.args['department_id'])
    elif request.args.get('department'):
        query = query.filter(Department.department_name == request.args['department'])
    if request.args.get('unit_id'):
        query = query.filter(Unit.unit_id == request.args['unit_id'])
    elif request.args.get('unit'):
        query = query.filter(Unit.unit_name == request.args['unit'])
    if request.args.get('work_station_id'):
        query = query.filter(WorkStation.work_station_id == request.args['work_station_id'])
    elif request.args.get('station'):
        query = query.filter(WorkStation.work_station_name == request.args['station'])
    if request.args.get('work_order_id'):
        query = query.filter(WorkOrder.work_order_id == request.args['work_order_id'])
    elif request.args.get('workOrder'):
        query = query.filter(WorkOrder.work_order_no == request.args['workOrder'])

    start_value = request.args.get('start_time') or request.args.get('startDate')
    end_value = request.args.get('end_time') or request.args.get('endDate')

    def parse_boundary(value, is_end=False):
        if len(value) == 10:
            return datetime.combine(date.fromisoformat(value), time.max if is_end else time.min)
        try:
            parsed = datetime.fromisoformat(value.replace('Z', '+00:00'))
        except ValueError:
            parsed = datetime.combine(date.fromisoformat(value), time.max if is_end else time.min)
        return parsed

    # 以資料庫最後一筆資料為基準，讓 seed 資料與實際時間不同時仍能呈現完整趨勢。
    latest_record = query.order_by(Environment.record_time.desc()).first()
    latest_time = latest_record.record_time if latest_record else datetime.now()
    scope_label = (
        request.args.get('workOrder') or request.args.get('station') or request.args.get('unit') or
        request.args.get('department') or '目前篩選範圍'
    )
    if start_value and end_value:
        try:
            start, end = parse_boundary(start_value), parse_boundary(end_value, True)
        except ValueError as error:
            raise ValueError('時間格式必須為 YYYY-MM-DD 或 ISO 8601。') from error
        if start > end:
            raise ValueError('開始時間不得晚於結束時間。')
        records = query.filter(Environment.record_time.between(start, end)).order_by(Environment.record_time).all()
        mode, title, aggregate_daily = 'range', f'{scope_label}－{start_value} ～ {end_value}', True
    elif request.args.get('workOrder') or request.args.get('work_order_id'):
        records = query.order_by(Environment.record_time).all()
        work_order_label = request.args.get('workOrder') or f"工單 #{request.args['work_order_id']}"
        mode, title, aggregate_daily = 'workOrder', f'{work_order_label}－工單期間', False
    elif request.args.get('station') or request.args.get('work_station_id'):
        start = latest_time - timedelta(hours=23)
        records = query.filter(Environment.record_time.between(start, latest_time)).order_by(Environment.record_time).all()
        mode, title, aggregate_daily = 'station', f'{scope_label}－最近 24 小時', False
    else:
        start = latest_time - timedelta(days=6)
        records = query.filter(Environment.record_time.between(datetime.combine(start.date(), time.min), datetime.combine(latest_time.date(), time.max))).order_by(Environment.record_time).all()
        mode, title, aggregate_daily = 'organization', f'{scope_label}－最近 7 天', True

    if not records:
        return {'available': False, 'mode': mode, 'title': title, 'points': []}

    fields = ('temperature', 'humidity', 'dust', 'pressure')
    grouped = {}
    for record in records:
        key = record.record_time.date().isoformat() if aggregate_daily else record.record_time.strftime('%m/%d %H:%M')
        grouped.setdefault(key, []).append(record)
    points = []
    for label, values in grouped.items():
        points.append({'label': label, **{
            field: round(
                sum(n(getattr(value, f'{field}_actual')) for value in values) / len(values), 1,
            ) for field in fields
        }})
    result = {'available': True, 'mode': mode, 'title': title, 'points': points}
    if environment_type:
        if environment_type not in fields:
            raise ValueError('type 必須為 temperature、humidity、dust 或 pressure。')
        result['points'] = [{'label': point['label'], 'value': point[environment_type]} for point in points]
        _, target, allowed_deviation = environment_values(
            records[-1],
            environment_type,
            active_environment_standards(),
        )
        result.update({
            'target': round(target, 2),
            'threshold': round(allowed_deviation, 2),
            'unit': {
                'temperature': '°C',
                'humidity': '%',
                'dust': 'μg/m³',
                'pressure': 'Pa',
            }[environment_type],
        })
    return result


def process_timeline():
    """
    製程時間堆疊圖

    X 軸：
        總時間（分鐘）

    時間分類：
        normal   → 實際加工時間
        waiting  → 投料／轉移等待時間
        abnormal → 異常／停機時間

    Y 軸依目前篩選層級：

        部門 → 單位
        單位 → 工作站
        工作站 → 工單
        工單 → 工序／工單
    """



    process_standards = {
        standard.standard_key: standard
        for standard in InstitutionalStandard.query.filter(
            InstitutionalStandard.scope == '製程',
            InstitutionalStandard.standard_key.in_((
                'operation_waiting', 'operation_downtime',
            )),
            InstitutionalStandard.enabled.is_(True),
            InstitutionalStandard.deleted.is_(False),
        ).all()
    }

    department = request.args.get('department')
    department_id = request.args.get('department_id')

    unit = request.args.get('unit')
    unit_id = request.args.get('unit_id')

    station = request.args.get('station')
    station_id = request.args.get('work_station_id')

    work_order = request.args.get('workOrder')
    work_order_id = request.args.get('work_order_id')

    # 部門 → Y軸顯示單位
    # 單位 → Y軸顯示工作站
    # 工作站 → Y軸顯示工單
    # 工單 → Y軸顯示工序／工單

    if work_order or work_order_id:
        # 選到工單時，製程圖維持「工作站→工單」的顯示層級，篩選後只會留下該工單。
        selected_level = 'station'

    elif station or station_id:
        selected_level = 'station'

    elif unit or unit_id:
        selected_level = 'unit'

    elif department or department_id:
        selected_level = 'department'

    else:
        selected_level = 'all'


    query = (
        OperationParameter.query
        .join(
            WorkOrder,
            OperationParameter.work_order_id == WorkOrder.work_order_id
        )
        .join(
            WorkStation,
            WorkOrder.work_station_id == WorkStation.work_station_id
        )
        .join(
            Unit,
            WorkStation.unit_id == Unit.unit_id
        )
        .join(
            Department,
            Unit.department_id == Department.department_id
        )
    )

    if department_id:
        query = query.filter(
            Department.department_id == department_id
        )
    elif department:
        query = query.filter(
            Department.department_name == department
        )

    if unit_id:
        query = query.filter(
            Unit.unit_id == unit_id
        )
    elif unit:
        query = query.filter(
            Unit.unit_name == unit
        )

    if station_id:
        query = query.filter(
            WorkStation.work_station_id == station_id
        )
    elif station:
        query = query.filter(
            WorkStation.work_station_name == station
        )

    if work_order_id:
        query = query.filter(
            WorkOrder.work_order_id == work_order_id
        )
    elif work_order:
        query = query.filter(
            WorkOrder.work_order_no == work_order
        )


    # 預設查詢今天；如果今天沒有製程資料，回退到最新有資料的日期
    has_explicit_range = bool(
        request.args.get('start_time')
        or request.args.get('end_time')
        or request.args.get('startDate')
        or request.args.get('endDate')
    )

    if has_explicit_range:
        start, end = datetime_range_from_request()
    else:
        today = date.today()

        today_start = datetime.combine(today, time.min)
        today_end = datetime.combine(today, time.max)

        # 先判斷今天是否有符合目前篩選條件的製程資料
        # 「今日資料」以資料實際開始日期判斷；不能用區間重疊，否則跨日的舊製程
        # 會被誤算成今日資料，備註也就會顯示今天日期。
        today_query = query.filter(
            OperationParameter.operation_start_at >= today_start,
            OperationParameter.operation_start_at <= today_end
        )

        today_record = today_query.first()

        if today_record:
            start = today_start
            end = today_end
        else:
            # 今天沒有 → 找目前篩選條件下最新的製程資料
            latest_record = query.order_by(
                OperationParameter.operation_start_at.desc()
            ).first()

            if latest_record:
                latest_date = latest_record.operation_start_at.date()
                start = datetime.combine(latest_date, time.min)
                end = datetime.combine(latest_date, time.max)
            else:
                start = today_start
                end = today_end

    query = query.filter(
        OperationParameter.operation_start_at <= end,
        OperationParameter.operation_end_at >= start
    )

    logs = query.order_by(
        OperationParameter.operation_start_at
    ).all()


    grouped = {}

    for log in logs:

        work_order_obj = log.work_order
        work_station_obj = work_order_obj.work_station
        unit_obj = work_station_obj.unit
        department_obj = unit_obj.department

        # 部門 → 單位

        if selected_level == 'department':

            group_id = unit_obj.unit_id
            group_name = unit_obj.unit_name

        # 單位 → 工作站

        elif selected_level == 'unit':

            group_id = work_station_obj.work_station_id
            group_name = work_station_obj.work_station_name

        # 工作站 → 工單

        elif selected_level == 'station':

            group_id = work_order_obj.work_order_id
            group_name = work_order_obj.work_order_no

        # 工單 → 工序
        elif selected_level == 'work_order':

            group_id = (
                log.operation_parameter_id
                if log.operation_parameter_id is not None
                else f'work_order_{work_order_obj.work_order_id}'
            )

            if log.operation_parameter_id:
                group_name = f'工序 {log.operation_parameter_id}'
            else:
                group_name = work_order_obj.work_order_no

        else:

            group_id = unit_obj.unit_id
            group_name = unit_obj.unit_name

        if group_id not in grouped:

            grouped[group_id] = {
                'id': group_id,
                'name': group_name,
                'type': selected_level,
                'work_order_id': work_order_obj.work_order_id,

                'processing_minutes': 0,
                'waiting_minutes': 0,
                'abnormal_minutes': 0,
                'total_minutes': 0,
            }


        actual_start = max(
            log.operation_start_at,
            start
        )

        actual_end = min(
            log.operation_end_at,
            end
        )

        if actual_end <= actual_start:
            continue

        minutes = (
            actual_end - actual_start
        ).total_seconds() / 60


        if log.operation_status == 'normal':

            grouped[group_id]['processing_minutes'] += minutes

        elif log.operation_status == 'waiting':

            grouped[group_id]['waiting_minutes'] += minutes

        elif log.operation_status == 'abnormal':

            grouped[group_id]['abnormal_minutes'] += minutes


        grouped[group_id]['total_minutes'] += minutes


    items = []

    for item in grouped.values():

        processing = round(
            item['processing_minutes'],
            1
        )

        waiting = round(
            item['waiting_minutes'],
            1
        )

        abnormal = round(
            item['abnormal_minutes'],
            1
        )

        total = round(
            item['total_minutes'],
            1
        )

        waiting_standard = process_standards.get('operation_waiting')
        downtime_standard = process_standards.get('operation_downtime')
        waiting_threshold = n(waiting_standard.value) if waiting_standard else None
        downtime_threshold = n(downtime_standard.value) if downtime_standard else None

        items.append({
            'id': item['id'],
            'name': item['name'],
            'type': item['type'],
            'workOrderId': item['work_order_id'],

            'processing_minutes': processing,
            'waiting_minutes': waiting,
            'abnormal_minutes': abnormal,
            'total_minutes': total,

            'processing_hours': round(
                processing / 60,
                2
            ),

            'waiting_hours': round(
                waiting / 60,
                2
            ),

            'abnormal_hours': round(
                abnormal / 60,
                2
            ),

            'total_hours': round(
                total / 60,
                2
            ),

            'waitingCheck': {
                'key': 'operation_waiting',
                'label': waiting_standard.label if waiting_standard else '投料或轉移等待時間過長',
                'actual': waiting,
                'unit': '分鐘',
                'threshold': waiting_threshold,
                'standardUnit': waiting_standard.unit if waiting_standard else '分鐘',
                'isAbnormal': waiting_threshold is not None and waiting > waiting_threshold,
            },
            'downtimeCheck': {
                'key': 'operation_downtime',
                'label': downtime_standard.label if downtime_standard else '異常停機',
                'actual': abnormal,
                'unit': '分鐘',
                'threshold': downtime_threshold,
                'standardUnit': downtime_standard.unit if downtime_standard else '分鐘',
                'isAbnormal': downtime_threshold is not None and abnormal > downtime_threshold,
            },
        })

    items.sort(
        key=lambda item: (
            item['abnormal_minutes'],
            item['waiting_minutes'],
        ),
        reverse=True
    )

    fallback = not has_explicit_range and start.date() != date.today()
    return {
        'available': bool(items),

        'level': selected_level,


        'x_axis': {
            'type': 'duration',
            'unit': 'minutes',
            'label': '總時間'
        },

        'y_axis': {
            'type': selected_level,
            'label': {
                'department': '單位',
                'unit': '工作站',
                'station': '工單',
                'work_order': '工序／工單',
                'all': '單位'
            }.get(selected_level, '單位')
        },

        'start_time': start.isoformat(sep=' '),
        'end_time': end.isoformat(sep=' '),
        'date': start.date().isoformat(),
        'isFallback': fallback,
        'sourceNote': '今日尚未匯入資料，顯示最新一筆可用資料：' if fallback else '目前顯示資料：',

        'items': items,
    }


def process_detail():
    """回傳製程圖中被點選的群組之 KPI 與可稽核明細。"""
    level = request.args.get('level')
    item_id = request.args.get('itemId', type=int)
    group_filters = {
        'department': Unit.unit_id,
        'unit': WorkStation.work_station_id,
        'station': WorkOrder.work_order_id,
        'work_order': WorkOrder.work_order_id,
        # 未選篩選條件時，時間圖同樣以「單位」為一個柱狀項目。
        'all': Unit.unit_id,
    }
    detail_group_id = request.args.get('workOrderId', type=int) if level == 'work_order' else item_id
    if level not in group_filters or not detail_group_id:
        raise ValueError('請提供有效的製程圖項目。')

    start, end = date_range_from_request()
    query = (
        MonitoringRecord.query
        .join(WorkOrder, MonitoringRecord.work_order_id == WorkOrder.work_order_id)
        .join(WorkStation, MonitoringRecord.work_station_id == WorkStation.work_station_id)
        .join(Unit, MonitoringRecord.unit_id == Unit.unit_id)
        .join(Department, MonitoringRecord.department_id == Department.department_id)
        .filter(group_filters[level] == detail_group_id)
        .filter(MonitoringRecord.record_date.between(start, end))
    )
    if request.args.get('department'):
        query = query.filter(Department.department_name == request.args['department'])
    if request.args.get('unit'):
        query = query.filter(Unit.unit_name == request.args['unit'])
    if request.args.get('station'):
        query = query.filter(WorkStation.work_station_name == request.args['station'])
    if request.args.get('workOrder'):
        query = query.filter(WorkOrder.work_order_no == request.args['workOrder'])

    records = query.order_by(MonitoringRecord.record_date.desc()).all()
    work_order_ids = {record.work_order_id for record in records}
    operations = []
    if work_order_ids:
        operations = OperationParameter.query.filter(
            OperationParameter.work_order_id.in_(work_order_ids),
            OperationParameter.operation_start_at <= datetime.combine(end, time.max),
            OperationParameter.operation_end_at >= datetime.combine(start, time.min),
        ).all()

    operation_minutes = {}
    for operation in operations:
        operation_start = max(operation.operation_start_at, datetime.combine(start, time.min))
        operation_end = min(operation.operation_end_at, datetime.combine(end, time.max))
        minutes = max(0, (operation_end - operation_start).total_seconds() / 60)
        summary = operation_minutes.setdefault(operation.work_order_id, {'normal': 0, 'waiting': 0, 'abnormal': 0})
        if operation.operation_status in summary:
            summary[operation.operation_status] += minutes

    total = lambda field: sum(n(getattr(record, field)) for record in records)
    planned_minutes = total('scheduled_runtime_minutes')
    actual_minutes = total('actual_runtime_minutes')
    material_variance = sum(abs(n(record.actual_material_qty) - n(record.required_material_qty)) + n(record.out_of_plan_material_qty) for record in records)
    required_material = total('required_material_qty')
    waiting_minutes = sum(item['waiting'] for item in operation_minutes.values())

    details = []
    for record in records:
        status = operation_minutes.get(record.work_order_id, {'normal': 0, 'waiting': 0, 'abnormal': 0})
        variance = abs(n(record.actual_material_qty) - n(record.required_material_qty)) + n(record.out_of_plan_material_qty)
        status_text = '正常加工' if status['normal'] else '尚無加工紀錄'
        exception_text = f"等待／轉移 {round(status['waiting'], 1)} 分鐘；異常 {round(status['abnormal'], 1)} 分鐘"
        details.append({
            'id': record.monitoring_record_id,
            'date': record.record_date.isoformat(),
            'workOrder': record.work_order.work_order_no,
            'product': record.product.product_name,
            'manpower': record.manpower_count,
            'status': status_text,
            'inputMinutes': round(n(record.actual_runtime_minutes), 1),
            'exception': exception_text,
            'materialVariance': round(variance, 3),
        })

    return {
        'available': bool(records),
        'kpis': {
            'plannedMinutes': round(planned_minutes, 1),
            'actualMinutes': round(actual_minutes, 1),
            'differenceMinutes': round(actual_minutes - planned_minutes, 1),
            'differenceRate': round(rate(actual_minutes - planned_minutes, planned_minutes), 1),
            'materialVariance': round(material_variance, 3),
            'overIssueRate': round(rate(material_variance, required_material), 1),
            'waitingTransferMinutes': round(waiting_minutes, 1),
        },
        'details': details,
    }

def resource_items(records):
    if not records:
        values = dict.fromkeys(('process', 'material', 'equipment', 'personnel', 'environment'), 0)
    else:
        total = lambda field: sum(n(getattr(record, field)) for record in records)
        environment_records = [record for record in records if record.environment]
        environment_standards = active_environment_standards()
        environment_score = (
            sum(
                .3 * environment_score_for(record.environment, 'temperature', environment_standards)
                + .3 * environment_score_for(record.environment, 'humidity', environment_standards)
                + .3 * environment_score_for(record.environment, 'dust', environment_standards)
                + .1 * environment_score_for(record.environment, 'pressure', environment_standards)
                for record in environment_records
            ) / len(environment_records)
            if environment_records else 0
        )
        values = {
            'process': rate(total('stations_meeting_standard'), total('total_stations')),
            'material': 100 * (1 - min(1, safe_divide(sum(abs(n(r.actual_material_qty) - n(r.required_material_qty)) + n(r.out_of_plan_material_qty) for r in records), total('required_material_qty')))),
            'equipment': 100 * (1 - safe_divide(total('abnormal_downtime_minutes') + total('overspeed_minutes'), total('scheduled_runtime_minutes'))),
            'personnel': 100 * (1 - safe_divide(total('abnormal_footprint_minutes') + total('no_order_minutes'), total('total_input_minutes'))),
            'environment': environment_score,
        }
    labels = {'personnel': '人員', 'equipment': '設備', 'material': '原料', 'environment': '環境', 'process': '製程'}
    return [{'key': k, 'label': labels[k], 'score': score(values[k]), 'tone': tone(score(values[k]))} for k in ('personnel', 'equipment', 'material', 'environment', 'process')]


def performance_items(records):
    if not records: return []
    average = lambda fn: sum(fn(r) for r in records) / len(records)
    total = lambda field: sum(n(getattr(r, field)) for r in records)
    defect = average(lambda r: rate(r.defect_quantity, r.total_production_quantity))
    scrap = average(lambda r: rate(r.scrap_quantity, r.total_production_quantity))
    rework = average(lambda r: rate(r.rework_quantity, r.total_production_quantity))
    abnormal = average(lambda r: rate(r.abnormal_quantity, r.total_production_quantity))
    per_capita_output = average(lambda r: rate(safe_divide(r.actual_output_quantity, r.manpower_count), r.standard_output_per_person))
    production_efficiency = average(lambda r: rate(r.actual_runtime_minutes, r.scheduled_runtime_minutes))
    labor_hours_achievement = average(lambda r: min(100, rate(r.standard_labor_hours, r.actual_labor_hours)))
    production_progress = average(lambda r: rate(r.actual_output_quantity, r.planned_quantity))
    attainment = average(lambda r: rate(r.actual_output_quantity, r.planned_quantity))
    on_time = average(lambda r: 100 if r.actual_completion_at and r.planned_completion_at and r.actual_completion_at <= r.planned_completion_at else 0)
    material_loss = average(lambda r: rate(r.material_loss_qty, r.material_consumed_qty))
    recycling = average(lambda r: rate(r.recycled_material_qty, r.material_consumed_qty))
    values = {
        'quality': 100 - defect * .4 - scrap * .3 - rework * .2 - abnormal * .1,
        'efficiency': per_capita_output * .3 + production_efficiency * .4 + labor_hours_achievement * .3,
        'cost': rate(total('budget_cost'), total('actual_cost')),
        'delivery': production_progress * .3 + attainment * .4 + on_time * .3,
        'lean': 100 - material_loss * .4 - scrap * .3 - rework * .2 + recycling * .1,
    }
    labels = {'quality': '品質', 'efficiency': '效率', 'cost': '成本', 'delivery': '交期', 'lean': '精實'}
    return [{'key': k, 'label': labels[k], 'score': score(values[k]), 'tone': tone(score(values[k]))} for k in ('quality', 'efficiency', 'cost', 'delivery', 'lean')]


def quality_detail():
    records = scoped_query().filter(MonitoringRecord.record_date.between(*date_range_from_request())).all()
    total_output = sum(n(r.actual_output_quantity) for r in records)
    good_output = max(0, total_output - sum(n(r.defect_quantity + r.scrap_quantity + r.rework_quantity) for r in records))
    total_production = sum(n(r.total_production_quantity) for r in records)
    total = total_output or 1
    production_total = total_production or 1
    consumed = sum(n(r.material_consumed_qty) for r in records) or 1
    standards = {
        standard.standard_key: standard
        for standard in InstitutionalStandard.query.filter(
            InstitutionalStandard.scope == '品質',
            InstitutionalStandard.standard_key.in_(('yield_rate', 'defect_rate', 'scrap_rate', 'rework_rate', 'quality_recycling')),
            InstitutionalStandard.enabled.is_(True),
            InstitutionalStandard.deleted.is_(False),
        ).all()
    }
    kpis = [
        {'key': 'yield', 'standardKey': 'yield_rate', 'label': '良率', 'value': round(rate(good_output, total), 1), 'unit': '%', 'formula': '（實際產出－不良－報廢－重工）÷ 實際產出', 'direction': 'low'},
        {'key': 'defect', 'standardKey': 'defect_rate', 'label': '不良率', 'value': round(rate(sum(n(r.defect_quantity) for r in records), production_total), 1), 'unit': '%', 'formula': '不良品數 ÷ 總生產數', 'direction': 'high'},
        {'key': 'scrap', 'standardKey': 'scrap_rate', 'label': '報廢率', 'value': round(rate(sum(n(r.scrap_quantity) for r in records), production_total), 1), 'unit': '%', 'formula': '報廢數 ÷ 總生產數', 'direction': 'high'},
        {'key': 'rework', 'standardKey': 'rework_rate', 'label': '重工率', 'value': round(rate(sum(n(r.rework_quantity) for r in records), production_total), 1), 'unit': '%', 'formula': '重工數 ÷ 總生產數', 'direction': 'high'},
        {'key': 'recycling', 'standardKey': 'quality_recycling', 'label': '回收率', 'value': round(rate(sum(n(r.recycled_material_qty) for r in records), consumed), 1), 'unit': '%', 'formula': '回收數 ÷ 總投入', 'direction': 'low'},
        {'key': 'abnormal', 'label': '異常次數', 'value': round(sum(n(r.abnormal_quantity) for r in records), 0), 'unit': '次', 'formula': '異常數'},
    ]
    for kpi in kpis:
        standard = standards.get(kpi.get('standardKey'))
        if not standard:
            continue
        threshold = n(standard.value)
        kpi['managementStandard'] = {'label': standard.label, 'value': threshold, 'unit': standard.unit}
        kpi['isAbnormal'] = kpi['value'] < threshold if kpi['direction'] == 'low' else kpi['value'] >= threshold
        kpi['status'] = '異常' if kpi['isAbnormal'] else '正常'
        del kpi['direction']
    reasons = QualityAbnormalRecord.query
    if request.args.get('department'):
        reasons = reasons.join(Department, QualityAbnormalRecord.department_id == Department.department_id).filter(Department.department_name == request.args['department'])
    if request.args.get('unit'):
        reasons = reasons.join(Unit, QualityAbnormalRecord.unit_id == Unit.unit_id).filter(Unit.unit_name == request.args['unit'])
    if request.args.get('station'):
        reasons = reasons.join(WorkStation, QualityAbnormalRecord.work_station_id == WorkStation.work_station_id).filter(WorkStation.work_station_name == request.args['station'])
    if request.args.get('workOrder'):
        reasons = reasons.join(WorkOrder, QualityAbnormalRecord.work_order_id == WorkOrder.work_order_id).filter(WorkOrder.work_order_no == request.args['workOrder'])
    start, end = date_range_from_request()
    rows = reasons.filter(QualityAbnormalRecord.record_date.between(start, end)).all()
    grouped = {}
    for row in rows:
        grouped[row.reason] = grouped.get(row.reason, 0) + row.occurrence_count
    ordered = sorted(grouped.items(), key=lambda item: item[1], reverse=True)
    grand_total = sum(value for _, value in ordered) or 1
    cumulative = 0
    chart = []
    for reason, count in ordered:
        cumulative += count
        chart.append({'reason': reason, 'count': count, 'cumulativePercent': round(cumulative / grand_total * 100, 1)})
    return {'available': bool(records), 'startDate': start.isoformat(), 'endDate': end.isoformat(), 'kpis': kpis, 'abnormalReasons': chart}


def efficiency_detail():
    start, end = date_range_from_request()
    records = scoped_query().filter(MonitoringRecord.record_date.between(start, end)).all()
    efficiency_standards = {
        standard.standard_key: standard
        for standard in InstitutionalStandard.query.filter(
            InstitutionalStandard.scope == '效率',
            InstitutionalStandard.standard_key.in_((
                'efficiency_output_per_person',
                'production_efficiency',
                'labor_hour_achievement',
            )),
            InstitutionalStandard.enabled.is_(True),
            InstitutionalStandard.deleted.is_(False),
        ).all()
    }
    grouped_records = {}
    for record in records:
        group_key = (record.work_order_id, record.record_date)
        payload_key = (
            n(record.actual_output_quantity), n(record.manpower_count),
            n(record.scheduled_runtime_minutes), n(record.actual_runtime_minutes),
            n(record.actual_labor_hours), n(record.standard_output_per_person),
            n(record.standard_labor_hours),
        )
        grouped_records.setdefault(group_key, {})[payload_key] = record
    records = [record for payloads in grouped_records.values() for record in payloads.values()]
    output = sum(n(r.actual_output_quantity) for r in records)
    manpower = sum(n(r.manpower_count) for r in records) or 1
    scheduled = sum(n(r.scheduled_runtime_minutes) for r in records) or 1
    actual_hours = sum(n(r.actual_labor_hours) for r in records) or 1
    targets = {
        'perCapita': sum(n(r.standard_output_per_person) for r in records) / len(records) if records else 0,
        'productionEfficiency': sum(n(r.standard_output_per_person) * n(r.manpower_count) for r in records) / (scheduled / 60),
        'laborAttainment': 100,
    }
    values = [
        {'key': 'perCapita', 'standardKey': 'efficiency_output_per_person', 'label': '人均產出', 'value': round(output / manpower, 1), 'unit': '包/人', 'target': targets['perCapita']},
        {'key': 'productionEfficiency', 'standardKey': 'production_efficiency', 'label': '生產效率', 'value': round(output / (sum(n(r.actual_runtime_minutes) for r in records) / 60 or 1), 1), 'unit': '包/小時', 'target': targets['productionEfficiency']},
        {'key': 'laborAttainment', 'standardKey': 'labor_hour_achievement', 'label': '工時達成率', 'value': round(min(100, sum(n(r.standard_labor_hours) for r in records) / actual_hours * 100), 1), 'unit': '%', 'target': targets['laborAttainment']},
    ]
    for item in values:
        item['target'] = round(item['target'], 2)
        item['value'] = round(item['value'], 2)
        standard = efficiency_standards.get(item['standardKey'])
        if standard:
            threshold = n(standard.value)
            item['managementStandard'] = {
                'label': standard.label,
                'value': threshold,
                'unit': standard.unit,
            }
            item['isAbnormal'] = item['value'] < threshold
            item['status'] = '異常' if item['isAbnormal'] else '正常'
        else:
            item['isAbnormal'] = None
            item['status'] = '達標' if item['value'] >= item['target'] else '略低於目標'
    span_days = (end - start).days + 1
    bucket_days = 1 if span_days <= 10 else ceil(span_days / 10) if span_days <= 365 else None
    by_date = {}
    for record in records:
        if bucket_days:
            bucket_start = start + timedelta(days=((record.record_date - start).days // bucket_days) * bucket_days)
            bucket_key = bucket_start.isoformat()
        else:
            bucket_key = record.record_date.replace(day=1).isoformat()
        row = by_date.setdefault(bucket_key, {'output': 0, 'laborHours': 0})
        row['output'] += n(record.actual_output_quantity)
        row['laborHours'] += n(record.actual_labor_hours)
    trend = [{'date': key, 'output': round(value['output'], 1), 'laborHours': round(value['laborHours'], 1)} for key, value in sorted(by_date.items())]
    return {'available': bool(records), 'startDate': start.isoformat(), 'endDate': end.isoformat(), 'kpis': values, 'trend': trend}


def delivery_detail():
    start, end = date_range_from_request()
    records = scoped_query().filter(MonitoringRecord.record_date.between(start, end)).all()
    due_warning_standard = InstitutionalStandard.query.filter_by(
        scope='全部工單', standard_key='due_warning', enabled=True, deleted=False,
    ).first()
    due_warning_minutes = n(due_warning_standard.value) if due_warning_standard else None
    delivery_standards = {
        standard.standard_key: standard
        for standard in InstitutionalStandard.query.filter(
            InstitutionalStandard.scope == '交期',
            InstitutionalStandard.standard_key.in_(('production_progress', 'completion_rate', 'work_order_delay')),
            InstitutionalStandard.enabled.is_(True),
            InstitutionalStandard.deleted.is_(False),
        ).all()
    }

    def due_warning(planned_at, actual_at):
        if due_warning_minutes is None or not planned_at:
            return None
        if actual_at:
            return {'level': 'not_applicable', 'label': '已完成'}
        minutes_remaining = int((planned_at - datetime.now()).total_seconds() // 60)
        if minutes_remaining < 0:
            return {'level': 'overdue', 'label': f'已逾期 {abs(minutes_remaining)} 分鐘'}
        if minutes_remaining <= due_warning_minutes:
            return {'level': 'warning', 'label': f'即將逾期（剩餘 {minutes_remaining} 分鐘）'}
        return {'level': 'normal', 'label': '正常'}

    def good(record):
        return max(0, n(record.actual_output_quantity) - n(record.defect_quantity) - n(record.scrap_quantity) - n(record.rework_quantity))
    groups = {}
    for record in records:
        if request.args.get('workOrder'):
            key, label = record.work_order_id, record.work_order.work_order_no
        elif request.args.get('station'):
            key, label = record.work_order_id, record.work_order.work_order_no
        elif request.args.get('unit'):
            key, label = record.work_station_id, record.work_station.work_station_name
        else:
            key, label = record.unit_id, record.unit.unit_name
        row = groups.setdefault(key, {'label': label, 'planned': 0, 'completed': 0, 'good': 0, 'records': 0, 'latest': None, 'plannedAt': None, 'actualAt': None})
        # 監控紀錄可在同一工單期間產生多筆；計畫量是工單層級資料，
        # 同一工單只取一次，避免依日期快照重複累加。
        planned_by_work_order = row.setdefault('plannedByWorkOrder', {})
        planned_by_work_order[record.work_order_id] = max(
            planned_by_work_order.get(record.work_order_id, 0), n(record.planned_quantity)
        )
        row['completed'] += n(record.actual_output_quantity)
        row['good'] += good(record)
        row['records'] += 1
        row['latest'] = max(row['latest'] or record.record_date, record.record_date)
        if record.planned_completion_at:
            row['plannedAt'] = max(row['plannedAt'] or record.planned_completion_at, record.planned_completion_at)
        if record.actual_completion_at:
            row['actualAt'] = max(row['actualAt'] or record.actual_completion_at, record.actual_completion_at)
    rows = []
    for row in sorted(groups.values(), key=lambda item: item['label']):
        row['planned'] = sum(row.pop('plannedByWorkOrder').values())
        row['waiting'] = max(0, row['planned'] - row['completed'])
        row['productionProgress'] = round(rate(row['completed'], row['planned']), 1)
        row['attainment'] = round(rate(row['good'], row['planned']), 1)
        progress_standard = delivery_standards.get('production_progress')
        attainment_standard = delivery_standards.get('completion_rate')
        row['productionProgressCheck'] = {
            'standard': n(progress_standard.value),
            'unit': progress_standard.unit,
            'isAbnormal': row['productionProgress'] < n(progress_standard.value),
        } if progress_standard and row['planned'] else None
        row['attainmentCheck'] = {
            'standard': n(attainment_standard.value),
            'unit': attainment_standard.unit,
            'isAbnormal': row['attainment'] < n(attainment_standard.value),
        } if attainment_standard and row['planned'] else None
        row['status'] = '準時' if row['waiting'] == 0 else '生產中'
        delay_check = None
        if row['plannedAt']:
            reference = row['actualAt'] or datetime.now()
            difference = reference - row['plannedAt']
            minutes = abs(int(difference.total_seconds() // 60))
            days, remainder = divmod(minutes, 1440)
            hours, mins = divmod(remainder, 60)
            duration = f'{days}天{hours}小時{mins}分鐘'
            row['status'] = '準時' if minutes == 0 else f'可能延遲{duration}' if difference.total_seconds() > 0 else f'預計提早{duration}完成'
            delay_standard = delivery_standards.get('work_order_delay')
            if delay_standard:
                delay_hours = max(0, difference.total_seconds() / 3600)
                delay_check = {
                    'standard': n(delay_standard.value),
                    'unit': delay_standard.unit,
                    'delayHours': round(delay_hours, 2),
                    'isAbnormal': delay_hours >= n(delay_standard.value),
                }
        row['delayCheck'] = delay_check
        checks = [check for check in (row['productionProgressCheck'], row['attainmentCheck'], delay_check) if check]
        row['standardStatus'] = '異常' if any(check['isAbnormal'] for check in checks) else '正常' if checks else None
        row['forecastStatus'] = row['status']
        row['dueWarning'] = due_warning(row['plannedAt'], row['actualAt']) if request.args.get('workOrder') else None
        if row['standardStatus']:
            standard_label = f"制度{row['standardStatus']}"
            if row['dueWarning']:
                row['dueWarning']['label'] = f"{standard_label}／{row['dueWarning']['label']}"
                if row['standardStatus'] == '異常':
                    row['dueWarning']['level'] = 'warning'
            else:
                row['dueWarning'] = {
                    'level': 'normal' if row['standardStatus'] == '正常' else 'warning',
                    'label': standard_label,
                }
        row.pop('plannedAt', None)
        row.pop('actualAt', None)
        row['latest'] = row['latest'].isoformat() if row['latest'] else None
        rows.append(row)
    totals = {key: sum(row[key] for row in rows) for key in ('planned', 'completed', 'good', 'waiting')}
    totals['productionProgress'] = round(rate(totals['completed'], totals['planned']), 1)
    totals['attainment'] = round(rate(totals['good'], totals['planned']), 1)
    return {
        'available': bool(rows),
        'startDate': start.isoformat(),
        'endDate': end.isoformat(),
        'level': 'work_order' if request.args.get('station') else 'work_station' if request.args.get('unit') else 'unit',
        'totals': totals,
        'rows': rows,
        'dueWarningStandard': {
            'label': due_warning_standard.label,
            'value': due_warning_minutes,
            'unit': due_warning_standard.unit,
        } if due_warning_standard else None,
        'deliveryStandards': [{
            'key': key, 'label': standard.label, 'value': n(standard.value), 'unit': standard.unit,
        } for key, standard in delivery_standards.items()],
    }


def lean_detail():
    start, end = date_range_from_request()
    records = scoped_query().filter(MonitoringRecord.record_date.between(start, end)).all()
    standards = {
        standard.standard_key: standard
        for standard in InstitutionalStandard.query.filter(
            InstitutionalStandard.scope == '精實',
            InstitutionalStandard.standard_key.in_((
                'lean_material_loss', 'lean_rework_rate', 'lean_scrap_rate', 'lean_recycling_rate',
            )),
            InstitutionalStandard.enabled.is_(True),
            InstitutionalStandard.deleted.is_(False),
        ).all()
    }
    definitions = [
        ('loss', 'lean_material_loss', '原物料耗損率', 'material_loss_qty', 'material_consumed_qty', 'low'),
        ('rework', 'lean_rework_rate', '重工率', 'rework_quantity', 'total_production_quantity', 'low'),
        ('recycling', 'lean_recycling_rate', '回收率', 'recycled_material_qty', 'material_consumed_qty', 'high'),
        ('scrap', 'lean_scrap_rate', '報廢率', 'scrap_quantity', 'total_production_quantity', 'low'),
    ]
    def value(rows, key):
        definition = next(item for item in definitions if item[0] == key)
        return round(rate(sum(n(getattr(r, definition[3])) for r in rows), sum(n(getattr(r, definition[4])) for r in rows)), 1)
    cards = []
    for key, standard_key, label, numerator, denominator, direction in definitions:
        current = value(records, key)
        standard = standards.get(standard_key)
        target = n(standard.value) if standard else None
        if target is None:
            status = '待設定標準'
        elif direction == 'low':
            status = '正常' if current <= target else '異常'
        else:
            status = '正常' if current >= target else '異常'
        cards.append({'key': key, 'label': label, 'current': current, 'target': target, 'direction': direction, 'status': status, 'standardUnit': standard.unit if standard else '%'})
    groups = {}
    for record in records:
        if request.args.get('workOrder') or request.args.get('station'):
            key, label = record.work_order_id, record.work_order.work_order_no
        elif request.args.get('unit'):
            key, label = record.work_station_id, record.work_station.work_station_name
        else:
            key, label = record.unit_id, record.unit.unit_name
        groups.setdefault((key, label), []).append(record)
    rows = [{'label': label, **{key: value(items, key) for key, *_ in definitions}} for (_, label), items in sorted(groups.items(), key=lambda item: item[0][1])]
    trend = {key: [] for key, *_ in definitions}
    for day in sorted({r.record_date for r in records}):
        day_records = [r for r in records if r.record_date == day]
        for key in trend: trend[key].append({'date': day.isoformat(), 'value': value(day_records, key)})
    reasons = [{'label': '物料損耗', 'value': round(sum(n(r.material_loss_qty) for r in records), 1)}, {'label': '重工處理', 'value': round(sum(n(r.rework_quantity) for r in records), 1)}, {'label': '報廢處理', 'value': round(sum(n(r.scrap_quantity) for r in records), 1)}, {'label': '異常耗用', 'value': round(sum(n(r.out_of_plan_material_qty) for r in records), 1)}]
    reasons = [item for item in reasons if item['value'] > 0]
    return {'available': bool(records), 'cards': cards, 'rows': rows, 'trend': trend, 'reasons': reasons, 'startDate': start.isoformat(), 'endDate': end.isoformat()}


def cost_detail():
    start, end = date_range_from_request()
    records = scoped_query().filter(MonitoringRecord.record_date.between(start, end)).all()
    groups = {}
    for record in records:
        if request.args.get('workOrder') or request.args.get('station'):
            key, label = record.work_order_id, record.work_order.work_order_no
        elif request.args.get('unit'):
            key, label = record.work_station_id, record.work_station.work_station_name
        else:
            key, label = record.unit_id, record.unit.unit_name
        total = n(record.actual_cost)
        row = groups.setdefault((key, label), {'label': label, 'department': record.department.department_name, 'unit': record.unit.unit_name, 'station': record.work_station.work_station_name, 'workOrder': record.work_order.work_order_no, 'material': 0, 'labor': 0, 'overhead': 0, 'quality': 0})
        row['material'] += total * .55
        row['labor'] += total * .20
        row['overhead'] += total * .20
        row['quality'] += total * .05
    rows = list(groups.values())
    items = [('material', '直接材料'), ('labor', '直接人工'), ('overhead', '製造費用'), ('quality', '品質／重工損失')]
    detail_groups = {}
    for record in records:
        key = record.work_order_id
        row = detail_groups.setdefault(key, {'date': record.record_date.isoformat(), 'department': record.department.department_name, 'unit': record.unit.unit_name, 'station': record.work_station.work_station_name, 'workOrder': record.work_order.work_order_no, 'material': 0, 'labor': 0, 'overhead': 0, 'quality': 0, 'total': 0})
        total = n(record.actual_cost)
        row['material'] += total * .55; row['labor'] += total * .20; row['overhead'] += total * .20; row['quality'] += total * .05; row['total'] += total
    detail_rows = list(detail_groups.values())
    maximum = max((sum(row[key] for key, _ in items) for row in rows), default=0)
    scale = '元' if maximum < 10000 else '千元' if maximum < 1000000 else '萬元'
    divisor = {'元': 1, '千元': 1000, '萬元': 10000}[scale]
    for row in rows:
        for key, _ in items: row[key] = round(row[key] / divisor, 2)
        row['total'] = round(sum(row[key] for key, _ in items), 2)
    detail = [{'category': '原物料', 'name': '監控紀錄物料成本', 'quantity': '—', 'unit': '—', 'unitPrice': '—', 'subtotal': round(sum(row['material'] for row in rows), 2)}, {'category': '直接人工', 'name': '生產人員', 'quantity': '—', 'unit': '人時', 'unitPrice': '—', 'subtotal': round(sum(row['labor'] for row in rows), 2)}, {'category': '設備／間接成本', 'name': '製造費用與品質損失', 'quantity': '—', 'unit': '—', 'unitPrice': '—', 'subtotal': round(sum(row['overhead'] + row['quality'] for row in rows), 2)}]
    for row in detail_rows:
        row.update({key: round(row[key] / divisor, 2) for key, _ in items})
        row['total'] = round(row['total'] / divisor, 2)
    return {'available': bool(rows), 'scale': scale, 'categories': [{'key': key, 'label': label} for key, label in items], 'rows': rows, 'detailRows': detail_rows, 'detail': detail, 'total': round(sum(row['total'] for row in rows), 2), 'startDate': start.isoformat(), 'endDate': end.isoformat()}


def scoped_query():
    query = (
        MonitoringRecord.query
        .join(WorkOrder, MonitoringRecord.work_order_id == WorkOrder.work_order_id)
        .join(Department, MonitoringRecord.department_id == Department.department_id)
        .join(Unit, MonitoringRecord.unit_id == Unit.unit_id)
        .join(WorkStation, MonitoringRecord.work_station_id == WorkStation.work_station_id)
        .join(Product, MonitoringRecord.product_id == Product.product_id)
    )
    if request.args.get('department'):
        query = query.filter(Department.department_name == request.args['department'])
    if request.args.get('unit'):
        query = query.filter(Unit.unit_name == request.args['unit'])
    if request.args.get('station'):
        query = query.filter(WorkStation.work_station_name == request.args['station'])
    if request.args.get('workOrder'): query = query.filter(WorkOrder.work_order_no == request.args['workOrder'])
    if request.args.get('workOrderType'):
        order_type = request.args['workOrderType']
        query = query.filter(or_(*[WorkOrder.work_order_no.like(f'{order_type}%')]))
    if request.args.get('product'): query = query.filter(Product.product_name == request.args['product'])
    return query


def serialize(record):
    order_no = record.work_order.work_order_no
    order_type = next((prefix for prefix in ('1GP', '1PB', '1PS', '1SF', '1SB', '1ST', '1M', '1B', '1P') if order_no.startswith(prefix)), 'OTHER')
    return {'department': record.department.department_name, 'unit': record.unit.unit_name, 'station': record.work_station.work_station_name, 'workOrder': order_no, 'workOrderType': order_type, 'product': record.product.product_name, 'date': record.record_date.isoformat()}


@monitoring_bp.route('/records')
def get_records():
    return jsonify([serialize(r) for r in MonitoringRecord.query.order_by(MonitoringRecord.record_date).all()])


@monitoring_bp.route('/environment/trend')
def get_environment_trend():
    try:
        return jsonify(environment_trend(request.args.get('type')))
    except ValueError as error:
        return jsonify({'error': str(error)}), 400


@monitoring_bp.route('/process/timeline')
def get_process_timeline():
    try:
        return jsonify(process_timeline())
    except ValueError as error:
        return jsonify({'error': str(error)}), 400


@monitoring_bp.route('/process/detail')
def get_process_detail():
    try:
        return jsonify(process_detail())
    except ValueError as error:
        return jsonify({'error': str(error)}), 400


@monitoring_bp.route('/resources/<resource>/detail')
def get_resource_detail(resource):
    try:
        if resource == 'personnel':
            payload = personnel_detail(scoped_query())
        elif resource == 'equipment':
            payload = equipment_detail()
        elif resource == 'environment':
            payload = environment_detail()
        elif resource == 'material':
            payload = material_detail()
        elif resource == 'process':
            payload = process_timeline()
        else:
            return jsonify({'error': '不支援的製造資源。'}), 404
        # Environment detail owns updatedAt: it is the selected sensor reading
        # timestamp, not the time the API happened to be requested.
        payload.setdefault('updatedAt', datetime.now().isoformat(sep=' ', timespec='seconds'))
        return jsonify(payload)
    except ValueError as error:
        return jsonify({'error': str(error)}), 400


@monitoring_bp.route('/summary')
def get_summary():
    query = scoped_query()

    try:
        start, end = date_range_from_request()
    except ValueError as error:
        return jsonify({'error': str(error)}), 400

    has_explicit_range = bool(request.args.get('start_time') or request.args.get('end_time') or request.args.get('startDate') or request.args.get('endDate'))
    records = records_in_date_range(query, start, end)
    if not has_explicit_range and not records:
        latest = query.order_by(MonitoringRecord.record_date.desc()).first()
        if latest:
            start = latest.record_date
            end = latest.record_date
            records = records_in_date_range(query, start, end)

    return jsonify({
        'dateRange': {
            'startDate': start.isoformat(),
            'endDate': end.isoformat()
        },

        'resource': {
            'available': bool(records),
            'items': resource_items(records)
        },

        'performance': {
            'available': bool(records),
            'items': performance_items(records)
        },
    })


@monitoring_bp.route('/performance/quality-detail')
def get_quality_detail():
    try:
        return jsonify(quality_detail())
    except ValueError as error:
        return jsonify({'error': str(error)}), 400


@monitoring_bp.route('/performance/efficiency-detail')
def get_efficiency_detail():
    try:
        return jsonify(efficiency_detail())
    except ValueError as error:
        return jsonify({'error': str(error)}), 400


@monitoring_bp.route('/performance/delivery-detail')
def get_delivery_detail():
    try:
        return jsonify(delivery_detail())
    except ValueError as error:
        return jsonify({'error': str(error)}), 400


@monitoring_bp.route('/performance/lean-detail')
def get_lean_detail():
    try:
        return jsonify(lean_detail())
    except ValueError as error:
        return jsonify({'error': str(error)}), 400


@monitoring_bp.route('/performance/cost-detail')
def get_cost_detail():
    try:
        return jsonify(cost_detail())
    except ValueError as error:
        return jsonify({'error': str(error)}), 400
