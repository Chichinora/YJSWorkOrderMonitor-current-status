from flask import Flask
from flask_cors import CORS
#註冊 Flask Blueprint
from config import config
from extensions import db
from monitoring import monitoring_bp
from standards import standards_bp
from work_orders import work_orders_bp


def create_app(config_name='default'):
    app = Flask(__name__)
    app.config.from_object(config[config_name])

    if not app.config.get('SECRET_KEY'):
        raise ValueError("未設定 SECRET_KEY，請在 .env 中設定。")

    # 初始化擴充套件
    db.init_app(app)
    CORS(app, supports_credentials=True, origins=app.config['CORS_ORIGINS'])

    # 註冊 Blueprint
    app.register_blueprint(work_orders_bp, url_prefix='/api/work-orders')
    app.register_blueprint(monitoring_bp, url_prefix='/api/monitoring')
    app.register_blueprint(standards_bp, url_prefix='/api/standards')

    return app


if __name__ == '__main__':
    app = create_app('development')
    app.run(debug=True, port=5001)
