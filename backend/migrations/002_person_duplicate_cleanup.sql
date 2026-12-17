-- 一次性清理重複人員：每個「部門＋單位＋姓名」保留 user_id 最小的一筆。
-- 先刪除重複人員的關聯出勤與工作日誌，避免外鍵限制。
DROP TEMPORARY TABLE IF EXISTS duplicate_person_ids;

CREATE TEMPORARY TABLE duplicate_person_ids AS
SELECT duplicate_person.user_id
FROM person duplicate_person
JOIN person retained_person
  ON retained_person.department_id <=> duplicate_person.department_id
 AND retained_person.unit_id <=> duplicate_person.unit_id
 AND retained_person.user_name = duplicate_person.user_name
 AND retained_person.user_id < duplicate_person.user_id;

DELETE attendance
FROM person_attendance attendance
JOIN duplicate_person_ids duplicate ON duplicate.user_id = attendance.person_id;

DELETE work_log
FROM person_work_log work_log
JOIN duplicate_person_ids duplicate ON duplicate.user_id = work_log.person_id;

DELETE person
FROM person
JOIN duplicate_person_ids duplicate ON duplicate.user_id = person.user_id;

DROP TEMPORARY TABLE duplicate_person_ids;

-- 防止同一部門、單位出現同名重複人員；只需執行一次。
ALTER TABLE person
  ADD UNIQUE KEY uq_person_department_unit_name (department_id, unit_id, user_name);
