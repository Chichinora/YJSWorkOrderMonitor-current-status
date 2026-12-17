-- 虛擬資料：健康、注意、異常三種情境；所有分數由 monitoring.py 以原始值計算。
INSERT IGNORE INTO factory (factory_name, manager_name, allocated_manpower) VALUES ('YJS 一廠', '王廠長', 120);
INSERT IGNORE INTO department (factory_id, department_name)
SELECT factory_id, '生產部' FROM factory WHERE factory_name = 'YJS 一廠';
INSERT IGNORE INTO unit (department_id, unit_name, manager_id, allocated_manpower, allocated_equipment)
SELECT department_id, '備料-糖膏室', NULL, 20, 4 FROM department WHERE department_name = '生產部';
INSERT IGNORE INTO unit (department_id, unit_name, manager_id, allocated_manpower, allocated_equipment)
SELECT department_id, '漢餅組', NULL, 30, 8 FROM department WHERE department_name = '生產部';
INSERT IGNORE INTO work_station (unit_id, work_station_name)
SELECT unit_id, '餡料攪拌' FROM unit WHERE unit_name = '備料-糖膏室';
INSERT IGNORE INTO work_station (unit_id, work_station_name)
SELECT unit_id, '酥餅製作' FROM unit WHERE unit_name = '漢餅組';
INSERT IGNORE INTO equipment (equipment_name) VALUES ('攪拌機 1 號'), ('烤焙設備 1 號');
INSERT IGNORE INTO product (product_name) VALUES ('虛擬資料－健康情境'), ('虛擬資料－注意情境'), ('虛擬資料－異常情境');
INSERT IGNORE INTO material (material_name, unit) VALUES ('糖膏原料', 'KG'), ('酥餅原料', 'KG');
UPDATE material SET unit_price = CASE material_name WHEN '糖膏原料' THEN 40 WHEN '酥餅原料' THEN 80 ELSE unit_price END;
UPDATE equipment SET hourly_rate = 200;

INSERT INTO work_order (work_order_no, work_station_id, product_id, status, planned_quantity, planned_runtime_minutes, budget_cost)
SELECT 'WO-20260810-001', ws.work_station_id, p.product_id, '已完成', 1000, 600, 100
FROM work_station ws JOIN product p ON p.product_name = '虛擬資料－健康情境'
WHERE ws.work_station_name = '餡料攪拌'
ON DUPLICATE KEY UPDATE work_order_no = VALUES(work_order_no);
INSERT INTO work_order (work_order_no, work_station_id, product_id, status, planned_quantity, planned_runtime_minutes, budget_cost)
SELECT 'WO-20260810-002', ws.work_station_id, p.product_id, '進行中', 1000, 600, 100
FROM work_station ws JOIN product p ON p.product_name = '虛擬資料－注意情境'
WHERE ws.work_station_name = '餡料攪拌'
ON DUPLICATE KEY UPDATE work_order_no = VALUES(work_order_no);
INSERT INTO work_order (work_order_no, work_station_id, product_id, status, planned_quantity, planned_runtime_minutes, budget_cost)
SELECT 'WO-20260811-003', ws.work_station_id, p.product_id, '待處理', 1000, 600, 100
FROM work_station ws JOIN product p ON p.product_name = '虛擬資料－異常情境'
WHERE ws.work_station_name = '酥餅製作'
ON DUPLICATE KEY UPDATE work_order_no = VALUES(work_order_no);

-- 先建立前面三張示範工單的工序，供後續監控快照取得設備。
INSERT IGNORE INTO work_order_operation (work_order_id, operation_seq, operation_name, equipment_id, operation_status)
SELECT wo.work_order_id, ops.operation_seq, ops.operation_name, e.equipment_id, 'completed'
FROM work_order wo
JOIN work_station ws ON ws.work_station_id = wo.work_station_id
JOIN equipment e ON e.equipment_name = CASE ws.work_station_name
    WHEN '餡料攪拌' THEN '攪拌機 1 號'
    WHEN '酥餅製作' THEN '烤焙設備 1 號'
END
CROSS JOIN (
    SELECT 10 AS operation_seq, '準備' AS operation_name UNION ALL
    SELECT 20, '加工' UNION ALL
    SELECT 30, '檢驗'
) ops
WHERE wo.work_order_no IN ('WO-20260810-001', 'WO-20260810-002', 'WO-20260811-003');

-- 環境原始讀值。健康、注意與異常分別對應綠、橘與紅。
INSERT INTO environment (work_order_id, work_station_id, record_time, temperature_actual, temperature_target, temperature_upper_limit, humidity_actual, humidity_target, humidity_upper_limit, dust_actual, dust_target, dust_upper_limit, pressure_actual, pressure_target, pressure_upper_limit)
SELECT wo.work_order_id, ws.work_station_id, '2026-08-10 12:00:00', 25,25,35,50,50,70,10,10,30,1013,1013,1023 FROM work_order wo JOIN work_station ws ON ws.work_station_id=wo.work_station_id WHERE wo.work_order_no='WO-20260810-001';
INSERT INTO environment (work_order_id, work_station_id, record_time, temperature_actual, temperature_target, temperature_upper_limit, humidity_actual, humidity_target, humidity_upper_limit, dust_actual, dust_target, dust_upper_limit, pressure_actual, pressure_target, pressure_upper_limit)
SELECT wo.work_order_id, ws.work_station_id, '2026-08-10 12:00:00', 28,25,35,56,50,70,16,10,30,1020,1013,1023 FROM work_order wo JOIN work_station ws ON ws.work_station_id=wo.work_station_id WHERE wo.work_order_no='WO-20260810-002';
INSERT INTO environment (work_order_id, work_station_id, record_time, temperature_actual, temperature_target, temperature_upper_limit, humidity_actual, humidity_target, humidity_upper_limit, dust_actual, dust_target, dust_upper_limit, pressure_actual, pressure_target, pressure_upper_limit)
SELECT wo.work_order_id, ws.work_station_id, '2026-08-11 12:00:00', 33,25,35,66,50,70,26,10,30,1021,1013,1023 FROM work_order wo JOIN work_station ws ON ws.work_station_id=wo.work_station_id WHERE wo.work_order_no='WO-20260811-003';

