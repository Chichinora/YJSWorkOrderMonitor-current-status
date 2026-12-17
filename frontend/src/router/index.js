import { createRouter, createWebHistory } from 'vue-router'
import Home from '../views/Home.vue'
import CurrentStatus from '../views/CurrentStatus.vue'
import StandardManagement from '../views/StandardManagement.vue'
import InstitutionalStandards from '../views/InstitutionalStandards.vue'
import StatisticalStandards from '../views/StatisticalStandards.vue'
import ExceptionScoring from '../views/ExceptionScoring.vue'

const routes = [
  {
    path: '/',
    name: 'Home',
    component: Home,
    meta: { breadcrumb: '首頁' },
  },
  {
    path: '/current-status',
    name: 'CurrentStatus',
    component: CurrentStatus,
    meta: { breadcrumb: '現況監控' },
  },
  {
    path: '/standard-management',
    name: 'StandardManagement',
    component: StandardManagement,
    meta: { breadcrumb: '標準管理' },
  },
  {
    path: '/standard-management/institutional',
    name: 'InstitutionalStandards',
    component: InstitutionalStandards,
    meta: { breadcrumb: '制度型標準維護' },
  },
  {
    path: '/standard-management/statistical',
    name: 'StatisticalStandards',
    component: StatisticalStandards,
    meta: { breadcrumb: '統計型標準查看' },
  },
  {
    path: '/standard-management/scoring',
    name: 'ExceptionScoring',
    component: ExceptionScoring,
    meta: { breadcrumb: '異常分級與扣分設定' },
  },
  // 其他頁面待後續開發陸續加入
]

const router = createRouter({
  history: createWebHistory(),
  routes,
})

export default router
