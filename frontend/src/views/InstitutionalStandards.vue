<template>
  <main class="standard-page">
    <section class="content-card">
      <h2>制度型標準維護</h2>

      <section class="filter-panel">
        <label>
          <span>設定範圍</span>
          <select v-model="selectedScope">
            <option v-for="option in scopeOptions" :key="option.value" :value="option.value">
              {{ option.label }}
            </option>
          </select>
        </label>
        <label v-if="selectedScope !== '工作站'">
          <span>搜尋標準項目</span>
          <input v-model.trim="searchQuery" type="search" placeholder="請輸入項目名稱" />
        </label>
      </section>

      <p v-if="selectedScope !== '工作站' && currentLastUpdated" class="updated-time">
        最後更新時間：{{ currentLastUpdated }}
      </p>

      <div v-if="selectedScope !== '工作站'" class="table-wrapper">
        <table>
          <thead>
            <tr>
              <th class="status-column">項目狀態</th>
              <th v-if="selectedScope === '全部'" class="scope-column">設定範圍</th>
              <th class="item-column">標準項目</th>
              <th class="value-column">設定值</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="item in filteredStandards" :key="`${item.scope}-${item.key}`" :class="{ 'disabled-row': !item.enabled }">
              <td class="status-column">
                <label class="status-switch">
                  <input
                    v-model="item.enabled"
                    type="checkbox"
                    :aria-label="`${item.label}項目狀態`"
                  />
                  <span>{{ item.enabled ? '啟用' : '停用' }}</span>
                </label>
              </td>
              <td v-if="selectedScope === '全部'" class="scope-column">
                <span class="scope-tag" :style="scopeColors[item.scope]">
                  {{ displayScope(item.scope) }}
                </span>
              </td>
              <td class="item-column">{{ item.label }}</td>
              <td class="value-column">
                <div class="value-field">
                  <input
                    v-model.number="item.value"
                    type="number"
                    :min="item.min ?? 0"
                    :disabled="!item.enabled"
                  />
                  <span>{{ item.unit }}</span>
                </div>
              </td>
            </tr>
            <tr v-if="!filteredStandards.length">
              <td :colspan="selectedScope === '全部' ? 4 : 3" class="empty-row">
                找不到符合的標準項目
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <div v-if="selectedScope !== '工作站'" class="actions">
        <button class="back-button" type="button" @click="router.back()">取消</button>
        <button class="save-button" type="button" @click="saveStandards">儲存設定</button>
      </div>
    </section>

    <WorkstationStaffingStandard v-if="selectedScope === '工作站'" embedded />
  </main>
</template>

<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import Swal from 'sweetalert2'
import { exceptionCategories, exceptionCategoryColors } from '../data/exceptionTypes'
import { apiRequest } from '../api'
import WorkstationStaffingStandard from './WorkstationStaffingStandard.vue'