-- 原始監控量：不含任何比率／分數欄位。
INSERT INTO monitoring_record (work_order_id, department_id, unit_id, work_station_id, product_id, equipment_id, environment_id, record_date, stations_meeting_standard,total_stations,total_production_quantity,defect_quantity,scrap_quantity,rework_quantity,abnormal_quantity,actual_material_qty,required_material_qty,out_of_plan_material_qty,material_consumed_qty,material_loss_qty,recycled_material_qty,abnormal_downtime_minutes,overspeed_minutes,scheduled_runtime_minutes,actual_runtime_minutes,abnormal_footprint_minutes,no_order_minutes,total_input_minutes,manpower_count,standard_output_quantity,standard_output_per_person,standard_labor_hours,actual_labor_hours,planned_quantity,actual_output_quantity,planned_completion_at,actual_completion_at,budget_cost,actual_cost)
SELECT wo.work_order_id,d.department_id,u.unit_id,ws.work_station_id,p.product_id,e.equipment_id,env.environment_id,'2026-08-10',9,10,1000,1,1,1,1,960,1000,0,1000,1,1,45,5,600,570,30,10,650,5,500,100,100,100,1000,1000,'2026-08-10 18:00:00','2026-08-10 17:00:00',100,90
FROM work_order wo JOIN work_station ws ON ws.work_station_id=wo.work_station_id JOIN unit u ON u.unit_id=ws.unit_id JOIN department d ON d.department_id=u.department_id JOIN product p ON p.product_id=wo.product_id JOIN equipment e ON e.equipment_id=(SELECT op.equipment_id FROM work_order_operation op WHERE op.work_order_id=wo.work_order_id ORDER BY op.operation_seq LIMIT 1) JOIN environment env ON env.work_order_id=wo.work_order_id WHERE wo.work_order_no='WO-20260810-001';
INSERT INTO monitoring_record (work_order_id, department_id, unit_id, work_station_id, product_id, equipment_id, environment_id, record_date, stations_meeting_standard,total_stations,total_production_quantity,defect_quantity,scrap_quantity,rework_quantity,abnormal_quantity,actual_material_qty,required_material_qty,out_of_plan_material_qty,material_consumed_qty,material_loss_qty,recycled_material_qty,abnormal_downtime_minutes,overspeed_minutes,scheduled_runtime_minutes,actual_runtime_minutes,abnormal_footprint_minutes,no_order_minutes,total_input_minutes,manpower_count,standard_output_quantity,standard_output_per_person,standard_labor_hours,actual_labor_hours,planned_quantity,actual_output_quantity,planned_completion_at,actual_completion_at,budget_cost,actual_cost)
SELECT wo.work_order_id,d.department_id,u.unit_id,ws.work_station_id,p.product_id,e.equipment_id,env.environment_id,'2026-08-10',7,10,1000,30,20,20,30,750,1000,0,1000,30,10,150,30,600,500,100,30,650,5,500,100,100,120,1000,750,'2026-08-10 18:00:00','2026-08-11 09:00:00',100,121
FROM work_order wo JOIN work_station ws ON ws.work_station_id=wo.work_station_id JOIN unit u ON u.unit_id=ws.unit_id JOIN department d ON d.department_id=u.department_id JOIN product p ON p.product_id=wo.product_id JOIN equipment e ON e.equipment_id=(SELECT op.equipment_id FROM work_order_operation op WHERE op.work_order_id=wo.work_order_id ORDER BY op.operation_seq LIMIT 1) JOIN environment env ON env.work_order_id=wo.work_order_id WHERE wo.work_order_no='WO-20260810-002';
INSERT INTO monitoring_record (work_order_id, department_id, unit_id, work_station_id, product_id, equipment_id, environment_id, record_date, stations_meeting_standard,total_stations,total_production_quantity,defect_quantity,scrap_quantity,rework_quantity,abnormal_quantity,actual_material_qty,required_material_qty,out_of_plan_material_qty,material_consumed_qty,material_loss_qty,recycled_material_qty,abnormal_downtime_minutes,overspeed_minutes,scheduled_runtime_minutes,actual_runtime_minutes,abnormal_footprint_minutes,no_order_minutes,total_input_minutes,manpower_count,standard_output_quantity,standard_output_per_person,standard_labor_hours,actual_labor_hours,planned_quantity,actual_output_quantity,planned_completion_at,actual_completion_at,budget_cost,actual_cost)
SELECT wo.work_order_id,d.department_id,u.unit_id,ws.work_station_id,p.product_id,e.equipment_id,env.environment_id,'2026-08-11',4,10,1000,80,60,50,40,400,1000,0,1000,80,5,300,60,600,300,300,90,650,5,500,100,100,160,1000,400,'2026-08-11 18:00:00','2026-08-12 12:00:00',100,200
FROM work_order wo JOIN work_station ws ON ws.work_station_id=wo.work_station_id JOIN unit u ON u.unit_id=ws.unit_id JOIN department d ON d.department_id=u.department_id JOIN product p ON p.product_id=wo.product_id JOIN equipment e ON e.equipment_id=(SELECT op.equipment_id FROM work_order_operation op WHERE op.work_order_id=wo.work_order_id ORDER BY op.operation_seq LIMIT 1) JOIN environment env ON env.work_order_id=wo.work_order_id WHERE wo.work_order_no='WO-20260811-003';

-- 2026-08-10 至 2026-08-21：依數據收集附件的組別、站別與機台擴充測試資料
INSERT IGNORE INTO unit (department_id, unit_name, manager_id, allocated_manpower, allocated_equipment)
SELECT d.department_id, source.unit_name, NULL, source.manpower, 1
FROM department d
JOIN (
    SELECT '漢餅組' AS unit_name, 20 AS manpower UNION ALL SELECT '包裝組', 24 UNION ALL
    SELECT '烤焙組', 16 UNION ALL SELECT '攪拌組', 12 UNION ALL
    SELECT '備料-配料室', 10 UNION ALL SELECT '備料-糖膏室', 10 UNION ALL
    SELECT '備料-五樓低溫室', 8 UNION ALL SELECT '點心組', 12 UNION ALL
    SELECT '品管', 6 UNION ALL SELECT '外埔資材', 8 UNION ALL SELECT '總務', 6
) source
WHERE d.department_name = '生產部';

INSERT IGNORE INTO work_station (unit_id, work_station_name)
SELECT u.unit_id, source.station_name
FROM unit u
JOIN (
    SELECT '漢餅組' AS unit_name, '酥餅製作' AS station_name UNION ALL
    SELECT '包裝組', '包裝作業' UNION ALL SELECT '烤焙組', '烤焙作業' UNION ALL
    SELECT '攪拌組', '攪拌作業' UNION ALL SELECT '備料-配料室', '秤料中心' UNION ALL
    SELECT '備料-糖膏室', '餡料攪拌' UNION ALL SELECT '備料-五樓低溫室', '置盤作業' UNION ALL
    SELECT '點心組', '點心製作' UNION ALL SELECT '品管', '裝飾作業' UNION ALL
    SELECT '外埔資材', '配派作業' UNION ALL SELECT '總務', '組裝作業'
) source ON source.unit_name = u.unit_name;

INSERT IGNORE INTO equipment (equipment_name) VALUES
('酥餅自動機台'), ('包裝機 糖果(5F-1)'), ('旋轉式旋風爐1號'), ('340L雙軸攪拌機1號'),
('秤料虛擬機台'), ('蒸氣煮餡機3號'), ('置盤A線'), ('漢餅製作1組'),
('品檢工作台'), ('外包裝機4號(BIP) 大酥'), ('組裝線-A');

INSERT IGNORE INTO product (product_name) VALUES
('半成品-小酥(黑糖)'), ('小酥禮盒'), ('烤焙小酥'), ('小酥餡料'), ('低筋麵粉(酥)-16.5'),
('原味糖膏(分裝)'), ('半成品置盤'), ('點心半成品'), ('品質檢驗'), ('大酥外包裝'), ('生產支援組裝');

INSERT IGNORE INTO material (material_name, unit) VALUES
('黑糖粉', 'KG'), ('包裝膜', 'ROLL'), ('烤焙用油', 'KG'), ('小酥餡料基底', 'KG'), ('低筋麵粉', 'KG'),
('糖膏', 'KG'), ('置盤紙', 'SHEET'), ('點心原料', 'KG'), ('品檢耗材', 'PCS'), ('外包裝箱', 'PCS'), ('組裝材料', 'PCS');

INSERT IGNORE INTO bom (product_id, version_no, output_qty, output_unit, effective_from, is_active, remark)
SELECT p.product_id, 'V1', 1, 'PCS', '2026-08-10 00:00:00', TRUE, '示範初始配方'
FROM product p
WHERE p.product_name IN (
    '半成品-小酥(黑糖)', '小酥禮盒', '烤焙小酥', '小酥餡料', '低筋麵粉(酥)-16.5',
    '原味糖膏(分裝)', '半成品置盤', '點心半成品', '品質檢驗', '大酥外包裝', '生產支援組裝'
);

