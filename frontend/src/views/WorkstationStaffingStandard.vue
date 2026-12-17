<template>
  <section class="staffing-page" :class="{ embedded }">
    <section class="content-card">
      <h2>工作站人力標準</h2>
      <p class="source-note">工作站、單位與人員資料均讀取現況監控既有主檔；本頁只設定每個工作站的標準人數。</p>

      <section class="filter-panel">
        <label>
          <span>單位</span>
          <select v-model="selectedGroup">
            <option value="全部">全部</option>
            <option v-for="group in groups" :key="group" :value="group">{{ group }}</option>
          </select>
        </label>
        <label>
          <span>搜尋工作站</span>
          <input v-model.trim="keyword" type="search" placeholder="輸入工作站名稱或代碼" />
        </label>
      </section>

      <div class="table-wrapper">
        <table>
          <thead>
            <tr>
              <th>項目狀態</th>
              <th>工作站代碼</th>
              <th>工作站名稱</th>
              <th>單位</th>
              <th>標準人數</th>
              <th>已記錄人數</th>
              <th>已記錄人員</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="item in filteredWorkstations" :key="item.code" :class="{ 'disabled-row': !item.enabled }">
              <td>
                <label class="status-switch">
                  <input v-model="item.enabled" type="checkbox" :aria-label="`${item.name}項目狀態`" />
                  <span>{{ item.enabled ? '啟用' : '停用' }}</span>
                </label>
              </td>
              <td>{{ item.code }}</td>
              <td>{{ item.name }}</td>
              <td>{{ item.group }}</td>
              <td>
                <div class="headcount-field">
                  <input v-model.number="item.standardHeadcount" type="number" min="0" :disabled="!item.enabled" />
                  <span>人</span>
                </div>
              </td>
              <td>{{ item.recordedHeadcount }} 人</td>
              <td>
                <span class="personnel-preview" :title="item.personnel.join('、')">
                  {{ item.personnel.length ? item.personnel.join('、') : '尚無出勤紀錄' }}
                </span>
              </td>
            </tr>
            <tr v-if="!filteredWorkstations.length">
              <td colspan="7" class="empty-row">查無符合的工作站</td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="actions">
        <button v-if="!embedded" class="back-button" type="button" @click="router.back()">取消</button>
        <button class="save-button" type="button" @click="saveStandards">儲存標準人數</button>
      </div>
    </section>
  </section>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import Swal from 'sweetalert2'
import { apiRequest } from '../api'

defineProps({ embedded: { type: Boolean, default: false } })

const router = useRouter()
const workstations = reactive([])
const selectedGroup = ref('全部')
const keyword = ref('')

const groups = computed(() => [...new Set(workstations.map((item) => item.group))].filter(Boolean).sort())
const filteredWorkstations = computed(() => {
  const search = keyword.value.toLowerCase()
  return workstations.filter((item) =>
    (selectedGroup.value === '全部' || item.group === selectedGroup.value)
    && (!search || item.code.toLowerCase().includes(search) || item.name.toLowerCase().includes(search)),
  )
})

const loadStandards = async () => {
  try {
    const [savedItems, stationRows] = await Promise.all([
      apiRequest('/api/standards/institutional?scope=工作站人力'),
      apiRequest('/api/standards/workstations'),
    ])
    const savedByKey = new Map(savedItems.map((item) => [item.key, item]))
    workstations.splice(0, workstations.length, ...stationRows.map((station) => {
      const saved = savedByKey.get(station.code)
      return {
        ...station,
        enabled: saved?.enabled ?? true,
        standardHeadcount: saved?.value ?? '',
      }
    }))
  } catch (error) {
    await Swal.fire('讀取失敗', error.message, 'error')
  }
}

const saveStandards = async () => {
  const configured = workstations.filter((item) =>
    !item.enabled || (item.standardHeadcount !== '' && item.standardHeadcount !== null),
  )
  if (!configured.length) {
    await Swal.fire('尚未設定', '請至少設定一個工作站的標準人數。', 'warning')
    return
  }
  if (configured.some((item) => Number(item.standardHeadcount) < 0)) {
    await Swal.fire('資料錯誤', '標準人數不可小於 0。', 'warning')
    return
  }
  try {
    await apiRequest('/api/standards/institutional/工作站人力', {
      method: 'PUT',
      body: JSON.stringify({
        items: configured.map((item) => ({
          key: item.code,
          label: item.name,
          enabled: item.enabled,
          value: item.standardHeadcount === '' || item.standardHeadcount === null ? 0 : item.standardHeadcount,
          unit: '人',
          min: 0,
        })),
      }),
    })
    await Swal.fire('儲存成功', '工作站標準人數已寫入你的標準資料。', 'success')
  } catch (error) {
    await Swal.fire('儲存失敗', error.message, 'error')
  }
}

onMounted(loadStandards)
</script>

<style scoped>
.staffing-page { padding: 28px 24px 60px; color: #333; font-family: 'Inter', sans-serif; }
.staffing-page.embedded { padding: 0 0 40px; }
h2 { margin: 0 0 14px; color: #757575; font-size: 22px; }
.source-note { margin: 0 0 24px; color: #777; line-height: 1.6; }
.filter-panel { display: flex; align-items: flex-end; gap: 18px; margin-bottom: 28px; padding: 20px; border-radius: 8px; background: #f8f8f8; }
.filter-panel label { display: flex; flex: 1; flex-direction: column; gap: 8px; color: #666; }
select, input { box-sizing: border-box; padding: 11px 14px; border: 1px solid #ccc; border-radius: 6px; background: #fff; font: inherit; }
.table-wrapper { overflow-x: auto; border: 1px solid #e5e5e5; border-radius: 8px; }
table { width: 100%; min-width: 1000px; border-collapse: collapse; background: #fff; }
th, td { padding: 15px 16px; border-bottom: 1px solid #ededed; text-align: left; vertical-align: middle; }
th { background: #f7f7f7; color: #666; font-size: 15px; white-space: nowrap; }
.disabled-row { color: #999; background: #fafafa; }
.empty-row { padding: 34px 16px; color: #888; text-align: center; }
.status-switch { display: inline-flex; align-items: center; gap: 8px; cursor: pointer; white-space: nowrap; }
.status-switch input { width: 18px; height: 18px; accent-color: #b65c1f; }
.headcount-field { display: flex; align-items: center; gap: 8px; }
.headcount-field input { width: 105px; }
.personnel-preview { display: inline-block; max-width: 280px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.actions { display: flex; justify-content: flex-end; gap: 14px; margin-top: 24px; }
.actions button { padding: 11px 24px; border-radius: 8px; font: inherit; cursor: pointer; }
.back-button { border: 1px solid #bbb; background: #fff; color: #555; }
.save-button { border: 1px solid #b65c1f; background: #b65c1f; color: #fff; }
@media (max-width: 720px) { .staffing-page { padding: 20px 8px 40px; } .filter-panel { flex-direction: column; width: auto; } }
</style>
