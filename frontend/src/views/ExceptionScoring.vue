<template>
  <main class="scoring-page">
    <section class="content-card">
      <h2>異常分級與扣分設定</h2>
      <p v-if="lastUpdated" class="updated-time">最後更新時間：{{ lastUpdated }}</p>

      <label class="category-filter">
        <span>異常分類</span>
        <select v-model="selectedCategory">
          <option v-for="category in categories" :key="category" :value="category">
            {{ category }}
          </option>
        </select>
      </label>

      <div class="table-wrapper">
        <table>
          <thead>
            <tr>
              <th>規則狀態</th>
              <th>異常分類</th>
              <th>異常類型</th>
              <th>預設優先級</th>
              <th>異常發生扣分</th>
              <th>每逾期 1 小時扣分</th>
              <th>單次逾期最高扣分</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="item in filteredScoringRules" :key="item.key">
              <td>
                <label class="status-switch">
                  <input
                    v-model="item.enabled"
                    type="checkbox"
                    :aria-label="`${item.category}${item.name}規則狀態`"
                  />
                  <span>{{ item.enabled ? '啟用' : '停用' }}</span>
                </label>
              </td>
              <td class="category-cell">
                <span class="category-tag" :style="categoryColors[item.category]">
                  {{ item.category }}
                </span>
              </td>
              <td class="type-cell">{{ item.name }}</td>
              <td>
                <select
                  v-model="item.priority"
                  :aria-label="`${item.category}${item.name}預設優先級`"
                  :disabled="!item.enabled"
                >
                  <option v-for="priority in priorities" :key="priority" :value="priority">
                    {{ priority }}
                  </option>
                </select>
              </td>
              <td>
                <div class="score-field">
                  <input
                    v-model.number="item.exceptionDeduction"
                    type="number"
                    min="0"
                    :aria-label="`${item.category}${item.name}異常發生扣分`"
                    :disabled="!item.enabled"
                  />
                  <span>分</span>
                </div>
              </td>
              <td>
                <div class="score-field">
                  <input
                    v-model.number="item.hourlyOverdueDeduction"
                    type="number"
                    min="0"
                    :aria-label="`${item.category}${item.name}每逾期1小時扣分`"
                    :disabled="!item.enabled"
                  />
                  <span>分</span>
                </div>
              </td>
              <td>
                <div class="score-field">
                  <input
                    v-model.number="item.maxOverdueDeduction"
                    type="number"
                    min="0"
                    :aria-label="`${item.category}${item.name}單次逾期最高扣分`"
                    :disabled="!item.enabled"
                  />
                  <span>分</span>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="actions">
        <button class="back-button" type="button" @click="router.back()">取消</button>
        <button class="save-button" type="button" @click="saveRules">儲存設定</button>
      </div>
    </section>
  </main>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import Swal from 'sweetalert2'
import {
  exceptionCategories,
  exceptionCategoryColors,
  exceptionTypes,
} from '../data/exceptionTypes'
import { apiRequest } from '../api'

const router = useRouter()
const priorities = ['低', '中', '高', '緊急']
const categoryColors = exceptionCategoryColors
const categories = ['全部', ...exceptionCategories.map((category) => category.name)]
const selectedCategory = ref('全部')
const lastUpdated = ref('')
const scoringRules = reactive(
  exceptionTypes.map((type) => ({
    key: type.key,
    category: type.category,
    name: type.name,
    enabled: true,
    priority: type.priority,
    exceptionDeduction: type.deduction,
    hourlyOverdueDeduction: type.hourlyOverdueDeduction,
    maxOverdueDeduction: type.maxOverdueDeduction,
  })),
)
const filteredScoringRules = computed(() =>
  selectedCategory.value === '全部'
    ? scoringRules
    : scoringRules.filter((item) => item.category === selectedCategory.value),
)