INSERT IGNORE INTO bom_detail (bom_id, material_id, standard_qty, unit, base_unit, conversion_to_base, remark)
SELECT b.bom_id, m.material_id, 1, m.unit, m.unit, 1, '示範標準用量'
FROM product p
JOIN bom b ON b.product_id = p.product_id AND b.version_no = 'V1'
JOIN material m ON (p.product_name = '半成品-小酥(黑糖)' AND m.material_name = '黑糖粉')
                OR (p.product_name = '小酥禮盒' AND m.material_name = '包裝膜')
                OR (p.product_name = '烤焙小酥' AND m.material_name = '烤焙用油')
                OR (p.product_name = '小酥餡料' AND m.material_name = '小酥餡料基底')
                OR (p.product_name = '低筋麵粉(酥)-16.5' AND m.material_name = '低筋麵粉')
                OR (p.product_name = '原味糖膏(分裝)' AND m.material_name = '糖膏')
                OR (p.product_name = '半成品置盤' AND m.material_name = '置盤紙')
                OR (p.product_name = '點心半成品' AND m.material_name = '點心原料')
                OR (p.product_name = '品質檢驗' AND m.material_name = '品檢耗材')
                OR (p.product_name = '大酥外包裝' AND m.material_name = '外包裝箱')
                OR (p.product_name = '生產支援組裝' AND m.material_name = '組裝材料');

-- 每日每組別各一張工單；工單尾碼 101 至 111 對應下列 11 個單位。

INSERT IGNORE INTO work_order (
    work_order_no,
    work_order_type,
    work_station_id,
    product_id,
    status,
    planned_quantity,
    planned_runtime_minutes,
    planned_start_at,
    planned_completion_at,
    budget_cost,
    work_date
)
WITH RECURSIVE dates AS (
    SELECT DATE('2026-08-10') AS record_date
    UNION ALL SELECT record_date + INTERVAL 1 DAY FROM dates WHERE record_date < '2026-08-21'
), templates AS (
    SELECT 101 AS sequence_no, '1SF' AS order_prefix, '漢餅組' AS unit_name, '酥餅製作' AS station_name, '酥餅自動機台' AS equipment_name, '半成品-小酥(黑糖)' AS product_name UNION ALL
    SELECT 102, '1SB', '包裝組', '包裝作業', '包裝機 糖果(5F-1)', '小酥禮盒' UNION ALL
    SELECT 103, '1SF', '烤焙組', '烤焙作業', '旋轉式旋風爐1號', '烤焙小酥' UNION ALL
    SELECT 104, '1M', '攪拌組', '攪拌作業', '340L雙軸攪拌機1號', '小酥餡料' UNION ALL
    SELECT 105, '1B', '備料-配料室', '秤料中心', '秤料虛擬機台', '低筋麵粉(酥)-16.5' UNION ALL
    SELECT 106, '1M', '備料-糖膏室', '餡料攪拌', '蒸氣煮餡機3號', '原味糖膏(分裝)' UNION ALL
    SELECT 107, '1PS', '備料-五樓低溫室', '置盤作業', '置盤A線', '半成品置盤' UNION ALL
    SELECT 108, '1ST', '點心組', '點心製作', '漢餅製作1組', '點心半成品' UNION ALL
    SELECT 109, '1PS', '品管', '裝飾作業', '品檢工作台', '品質檢驗' UNION ALL
    SELECT 110, '1P', '外埔資材', '配派作業', '外包裝機4號(BIP) 大酥', '大酥外包裝' UNION ALL
    SELECT 111, '1GP', '總務', '組裝作業', '組裝線-A', '生產支援組裝'
)
SELECT CONCAT(t.order_prefix, '-', DATE_FORMAT(d.record_date, '%Y%m%d'), '-', t.sequence_no),
       t.order_prefix,
       wi.work_station_id,
       p.product_id,
       '已完成',
       1000,
       390,

       -- 預計時間
       TIMESTAMP(d.record_date, '08:00:00')
           + INTERVAL (t.sequence_no - 101) * 10 MINUTE,

       TIMESTAMP(d.record_date, '14:30:00')
           + INTERVAL (t.sequence_no - 101) * 10 MINUTE,

       1000 + t.sequence_no,
       d.record_date
FROM dates d CROSS JOIN templates t
JOIN work_station wi ON wi.work_station_name = t.station_name
JOIN unit tu ON tu.unit_id = wi.unit_id AND tu.unit_name = t.unit_name
JOIN product p ON p.product_name = t.product_name;

-- 每張工單的工序定義：工單可包含多個有順序的工序。
INSERT IGNORE INTO work_order_operation (work_order_id, operation_seq, operation_name, equipment_id, operation_status)
SELECT wo.work_order_id, ops.operation_seq, ops.operation_name, e.equipment_id, 'completed'
FROM work_order wo
CROSS JOIN work_station ws
CROSS JOIN equipment e
CROSS JOIN (
    SELECT 10 AS operation_seq, '準備' AS operation_name UNION ALL
    SELECT 20, '加工' UNION ALL
    SELECT 30, '檢驗'
) ops
WHERE ws.work_station_id = wo.work_station_id
  AND e.equipment_name = CASE ws.work_station_name
      WHEN '酥餅製作' THEN '酥餅自動機台'
      WHEN '包裝作業' THEN '包裝機 糖果(5F-1)'
      WHEN '烤焙作業' THEN '旋轉式旋風爐1號'
      WHEN '攪拌作業' THEN '340L雙軸攪拌機1號'
      WHEN '秤料中心' THEN '秤料虛擬機台'
      WHEN '餡料攪拌' THEN '蒸氣煮餡機3號'
      WHEN '置盤作業' THEN '置盤A線'
      WHEN '點心製作' THEN '漢餅製作1組'
      WHEN '裝飾作業' THEN '品檢工作台'
      WHEN '配派作業' THEN '外包裝機4號(BIP) 大酥'
      WHEN '組裝作業' THEN '組裝線-A'
  END;

INSERT IGNORE INTO work_order_material (work_order_id, material_id, planned_quantity, actual_quantity)
SELECT wo.work_order_id, bd.material_id, bd.standard_qty * bd.conversion_to_base, bd.standard_qty * bd.conversion_to_base
FROM work_order wo
JOIN bom b ON b.bom_id = (
    SELECT active_bom.bom_id FROM bom active_bom
    WHERE active_bom.product_id = wo.product_id AND active_bom.is_active = TRUE
      AND active_bom.effective_from <= TIMESTAMP(COALESCE(wo.work_date, CURDATE()))
    ORDER BY active_bom.effective_from DESC, active_bom.bom_id DESC LIMIT 1
)
JOIN bom_detail bd ON bd.bom_id = b.bom_id;



-- ============================================================
-- 每張工單建立三種製程時間狀態
--
-- normal   = 實際加工
-- waiting  = 待機／等待
-- abnormal = 異常
--
-- 每張工單時間不同，避免所有製程長度完全一致。
-- 不同單位具有不同製程特性。
-- ============================================================

INSERT INTO operation_parameter (
    work_order_id,
    equipment_id,
    operation_status,
    operation_start_at,
    operation_end_at,
    temperature,
    weight
)

