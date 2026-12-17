# YJSWorkOrderMonitor

工單監控系統。Flask + Vue 3 + MySQL

## 系統架構

| 服務 | 技術 | Port |
| ---- | ---- | ---- |
| Frontend | Vue 3 + Vite | 5174 |
| Backend | Flask + SQLAlchemy | 5001 |
| Database | MySQL (InnoDB, utf8mb4) | 3306 |

## 啟動

### 後端

```
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt

copy .env.example .env
# 打開 .env 填入實際的 MySQL 連線資訊（DB_HOST / DB_USER / DB_PASSWORD / DB_DATABASE）

python app.py
```

啟動後在 `http://localhost:5001/api/work-orders`。

### 前端

```
cd frontend
npm install
npm run dev
```

啟動後開瀏覽器到 `http://localhost:5174`。

> 前端會呼叫 `/api/work-orders`，透過 Vite proxy 轉發到後端 `5001`，所以**要先啟動後端**，畫面才看得到資料。

### 資料庫

MySQL 建好空資料庫後，執行：

```powershell
mysql -u<你的帳號> -p <你的資料庫名稱> < backend\schema.sql
mysql -u<你的帳號> -p <你的資料庫名稱> < backend\seed.sql
```

這是新環境唯一需要執行的兩個檔案：`schema.sql` 建立完整資料庫架構，`seed.sql` 建立展示／測試資料。

`backend/migrations/` 僅供已存在的舊資料庫升級使用，請依檔名前綴順序、並依實際舊版狀態選擇執行；新環境不要執行。`reset_database.sql` 會刪除所有資料表，僅限本機重建使用；`database_backup.sql` 是資料庫快照，不能當作一般初始化檔案。

## 專案結構

```
├── backend/            # Flask 後端（Blueprint 模式）
│   ├── app.py          # app factory
│   ├── models.py       # SQLAlchemy models
│   ├── work_orders.py  # work_orders_bp（/api/work-orders）
│   ├── schema.sql       # DDL
│   └── seed.sql         # 種子資料
│   └── migrations/      # 舊資料庫升級腳本（新環境不需執行）
└── frontend/            # Vue 3 + Vite
    └── src/views/        # 頁面元件
```

目前僅有最小可運作的骨架（首頁 + 工單清單串接示範），後續功能開發請延續現有的 Blueprint / Vue 元件模式擴充
