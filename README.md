# YJS 工單系統｜現況監控版

以工單為核心的製造現場監控系統，整合工單資訊、現況監控、異常評分與制度標準管理。

本專案採用 Flask API、Vue 3 前端與 MySQL 資料庫，提供可延伸的工單與監控系統架構。

## 功能模組

- 工單管理：查詢與呈現工單相關資訊
- 現況監控：呈現製程、品質、設備、物料等現況資料
- 異常評分：協助辨識與評估異常情況
- 制度標準：
  - 制度標準管理
  - 統計標準
  - 工站人力配置標準
- 儀表板與導覽介面：集中查看系統功能與監控資訊

## 技術架構

| 層級 | 技術 |
| --- | --- |
| Frontend | Vue 3、Vite、Vue Router |
| Backend | Flask、SQLAlchemy |
| Database | MySQL |
| API | RESTful API |
| Development | Python、JavaScript、CSS |

## 專案結構

```text
YJSWorkOrderMonitor-current-status/
├── backend/
│   ├── app.py              # Flask 應用程式入口
│   ├── config.py           # 系統設定
│   ├── models.py           # SQLAlchemy 資料模型
│   ├── work_orders.py      # 工單相關 API
│   ├── monitoring.py       # 現況監控相關 API／邏輯
│   ├── standards.py        # 標準管理相關 API／邏輯
│   ├── schema.sql          # 資料庫結構
│   ├── seed.sql            # 測試／展示資料
│   ├── requirements.txt    # Python 套件清單
│   ├── .env.example        # 後端環境變數範本
│   └── migrations/         # 舊資料庫升級 SQL
├── frontend/
│   ├── src/
│   │   ├── views/          # 頁面：現況監控、異常評分、標準管理等
│   │   ├── components/     # 共用介面元件
│   │   ├── router/         # 前端路由
│   │   ├── store/          # 前端狀態管理
│   │   ├── api.js          # API 呼叫設定
│   │   ├── App.vue
│   │   └── main.js
│   ├── package.json
│   └── vite.config.js
├── ai_server/
│   └── .env.example
└── README.md
```

## 本機啟動

### 1. 建立資料庫

先在 MySQL 建立一個空白資料庫，接著執行：

```bash
mysql -u <帳號> -p <資料庫名稱> < backend/schema.sql
mysql -u <帳號> -p <資料庫名稱> < backend/seed.sql
```

> `backend/migrations/` 供既有資料庫升級使用；全新環境通常只需要執行 `schema.sql` 與 `seed.sql`。

### 2. 啟動後端

```powershell
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
python app.py
```

請先在 `.env` 填入 MySQL 連線資訊。

### 3. 啟動前端

```bash
cd frontend
npm install
npm run dev
```

啟動後，開啟 Vite 顯示的網址，通常為：

```text
http://localhost:5174
```

## 開發說明

- 前端透過 Vite Proxy 呼叫 Flask 後端 API。
- 新增工單功能時，可延續 `backend/work_orders.py` 的 Blueprint 架構。
- 新增監控或標準功能時，可分別擴充 `monitoring.py`、`standards.py` 與前端對應 View。
- 請勿提交 `.env`、資料庫密碼、虛擬環境或 `node_modules`。

## 專案定位

本專案為 YJS 工單系統的「現況監控版」，著重於將工單、現場狀態、異常評估與管理標準整合為可視化監控介面。