WITH work_order_variation AS (

    SELECT
        wo.work_order_id,
        (SELECT op.equipment_id FROM work_order_operation op WHERE op.work_order_id = wo.work_order_id ORDER BY op.operation_seq LIMIT 1) AS equipment_id,
        wo.planned_start_at AS actual_start_at,

        CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) AS sequence_no,

        /*
         * 依單位產生不同的正常加工時間
         */
        CASE
            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 101
                THEN 220 + MOD(DAY(wo.planned_start_at) * 7, 61)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 102
                THEN 185 + MOD(DAY(wo.planned_start_at) * 9, 51)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 103
                THEN 230 + MOD(DAY(wo.planned_start_at) * 11, 71)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 104
                THEN 210 + MOD(DAY(wo.planned_start_at) * 13, 66)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 105
                THEN 160 + MOD(DAY(wo.planned_start_at) * 7, 61)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 106
                THEN 200 + MOD(DAY(wo.planned_start_at) * 17, 81)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 107
                THEN 220 + MOD(DAY(wo.planned_start_at) * 5, 71)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 108
                THEN 190 + MOD(DAY(wo.planned_start_at) * 11, 81)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 109
                THEN 170 + MOD(DAY(wo.planned_start_at) * 13, 71)

            WHEN CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) = 110
                THEN 200 + MOD(DAY(wo.planned_start_at) * 7, 76)

            ELSE
                180 + MOD(DAY(wo.planned_start_at) * 19, 71)
        END AS normal_minutes,

        /*
         * 待機時間
         * 大部分較短，部分工單會有比較明顯的等待
         */
        15 + MOD(
            DAY(wo.planned_start_at) * 17
            + CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) * 3,
            66
        ) AS waiting_minutes,

        /*
         * 異常時間
         * 大部分 5～30 分鐘
         * 少數工單會出現較大的異常時間
         */
        CASE
            WHEN MOD(
            DAY(wo.planned_start_at)
                + CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED),
                13
            ) = 0
                THEN 45

            WHEN MOD(
            DAY(wo.planned_start_at)
                + CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED),
                9
            ) = 0
                THEN 35

            ELSE
                5 + MOD(
                    DAY(wo.planned_start_at) * 11
                    + CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) * 7,
                    26
                )
        END AS abnormal_minutes

    FROM work_order wo

    WHERE CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED)
          BETWEEN 101 AND 111
)

-- ============================================================
-- 1. normal：實際加工
-- ============================================================

SELECT
    work_order_id,
    equipment_id,
    'normal',

    actual_start_at,

    actual_start_at
        + INTERVAL normal_minutes MINUTE,

    25 + MOD(sequence_no, 4),

    100 + normal_minutes

FROM work_order_variation

UNION ALL

-- ============================================================
-- 2. waiting：待機
-- ============================================================

SELECT
    work_order_id,
    equipment_id,
    'waiting',

    actual_start_at
        + INTERVAL normal_minutes MINUTE,

    actual_start_at
        + INTERVAL (
            normal_minutes
            + waiting_minutes
        ) MINUTE,

    24 + MOD(sequence_no, 3),

    100 + waiting_minutes

FROM work_order_variation

UNION ALL

-- ============================================================
-- 3. abnormal：異常
-- ============================================================

SELECT
    work_order_id,
    equipment_id,
    'abnormal',

    actual_start_at
        + INTERVAL (
            normal_minutes
            + waiting_minutes
        ) MINUTE,

    actual_start_at
        + INTERVAL (
            normal_minutes
            + waiting_minutes
            + abnormal_minutes
        ) MINUTE,

    28 + MOD(sequence_no, 5),

    100 + abnormal_minutes

FROM work_order_variation
;

-- 人員資源測試資料：查詢邏輯會在「今天無資料」時，動態回退到目前篩選範圍的最新日期；
-- 本資料集的最新日期恰為 2026-08-21，並非程式固定日期。
-- 所有資料均綁定漢餅組／酥餅製作站／001 工單，驗證各層級篩選均可顯示。
INSERT IGNORE INTO employee (employee_name, gender, country, identity, department_id, unit_id)
SELECT source.employee_name, source.gender, '台灣', '製造人員', d.department_id, u.unit_id
FROM (
    SELECT '陳小華' AS employee_name, '女' AS gender UNION ALL
    SELECT '林志明', '男' UNION ALL
    SELECT '王美玲', '女' UNION ALL
    SELECT '張家豪', '男'
) source
JOIN department d ON d.department_name = '生產部'
JOIN unit u ON u.department_id = d.department_id AND u.unit_name = '漢餅組';

INSERT IGNORE INTO user_account (employee_id, email, password_hash, role, is_active)
SELECT e.employee_id, source.email, '$2b$12$seedOnlyDemoPasswordHash000000000000000000000000000000000', 'employee', TRUE
FROM (
    SELECT '陳小華' AS employee_name, 'chen.xiaohua@example.com' AS email UNION ALL
    SELECT '林志明', 'lin.zhiming@example.com' UNION ALL
    SELECT '王美玲', 'wang.meiling@example.com' UNION ALL
    SELECT '張家豪', 'zhang.jiahao@example.com'
) source
JOIN department d ON d.department_name = '生產部'
JOIN unit u ON u.department_id = d.department_id AND u.unit_name = '漢餅組'
JOIN employee e ON e.department_id = d.department_id AND e.unit_id = u.unit_id AND e.employee_name = source.employee_name;

INSERT IGNORE INTO person_attendance (
    employee_id, department_id, unit_id, attendance_date, attendance_status,
    work_station_id, work_order_id, clock_in_at, clock_out_at
)
SELECT e.employee_id, d.department_id, u.unit_id, '2026-08-21', source.attendance_status,
       ws.work_station_id, wo.work_order_id,
       TIMESTAMP('2026-08-21', source.clock_in), TIMESTAMP('2026-08-21', source.clock_out)
FROM (
    SELECT '陳小華' AS employee_name, 'production' AS attendance_status, '08:00:00' AS clock_in, '17:00:00' AS clock_out UNION ALL
    SELECT '林志明', 'production', '08:00:00', '17:00:00' UNION ALL
    SELECT '王美玲', 'on_duty', '08:30:00', '17:00:00' UNION ALL
    SELECT '張家豪', 'resting', '08:00:00', '16:00:00'
) source
JOIN department d ON d.department_name = '生產部'
JOIN unit u ON u.department_id = d.department_id AND u.unit_name = '漢餅組'
JOIN employee e ON e.department_id = d.department_id AND e.unit_id = u.unit_id AND e.employee_name = source.employee_name
JOIN work_station ws ON ws.unit_id = u.unit_id AND ws.work_station_name = '酥餅製作'
JOIN work_order wo ON wo.work_station_id = ws.work_station_id AND wo.work_order_no = '1SF-20260821-101';

INSERT INTO person_work_log (
    employee_id, log_date, activity_type, started_at, ended_at,
    work_station_id, work_order_id, is_abnormal, note
)
SELECT e.employee_id, '2026-08-21', '工單生產',
       TIMESTAMP('2026-08-21', '08:00:00'), TIMESTAMP('2026-08-21', '12:00:00'),
       ws.work_station_id, wo.work_order_id, FALSE, '酥餅製作'
FROM employee e
JOIN department d ON d.department_id = e.department_id AND d.department_name = '生產部'
JOIN unit u ON u.unit_id = e.unit_id AND u.unit_name = '漢餅組'
JOIN work_station ws ON ws.unit_id = u.unit_id AND ws.work_station_name = '酥餅製作'
JOIN work_order wo ON wo.work_station_id = ws.work_station_id AND wo.work_order_no = '1SF-20260821-101'
WHERE e.employee_name IN ('陳小華', '林志明', '王美玲', '張家豪')
  AND NOT EXISTS (
      SELECT 1 FROM person_work_log log
      WHERE log.employee_id = e.employee_id
        AND log.log_date = '2026-08-21'
        AND log.work_order_id = wo.work_order_id
        AND log.started_at = TIMESTAMP('2026-08-21', '08:00:00')
  );