const router = useRouter()
const scopeColors = exceptionCategoryColors
const standardScopes = [
  '全部工單',
  '異常變化上下限',
  ...exceptionCategories.map((category) => category.name),
]
const scopeOptions = [
  { label: '全部', value: '全部' },
  { label: '工單', value: '全部工單' },
  { label: '工作站', value: '工作站' },
  ...standardScopes.slice(1).map((scope) => ({ label: scope, value: scope })),
]
const selectedScope = ref('全部')
const searchQuery = ref('')
const institutionalExtraStandards = {
  環境: [
    { key: 'temperature_target', label: '目標溫度', value: 25, unit: '°C' },
    { key: 'humidity_target', label: '目標濕度', value: 60, unit: '%' },
    { key: 'dust_target', label: '目標粉塵濃度', value: 1, unit: 'μg/m³' },
    { key: 'pressure_target', label: '目標壓力', value: 0, unit: 'Pa' },
  ],
  成本: [
    { key: 'budget_cost', label: '預算成本', value: 0, unit: '元' },
  ],
}
const institutionalUnitOverrides = {
  efficiency_output_per_person: '包／人',
  production_efficiency: '包／小時',
}
const standardsByScope = reactive({
  全部工單: [
    { key: 'due_warning', label: '工單即將逾期警示時間', value: 120, unit: '分鐘' },
    { key: 'proactive_review_limit', label: '主動通報審核時限', value: 1, unit: '小時' },
    { key: 'resolution_limit', label: '異常處理時限', value: 4, unit: '小時' },
    { key: 'record_review_limit', label: '異常紀錄審核時限', value: 2, unit: '小時' },
    { key: 'urgent_escalation', label: '緊急異常升級時限', value: 15, unit: '分鐘' },
  ],
  異常變化上下限: [
    { key: 'improvement_score_lower_limit', label: '改善分數低於此數值時通知', value: -10, unit: '分', min: -100 },
    { key: 'improvement_score_continuous_decline_count', label: '改善分數連續下降超過此次數', value: 3, unit: '次' },
    { key: 'performance_drop_limit', label: '單次績效下降超過此數值時通知', value: 10, unit: '分' },
    { key: 'continuous_decline_count', label: '績效連續下降達此次數時通知', value: 3, unit: '次' },
    { key: 'performance_lower_limit', label: '績效分數低於此數值時通知', value: 70, unit: '分' },
  ],
  ...Object.fromEntries(
    exceptionCategories.map((category) => [
      category.name,
      [
        ...category.types
          .filter((type) => !(category.name === '人員' && type.key === 'output_per_person'))
          .map((type) => ({
            key: type.key,
            label: type.thresholdLabel,
            value: type.value,
            unit: institutionalUnitOverrides[type.key] ?? type.unit,
            min: type.min,
          })),
        ...(institutionalExtraStandards[category.name] ?? []),
      ],
    ]),
  ),
  工作站人力: [],
})
const updatedAtByScope = reactive(
  Object.fromEntries(standardScopes.map((scope) => [scope, ''])),
)
Object.entries(standardsByScope).forEach(([scope, items]) => {
  items.forEach((item) => {
    item.scope = scope
    item.enabled = true
  })
})
const standards = computed(() =>
  selectedScope.value === '全部'
    ? standardScopes.flatMap((scope) => standardsByScope[scope])
    : (standardsByScope[selectedScope.value] ?? []),
)
const filteredStandards = computed(() => {
  const keyword = searchQuery.value.toLowerCase()
  if (!keyword) return standards.value
  return standards.value.filter((item) =>
    item.label.toLowerCase().includes(keyword)
    || displayScope(item.scope).toLowerCase().includes(keyword),
  )
})
const selectedScopeLabel = computed(() =>
  scopeOptions.find((option) => option.value === selectedScope.value)?.label ?? selectedScope.value,
)
const currentLastUpdated = computed(() => {
  if (selectedScope.value !== '全部') return updatedAtByScope[selectedScope.value]
  return Object.values(updatedAtByScope).filter(Boolean).sort().at(-1) ?? ''
})
const displayScope = (scope) => {
  if (scope === '全部工單') return '工單'
  if (scope === '工作站人力') return '工作站'
  return scope
}

const removeStandardItem = (item) => {
  Object.keys(standardsByScope).forEach((scope) => {
    const index = standardsByScope[scope].findIndex((candidate) =>
      (item.id && candidate.id === item.id)
      || (candidate.scope === item.scope && candidate.key === item.key),
    )
    if (index !== -1) standardsByScope[scope].splice(index, 1)
  })
}

const loadStandards = async () => {
  try {
    const savedItems = await apiRequest('/api/standards/institutional?include_deleted=1')
    savedItems.forEach((savedItem) => {
      const scopeItems = standardsByScope[savedItem.scope]
      if (!scopeItems) return
      if (savedItem.deleted) {
        removeStandardItem(savedItem)
        return
      }
      const item = scopeItems.find(
        (standard) => standard.key === savedItem.key,
      )
      if (item) {
        const configuredUnit = item.unit
        Object.assign(item, savedItem)
        item.unit = configuredUnit
      }
      else if (savedItem.is_custom) scopeItems.push(savedItem)
      if (savedItem.updated_at) {
        updatedAtByScope[savedItem.scope] = new Date(savedItem.updated_at).toLocaleString(
          'zh-TW', { hour12: false },
        )
      }
    })
  } catch (error) {
    await Swal.fire('讀取失敗', error.message, 'error')
  }
}

watch(selectedScope, () => {
  searchQuery.value = ''
})

