-- 一次性 migration：為既有設備狀態資料新增異常原因欄位，並補上 2026-08-15 示範資料。
ALTER TABLE equipment_status_log
  ADD COLUMN status_note VARCHAR(200) NULL AFTER equipment_status;

UPDATE equipment_status_log
SET status_note = ELT(MOD(equipment_id, 3) + 1,
    '馬達溫度過高，待冷卻檢查',
    '送料感測器異常，等待校正',
    '傳動皮帶鬆弛，安排維修')
WHERE status_date = '2026-08-15'
  AND equipment_status = 'abnormal'
  AND (status_note IS NULL OR status_note = '');