-- 環境與五大公式所需的監控紀錄。
INSERT INTO environment (work_order_id, work_station_id, record_time, temperature_actual, temperature_target, temperature_upper_limit, humidity_actual, humidity_target, humidity_upper_limit, dust_actual, dust_target, dust_upper_limit, pressure_actual, pressure_target, pressure_upper_limit)
SELECT wo.work_order_id, ws.work_station_id, TIMESTAMP(STR_TO_DATE(SUBSTRING_INDEX(SUBSTRING_INDEX(wo.work_order_no, '-', 2), '-', -1), '%Y%m%d'), '12:00:00'),
       24 + MOD(CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED), 5), 25, 35, 48 + MOD(DAY(STR_TO_DATE(SUBSTRING_INDEX(SUBSTRING_INDEX(wo.work_order_no, '-', 2), '-', -1), '%Y%m%d')), 8), 50, 70, 8 + MOD(CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED), 7), 10, 30, 1011 + MOD(DAY(STR_TO_DATE(SUBSTRING_INDEX(SUBSTRING_INDEX(wo.work_order_no, '-', 2), '-', -1), '%Y%m%d')), 5), 1013, 1023
FROM work_order wo
JOIN work_station ws ON ws.work_station_id = wo.work_station_id
WHERE wo.work_order_no REGEXP '^(1B|1M|1SF|1PS|1SB|1PB|1P|1GP|1ST)-202608(1[0-9]|2[0-1])-1(0[1-9]|1[0-1])$'
  AND NOT EXISTS (SELECT 1 FROM environment env WHERE env.work_order_id = wo.work_order_id AND DATE(env.record_time) = STR_TO_DATE(SUBSTRING_INDEX(SUBSTRING_INDEX(wo.work_order_no, '-', 2), '-', -1), '%Y%m%d'));

-- 2026-08-15 與最新測試日 2026-08-21 各工作站 24 小時環境讀值，供站別與工單趨勢圖使用。
INSERT INTO environment (work_order_id, work_station_id, record_time, temperature_actual, temperature_target, temperature_upper_limit, humidity_actual, humidity_target, humidity_upper_limit, dust_actual, dust_target, dust_upper_limit, pressure_actual, pressure_target, pressure_upper_limit)
WITH RECURSIVE sample_dates AS (
    SELECT DATE('2026-08-15') AS record_date
    UNION ALL SELECT DATE('2026-08-21')
), hours AS (
    SELECT 0 AS hour_of_day
    UNION ALL SELECT hour_of_day + 1 FROM hours WHERE hour_of_day < 23
)
SELECT wo.work_order_id, ws.work_station_id, TIMESTAMP(sample_dates.record_date, MAKETIME(hours.hour_of_day, 0, 0)),
       25 + MOD(CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED), 3) + ROUND(2 * SIN((hours.hour_of_day - 8) * PI() / 12), 1), 25, 35,
       55 + MOD(CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED), 4) + ROUND(10 * SIN((hours.hour_of_day - 7) * PI() / 12), 1), 50, 70,
       10 + MOD(CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED), 6) + ROUND(4 * SIN((hours.hour_of_day - 6) * PI() / 12), 1), 10, 30,
       1013 + ROUND(3 * SIN((hours.hour_of_day - 9) * PI() / 12), 1), 1013, 1023
FROM work_order wo
JOIN work_station ws ON ws.work_station_id = wo.work_station_id
CROSS JOIN sample_dates
CROSS JOIN hours
WHERE SUBSTRING_INDEX(SUBSTRING_INDEX(wo.work_order_no, '-', 2), '-', -1) = DATE_FORMAT(sample_dates.record_date, '%Y%m%d')
  AND wo.work_order_no REGEXP '^(1B|1M|1SF|1PS|1SB|1PB|1P|1GP|1ST)-202608(15|21)-1(0[1-9]|1[0-1])$'
  AND NOT EXISTS (
      SELECT 1 FROM environment env
      WHERE env.work_order_id = wo.work_order_id
        AND env.record_time = TIMESTAMP(sample_dates.record_date, MAKETIME(hours.hour_of_day, 0, 0))
  );

INSERT INTO monitoring_record (work_order_id, department_id, unit_id, work_station_id, product_id, equipment_id, environment_id, record_date, stations_meeting_standard, total_stations, total_production_quantity, defect_quantity, scrap_quantity, rework_quantity, abnormal_quantity, actual_material_qty, required_material_qty, out_of_plan_material_qty, material_consumed_qty, material_loss_qty, recycled_material_qty, abnormal_downtime_minutes, overspeed_minutes, scheduled_runtime_minutes, actual_runtime_minutes, abnormal_footprint_minutes, no_order_minutes, total_input_minutes, manpower_count, standard_output_quantity, standard_output_per_person, standard_labor_hours, actual_labor_hours, planned_quantity, actual_output_quantity, planned_completion_at, actual_completion_at, budget_cost, actual_cost)
SELECT wo.work_order_id, d.department_id, u.unit_id, ws.work_station_id, p.product_id, e.equipment_id, env.environment_id, record_date,
       8 + MOD(DAY(record_date) + sequence_no, 3), 10, 1000, MOD(DAY(record_date) + sequence_no, 8), MOD(DAY(record_date) + sequence_no, 5), MOD(DAY(record_date) + sequence_no, 4), MOD(DAY(record_date) + sequence_no, 3),
       985 + MOD(sequence_no, 10), 1000, MOD(DAY(record_date), 4), 1000, MOD(DAY(record_date) + sequence_no, 10), 8 + MOD(sequence_no, 6), MOD(DAY(record_date) + sequence_no, 35), MOD(sequence_no, 12), 600, 555 + MOD(DAY(record_date) + sequence_no, 40), MOD(sequence_no, 25), MOD(DAY(record_date), 15), 650, 6, 500, 100, 100, 95 + MOD(DAY(record_date) + sequence_no, 15), 1000, 930 + MOD(DAY(record_date) + sequence_no, 60), TIMESTAMP(record_date, '18:00:00'), TIMESTAMP(record_date, '17:00:00'), 1000 + sequence_no, 960 + sequence_no + MOD(DAY(record_date), 30)
FROM (
    SELECT wo.work_order_id, wo.work_order_no, wo.product_id, (SELECT op.equipment_id FROM work_order_operation op WHERE op.work_order_id = wo.work_order_id ORDER BY op.operation_seq LIMIT 1) AS equipment_id, wo.work_station_id, STR_TO_DATE(SUBSTRING_INDEX(SUBSTRING_INDEX(wo.work_order_no, '-', 2), '-', -1), '%Y%m%d') AS record_date, CAST(RIGHT(wo.work_order_no, 3) AS UNSIGNED) AS sequence_no
    FROM work_order wo
    WHERE wo.work_order_no REGEXP '^(1B|1M|1SF|1PS|1SB|1PB|1P|1GP|1ST)-202608(1[0-9]|2[0-1])-1(0[1-9]|1[0-1])$'
) generated_records
JOIN work_order wo ON wo.work_order_id = generated_records.work_order_id
JOIN work_station ws ON ws.work_station_id = generated_records.work_station_id
JOIN unit u ON u.unit_id = ws.unit_id
JOIN department d ON d.department_id = u.department_id
JOIN product p ON p.product_id = generated_records.product_id
JOIN equipment e ON e.equipment_id = generated_records.equipment_id
JOIN environment env ON env.work_order_id = generated_records.work_order_id AND DATE(env.record_time) = generated_records.record_date
WHERE NOT EXISTS (SELECT 1 FROM monitoring_record mr WHERE mr.work_order_id = generated_records.work_order_id AND mr.record_date = generated_records.record_date);

