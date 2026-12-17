from flask import Blueprint, jsonify
#工單 API
from models import WorkOrder

work_orders_bp = Blueprint('work_orders', __name__)


@work_orders_bp.route('', methods=['GET'])
def get_work_orders():
    """取得所有工單（示範用，供前端串接驗證）"""
    try:
        rows = WorkOrder.query.order_by(WorkOrder.created_at.desc()).all()
        return jsonify([r.to_dict() for r in rows]), 200
    except Exception as e:
        print(f"Error in GET /api/work-orders: {e}")
        return jsonify({"error": "取得工單資料失敗"}), 500
