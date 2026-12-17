from decimal import Decimal, InvalidOperation

from flask import Blueprint, jsonify, request

from extensions import db
from models import (
    Employee,
    ExceptionScoringRule,
    InstitutionalStandard,
    PersonAttendance,
    StandardMetricDefinition,
    StatisticalStandard,
    WorkStation,
)


standards_bp = Blueprint('standards', __name__)


def success(data, status=200):
    return jsonify({'success': True, 'data': data}), status


def failure(message, status=400):
    return jsonify({'success': False, 'message': message}), status


def number(value, field_name):
    try:
        return Decimal(str(value))
    except (InvalidOperation, TypeError, ValueError) as error:
        raise ValueError(f'{field_name} 必須是數字。') from error


def iso(value):
    return value.isoformat(sep=' ', timespec='seconds') if value else None


def institutional_payload(row):
    return {
        'id': row.standard_id,
        'scope': row.scope,
        'key': row.standard_key,
        'label': row.label,
        'enabled': bool(row.enabled),
        'deleted': bool(row.deleted),
        'value': float(row.value),
        'unit': row.unit,
        'min': float(row.min_value) if row.min_value is not None else None,
        'updated_at': iso(row.updated_at),
    }


def scoring_payload(row):
    return {
        'id': row.rule_id,
        'key': row.rule_key,
        'category': row.category,
        'name': row.name,
        'enabled': bool(row.enabled),
        'priority': row.priority,
        'exceptionDeduction': float(row.exception_deduction),
        'hourlyOverdueDeduction': float(row.hourly_overdue_deduction),
        'maxOverdueDeduction': float(row.max_overdue_deduction),
        'updated_at': iso(row.updated_at),
    }


@standards_bp.get('/institutional')
def get_institutional_standards():
    query = InstitutionalStandard.query
    scope = request.args.get('scope')
    if scope:
        query = query.filter(InstitutionalStandard.scope == scope)
    if request.args.get('include_deleted') not in ('1', 'true', 'True'):
        query = query.filter(InstitutionalStandard.deleted.is_(False))
    rows = query.order_by(InstitutionalStandard.scope, InstitutionalStandard.standard_key).all()
    return success([institutional_payload(row) for row in rows])


@standards_bp.get('/workstations')
def get_workstations():
    """Expose existing monitoring workstations for staffing-standard setup only."""
    stations = WorkStation.query.order_by(WorkStation.work_station_id).all()
    attendance_rows = (
        db.session.query(PersonAttendance.work_station_id, Employee.employee_name)
        .join(Employee, Employee.employee_id == PersonAttendance.employee_id)
        .filter(PersonAttendance.work_station_id.isnot(None))
        .distinct()
        .all()
    )
    personnel_by_station = {}
    for station_id, employee_name in attendance_rows:
        personnel_by_station.setdefault(station_id, []).append(employee_name)

    return success([{
        'code': f'WS-{station.work_station_id}',
        'name': station.work_station_name,
        'group': station.unit.unit_name if station.unit else '未設定單位',
        'recordedHeadcount': len(personnel_by_station.get(station.work_station_id, [])),
        'personnel': sorted(personnel_by_station.get(station.work_station_id, [])),
    } for station in stations])


@standards_bp.put('/institutional/<path:scope>')
def save_institutional_standards(scope):
    body = request.get_json(silent=True) or {}
    items = body.get('items')
    if not isinstance(items, list):
        return failure('items 必須是陣列。')

    try:
        for item in items:
            key = str(item.get('key', '')).strip()
            label = str(item.get('label', '')).strip()
            unit = str(item.get('unit', '')).strip()
            if not key or not label or not unit:
                raise ValueError('每筆標準都必須包含 key、label 與 unit。')
            if 'value' not in item or item['value'] is None:
                raise ValueError(f'{label} 的設定值不可為空。')

            row = InstitutionalStandard.query.filter_by(scope=scope, standard_key=key).first()
            if row is None:
                row = InstitutionalStandard(scope=scope, standard_key=key)
                db.session.add(row)
            row.label = label
            row.enabled = bool(item.get('enabled', True))
            row.deleted = bool(item.get('deleted', False))
            row.value = number(item['value'], f'{label} 設定值')
            row.unit = unit
            min_value = item.get('min')
            row.min_value = number(min_value, f'{label} 最低值') if min_value is not None else None

        db.session.commit()
    except ValueError as error:
        db.session.rollback()
        return failure(str(error))
    except Exception:
        db.session.rollback()
        return failure('儲存制度型標準失敗。', 500)

    rows = InstitutionalStandard.query.filter_by(scope=scope).order_by(InstitutionalStandard.standard_key).all()
    return success([institutional_payload(row) for row in rows])


@standards_bp.get('/statistical')
def get_statistical_standards():
    definitions = {
        row.standard_key: row
        for row in StandardMetricDefinition.query.order_by(StandardMetricDefinition.standard_key).all()
    }
    rows = StatisticalStandard.query.order_by(StatisticalStandard.category, StatisticalStandard.standard_key).all()
    return success([{
        'id': row.statistic_id,
        'key': row.standard_key,
        'name': row.name,
        'category': row.category,
        'average': float(row.average) if row.average is not None else None,
        'deviation': float(row.deviation) if row.deviation is not None else None,
        'median': float(row.median) if row.median is not None else None,
        'samples': row.sample_count,
        'unit': row.unit,
        'source_date': row.source_date.isoformat() if row.source_date else None,
        'formula': definitions[row.standard_key].formula if row.standard_key in definitions else None,
        'updated_at': iso(row.updated_at),
    } for row in rows])


@standards_bp.get('/scoring')
def get_scoring_rules():
    rows = ExceptionScoringRule.query.order_by(ExceptionScoringRule.category, ExceptionScoringRule.rule_key).all()
    return success([scoring_payload(row) for row in rows])


@standards_bp.put('/scoring')
def save_scoring_rules():
    body = request.get_json(silent=True) or {}
    items = body.get('items')
    if not isinstance(items, list):
        return failure('items 必須是陣列。')

    try:
        for item in items:
            key = str(item.get('key', '')).strip()
            category = str(item.get('category', '')).strip()
            name = str(item.get('name', '')).strip()
            priority = str(item.get('priority', '')).strip()
            if not all((key, category, name, priority)):
                raise ValueError('每筆扣分規則都必須包含 key、category、name 與 priority。')

            row = ExceptionScoringRule.query.filter_by(rule_key=key).first()
            if row is None:
                row = ExceptionScoringRule(rule_key=key)
                db.session.add(row)
            row.category = category
            row.name = name
            row.enabled = bool(item.get('enabled', True))
            row.priority = priority
            row.exception_deduction = number(item.get('exceptionDeduction'), f'{name} 異常扣分')
            row.hourly_overdue_deduction = number(item.get('hourlyOverdueDeduction'), f'{name} 每小時逾期扣分')
            row.max_overdue_deduction = number(item.get('maxOverdueDeduction'), f'{name} 最高逾期扣分')

        db.session.commit()
    except ValueError as error:
        db.session.rollback()
        return failure(str(error))
    except Exception:
        db.session.rollback()
        return failure('儲存異常扣分規則失敗。', 500)

    rows = ExceptionScoringRule.query.order_by(ExceptionScoringRule.category, ExceptionScoringRule.rule_key).all()
    return success([scoring_payload(row) for row in rows])