-- ============================================================
-- 原料詳細資料點狀圖測資
-- ============================================================
--
-- 一張工單不再只有一筆原料紀錄。
--
-- 每張工單：
--   → 產生 8 筆不同原料批次
--   → 每筆有不同 recorded_at
--   → 每筆有不同 remaining_shelf_life_days
--   → 每筆有不同 inspection_abnormal_count
--
-- 目的：
--   1. 讓原料詳細圖表有大量散點
--   2. 同一天同一工單可以出現多個點
--   3. 不同工單的點分布不同
--   4. 日期篩選越大，圖表資料越密集
--   5. 部門／單位／工作站／工單篩選時可以明顯看到資料量變化
-- ============================================================


INSERT INTO material_status_log (
    material_id,
    department_id,
    unit_id,
    work_station_id,
    work_order_id,
    status_date,
    recorded_at,
    remaining_shelf_life_days,
    inspection_abnormal_count
)

WITH batch_numbers AS (

    -- --------------------------------------------------------
    -- 每張工單建立 8 個原料批次
    -- --------------------------------------------------------

    SELECT 1 AS batch_no
    UNION ALL SELECT 2
    UNION ALL SELECT 3
    UNION ALL SELECT 4
    UNION ALL SELECT 5
    UNION ALL SELECT 6
    UNION ALL SELECT 7
    UNION ALL SELECT 8

),

source_data AS (

    SELECT
        mr.monitoring_record_id,
        mr.work_order_id,
        mr.department_id,
        mr.unit_id,
        mr.work_station_id,
        mr.product_id,
        mr.record_date,

        bom_detail.material_id,

        b.batch_no

    FROM monitoring_record mr

    JOIN bom
        ON bom.bom_id = (
            SELECT active_bom.bom_id FROM bom active_bom
            WHERE active_bom.product_id = mr.product_id AND active_bom.is_active = TRUE
              AND active_bom.effective_from <= TIMESTAMP(mr.record_date)
            ORDER BY active_bom.effective_from DESC, active_bom.bom_id DESC LIMIT 1
        )
    JOIN bom_detail
        ON bom_detail.bom_id = bom.bom_id

    CROSS JOIN batch_numbers b

    WHERE mr.record_date BETWEEN '2026-08-10' AND '2026-08-21'

)

SELECT

    material_id,

    department_id,

    unit_id,

    work_station_id,

    work_order_id,

    record_date AS status_date,


    -- ========================================================
    -- 原料使用時間
    --
    -- 每張工單 8 個批次會落在不同時間
    --
    -- 例如：
    --
    -- 08:12
    -- 08:47
    -- 09:35
    -- 10:18
    -- 11:42
    -- 13:05
    -- 14:26
    -- 15:48
    --
    -- 不會全部集中在同一個時間。
    -- ========================================================

    TIMESTAMP(
        record_date,
        MAKETIME(

            8
            + MOD(
                batch_no * 7
                + work_order_id,
                9
            ),

            MOD(
                batch_no * 17
                + work_order_id * 3
                + DAY(record_date) * 11,
                60
            ),

            0
        )
    ) AS recorded_at,


    -- ========================================================
    -- 剩餘保存期限
    --
    -- 故意做成多種分布：
    --
    -- 0 ~ 20 天
    --      少量接近過期
    --
    -- 21 ~ 60 天
    --      少量
    --
    -- 61 ~ 150 天
    --      大部分正常資料
    --
    -- 151 ~ 210 天
    --      少量新進原料
    --
    -- 因此散點圖不會呈現整齊直線。
    -- ========================================================

    CASE

        -- 接近過期
        WHEN MOD(
            work_order_id
            + batch_no * 3
            + DAY(record_date),
            19
        ) IN (0, 1)

        THEN
            3
            + MOD(
                work_order_id * 7
                + batch_no * 11
                + DAY(record_date),
                18
            )


        -- 低保存期限
        WHEN MOD(
            work_order_id
            + batch_no * 5
            + DAY(record_date),
            11
        ) IN (0, 1, 2)

        THEN
            20
            + MOD(
                work_order_id * 13
                + batch_no * 17
                + DAY(record_date) * 7,
                41
            )


        -- 高保存期限
        WHEN MOD(
            work_order_id
            + batch_no * 7
            + DAY(record_date),
            17
        ) IN (0, 1)

        THEN
            150
            + MOD(
                work_order_id * 19
                + batch_no * 23
                + DAY(record_date) * 13,
                61
            )


        -- 一般主要分布
        ELSE
            55
            + MOD(
                work_order_id * 31
                + batch_no * 17
                + DAY(record_date) * 23
                + material_id * 7,
                96
            )

    END AS remaining_shelf_life_days,


    -- ========================================================
    -- 原料檢驗異常次數
    --
    -- 大部分：
    --   0 次
    --
    -- 少部分：
    --   1~2 次
    --
    -- 少量：
    --   3~5 次
    -- ========================================================

    CASE

        -- 少量嚴重異常
        WHEN MOD(
            work_order_id
            + batch_no * 7
            + material_id,
            23
        ) IN (0, 1)

        THEN
            3
            + MOD(
                work_order_id
                + batch_no
                + material_id,
                3
            )


        -- 少量注意
        WHEN MOD(
            work_order_id
            + batch_no * 3
            + DAY(record_date),
            7
        ) IN (0, 1)

        THEN
            1
            + MOD(
                work_order_id
                + batch_no
                + material_id,
                2
            )


        -- 大部分正常
        ELSE
            0

    END AS inspection_abnormal_count


FROM source_data s

WHERE NOT EXISTS (

    SELECT 1

    FROM material_status_log log

    WHERE log.material_id = s.material_id

      AND log.work_order_id = s.work_order_id

      AND log.status_date = s.record_date

      AND log.recorded_at = TIMESTAMP(
            s.record_date,
            MAKETIME(
                8
                + MOD(
                    s.batch_no * 7
                    + s.work_order_id,
                    9
                ),
                MOD(
                    s.batch_no * 17
                    + s.work_order_id * 3
                    + DAY(s.record_date) * 11,
                    60
                ),
                0
            )
      )

);

-- 品質 Pareto 測資：8/18～8/21 各工單五種異常原因，圖表由 API 讀取本表。
INSERT IGNORE INTO quality_abnormal_record
    (record_date, department_id, unit_id, work_station_id, work_order_id, reason, occurrence_count)
SELECT mr.record_date, mr.department_id, mr.unit_id, mr.work_station_id, mr.work_order_id,
       reasons.reason,
       CASE reasons.reason_no
           WHEN 1 THEN MOD(mr.abnormal_quantity + DAY(mr.record_date), 7) + 3
           WHEN 2 THEN MOD(mr.defect_quantity, 5) + 2
           WHEN 3 THEN MOD(mr.scrap_quantity, 4) + 1
           WHEN 4 THEN MOD(mr.rework_quantity, 3) + 1
           ELSE MOD(mr.abnormal_quantity, 2)
       END
FROM monitoring_record mr
JOIN (SELECT 1 AS reason_no, '外觀破損（NG Pattern）' AS reason UNION ALL
      SELECT 2, '重量不符（品質異常）' UNION ALL
      SELECT 3, '雜物包入（客訴）' UNION ALL
      SELECT 4, '包裝錯誤（NG Pattern）' UNION ALL
      SELECT 5, '烘焙不均（品質異常）') reasons
WHERE mr.record_date BETWEEN '2026-08-18' AND '2026-08-21';

