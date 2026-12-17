const categoryData = [
  ['人員', [['attendance_status', '出勤狀態異常', '出勤狀態異常通知次數', 1, '次', '高', 8], ['labor_utilization', '工時利用率異常', '工時利用率低於此數值時通知', 80, '%', '中', 5], ['output_per_person', '人均產出異常', '人均產出達成率低於此數值時通知', 90, '%', '中', 5]]],
  ['設備', [['equipment_downtime', '異常停機', '異常停機超過此時間時通知', 30, '分鐘', '緊急', 10], ['equipment_waiting', '等待時間異常', '設備等待超過此時間時通知', 20, '分鐘', '中', 5], ['equipment_overspeed', '超速異常', '設備超速累計超過此時間時通知', 5, '分鐘', '高', 8], ['runtime_shortage', '實際運轉時間不足', '實際運轉時間達成率低於此數值時通知', 85, '%', '中', 5], ['availability_rate', '稼動率異常', '設備稼動率低於此數值時通知', 80, '%', '高', 8]]],
  ['原料', [['material_inspection', '品檢異常', '原料品檢異常達此次數時通知', 1, '次', '高', 8], ['shelf_life', '保存期限不足（包含過期）', '原料剩餘保存期限低於此天數時通知', 7, '天', '高', 8], ['material_overuse', '實際用量超標', '原料實際用量超過需求此比例時通知', 5, '%', '中', 5], ['material_requirement_difference', '需求差異異常', '原料需求差異超過此比例時通知', 5, '%', '中', 5], ['unplanned_material', '計畫外領料異常', '計畫外領料占需求比例達此數值時通知', 1, '%', '中', 5], ['material_loss', '原料耗損異常', '原料耗損率超過此數值時通知', 3, '%', '高', 8], ['material_recycling', '回收率異常', '原料回收率低於此數值時通知', 70, '%', '中', 5]]],
  ['環境', [['temperature', '溫度異常', '溫度偏離目標超過此數值時通知', 3, '°C', '高', 8], ['humidity', '濕度異常', '濕度偏離目標超過此數值時通知', 10, '%', '中', 5], ['dust', '粉塵異常', '粉塵濃度超過此數值時通知', 5, 'μg/m³', '高', 8], ['pressure', '壓力異常', '壓力偏離目標超過此數值時通知', 10, 'Pa', '高', 8]]],
  ['製程', [['operation_waiting', '投料或轉移等待時間過長', '投料或轉移等待超過此時間時通知', 30, '分鐘', '中', 5], ['operation_downtime', '異常停機', '製程異常停機超過此時間時通知', 15, '分鐘', '緊急', 10]]],
  ['品質', [['yield_rate', '良率異常', '良率低於此數值時通知', 95, '%', '高', 8], ['defect_rate', '不良率異常', '不良率超過此數值時通知', 3, '%', '高', 8], ['scrap_rate', '報廢率異常', '報廢率超過此數值時通知', 2, '%', '高', 8], ['rework_rate', '重工率異常', '重工率超過此數值時通知', 3, '%', '中', 5], ['quality_recycling', '回收率異常', '品質回收率低於此數值時通知', 70, '%', '中', 5]]],
  ['精實', [['lean_material_loss', '原物料耗損率異常', '原物料耗損率超過此數值時通知', 3, '%', '高', 8], ['lean_rework_rate', '重工率異常', '精實重工率超過此數值時通知', 3, '%', '中', 5], ['lean_scrap_rate', '報廢率異常', '精實報廢率超過此數值時通知', 2, '%', '高', 8], ['lean_recycling_rate', '回收率異常', '精實回收率低於此數值時通知', 70, '%', '中', 5]]],
  ['效率', [['efficiency_output_per_person', '人均產出異常', '人均產出低於此數值時通知', 90, '包/人', '中', 5], ['production_efficiency', '生產效率異常', '生產效率低於此數值時通知', 90, '包/小時', '高', 8], ['labor_hour_achievement', '工時達成率異常', '工時達成率低於此數值時通知', 90, '%', '中', 5]]],
  ['成本', [['direct_material_cost', '直接材料成本異常', '直接材料成本超出預算此比例時通知', 5, '%', '高', 8], ['direct_labor_cost', '直接人工成本異常', '直接人工成本超出預算此比例時通知', 5, '%', '中', 5], ['manufacturing_cost', '製造費用異常', '製造費用超出預算此比例時通知', 5, '%', '中', 5], ['quality_rework_loss', '品質／重工損失異常', '品質或重工損失超出成本此比例時通知', 5, '%', '高', 8]]],
  ['交期', [['production_progress', '生產進度不足', '生產進度達成率低於此數值時通知', 90, '%', '高', 8], ['completion_rate', '達成率不足', '良品達成率低於此數值時通知', 90, '%', '高', 8], ['work_order_delay', '工單逾期或延遲異常', '工單超過預定完成時間達此時數時通知', 1, '小時', '緊急', 10]]],
]

export const exceptionCategories = categoryData.map(([name, types]) => ({
  name,
  types: types.map(([key, typeName, thresholdLabel, value, unit, priority, deduction]) => ({ key, name: typeName, thresholdLabel, value, unit, priority, deduction })),
}))

export const exceptionTypes = exceptionCategories.flatMap((category) =>
  category.types.map((type) => ({
    ...type,
    category: category.name,
    hourlyOverdueDeduction: type.priority === '緊急' ? 3 : 2,
    maxOverdueDeduction: type.priority === '緊急' ? 15 : 10,
  })),
)

export const exceptionCategoryColors = {
  人員: { backgroundColor: '#E8F1FF', color: '#245D9C' },
  設備: { backgroundColor: '#FDECEC', color: '#A33A3A' },
  原料: { backgroundColor: '#FFF3DD', color: '#9A5B00' },
  環境: { backgroundColor: '#E5F6ED', color: '#26734D' },
  製程: { backgroundColor: '#F1EAFE', color: '#6842A0' },
  品質: { backgroundColor: '#FCE8F3', color: '#9B3D73' },
  精實: { backgroundColor: '#E4F5F7', color: '#26717A' },
  效率: { backgroundColor: '#FFF8D9', color: '#7A6500' },
  成本: { backgroundColor: '#EEECE8', color: '#665B4E' },
  交期: { backgroundColor: '#FFE9D9', color: '#A34B16' },
  全部工單: { backgroundColor: '#F0F0F0', color: '#555555' },
  異常變化上下限: { backgroundColor: '#FCEFE6', color: '#9B4C17' },
}
