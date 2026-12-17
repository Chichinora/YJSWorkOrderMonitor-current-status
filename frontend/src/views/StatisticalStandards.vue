<template>
  <main class="statistical-page">
    <h2>統計型標準查看</h2>


    <section class="filter-panel">
      <label>
        <span>類別</span>
        <select v-model="selectedCategory">
          <option v-for="category in categories" :key="category" :value="category">
            {{ category }}
          </option>
        </select>
      </label>
      <button type="button" @click="queryStandards">查詢</button>
    </section>

    <div class="table-wrapper">
      <table>
        <thead>
          <tr>
            <th>標準名稱</th>
            <th>類別</th>
            <th>最新平均值</th>
            <th>最新標準差</th>
            <th>最新中位數</th>
            <th>樣本數</th>
            <th>最後更新時間</th>
            <th>歷史統計結果</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="item in filteredStandards" :key="`${item.category}-${item.name}`">
            <td class="name-cell">{{ item.name }}<span v-if="item.source" class="source-tag">示範</span></td>
            <td>
              <span class="category-tag" :style="categoryColors[item.category]">
                {{ item.category }}
              </span>
            </td>
            <td>{{ item.average }}</td>
            <td>{{ item.deviation }}</td>
            <td>{{ item.median }}</td>
            <td>{{ item.samples }}</td>
            <td>{{ item.updatedAt }}</td>
            <td>
              <button class="history-button" type="button" @click="showHistory(item)">
                查看紀錄
              </button>
            </td>
          </tr>
          <tr v-if="filteredStandards.length === 0">
            <td colspan="8" class="empty-row">查無統計標準</td>
          </tr>
        </tbody>
      </table>
    </div>

    <button class="back-button" type="button" @click="router.back()">＜ 回上頁</button>
  </main>
</template>

<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import Swal from 'sweetalert2'
import {
  exceptionCategories,
  exceptionCategoryColors,
  exceptionTypes,
} from '../data/exceptionTypes'
import { apiRequest } from '../api'

const router = useRouter()
const categoryColors = exceptionCategoryColors
const categories = [
  '全部',
  '全部工單',
  '異常變化上下限',
  ...exceptionCategories.map((category) => category.name),
]
const selectedCategory = ref('全部')
const appliedCategory = ref('全部')
const emptyStatistic = {
  average: '待串接',
  deviation: '—',
  median: '—',
  samples: 0,
  updatedAt: '—',
}
const standards = reactive([
  ...[
    { key: 'due_warning', name: '工單即將逾期警示時間' },
    { key: 'proactive_review_limit', name: '主動通報審核時間' },
    { key: 'resolution_limit', name: '異常處理時間' },
    { key: 'record_review_limit', name: '異常紀錄審核時間' },
    { key: 'urgent_escalation', name: '緊急異常升級時間' },
  ].map((item) => ({ ...item, category: '全部工單', ...emptyStatistic })),
  ...[
    { key: 'improvement_score_lower_limit', name: '改善分數' },
    { key: 'improvement_score_continuous_decline_count', name: '改善分數連續下降次數' },
    { key: 'performance_drop_limit', name: '單次績效下降分數' },
    { key: 'continuous_decline_count', name: '績效連續下降次數' },
    { key: 'performance_lower_limit', name: '績效分數' },
  ].map((item) => ({ ...item, category: '異常變化上下限', ...emptyStatistic })),
  ...exceptionTypes.map((type) => ({
    key: type.key,
    name: type.name,
    category: type.category,
    ...emptyStatistic,
  })),
])

const formatValue = (value, unit) =>
  value === null || value === undefined ? '待串接' : `${Number(value).toFixed(2)}${unit ? ` ${unit}` : ''}`

const loadStatistics = async () => {
  try {
    const savedStatistics = await apiRequest('/api/standards/statistical')
    savedStatistics.forEach((savedItem) => {
      const item = standards.find((standard) => standard.key === savedItem.key)
      if (!item) return
      item.average = formatValue(savedItem.average, savedItem.unit)
      item.deviation = savedItem.deviation === null
        ? '—'
        : Number(savedItem.deviation).toFixed(2)
      item.median = savedItem.median === null
        ? '—'
        : formatValue(savedItem.median, savedItem.unit)
      item.samples = savedItem.samples
      item.updatedAt = savedItem.source_date?.replaceAll('-', '/') || '—'
      item.source = savedItem.source
      item.formula = savedItem.formula
      item.sampleBasis = savedItem.sample_basis
    })
  } catch (error) {
    await Swal.fire('讀取失敗', error.message, 'error')
  }
}

const filteredStandards = computed(() =>
  appliedCategory.value === '全部'
    ? standards
    : standards.filter((item) => item.category === appliedCategory.value),
)

const queryStandards = () => {
  appliedCategory.value = selectedCategory.value
}

watch(selectedCategory, queryStandards)

const showHistory = (item) => {
  const hasSourceData = item.samples > 0
  Swal.fire({
    title: item.name,
    text: hasSourceData
      ? `平均值：${item.average}；標準差：${item.deviation}；中位數：${item.median}；樣本數：${item.samples}。${item.source ? `來源：${item.source}。每筆 ${item.sampleBasis} 紀錄為一個樣本。公式：${item.formula}。目前為匯入快照，尚無歷史批次。` : ''}`
      : '此項目尚無可用資料，維持待串接。',
    confirmButtonColor: '#B65C1F',
  })
}

onMounted(loadStatistics)
</script>

<style scoped>
.statistical-page { padding: 28px 24px 60px; color: #333; font-family: 'Inter', sans-serif; }
.source-note { color: #777; line-height: 1.6; margin-bottom: 24px; }
.source-tag { margin-left: 8px; padding: 3px 6px; border-radius: 4px; background: #fff3dd; color: #9a5b00; font-size: 12px; }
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
.filter-panel label { display: flex; flex: 1; flex-direction: column; gap: 8px; color: #666; }
.filter-panel select { padding: 11px 14px; border: 1px solid #ccc; border-radius: 6px; background: #fff; font: inherit; }
.filter-panel > button { padding: 11px 28px; border: 0; border-radius: 7px; background: #b65c1f; color: #fff; font: inherit; cursor: pointer; }
.table-wrapper { overflow-x: auto; border: 1px solid #e5e5e5; border-radius: 8px; }
table { width: 100%; min-width: 1050px; border-collapse: collapse; background: #fff; }
th, td { padding: 15px 16px; border-bottom: 1px solid #ededed; text-align: left; white-space: nowrap; }
th { background: #f7f7f7; color: #666; font-size: 15px; }
.category-tag { display: inline-block; min-width: 44px; padding: 5px 9px; border-radius: 5px; font-size: 14px; text-align: center; }
.history-button { padding: 7px 12px; border: 1px solid #b65c1f; border-radius: 5px; background: #fff; color: #b65c1f; cursor: pointer; }
.history-button:hover { background: #b65c1f; color: #fff; }
.empty-row { padding: 30px; color: #999; text-align: center; }
.back-button { margin-top: 24px; padding: 10px 18px; border: 1px solid #bbb; border-radius: 7px; background: #fff; color: #555; cursor: pointer; }

@media (max-width: 720px) {
  .statistical-page { padding: 20px 8px 40px; }
  .filter-panel { align-items: stretch; flex-direction: column; }
}
</style>