-- 2026-08-15 設備機台狀態：供製造資源「設備」明細圖表依部門、單位、站別與工單篩選。
INSERT INTO equipment_status_log (
    equipment_id,
    department_id,
    unit_id,
    work_station_id,
    work_order_id,
    operation_parameter_id,
    status_date,
    status_start_at,
    status_end_at,
    equipment_status,
    status_note
)
SELECT
    mr.equipment_id,
    mr.department_id,
    mr.unit_id,
    mr.work_station_id,
    mr.work_order_id,
    mr.operation_parameter_id,
    mr.record_date,

    CASE
        WHEN MOD(mr.monitoring_record_id, 3) = 1
            THEN TIMESTAMP(mr.record_date, '09:00:00')

        WHEN MOD(mr.monitoring_record_id, 3) = 2
            THEN TIMESTAMP(mr.record_date, '10:00:00')

        ELSE
            TIMESTAMP(mr.record_date, '10:15:00')
    END AS status_start_at,

    CASE
        WHEN MOD(mr.monitoring_record_id, 3) = 1
            THEN TIMESTAMP(mr.record_date, '10:00:00')

        WHEN MOD(mr.monitoring_record_id, 3) = 2
            THEN TIMESTAMP(mr.record_date, '10:15:00')

        ELSE
            TIMESTAMP(mr.record_date, '10:35:00')
    END AS status_end_at,

    CASE
        WHEN MOD(mr.monitoring_record_id, 3) = 1
            THEN 'normal'

        WHEN MOD(mr.monitoring_record_id, 3) = 2
            THEN 'waiting'

        ELSE
            'abnormal'
    END AS equipment_status,

    CASE
        WHEN MOD(mr.monitoring_record_id, 3) = 1
            THEN '實際加工'

        WHEN MOD(mr.monitoring_record_id, 3) = 2
            THEN '投料／轉移等待'

        ELSE
            '設備異常／停機'
    END AS status_note

FROM monitoring_record mr
JOIN work_order wo
    ON wo.work_order_id = mr.work_order_id

WHERE wo.work_order_no REGEXP '^(1B|1M|1SF|1PS|1SB|1PB|1P|1GP|1ST)-202608(20|21)-10[1-8]$'

AND NOT EXISTS (
    SELECT 1
    FROM equipment_status_log log
    WHERE log.equipment_id = mr.equipment_id
      AND log.status_date = mr.record_date
      AND log.work_order_id = mr.work_order_id
      AND (
          log.operation_parameter_id = mr.operation_parameter_id
          OR (
              log.operation_parameter_id IS NULL
              AND mr.operation_parameter_id IS NULL
          )
      )
);

-- 工單執行結果獨立保存；統計快照提供既有測試資料的實際結果。
INSERT INTO work_order_execution (
    work_order_id, actual_start_at, actual_completion_at, input_quantity,
    actual_output_quantity, good_quantity, defect_quantity, scrap_quantity,
    rework_quantity, abnormal_quantity, actual_cost, recorded_at
)
SELECT mr.work_order_id,
       (SELECT MIN(op.operation_start_at) FROM operation_parameter op WHERE op.work_order_id = mr.work_order_id),
       MAX(mr.actual_completion_at),
       MAX(mr.actual_output_quantity), MAX(mr.actual_output_quantity),
       GREATEST(0, MAX(mr.actual_output_quantity) - MAX(mr.defect_quantity)
                   - MAX(mr.scrap_quantity) - MAX(mr.rework_quantity)),
       MAX(mr.defect_quantity), MAX(mr.scrap_quantity), MAX(mr.rework_quantity),
       MAX(mr.abnormal_quantity), MAX(mr.actual_cost), MAX(mr.record_date)
FROM monitoring_record mr
WHERE NOT EXISTS (
    SELECT 1 FROM work_order_execution execution
    WHERE execution.work_order_id = mr.work_order_id
)
GROUP BY mr.work_order_id;

-- 2026-08-22：生產部／漢餅組／秤料中心 1B 工單完整製造資源與績效測資。
INSERT IGNORE INTO work_station (unit_id, work_station_name)
SELECT u.unit_id, '秤料中心'
FROM unit u
JOIN department d ON d.department_id = u.department_id
WHERE d.department_name = '生產部'
  AND u.unit_name = '漢餅組';

INSERT IGNORE INTO work_order (
    work_order_no, work_order_type, work_station_id, product_id, status, planned_quantity,
    planned_runtime_minutes, planned_start_at, planned_completion_at, budget_cost, work_date
)
SELECT '1B-20260822-201', '1B', ws.work_station_id, p.product_id, '已完成',
       1200, 360,
       '2026-08-22 08:00:00', '2026-08-22 14:00:00',
       1800, '2026-08-22'
FROM work_station ws
JOIN unit u ON u.unit_id = ws.unit_id
JOIN department d ON d.department_id = u.department_id
JOIN product p ON p.product_name = '低筋麵粉(酥)-16.5'
WHERE d.department_name = '生產部'
  AND u.unit_name = '漢餅組'
  AND ws.work_station_name = '秤料中心';

INSERT IGNORE INTO work_order_operation (
    work_order_id, operation_seq, operation_name, equipment_id,
    operation_status, planned_start_at, planned_end_at,
    actual_start_at, actual_end_at
)
SELECT wo.work_order_id, 10, '秤料', e.equipment_id, 'completed',
       '2026-08-22 08:00:00', '2026-08-22 14:00:00',
       '2026-08-22 08:10:00', '2026-08-22 13:35:00'
FROM work_order wo
JOIN work_station ws ON ws.work_station_id = wo.work_station_id
JOIN equipment e ON e.equipment_name = '秤料虛擬機台'
WHERE wo.work_order_no = '1B-20260822-201';

INSERT IGNORE INTO work_order_material (work_order_id, material_id, planned_quantity, actual_quantity)
SELECT wo.work_order_id, bd.material_id, bd.standard_qty * bd.conversion_to_base, 1195.500
FROM work_order wo
JOIN bom b ON b.bom_id = (
    SELECT active_bom.bom_id FROM bom active_bom
    WHERE active_bom.product_id = wo.product_id AND active_bom.is_active = TRUE
      AND active_bom.effective_from <= TIMESTAMP(COALESCE(wo.work_date, CURDATE()))
    ORDER BY active_bom.effective_from DESC, active_bom.bom_id DESC LIMIT 1
)
JOIN bom_detail bd ON bd.bom_id = b.bom_id
WHERE wo.work_order_no = '1B-20260822-201';

INSERT INTO operation_parameter (
    work_order_id, equipment_id, operation_status, operation_start_at,
    operation_end_at, temperature, weight
)
SELECT wo.work_order_id, e.equipment_id, 'normal', '2026-08-22 08:10:00',
       '2026-08-22 13:35:00', 24.5, 1195.500
FROM work_order wo
JOIN equipment e ON e.equipment_name = '秤料虛擬機台'
WHERE wo.work_order_no = '1B-20260822-201'
  AND NOT EXISTS (SELECT 1 FROM operation_parameter op WHERE op.work_order_id = wo.work_order_id);

INSERT INTO environment (
    work_order_id, work_station_id, record_time, temperature_actual,
    temperature_target, temperature_upper_limit, humidity_actual,
    humidity_target, humidity_upper_limit, dust_actual, dust_target,
    dust_upper_limit, pressure_actual, pressure_target, pressure_upper_limit
)
SELECT wo.work_order_id, wo.work_station_id, '2026-08-22 12:00:00',
       24.5, 25, 35, 52, 50, 70, 11, 10, 30, 1014, 1013, 1023
