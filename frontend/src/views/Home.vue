<template>
  <main class="dashboard">
    <h2 class="dashboard-title">首頁</h2>

    <h3>工單監控</h3>
    <div class="dashboard-grid">
      <DashboardButton label="工單監控" type="primary" />
      <DashboardButton label="績效評量" type="secondary" />
      <DashboardButton label="異常管理與處理" type="secondary" />
    </div>

    <h3>工單列表（後端串接示範）</h3>
    <table class="work-order-table" v-if="workOrders.length > 0">
      <thead>
        <tr>
          <th>工單號</th>
          <th>狀態</th>
          <th>建立時間</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="wo in workOrders" :key="wo.work_order_id">
          <td>{{ wo.work_order_no }}</td>
          <td>{{ wo.status }}</td>
          <td>{{ formatTime(wo.created_at) }}</td>
        </tr>
      </tbody>
    </table>
    <p v-else class="empty-hint">尚無工單資料</p>
  </main>
</template>

<script setup>
import { ref, onMounted } from 'vue';
import Swal from 'sweetalert2';
import DashboardButton from '../components/DashboardButton.vue';

const workOrders = ref([]);

const formatTime = (timeStr) => {
  if (!timeStr) return '';
  const date = new Date(timeStr);
  return date.toLocaleString('zh-TW', { hour12: false });
};

const fetchWorkOrders = async () => {
  try {
    const response = await fetch('/api/work-orders');
    if (response.ok) {
      workOrders.value = await response.json();
    } else {
      Swal.fire('錯誤', '取得工單資料失敗，請稍後再試。', 'error');
    }
  } catch (error) {
    Swal.fire('錯誤', '網路錯誤，請檢查後端服務是否啟動。', 'error');
    console.error('Failed to fetch work orders:', error);
  }
};

onMounted(fetchWorkOrders);
</script>

<style scoped>
.dashboard {
  padding: 20px;
  width: 100%;
}

.dashboard-title {
  font-family: 'Inter', sans-serif;
  font-size: 22px;
  color: #757575;
  margin-bottom: 20px;
}

.dashboard-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(255px, 1fr));
  gap: 30px;
  margin-bottom: 30px;
}

.work-order-table {
  width: 100%;
  border-collapse: collapse;
  background: #fff;
  box-shadow: 0 2px 4px rgba(0, 0, 0, 0.1);
  border-radius: 8px;
  overflow: hidden;
}

.work-order-table th,
.work-order-table td {
  text-align: left;
  padding: 12px 16px;
  border-bottom: 1px solid #eee;
}

.work-order-table th {
  background-color: #B65C1F;
  color: #fff;
  font-family: 'Inter', sans-serif;
}

.work-order-table tr:last-child td {
  border-bottom: none;
}

.empty-hint {
  color: #999;
}
</style>