const saveStandards = async () => {
  const invalid = standards.value.filter((item) => item.enabled).some(
    (item) =>
      item.value === '' ||
      item.value === null ||
      Number(item.value) < (item.min ?? 0),
  )
  if (invalid) {
    await Swal.fire('資料錯誤', '設定值不可為空或低於允許範圍。', 'warning')
    return
  }
  try {
    const scopesToSave = selectedScope.value === '全部'
      ? standardScopes
      : [selectedScope.value]
    const responses = await Promise.all(scopesToSave.map((scope) =>
      apiRequest(`/api/standards/institutional/${encodeURIComponent(scope)}`, {
        method: 'PUT',
        body: JSON.stringify({ items: standardsByScope[scope] }),
      }).then((savedItems) => ({ scope, savedItems })),
    ))
    responses.forEach(({ scope, savedItems }) => {
      const updatedAt = savedItems.find((item) => item.updated_at)?.updated_at
      updatedAtByScope[scope] = updatedAt
        ? new Date(updatedAt).toLocaleString('zh-TW', { hour12: false })
        : ''
    })
    await Swal.fire('儲存成功', `${selectedScopeLabel.value}的設定已寫入資料庫。`, 'success')
  } catch (error) {
    await Swal.fire('儲存失敗', error.message, 'error')
  }
}

onMounted(loadStandards)
</script>

<style scoped>
.standard-page {
  padding: 28px 24px 60px;
  color: #333;
  font-family: 'Inter', sans-serif;
}

.content-card { width: 100%; }
h2 { margin: 0 0 28px; color: #757575; font-size: 28px; }

.filter-panel {
  display: flex;
  align-items: flex-end;
  gap: 18px;
  margin-bottom: 28px;
  padding: 20px;
  border-radius: 8px;
  background: #f8f8f8;
}

.filter-panel label {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 8px;
  color: #666;
}

.filter-panel select,
.filter-panel input {
  box-sizing: border-box;
  width: 100%;
  padding: 11px 14px;
  border: 1px solid #ccc;
  border-radius: 6px;
  background: #fff;
  font: inherit;
}

.updated-time { margin: 0 0 18px; color: #777; text-align: right; }
.table-wrapper { overflow-x: auto; border: 1px solid #e5e5e5; border-radius: 8px; }
table { width: 100%; min-width: 760px; border-collapse: collapse; background: #fff; }
th, td { padding: 15px 16px; border-bottom: 1px solid #ededed; text-align: left; }
th { background: #f7f7f7; color: #666; font-size: 15px; white-space: nowrap; }
tbody tr:last-child td { border-bottom: 0; }
.empty-row { padding: 34px 16px; color: #888; text-align: center; }
.disabled-row { color: #999; background: #fafafa; }
.status-column { width: 115px; white-space: nowrap; }
.scope-column { width: 18%; }
.item-column { width: 52%; white-space: nowrap; }
.value-column { width: 30%; }
.scope-tag { display: inline-block; min-width: 44px; padding: 5px 9px; border-radius: 5px; font-size: 14px; text-align: center; }
.status-switch { display: inline-flex; align-items: center; gap: 8px; color: inherit; cursor: pointer; white-space: nowrap; }
.status-switch input { width: 18px; height: 18px; accent-color: #b65c1f; }

.value-field { display: flex; align-items: center; gap: 12px; }
.value-field input {
  width: 220px;
  padding: 10px 12px;
  border: 1px solid #c7c7c7;
  border-radius: 6px;
  font: inherit;
}
.value-field span { min-width: 45px; color: #777; }

.actions { display: flex; justify-content: flex-end; gap: 14px; margin-top: 24px; }
.actions button { padding: 11px 24px; border-radius: 8px; font: inherit; cursor: pointer; }
.back-button { border: 1px solid #bbb; background: #fff; color: #555; }
.save-button { border: 1px solid #b65c1f; background: #b65c1f; color: #fff; }
.save-button:hover { background: #8f4818; }

@media (max-width: 720px) {
  .standard-page { padding: 20px 8px 40px; }
  .filter-panel { align-items: stretch; flex-direction: column; }
  .filter-panel select, .filter-panel input, .value-field input { width: 100%; box-sizing: border-box; }
}
</style>