FROM work_order wo
WHERE wo.work_order_no = '1B-20260822-201'
  AND NOT EXISTS (SELECT 1 FROM environment env WHERE env.work_order_id = wo.work_order_id);

INSERT INTO monitoring_record (
    work_order_id, department_id, unit_id, work_station_id, product_id,
    equipment_id, operation_parameter_id, environment_id, record_date,
    stations_meeting_standard, total_stations, total_production_quantity,
    defect_quantity, scrap_quantity, rework_quantity, abnormal_quantity,
    actual_material_qty, required_material_qty, out_of_plan_material_qty,
    material_consumed_qty, material_loss_qty, recycled_material_qty,
    abnormal_downtime_minutes, overspeed_minutes, scheduled_runtime_minutes,
    actual_runtime_minutes, abnormal_footprint_minutes, no_order_minutes,
    total_input_minutes, manpower_count, standard_output_quantity,
    standard_output_per_person, standard_labor_hours, actual_labor_hours,
    planned_quantity, actual_output_quantity, planned_completion_at,
    actual_completion_at, budget_cost, actual_cost
)
SELECT wo.work_order_id, d.department_id, u.unit_id, ws.work_station_id,
       wo.product_id, op.equipment_id, op.operation_parameter_id,
       env.environment_id, '2026-08-22', 9, 10, 1150, 12, 5, 8, 3,
       1195.5, 1200, 0, 1195.5, 4.5, 0, 15, 0, 360, 325, 15, 10,
       390, 6, 1200, 200, 36, 32.5, 1200, 1150,
       '2026-08-22 14:00:00', '2026-08-22 13:35:00', 1800, 1725
FROM work_order wo
JOIN work_station ws ON ws.work_station_id = wo.work_station_id
JOIN unit u ON u.unit_id = ws.unit_id
JOIN department d ON d.department_id = u.department_id
JOIN operation_parameter op ON op.work_order_id = wo.work_order_id
JOIN environment env ON env.work_order_id = wo.work_order_id
WHERE wo.work_order_no = '1B-20260822-201'
  AND NOT EXISTS (SELECT 1 FROM monitoring_record mr WHERE mr.work_order_id = wo.work_order_id AND mr.record_date = '2026-08-22');

INSERT INTO equipment_status_log (
    equipment_id, department_id, unit_id, work_station_id, work_order_id,
    operation_parameter_id, status_date, status_start_at, status_end_at,
    equipment_status, status_note
)
SELECT mr.equipment_id, mr.department_id, mr.unit_id, mr.work_station_id,
       mr.work_order_id, mr.operation_parameter_id, mr.record_date,
       '2026-08-22 08:10:00', '2026-08-22 13:35:00', 'normal', '秤料作業正常完成'
FROM monitoring_record mr
JOIN work_order wo ON wo.work_order_id = mr.work_order_id
WHERE wo.work_order_no = '1B-20260822-201'
  AND NOT EXISTS (SELECT 1 FROM equipment_status_log es WHERE es.work_order_id = mr.work_order_id AND es.status_date = mr.record_date);

INSERT IGNORE INTO person_attendance (
    employee_id, department_id, unit_id, attendance_date, attendance_status,
    work_station_id, work_order_id, clock_in_at, clock_out_at
)
SELECT e.employee_id, d.department_id, u.unit_id, '2026-08-22', 'production',
       ws.work_station_id, wo.work_order_id,
       TIMESTAMP('2026-08-22', CASE e.employee_name WHEN '王美玲' THEN '08:30:00' ELSE '08:00:00' END),
       TIMESTAMP('2026-08-22', '17:00:00')
FROM employee e
JOIN department d ON d.department_id = e.department_id AND d.department_name = '生產部'
JOIN unit u ON u.unit_id = e.unit_id AND u.unit_name = '漢餅組'
JOIN work_station ws ON ws.unit_id = u.unit_id AND ws.work_station_name = '秤料中心'
JOIN work_order wo ON wo.work_order_no = '1B-20260822-201'
WHERE e.employee_name IN ('陳小華', '林志明', '王美玲', '張家豪');

INSERT INTO person_work_log (
    employee_id, log_date, activity_type, started_at, ended_at,
    work_station_id, work_order_id, is_abnormal, note
)
SELECT e.employee_id, '2026-08-22', '工單生產',
       '2026-08-22 08:10:00', '2026-08-22 13:35:00',
       ws.work_station_id, wo.work_order_id, FALSE, '秤料中心 1B 秤料作業'
FROM employee e
JOIN department d ON d.department_id = e.department_id AND d.department_name = '生產部'
JOIN unit u ON u.unit_id = e.unit_id AND u.unit_name = '漢餅組'
JOIN work_station ws ON ws.unit_id = u.unit_id AND ws.work_station_name = '秤料中心'
JOIN work_order wo ON wo.work_order_no = '1B-20260822-201'
WHERE e.employee_name IN ('陳小華', '林志明', '王美玲', '張家豪')
  AND NOT EXISTS (
      SELECT 1 FROM person_work_log log
      WHERE log.employee_id = e.employee_id
        AND log.log_date = '2026-08-22'
        AND log.work_order_id = wo.work_order_id
  );

-- 8/22 原料明細：秤料原料的批次／保存期限／檢驗異常。
INSERT INTO material_status_log (
    material_id, department_id, unit_id, work_station_id, work_order_id,
    status_date, recorded_at, remaining_shelf_life_days, inspection_abnormal_count
)
SELECT bd.material_id, d.department_id, u.unit_id, ws.work_station_id,
       wo.work_order_id, '2026-08-22', '2026-08-22 08:05:00', 180, 0
FROM work_order wo
JOIN work_station ws ON ws.work_station_id = wo.work_station_id
JOIN unit u ON u.unit_id = ws.unit_id
JOIN department d ON d.department_id = u.department_id
JOIN bom b ON b.bom_id = (
    SELECT active_bom.bom_id FROM bom active_bom
    WHERE active_bom.product_id = wo.product_id AND active_bom.is_active = TRUE
      AND active_bom.effective_from <= TIMESTAMP(COALESCE(wo.work_date, CURDATE()))
    ORDER BY active_bom.effective_from DESC, active_bom.bom_id DESC LIMIT 1
)
JOIN bom_detail bd ON bd.bom_id = b.bom_id
WHERE wo.work_order_no = '1B-20260822-201'
  AND NOT EXISTS (
      SELECT 1 FROM material_status_log ms
      WHERE ms.material_id = bd.material_id
        AND ms.work_order_id = wo.work_order_id
        AND ms.status_date = '2026-08-22'
  );

-- 8/22 製程時間拆分：實際生產、投料／轉移等待、停機異常。
INSERT INTO operation_parameter (
    work_order_id, equipment_id, operation_status, operation_start_at,
    operation_end_at, temperature, weight
)
SELECT wo.work_order_id, e.equipment_id, x.operation_status,
       x.operation_start_at, x.operation_end_at, x.temperature, x.weight
FROM work_order wo
JOIN equipment e ON e.equipment_name = '秤料虛擬機台'
JOIN (
    SELECT 'waiting' AS operation_status, '2026-08-22 08:00:00' AS operation_start_at, '2026-08-22 08:10:00' AS operation_end_at, 24.0 AS temperature, 0.000 AS weight
    UNION ALL SELECT 'abnormal', '2026-08-22 10:40:00', '2026-08-22 10:55:00', 25.2, 420.000
) x
WHERE wo.work_order_no = '1B-20260822-201'
  AND NOT EXISTS (
      SELECT 1 FROM operation_parameter op
      WHERE op.work_order_id = wo.work_order_id
        AND op.operation_status = x.operation_status
        AND op.operation_start_at = x.operation_start_at
  );