const loadRules = async () => {
  try {
    const savedRules = await apiRequest('/api/standards/scoring')
    savedRules.forEach((savedRule) => {
      const rule = scoringRules.find((item) => item.key === savedRule.key)
      if (rule) Object.assign(rule, savedRule)
    })
    const updatedAt = savedRules.find((item) => item.updated_at)?.updated_at
    lastUpdated.value = updatedAt
      ? new Date(updatedAt).toLocaleString('zh-TW', { hour12: false })
      : ''
  } catch (error) {
    await Swal.fire('讀取失敗', error.message, 'error')
  }
}

const saveRules = async () => {
  const invalid = scoringRules.filter((item) => item.enabled).some(
    (item) =>
      item.exceptionDeduction === '' ||
      item.exceptionDeduction === null ||
      Number(item.exceptionDeduction) < 0 ||
      item.hourlyOverdueDeduction === '' ||
      item.hourlyOverdueDeduction === null ||
      Number(item.hourlyOverdueDeduction) < 0 ||
      item.maxOverdueDeduction === '' ||
      item.maxOverdueDeduction === null ||
      Number(item.maxOverdueDeduction) < 0,
  )

  if (invalid) {
    await Swal.fire('資料錯誤', '扣分不可為空或小於 0。', 'warning')
    return
  }

  try {
    const savedRules = await apiRequest('/api/standards/scoring', {
      method: 'PUT',
      body: JSON.stringify({ items: scoringRules }),
    })
    const updatedAt = savedRules.find((item) => item.updated_at)?.updated_at
    lastUpdated.value = updatedAt
      ? new Date(updatedAt).toLocaleString('zh-TW', { hour12: false })
      : ''
    await Swal.fire('儲存成功', '異常分級與扣分設定已寫入資料庫。', 'success')
  } catch (error) {
    await Swal.fire('儲存失敗', error.message, 'error')
  }
}

onMounted(loadRules)
</script>

<style scoped>
.scoring-page {
  padding: 28px 42px 60px;
  color: #333;
  font-family: 'Inter', sans-serif;
}

.content-card { max-width: 1050px; }
h2 { margin: 0 0 24px; color: #757575; font-size: 28px; }
.updated-time { margin: 0 0 24px; color: #777; }
.category-filter {
  display: flex;
  align-items: center;
  gap: 14px;
  margin-bottom: 24px;
  font-size: 17px;
}
.category-filter select { width: 260px; }
.table-wrapper { overflow-x: auto; border: 1px solid #e2e2e2; border-radius: 8px; }
table { width: 100%; min-width: 1050px; border-collapse: collapse; background: #fff; }
th, td { padding: 16px 18px; border-bottom: 1px solid #e5e5e5; text-align: left; }
th { background: #f7f7f7; color: #555; font-size: 16px; }
tbody tr:last-child td { border-bottom: 0; }
.category-cell { font-weight: 400; }
.category-tag {
  display: inline-block;
  min-width: 44px;
  padding: 6px 10px;
  border-radius: 6px;
  text-align: center;
  white-space: nowrap;
}
.type-cell { min-width: 180px; }
.status-switch { display: inline-flex; align-items: center; gap: 8px; color: #555; cursor: pointer; }
.status-switch input { width: 18px; height: 18px; accent-color: #b65c1f; }

select, input {
  box-sizing: border-box;
  padding: 10px 12px;
  border: 1px solid #c7c7c7;
  border-radius: 6px;
  background: #fff;
  font: inherit;
}
select { width: 150px; }
.score-field { display: flex; align-items: center; gap: 10px; }
.score-field input { width: 120px; }
.score-field span { color: #777; }
select:disabled, input:disabled { background: #eee; color: #999; cursor: not-allowed; }

.actions { display: flex; justify-content: flex-end; gap: 14px; margin-top: 24px; }
.actions button { padding: 11px 24px; border-radius: 8px; font: inherit; cursor: pointer; }
.back-button { border: 1px solid #bbb; background: #fff; color: #555; }
.save-button { border: 1px solid #b65c1f; background: #b65c1f; color: #fff; }
.save-button:hover { background: #8f4818; }

@media (max-width: 720px) {
  .scoring-page { padding: 20px 8px 40px; }
  .category-filter { align-items: flex-start; flex-direction: column; }
  .category-filter select { width: 100%; }
}
</style>
