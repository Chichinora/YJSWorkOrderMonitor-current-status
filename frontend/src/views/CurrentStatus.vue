<template>
  <section class="current-status">
    <h2>現況監控</h2>

    <div class="filters" aria-label="現況監控篩選條件">
      <div class="filter-row primary-filters">
        <label>
          <span>部門</span>
          <select v-model="filters.department" :class="{ placeholder: !filters.department }" @change="resetUnit">
            <option disabled value="">選擇部門</option>
            <option v-for="department in departments" :key="department" :value="department">{{ department }}</option>
          </select>
        </label>
        <label>
          <span>單位</span>
          <select v-model="filters.unit" :class="{ placeholder: !filters.unit }" :disabled="!filters.department" @change="resetStation">
            <option disabled value="">選擇單位</option>
            <option v-for="unit in units" :key="unit" :value="unit">{{ unit }}</option>
          </select>
        </label>
        <label>
          <span>工作站</span>
          <select v-model="filters.station" :class="{ placeholder: !filters.station }" :disabled="!filters.unit" @change="resetWorkOrder">
            <option disabled value="">選擇工作站</option>
            <option v-for="station in stations" :key="station" :value="station">{{ station }}</option>
          </select>
        </label>
        <label>
          <span>工單類型</span>
          <select v-model="filters.workOrderType" :class="{ placeholder: !filters.workOrderType }" :disabled="!filters.station" @change="resetType">
            <option disabled value="">選擇工單類型</option>
            <option v-for="type in workOrderTypes" :key="type" :value="type">{{ workOrderTypeLabels[type] || type }}</option>
          </select>
        </label>
        <label>
          <span>產品名稱</span>
          <select v-model="filters.product" :class="{ placeholder: !filters.product }" :disabled="!filters.workOrderType" @change="resetProduct">
            <option disabled value="">選擇產品名稱</option>
            <option v-for="product in products" :key="product" :value="product">{{ product }}</option>
          </select>
        </label>
        <label>
          <span>工單</span>
          <select v-model="filters.workOrder" :class="{ placeholder: !filters.workOrder }" :disabled="!filters.station">
            <option disabled value="">選擇工單</option>
            <option v-for="workOrder in workOrders" :key="workOrder" :value="workOrder">{{ workOrder }}</option>
          </select>
        </label>
      </div>

      <div class="filter-row time-filters">
        <label>
          <span>時間區間</span>
          <div class="date-range">
            <span class="date-control">
              <input v-model="filters.startDate" :class="{ empty: !filters.startDate }" type="date" aria-label="開始日期" @change="handleStartDateChange" />
              <span v-if="!filters.startDate" class="date-placeholder">選擇日期</span>
            </span>
            <span>～</span>
            <span class="date-control">
              <input v-model="filters.endDate" :class="{ empty: !filters.endDate }" type="date" aria-label="結束日期" @change="handleEndDateChange" />
              <span v-if="!filters.endDate" class="date-placeholder">選擇日期</span>
            </span>
          </div>
        </label>
        <button class="clear-filters" type="button" @click="clearFilters">清除篩選條件</button>
      </div>
    </div>

    <div class="monitoring-layout">
        <section class="resource-card">
          <div class="section-heading">
            <div>
              <h3>製造資源</h3>
              <p>{{ selectedRecord.workOrder }} · {{ selectedRecord.product }}</p>
            </div>
            <strong>健康分數</strong>
          </div>

          <div class="bar-chart" role="img" aria-label="製造資源健康分數柱狀圖，每項最高 100 分">
            <div v-for="item in resourceItems" :key="item.key" class="bar-row">
              <span
                class="metric-label"
                :class="{ active: activeResourceMetric === item.key }"
                role="button"
                tabindex="0"
                @click="selectResourceMetric(item.key)"
                @keydown.enter="selectResourceMetric(item.key)"
              >
                {{ item.label }}
              </span>
              <div class="bar-track">
                <div class="bar-fill" :class="item.tone" :style="{ width: `${item.score}%` }"></div>
              </div>
              <span class="bar-value">{{ item.score }} / 100</span>
            </div>
          </div>
        </section>

      <section class="detail-card resource-detail-card">
        <h3>{{ resourceDetailTitle }}</h3>
        <div v-if="activeResourceMetric === 'personnel' || activeResourceMetric === 'equipment'" class="resource-date-filter">
          <label>
            <span>資料日期</span>
            <input v-if="activeResourceMetric === 'personnel'" v-model="personnelDate" type="date" aria-label="人員資料日期" @change="refreshPersonnel" />
            <input v-else v-model="equipmentDate" type="date" aria-label="設備資料日期" @change="refreshEquipment" />
          </label>
          <span class="resource-date-selection">{{ activeResourceMetric === 'personnel' ? resourceDateSelectionLabel(personnelDate) : resourceDateSelectionLabel(equipmentDate) }}</span>
        </div>
        <div v-if="activeResourceMetric === 'personnel' && personnelDetail.available" class="personnel-dashboard">
          <h4>人員管理總覽</h4>
          <p class="live-source-note">{{ personnelSourceNote }}</p>
          <p v-if="personnelDetail.expectedAttendance !== null" class="attendance-summary">實際在班人數：<strong>{{ personnelDetail.actualAttendance }}</strong> ／ 應在班人數：<strong>{{ personnelDetail.expectedAttendance }}</strong></p>
          <p v-else class="personnel-hint">{{ personnelDetail.attendanceScopeNote }}</p>
          <section v-if="personnelDetail.attendanceStatusCheck?.isAbnormal" class="standard-status-card abnormal" aria-live="polite">
            <span class="standard-status-icon">!</span>
            <div><strong>出勤狀態異常</strong><span>目前未上崗、缺席或異常下崗 {{ personnelDetail.attendanceStatusCheck.actual }} 人；{{ personnelDetail.attendanceStatusCheck.label }}門檻為 {{ personnelDetail.attendanceStatusCheck.value }} {{ personnelDetail.attendanceStatusCheck.unit }}。</span></div>
          </section>
          <section v-if="personnelDetail.laborUtilizationCheck?.isAbnormal" class="standard-status-card abnormal" aria-live="polite">
            <span class="standard-status-icon">!</span>
            <div><strong>工時利用率異常</strong><span>目前工時利用率 {{ personnelDetail.laborUtilizationCheck.actual }}%；{{ personnelDetail.laborUtilizationCheck.label }}門檻為 {{ personnelDetail.laborUtilizationCheck.value }} {{ personnelDetail.laborUtilizationCheck.unit }}。</span></div>
          </section>
          <p class="personnel-hint">點選色塊查看人員名單</p>
          <div class="personnel-stack" aria-label="今日人員狀態分布">
            <button class="production" :style="{ width: `${personnelPercent('production')}%` }" title="查看在班生產人員名單" @click="openPersonnelList('production')">{{ personnelDetail.counts.production }}</button>
            <button class="on-duty" :style="{ width: `${personnelPercent('on_duty')}%` }" title="查看上崗人員名單" @click="openPersonnelList('on_duty')">{{ personnelDetail.counts.on_duty }}</button>
            <button class="not-reported" :style="{ width: `${personnelPercent('not_reported')}%` }" title="查看未上崗、缺席與異常下崗人員名單" @click="openPersonnelList('not_reported')">{{ personnelDetail.counts.not_reported }}</button>
            <button class="resting" :style="{ width: `${personnelPercent('resting')}%` }" title="查看正常休息人員名單" @click="openPersonnelList('resting')">{{ personnelDetail.counts.resting }}</button>
          </div>
          <div class="personnel-legend"><button @click="openPersonnelList('production')">■ 在班生產</button><button @click="openPersonnelList('on_duty')">■ 上崗</button><button @click="openPersonnelList('not_reported')">■ 未上崗／缺席／異常下崗</button><button @click="openPersonnelList('resting')">■ 正常休息</button></div>
          <div class="personnel-rings"><div><h4>當日出勤率</h4><strong v-if="personnelDetail.attendanceRate !== null" class="progress-ring" :style="{ '--progress': personnelDetail.attendanceRate }"><span>{{ personnelDetail.attendanceRate }}%</span></strong><p v-else class="personnel-hint">無排班基準</p></div><div><h4>平均工時利用率</h4><strong class="progress-ring" :style="{ '--progress': personnelDetail.workTimeUtilization }"><span>{{ personnelDetail.workTimeUtilization }}%</span></strong></div></div>
        </div>
        <div v-else-if="activeResourceMetric === 'equipment' && equipmentDetail.available" class="equipment-dashboard">
          <p class="live-source-note">{{ equipmentSourceNote }}</p>
          <div v-if="abnormalEquipmentChecks.length" class="equipment-standard-grid">
            <section v-for="check in abnormalEquipmentChecks" :key="check.key" class="standard-status-card abnormal">
              <span class="standard-status-icon">!</span>
              <div><strong>{{ check.label }}異常</strong><span>目前 {{ check.actual }} {{ check.unit }}；{{ check.standardLabel }}門檻為 {{ check.threshold }} {{ check.standardUnit }}。</span></div>
            </section>
          </div>
          <div class="equipment-chart" role="img" aria-label="設備數量統計圖">
            <div v-for="item in equipmentBars" :key="item.key" class="equipment-row">
              <button class="equipment-status-button" type="button" @click="openEquipmentList(item.key)">{{ item.label }}</button>
              <div class="equipment-track"><i :class="item.key" :style="{ width: `${equipmentPercent(item.value)}%` }"></i></div>
              <b>{{ item.value }} 台</b>
            </div>
            <p>設備數量（台）</p>
          </div>
        </div>
        <div v-else-if="activeResourceMetric === 'material' && materialDetail.available" class="material-dashboard">
          <label v-if="!hasSelectedDateRange" class="material-date-filter">
            <span>日期</span>
            <input v-model="materialDate" type="date" aria-label="原料資料日期" @change="refreshMaterial" />
          </label>
          <p class="live-source-note">{{ materialDetail.isFallback ? '今日尚未匯入，顯示最新可用資料：' : '目前顯示原料資料：' }}{{ materialDetail.date || materialDateRangeLabel }}</p>
          <div v-if="abnormalMaterialChecks.length" class="equipment-standard-grid">
            <section v-for="check in abnormalMaterialChecks" :key="check.key" class="standard-status-card abnormal">
              <span class="standard-status-icon">!</span>
              <div><strong>{{ check.label }}異常</strong><span>目前 {{ check.actual }} {{ check.unit }}；{{ check.standardLabel }}門檻為 {{ check.threshold }} {{ check.standardUnit }}。</span></div>
            </section>
          </div>
          <p class="material-hint">每個點代表一筆原料批次紀錄；篩選範圍越廣，點越密集。將游標停在點上可查看詳細資料。</p>
          <svg class="material-scatter" viewBox="0 0 680 380" role="img" :aria-label="`${resourceDetailTitle}點狀圖`">
            <line v-for="tick in scatterYTicks" :key="`y-grid-${tick}`" x1="66" x2="650" :y1="scatterY(tick)" :y2="scatterY(tick)" class="scatter-grid" />
            <line v-for="tick in scatterXTicks" :key="`x-grid-${tick}`" :x1="scatterX(tick)" :x2="scatterX(tick)" y1="20" y2="330" class="scatter-grid" />
            <line x1="66" x2="650" y1="330" y2="330" class="scatter-axis" /><line x1="66" x2="66" y1="20" y2="330" class="scatter-axis" />
            <text v-for="tick in scatterYTicks" :key="`y-label-${tick}`" x="55" :y="scatterY(tick) + 5" text-anchor="end" class="scatter-tick">{{ tick }}</text>
            <text v-for="tick in scatterXTicks" :key="`x-label-${tick}`" :x="scatterX(tick)" y="350" text-anchor="middle" class="scatter-tick">{{ tick }}</text>
            <g v-for="point in materialPoints" :key="point.id" class="scatter-point"><circle :cx="scatterX(point.remainingShelfLifeDays)" :cy="scatterY(point.inspectionAbnormalCount)" r="7"><title>{{ materialPointTooltip(point) }}</title></circle><text v-if="showMaterialLabels" :x="scatterX(point.remainingShelfLifeDays)" :y="scatterY(point.inspectionAbnormalCount) - 11" text-anchor="middle">{{ point.materialName }}</text></g>
            <text x="358" y="376" text-anchor="middle" class="scatter-axis-label">剩餘保存期限（天）</text><text x="18" y="176" text-anchor="middle" class="scatter-axis-label" transform="rotate(-90 18 176)">品管檢驗異常次數（次）</text>
          </svg>
          <p class="material-count">共 {{ materialPoints.length }} 筆原料批次資料</p>
        </div>
        <div v-else-if="activeResourceMetric === 'process'" class="process-dashboard">

          <p class="live-source-note">{{ resourceDateNote('製程', processTimeline) }}</p>

          <div v-if="abnormalProcessChecks.length" class="equipment-standard-grid">
            <section v-for="check in abnormalProcessChecks" :key="`${check.itemName}-${check.key}`" class="standard-status-card abnormal">
              <span class="standard-status-icon">!</span>
              <div><strong>{{ check.itemName }}｜{{ check.label }}</strong><span>目前 {{ check.actual }} {{ check.unit }}；{{ check.label }}門檻為 {{ check.threshold }} {{ check.standardUnit }}。</span></div>
            </section>
          </div>

  <div class="process-heading">
    <span>{{ processTimelineRange }}</span>
  </div>



  <!-- 圖例 -->
  <div class="process-legend">
    <span>
      <i class="process-legend-dot process-processing"></i>
      實際加工
    </span>

    <span>
      <i class="process-legend-dot process-waiting"></i>
      投料／轉移等待
    </span>

    <span>
      <i class="process-legend-dot process-abnormal"></i>
      異常／停機
    </span>
  </div>

  <!-- 時間直向堆疊圖 -->
  <svg
    v-if="processTimelineItems.length"
    class="process-timeline"
    :viewBox="`0 0 900 ${processChartHeight}`"
    role="img"
    :aria-label="`${processTimeline.title}，每根柱為${processTimeline.y_axis?.label || '製程項目'}的時間分布`"
  >

    <!-- Y 軸網格 -->
    <line
      v-for="tick in processDurationTicks"
      :key="`process-grid-${tick}`"
      x1="70"
      x2="850"
      :y1="processDurationY(tick)"
      :y2="processDurationY(tick)"
      class="process-grid"
    />

    <!-- 座標軸 -->
    <line
      x1="70"
      x2="850"
      :y1="processChartBottom"
      :y2="processChartBottom"
      class="process-axis"
    />
    <line x1="70" x2="70" y1="30" :y2="processChartBottom" class="process-axis" />

    <!-- 每個項目的直向堆疊柱 -->
    <g
      v-for="(item, index) in processTimelineItems"
      :key="item.id"
    >
      <!-- 實際加工 -->
      <rect
        v-if="item.processing_minutes > 0"
        :x="processBarX(index)"
        :y="processStackY(item, 'processing')"
        :width="processBarWidth"
        :height="processStackHeight(item.processing_minutes)"
        class="process-bar process-processing"
      >
        <title>
          {{ item.name }}：實際加工 {{ item.processing_minutes }} 分鐘
        </title>
      </rect>

      <!-- 等待 -->
      <rect
        v-if="item.waiting_minutes > 0"
        :x="processBarX(index)"
        :y="processStackY(item, 'waiting')"
        :width="processBarWidth"
        :height="processStackHeight(item.waiting_minutes)"
        class="process-bar process-waiting"
      >
        <title>
          {{ item.name }}：投料／轉移等待 {{ item.waiting_minutes }} 分鐘
        </title>
      </rect>

      <!-- 異常 -->
      <rect
        v-if="item.abnormal_minutes > 0"
        :x="processBarX(index)"
        :y="processStackY(item, 'abnormal')"
        :width="processBarWidth"
        :height="processStackHeight(item.abnormal_minutes)"
        class="process-bar process-abnormal"
      >
        <title>
          {{ item.name }}：異常／停機 {{ item.abnormal_minutes }} 分鐘
        </title>
      </rect>

      <!-- 總時間 -->
      <text
        :x="processBarCenter(index)"
        :y="processDurationY(item.total_minutes) - 8"
        text-anchor="middle"
        class="process-total-label"
      >
        {{ formatProcessDuration(item.total_minutes) }}
      </text>

    </g>

    <!-- Y 軸刻度 -->
    <text
      v-for="tick in processDurationTicks"
      :key="`process-tick-${tick}`"
      x="60"
      :y="processDurationY(tick) + 4"
      text-anchor="end"
      class="process-tick"
    >
      {{ formatProcessDuration(tick) }}
    </text>

    <!-- X 軸類別名稱 -->
    <text
      v-for="(item, index) in processTimelineItems"
      :key="`process-label-${item.id}`"
      :x="processBarCenter(index)"
      :y="processChartBottom + 24"
      text-anchor="middle"
      class="process-label"
      role="button"
      tabindex="0"
      @click="openProcessDetail(item)"
      @keydown.enter="openProcessDetail(item)"
    >
      {{ item.name }}
    </text>

    <!-- Y 軸名稱 -->
    <text
      x="18"
      y="210"
      text-anchor="middle"
      transform="rotate(-90 18 210)"
      class="process-axis-label"
    >
      時間（分鐘）
    </text>

  </svg>

  <p v-else class="detail-placeholder">
    目前沒有製程資料。
  </p>

  <!-- 分頁 -->
  <div
    v-if="processPageCount > 1"
    class="process-pagination"
  >
    <button
      type="button"
      :disabled="processPage === 1"
      @click="changeProcessPage(-1)"
    >
      ← 上一頁
    </button>

    <span>
      第 {{ processPage }}／{{ processPageCount }} 頁（第 {{ processPageStart }}～{{ processPageEnd }} 項，共 {{ processAllItems.length }} 項）
    </span>

    <button
      type="button"
      :disabled="processPage === processPageCount"
      @click="changeProcessPage(1)"
    >
      下一頁 →
    </button>
  </div>

</div>
        <div v-else-if="activeResourceMetric === 'environment' && environmentDetail.available" class="environment-dashboard">
          <p class="live-source-note">{{ resourceDateNote('環境', environmentDetail) }}</p>
          <div v-if="abnormalEnvironmentChecks.length" class="equipment-standard-grid">
            <section v-for="check in abnormalEnvironmentChecks" :key="check.key" class="standard-status-card abnormal">
              <span class="standard-status-icon">!</span>
              <div><strong>{{ check.label }}異常</strong><span>目前 {{ check.actual }} {{ check.unit }}；目標 {{ check.target }} {{ check.unit }}，允許偏離 {{ check.threshold }} {{ check.unit }}。觀測時間：{{ check.observedAt }}</span></div>
            </section>
          </div>
          <div class="environment-rings">
            <article v-for="item in environmentDetail.items" :key="item.key" class="environment-ring-card" :class="[item.tone, { selected: selectedEnvironmentMetric === item.key }]" role="button" tabindex="0" :aria-pressed="selectedEnvironmentMetric === item.key" @click="openEnvironmentTrend(item.key)" @keydown.enter="openEnvironmentTrend(item.key)">
              <div class="environment-ring" :style="{ '--progress': item.score }"><div><strong>{{ item.label }}</strong><b>{{ item.score }}分</b></div></div>
            </article>
          </div>
        </div>
        <p v-else class="detail-placeholder">{{ activeResourceMetric === 'personnel' ? '目前篩選條件尚無今日人員資料。' : activeResourceMetric === 'material' ? '目前篩選條件尚無原料批次資料。' : activeResourceMetric === 'environment' ? '目前篩選條件尚無今日環境資料。' : '此區已預留給後續的製造資源統計圖。' }}</p>
      </section>
      <div v-if="equipmentModalStatus" class="personnel-modal-backdrop" @click.self="equipmentModalStatus = null">
        <section class="personnel-modal equipment-modal">
          <button class="modal-close" @click="equipmentModalStatus = null">×</button>
          <h3>{{ equipmentStatusLabel }}設備機台</h3>
          <p>已依目前部門、單位、工作站、工單與日期條件篩選。</p>
          <div class="personnel-list">
            <table>
              <thead><tr><th>狀態</th><th>設備名稱</th><th>部門</th><th>單位</th><th>工作站</th><th>工單</th><th>備註</th></tr></thead>
              <tbody>
                <tr v-for="equipment in selectedEquipment" :key="`${equipment.id}-${equipment.workOrder}`">
                  <td><span class="equipment-state" :class="equipment.status">{{ equipmentStatusLabels[equipment.status] }}</span></td>
                  <td>{{ equipment.equipmentName }}</td><td>{{ equipment.department }}</td><td>{{ equipment.unit }}</td><td>{{ equipment.station }}</td><td>{{ equipment.workOrder }}</td><td>{{ equipment.note }}</td>
                </tr>
              </tbody>
            </table>
          </div>
        </section>
      </div>
      <div v-if="personnelModalStatus" class="personnel-modal-backdrop" @click.self="personnelModalStatus = null"><section class="personnel-modal"><button class="modal-close" @click="personnelModalStatus = null">×</button><h3>{{ personnelStatusLabel }}人員名單</h3><p>最後更新：{{ personnelLastUpdated }}</p><button class="refresh-button" @click="refreshPersonnel">刷新即時資料</button><div class="personnel-list"><table><thead><tr><th>員工 ID</th><th>姓名</th><th>部門</th><th>單位</th><th>工作站</th><th>工單</th><th>總工時</th></tr></thead><tbody><tr v-for="person in selectedPersonnel" :key="person.id"><td>{{ person.id }}</td><td><button class="person-name" @click="selectedPerson = person">{{ person.name }}</button></td><td>{{ person.department }}</td><td>{{ person.unit }}</td><td>{{ person.station }}</td><td>{{ person.workOrder }}</td><td>{{ formatMinutes(person.totalMinutes) }}</td></tr></tbody></table></div></section></div>
      <div v-if="selectedPerson" class="personnel-modal-backdrop" @click.self="selectedPerson = null"><section class="personnel-modal footprint-modal"><button class="modal-close" @click="selectedPerson = null">×</button><h3>{{ selectedPerson.name }}－當日工作足跡</h3><div class="footprint-legend"><span>■ 工單生產</span><span>■ 換料／準備</span><span>■ 閒置／待命</span><span>■ 休息／下崗</span></div><div class="footprint-track"><button v-for="log in selectedWorkLogs" :key="`${log.start}-${log.type}`" class="footprint-item" :class="[footprintClass(log), { abnormal: log.abnormal }]" :style="{ width: `${logPercent(log)}%` }" :title="`${log.start}～${log.end}｜${log.type}｜${log.workOrder}｜${log.station}${log.note ? `｜${log.note}` : ''}`"><strong>{{ log.start }}～{{ log.end }}</strong><span>{{ log.type }}</span></button></div><div class="footprint-axis"><span v-for="hour in footprintHours" :key="hour">{{ hour }}:00</span></div></section></div>
      <div v-if="selectedEnvironmentMetric" class="personnel-modal-backdrop" @click.self="selectedEnvironmentMetric = null"><section class="personnel-modal environment-trend-modal" aria-live="polite"><button class="modal-close" @click="selectedEnvironmentMetric = null">×</button><h3>{{ environmentTrend.title }}－{{ selectedEnvironmentItem.label }}趨勢</h3><svg v-if="trendPoints.length" class="environment-trend-chart" viewBox="0 0 700 360" role="img" :aria-label="`${environmentTrend.title}${selectedEnvironmentItem.label}趨勢圖`"><line v-for="tick in trendTicks" :key="`grid-${tick}`" x1="58" x2="620" :y1="trendY(tick)" :y2="trendY(tick)" class="trend-grid" /><line x1="58" x2="620" y1="310" y2="310" class="trend-axis" /><line x1="58" x2="58" y1="20" y2="310" class="trend-axis" /><text v-for="tick in trendTicks" :key="`tick-${tick}`" x="50" :y="trendY(tick) + 4" text-anchor="end" class="trend-tick">{{ tick }}</text><line v-if="hasTrendTarget" x1="58" x2="620" :y1="trendY(trendTarget)" :y2="trendY(trendTarget)" class="trend-target-line" /><polyline :points="trendPolyline" class="trend-line" /><g class="trend-legend"><rect x="625" y="25" width="70" height="58" rx="6" class="trend-legend-box"/><line x1="633" y1="43" x2="650" y2="43" class="trend-legend-line actual" /><text x="655" y="47" class="trend-legend-text">實際值</text><line x1="633" y1="66" x2="650" y2="66" class="trend-legend-line target" /><text x="655" y="70" class="trend-legend-text">目標值</text></g><text v-if="hasTrendTarget" x="615" :y="trendY(trendTarget) - 7" text-anchor="end" class="trend-target-label">目標 {{ trendTarget }} {{ environmentTrend.unit }}</text><g v-for="(point, index) in trendPoints" :key="`${point.label}-${index}`"><circle :cx="trendX(index)" :cy="trendY(point.value)" r="4" class="trend-dot"><title>{{ `${point.label}：${point.value}${selectedEnvironmentItem.unit}` }}</title></circle><text v-if="trendLabelIndices.includes(index)" :x="trendX(index)" y="332" text-anchor="middle" class="trend-tick">{{ point.label }}</text></g><text x="366" y="356" text-anchor="middle" class="trend-axis-label">時間</text><text x="16" y="166" text-anchor="middle" class="trend-axis-label" transform="rotate(-90 16 166)">{{ selectedEnvironmentItem.label }}（{{ selectedEnvironmentItem.unit }}）</text></svg><p v-else class="detail-placeholder">目前沒有資料。</p></section></div>
      <div v-if="selectedProcessItem" class="personnel-modal-backdrop" @click.self="closeProcessDetail">
        <section class="personnel-modal process-detail-modal" aria-live="polite">
          <button class="modal-close" aria-label="關閉製程詳細資料" @click="closeProcessDetail">×</button>
          <h3>製程 KPI 摘要與動態流水帳【點擊目標：{{ selectedProcessItem.name }}】</h3>
          <div v-if="processDetail.available" class="process-kpis">
            <article class="process-kpi time"><strong>工時差異（實際 vs 計畫）</strong><b>{{ processDetail.kpis.actualMinutes }} 分／{{ processDetail.kpis.plannedMinutes }} 分</b><span :class="processDetail.kpis.differenceMinutes > 0 ? 'negative' : 'positive'">{{ signed(processDetail.kpis.differenceMinutes) }} 分鐘（{{ signed(processDetail.kpis.differenceRate) }}%）</span></article>
            <article class="process-kpi material"><strong>物料損耗／差異量</strong><b>{{ processDetail.kpis.materialVariance }} KG</b><span>超領率 {{ processDetail.kpis.overIssueRate }}%</span></article>
            <article class="process-kpi waiting"><strong>總等待與轉移時間</strong><b>{{ processDetail.kpis.waitingTransferMinutes }} 分鐘</b><span>包含投料與工序轉移等待</span></article>
          </div>
          <p class="over-issue-formula" aria-hidden="true"></p>
          <div v-if="processDetail.available" class="process-detail-table">
            <table><thead><tr><th>日期</th><th>工單代碼</th><th>產品名稱</th><th>人員</th><th>狀態／階段</th><th>投入時間</th><th>異常／等待說明</th><th>物料差異</th></tr></thead>
              <tbody><tr v-for="row in processDetail.details" :key="row.id"><td>{{ row.date }}</td><td>{{ row.workOrder }}</td><td>{{ row.product }}</td><td>{{ row.manpower }} 人</td><td>{{ row.status }}</td><td>{{ row.inputMinutes }} 分</td><td>{{ row.exception }}</td><td>{{ signed(row.materialVariance) }} KG</td></tr></tbody>
            </table>
          </div>
          <p v-else class="detail-placeholder">{{ processDetail.loading ? '資料載入中…' : '此製程項目在目前日期區間沒有可供計算的資料。' }}</p>
        </section>
      </div>
        <section class="performance-card">
          <div class="section-heading">
            <div>
              <h3>績效指標</h3>
              <p v-if="showPerformance">{{ performanceDateRangeLabel }}</p>
              <p v-else>請選擇起訖日期以顯示資料</p>
            </div>
            <strong>分數上限 100</strong>
          </div>

          <svg v-if="showPerformance" class="radar-chart" viewBox="0 0 330 330" role="img" aria-label="績效指標雷達圖">
            <polygon v-for="level in [20, 40, 60, 80, 100]" :key="level" :points="radarGrid(level)" class="radar-grid" />
            <line v-for="(_, index) in performanceItems" :key="`axis-${index}`" x1="165" y1="165" :x2="radarPoint(index, 100).x" :y2="radarPoint(index, 100).y" class="radar-axis" />
            <polygon :points="radarPolygon" class="radar-value" />
            <g
              v-for="(item, index) in performanceItems"
              :key="`point-${item.key}`"
              @mouseenter="hoveredPerformanceMetric = item.key"
              @mouseleave="hoveredPerformanceMetric = null"
            >
              <circle :cx="radarPoint(index, item.score).x" :cy="radarPoint(index, item.score).y" r="11" class="radar-hit-area" />
              <circle :cx="radarPoint(index, item.score).x" :cy="radarPoint(index, item.score).y" r="4" class="radar-point" />
            </g>
            <g
              v-for="(item, index) in performanceItems"
              :key="`label-${item.key}`"
              class="radar-label"
              :class="{ active: activePerformanceMetric === item.key }"
              role="button"
              tabindex="0"
              @click="selectPerformanceMetric(item.key)"
              @keydown.enter="selectPerformanceMetric(item.key)"
            >
              <rect
                v-if="activePerformanceMetric === item.key"
                :x="radarLabelPoint(index).x - 22"
                :y="radarLabelPoint(index).y - 17"
                width="44"
                height="23"
                rx="4"
                class="radar-label-bg"
              />
              <text :x="radarLabelPoint(index).x" :y="radarLabelPoint(index).y" text-anchor="middle">{{ item.label }}</text>
            </g>
            <g v-if="radarTooltip" class="radar-tooltip">
              <rect :x="radarTooltip.x" :y="radarTooltip.y" width="122" height="30" rx="4" />
              <text :x="radarTooltip.x + 10" :y="radarTooltip.y + 20">{{ radarTooltip.label }}分數：{{ radarTooltip.score }}</text>
            </g>
          </svg>
          <div v-else class="radar-empty" aria-label="尚未選擇日期區間"></div>
        </section>

      <section v-if="activePerformanceMetric === 'quality'" class="detail-card performance-detail-card">
        <h3>品質詳細資料</h3>
        <div v-if="activePerformanceMetric === 'quality' && qualityDetail.available" class="quality-dashboard">
          <div class="quality-kpi-grid">
            <article v-for="kpi in qualityDetail.kpis" :key="kpi.key" class="quality-kpi-card" :class="kpi.isAbnormal === true ? 'quality-standard-abnormal' : kpi.isAbnormal === false ? 'quality-standard-normal' : ''">
              <strong>{{ kpi.label }}</strong><b>{{ kpi.value }}{{ kpi.unit }}</b><span v-if="kpi.managementStandard">{{ kpi.status }}</span><small v-if="kpi.managementStandard">制度標準：{{ kpi.managementStandard.value }}{{ kpi.managementStandard.unit }}</small>
            </article>
          </div>
          <svg v-if="qualityDetail.abnormalReasons.length" class="quality-pareto-chart" viewBox="0 0 760 390" role="img" aria-label="品質異常原因柏拉圖">
            <line x1="58" x2="690" y1="330" y2="330" class="quality-axis" /><line x1="58" x2="58" y1="24" y2="330" class="quality-axis" /><line x1="690" x2="690" y1="24" y2="330" class="quality-axis" />
            <line v-for="tick in qualityCountTicks" :key="`q-grid-${tick}`" x1="58" x2="690" :y1="qualityCountY(tick)" :y2="qualityCountY(tick)" class="quality-grid" /><text v-for="tick in qualityCountTicks" :key="`q-left-${tick}`" x="50" :y="qualityCountY(tick) + 4" text-anchor="end" class="quality-tick">{{ tick }}</text><text v-for="tick in [0, 20, 40, 60, 80, 100]" :key="`q-right-${tick}`" x="698" :y="qualityPercentY(tick) + 4" class="quality-tick">{{ tick }}%</text>
            <g v-for="(item, index) in qualityDetail.abnormalReasons" :key="item.reason"><rect :x="qualityBarX(index)" :y="qualityCountY(item.count)" :width="qualityBarWidth" :height="330 - qualityCountY(item.count)" class="quality-bar" /><text :x="qualityBarCenter(index)" :y="qualityCountY(item.count) - 8" text-anchor="middle" class="quality-value">{{ item.count }}</text><text :x="qualityBarCenter(index)" y="350" text-anchor="middle" class="quality-label">{{ item.reason }}</text></g>
            <polyline :points="qualityParetoPolyline" class="quality-pareto-line" /><circle v-for="(item, index) in qualityDetail.abnormalReasons" :key="`q-dot-${item.reason}`" :cx="qualityBarCenter(index)" :cy="qualityPercentY(item.cumulativePercent)" r="4" class="quality-pareto-dot" />
            <text x="18" y="180" text-anchor="middle" transform="rotate(-90 18 180)" class="quality-axis-label">異常次數</text><text x="742" y="180" text-anchor="middle" transform="rotate(90 742 180)" class="quality-axis-label">累積百分比</text>
          </svg>
          <p class="quality-range">資料區間：{{ qualityDetail.startDate }} ～ {{ qualityDetail.endDate }}</p>
        </div>
        <p v-else-if="activePerformanceMetric === 'quality'" class="detail-placeholder">目前時間區間沒有品質資料。</p>
        <p v-else class="detail-placeholder">請點擊上方品質指標以查看品質詳細資料。</p>
      </section>
      <section v-if="activePerformanceMetric === 'efficiency'" class="detail-card performance-detail-card">
        <h3>效率詳細資料</h3>
        <div v-if="efficiencyDetail.available" class="efficiency-dashboard">
          <div class="efficiency-kpi-grid"><article v-for="kpi in efficiencyDetail.kpis" :key="kpi.key" class="efficiency-kpi-card" :class="kpi.isAbnormal === true ? 'standard-abnormal' : kpi.isAbnormal === false ? 'standard-normal' : ''"><strong>{{ kpi.label }}</strong><b>{{ formatEfficiencyNumber(kpi.value) }} {{ kpi.unit }}</b><span :class="kpi.isAbnormal === false || (kpi.isAbnormal === null && kpi.status === '達標') ? 'positive' : 'warning-text'">{{ kpi.status }}</span><small v-if="kpi.managementStandard">制度標準：{{ formatEfficiencyNumber(kpi.managementStandard.value) }} {{ kpi.managementStandard.unit }}</small><small v-else>參考目標：{{ formatEfficiencyNumber(kpi.target) }} {{ kpi.unit }}</small></article></div>
          <svg v-if="efficiencyDetail.trend.length" class="efficiency-chart" viewBox="0 0 900 390" role="img" aria-label="效率日期產量與工時趨勢圖"><line x1="58" x2="740" y1="330" y2="330" class="quality-axis"/><line x1="58" x2="58" y1="24" y2="330" class="quality-axis"/><line x1="740" x2="740" y1="24" y2="330" class="quality-axis"/><line v-for="tick in efficiencyOutputTicks" :key="`eo-${tick}`" x1="58" x2="740" :y1="efficiencyOutputY(tick)" :y2="efficiencyOutputY(tick)" class="quality-grid"/><text v-for="tick in efficiencyOutputTicks" :key="`el-${tick}`" x="50" :y="efficiencyOutputY(tick)+4" text-anchor="end" class="quality-tick">{{ tick }}</text><text v-for="tick in efficiencyHoursTicks" :key="`er-${tick}`" x="750" :y="efficiencyHoursY(tick)+4" class="quality-tick">{{ tick }}</text><g v-for="(item,index) in efficiencyDetail.trend" :key="item.date"><rect :x="efficiencyBarX(index)" :y="efficiencyOutputY(item.output)" :width="efficiencyBarWidth" :height="330-efficiencyOutputY(item.output)" class="efficiency-bar"/><text :x="efficiencyBarCenter(index)" :y="efficiencyOutputY(item.output)-7" text-anchor="middle" class="quality-value">{{ item.output }}</text><text :x="efficiencyBarCenter(index)" y="352" text-anchor="middle" class="quality-label">{{ efficiencyDateLabel(item.date) }}</text></g><polyline :points="efficiencyHoursPolyline" class="efficiency-line"/><circle v-for="(item,index) in efficiencyDetail.trend" :key="`eff-${item.date}`" :cx="efficiencyBarCenter(index)" :cy="efficiencyHoursY(item.laborHours)" r="5" class="quality-pareto-dot" tabindex="0"><title>{{ efficiencyPointTooltip(item) }}</title></circle><text x="18" y="180" text-anchor="middle" transform="rotate(-90 18 180)" class="quality-axis-label">總產量（包）</text><text x="810" y="180" text-anchor="middle" transform="rotate(90 810 180)" class="quality-axis-label">工時（小時）</text></svg>
        </div><p v-else class="detail-placeholder">目前時間區間沒有效率資料。</p>
      </section>
      <section v-if="activePerformanceMetric === 'delivery'" class="detail-card performance-detail-card">
        <h3>交期詳細資料</h3>
        <div v-if="deliveryDetail.available" class="delivery-dashboard">
          <div class="delivery-bullets">
            <article v-for="item in deliveryBulletItems" :key="item.key" class="delivery-bullet">
              <strong>{{ item.label }}</strong><b>{{ item.percent !== null ? `${item.percent}%` : `${item.value}${item.unit}` }}</b><small v-if="item.percent !== null">{{ item.value }}{{ item.unit }}</small>
            </article>
          </div>
          <div v-if="abnormalDeliveryChecks.length" class="equipment-standard-grid">
            <article v-for="check in abnormalDeliveryChecks" :key="`${check.rowLabel}-${check.key}`" class="standard-status-card abnormal">
              <span class="standard-status-icon">!</span><div><strong>{{ check.rowLabel }}｜{{ check.label }}</strong><span>目前 {{ check.actual }}{{ check.unit }}；制度標準 {{ check.standard }}{{ check.standardUnit }}</span></div>
            </article>
          </div>
<div class="delivery-table-wrap"><table class="delivery-table"><thead><tr><th>工作站／工單</th><th>計畫數</th><th>已完成</th><th>良品數</th><th>待生產</th><th>生產進度 %</th><th>達成率 %</th><th>計畫時程狀態</th></tr></thead><tbody><tr v-for="row in deliveryDetail.rows" :key="row.label"><td>{{ row.label }}</td><td>{{ row.planned }}</td><td>{{ row.completed }}</td><td>{{ row.good }}</td><td>{{ row.waiting }}</td><td>{{ row.productionProgress }}%</td><td>{{ row.attainment }}%</td><td><span :class="row.forecastStatus === '準時' ? 'positive' : row.forecastStatus.includes('提早') ? 'positive' : 'warning-text'">● {{ row.forecastStatus }}</span></td></tr></tbody></table></div>
        </div><p v-else class="detail-placeholder">目前時間區間沒有交期資料。</p>
      </section>
      <section v-if="activePerformanceMetric === 'lean'" class="detail-card performance-detail-card">
        <h3>精實詳細資料</h3>
<div v-if="leanDetail.available" class="lean-dashboard"><div class="lean-card-grid"><button v-for="card in leanDetail.cards" :key="card.key" class="lean-card" @click="openLeanModal(card.key)"><strong>{{ card.label }}（{{ card.direction === 'low' ? '越低越好' : '越高越好' }}）</strong><span>當前值：<b :class="leanStatusClass(card.status)">{{ card.current }}%</b></span><span>制度標準：<b class="lean-target-value">{{ card.target }}%</b></span><em :class="leanStatusClass(card.status)">{{ card.status }}</em></button></div></div><p v-else class="detail-placeholder">目前時間區間沒有精實資料。</p>
      </section>
      <section v-if="activePerformanceMetric === 'cost'" class="detail-card performance-detail-card"><h3>成本詳細資料（{{ costDetail.scale }}）</h3><div v-if="costDetail.available" class="cost-chart-wrap"><svg class="cost-chart" :viewBox="`0 0 ${Math.max(760, costDetail.rows.length * 90)} 420`"><g class="cost-legend"><rect x="72" y="18" width="14" height="14" class="cost-material"/><text x="92" y="30">直接材料</text><rect x="180" y="18" width="14" height="14" class="cost-labor"/><text x="200" y="30">直接人工</text><rect x="288" y="18" width="14" height="14" class="cost-overhead"/><text x="308" y="30">製造費用</text><rect x="396" y="18" width="14" height="14" class="cost-quality"/><text x="416" y="30">品質／重工損失</text></g><g v-for="tick in costTicks" :key="tick"><line x1="55" x2="720" :y1="costY(tick)" :y2="costY(tick)" class="cost-grid"/><text x="48" :y="costY(tick) + 4" text-anchor="end" class="cost-tick">{{ tick }}</text></g><line x1="55" x2="720" y1="360" y2="360" class="lean-axis"/><g v-for="(row,index) in costDetail.rows" :key="row.label" class="cost-column" @click="openCostModal(row)"><rect v-for="(item,part) in costDetail.categories" :key="item.key" :x="80 + index * 85" :y="costY(row,item.key,part)" width="52" :height="costH(row,item.key,part)" :class="`cost-${part}`"/><text :x="106 + index * 85" :y="costY(row,'total',0)-8" text-anchor="middle">{{ row.total }}</text><text :x="106 + index * 85" y="382" text-anchor="middle" class="cost-label">{{ row.label }}</text></g><text x="18" y="220" transform="rotate(-90 18 220)" class="cost-axis-label">成本金額（{{ costDetail.scale }}）</text></svg></div><p v-else class="detail-placeholder">目前時間區間沒有成本資料。</p></section>
    </div>
    <div v-if="leanModalKey" class="personnel-modal-backdrop" @click.self="leanModalKey = null"><section class="personnel-modal lean-modal"><button class="modal-close" @click="leanModalKey = null">×</button><div class="lean-tabs"><button v-for="tab in leanTabs" :key="tab.key" :class="{ active: leanModalTab === tab.key }" @click="leanModalTab = tab.key">{{ tab.label }}</button></div><div class="lean-modal-content"><h3>{{ leanModalTitle }}</h3><svg v-if="leanModalTab === 'trend'" class="lean-modal-chart" viewBox="0 0 700 350"><g v-for="tick in leanTrendTicks" :key="tick"><line x1="50" x2="650" :y1="leanModalY(tick)" :y2="leanModalY(tick)" class="lean-grid"/><text x="43" :y="leanModalY(tick) + 4" text-anchor="end" class="lean-tick">{{ tick }}%</text></g><line x1="50" x2="650" :y1="leanModalY(leanModalTarget)" :y2="leanModalY(leanModalTarget)" class="lean-target-line"/><text x="655" :y="leanModalY(leanModalTarget) + 4" class="lean-target-label">目標 {{ leanModalTarget }}%</text><line x1="50" x2="50" y1="25" y2="290" class="lean-axis"/><line x1="50" x2="650" y1="290" y2="290" class="lean-axis"/><polyline :points="leanModalPolyline"/><circle v-for="(point,index) in leanModalPoints" :key="index" :cx="leanModalX(index)" :cy="leanModalY(point.value)" r="4"><title>{{ point.date }}：{{ point.value }}%</title></circle><text v-for="(point,index) in leanModalPoints" :key="`date-${index}`" :x="leanModalX(index)" y="312" text-anchor="middle" class="lean-date-label">{{ point.date }}</text><text x="18" y="160" transform="rotate(-90 18 160)" class="lean-axis-label">比率（%）</text></svg><div v-else-if="leanModalTab === 'reasons'" class="lean-reason-list"><div v-for="item in leanDetail.reasons" :key="item.label"><span>{{ item.label }}</span><b :style="{ width: `${item.value / leanReasonMax * 100}%` }">{{ item.value }}</b></div></div><div v-else class="lean-reason-list"><div v-for="row in leanRankRows" :key="row.label"><span>{{ row.label }}</span><b :style="{ width: `${row[leanModalKey] / leanRankMax * 100}%` }">{{ row[leanModalKey] }}%</b></div></div></div></section></div>
    <div v-if="costModal" class="personnel-modal-backdrop" @click.self="costModal = null"><section class="personnel-modal lean-modal"><button class="modal-close" @click="costModal = null">×</button><div class="lean-modal-content"><h3>成本明細</h3><p class="cost-total">篩選範圍總成本：{{ costDetail.total }} {{ costDetail.scale }}</p><div class="delivery-table-wrap"><table class="delivery-table"><thead><tr><th>部門</th><th>單位</th><th>工作站</th><th>工單</th><th>直接材料</th><th>直接人工</th><th>製造費用</th><th>品質／重工損失</th><th>總成本</th></tr></thead><tbody><tr v-for="row in costDetail.rows" :key="row.label"><td>{{ row.department }}</td><td>{{ row.unit }}</td><td>{{ row.station }}</td><td>{{ row.workOrder }}</td><td>{{ row.material }}</td><td>{{ row.labor }}</td><td>{{ row.overhead }}</td><td>{{ row.quality }}</td><td><strong>{{ row.total }}</strong></td></tr></tbody></table></div></div></section></div>

  </section>
</template>

<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue';

const monitoringRecords = ref([]);
const resourceItems = ref([]);
const performanceItems = ref([]);
const qualityDetail = ref({ available: false, kpis: [], abnormalReasons: [], startDate: '', endDate: '' });
const efficiencyDetail = ref({ available: false, kpis: [], trend: [] });
const deliveryDetail = ref({ available: false, totals: {}, rows: [] });
const leanDetail = ref({ available: false, cards: [], rows: [], trend: {}, reasons: [] });
const costDetail = ref({ available: false, rows: [], detailRows: [], categories: [], scale: '元', detail: [], total: 0 }); const costModal = ref(null);
const leanModalKey = ref(null); const leanModalTab = ref('trend');
const leanTabs = [{ key: 'trend', label: '歷史趨勢折線圖' }, { key: 'reasons', label: '異常原因分類' }, { key: 'rank', label: '影響排行榜' }];
const personnelDetail = ref({ available: false, counts: {} });
const equipmentDetail = ref({ available: false, counts: {} });
const abnormalEquipmentChecks = computed(() => (equipmentDetail.value.standardChecks || []).filter((check) => check.isAbnormal === true));
const materialDetail = ref({ available: false, points: [] });
const abnormalMaterialChecks = computed(() => (materialDetail.value.standardChecks || []).filter((check) => check.isAbnormal === true));
const environmentDetail = ref({ available: false, items: [] });
const abnormalEnvironmentChecks = computed(() => (environmentDetail.value.items || []).filter((item) => item.isAbnormal === true));
const environmentTrend = ref({ available: false, points: [], title: '' });
const processTimeline = ref({ available: false, items: [], title: '' });
const abnormalProcessChecks = computed(() => (processTimeline.value.items || []).flatMap((item) => [
  item.waitingCheck,
  item.downtimeCheck,
].filter((check) => check?.isAbnormal).map((check) => ({ ...check, itemName: item.name }))));
const selectedProcessItem = ref(null);
const processDetail = ref({ available: false, loading: false, kpis: {}, details: [] });
const processPage = ref(1);
const todayDate = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Taipei' });
const materialDate = ref(todayDate);
const personnelDate = ref('');
const equipmentDate = ref('');
const selectedEnvironmentMetric = ref(null);
const personnelModalStatus = ref(null);
const equipmentModalStatus = ref(null);
const selectedPerson = ref(null);
const personnelLastUpdated = ref('—');
const filters = reactive({ department: '', unit: '', station: '', workOrderType: '', product: '', workOrder: '', startDate: '', endDate: '' });
const activeResourceMetric = ref('personnel');
const activePerformanceMetric = ref('quality');
const hoveredPerformanceMetric = ref(null);
const emptyMetric = { label: '—', score: 0 };

const unique = (values) => [...new Set(values)];
const workOrderTypeLabels = { '1B': '1B 秤料類型', '1M': '1M 攪拌類型', '1SF': '1SF 半成品製作', '1PS': '1PS 入庫半成品', '1SB': '1SB 包裝作業', '1PB': '1PB 包裝作業(?)', '1P': '1P 配派作業', '1GP': '1GP 組裝作業', '1ST': '1ST 攪拌作業(點心)' };
const workOrderTypeOrder = ['1B', '1M', '1SF', '1PS', '1SB', '1PB', '1P', '1GP', '1ST'];
const orderType = (record) => (record.workOrderType && record.workOrderType !== 'OTHER') ? record.workOrderType : Object.keys(workOrderTypeLabels).find((type) => record.workOrder?.startsWith(type));
const departments = computed(() => unique(monitoringRecords.value.map((record) => record.department)));
const units = computed(() => unique(monitoringRecords.value.filter((record) => record.department === filters.department).map((record) => record.unit)));
const stations = computed(() => unique(monitoringRecords.value.filter((record) => record.department === filters.department && record.unit === filters.unit).map((record) => record.station)));
const workOrderTypes = computed(() => unique(monitoringRecords.value.filter((record) => record.department === filters.department && record.unit === filters.unit && record.station === filters.station).map(orderType).filter(Boolean)).sort((a, b) => workOrderTypeOrder.indexOf(a) - workOrderTypeOrder.indexOf(b)));
const products = computed(() => unique(monitoringRecords.value.filter((record) => record.department === filters.department && record.unit === filters.unit && record.station === filters.station && (!filters.workOrderType || orderType(record) === filters.workOrderType)).map((record) => record.product)));
const workOrders = computed(() => unique(monitoringRecords.value.filter((record) => record.department === filters.department && record.unit === filters.unit && record.station === filters.station && (!filters.workOrderType || orderType(record) === filters.workOrderType) && (!filters.product || record.product === filters.product)).map((record) => record.workOrder)));
const resourceRecords = computed(() => monitoringRecords.value.filter((record) => {
  if (!filters.department) return false;
  if (filters.department && record.department !== filters.department) return false;
  if (filters.unit && record.unit !== filters.unit) return false;
  if (filters.station && record.station !== filters.station) return false;
  if (filters.workOrderType && orderType(record) !== filters.workOrderType) return false;
  if (filters.product && record.product !== filters.product) return false;
  if (filters.workOrder && record.workOrder !== filters.workOrder) return false;
  return true;
}));
const selectedRecord = computed(() => [...resourceRecords.value].sort((a, b) => String(b.date).localeCompare(String(a.date)))[0] || { workOrder: '—', product: '尚無資料', unit: '—', station: '—' });
const showPerformance = computed(() => Boolean(filters.startDate && filters.endDate && performanceItems.value.length));
const performanceDateRangeLabel = computed(() => {
  const dateRange = `${filters.startDate} ～ ${filters.endDate}`;
  return filters.timePeriod ? `${dateRange}（${filters.timePeriod}）` : dateRange;
});
const activePerformanceItem = computed(() => performanceItems.value.find((item) => item.key === activePerformanceMetric.value) || performanceItems.value[0] || emptyMetric);
const deliveryBulletItems = computed(() => { const t = deliveryDetail.value.totals || {}; return [{ key: 'planned', label: '總計畫數', value: t.planned || 0, unit: ' 件', percent: null }, { key: 'completed', label: '生產進度', value: t.completed || 0, unit: ' 件', percent: Number(t.productionProgress || 0).toFixed(1) }, { key: 'good', label: '達成率（良品）', value: t.good || 0, unit: ' 件', percent: Number(t.attainment || 0).toFixed(1) }]; });
const abnormalDeliveryChecks = computed(() => (deliveryDetail.value.rows || []).flatMap((row) => [
  { key: 'production-progress', label: '生產進度不足', actual: row.productionProgress, unit: '%', check: row.productionProgressCheck },
  { key: 'attainment', label: '良品達成率不足', actual: row.attainment, unit: '%', check: row.attainmentCheck },
  { key: 'delay', label: '工單逾期或延遲', actual: row.delayCheck?.delayHours, unit: '小時', check: row.delayCheck },
].filter((item) => item.check?.isAbnormal).map((item) => ({
  rowLabel: row.label, ...item, standard: item.check.standard, standardUnit: item.check.unit,
}))));
const leanModalTitle = computed(() => leanDetail.value.cards.find((card) => card.key === leanModalKey.value)?.label || '精實分析');
const leanModalTarget = computed(() => leanDetail.value.cards.find((card) => card.key === leanModalKey.value)?.target || 0);
const leanTrendMax = computed(() => Math.max(10, ...leanModalPoints.value.map((point) => Number(point.value || 0)), Number(leanModalTarget.value || 0)));
const leanTrendStep = computed(() => Math.max(1, Math.ceil(leanTrendMax.value / 5 / 5) * 5));
const leanTrendTicks = computed(() => Array.from({ length: 6 }, (_, index) => Math.min(100, leanTrendStep.value * index)));
const leanModalPoints = computed(() => leanDetail.value.trend[leanModalKey.value] || []);
const leanModalY = (value) => 290 - Number(value || 0) / Math.max(1, leanTrendStep.value * 5) * 250; const leanModalX = (index) => leanModalPoints.value.length < 2 ? 350 : 50 + index / (leanModalPoints.value.length - 1) * 600; const leanModalPolyline = computed(() => leanModalPoints.value.map((p, i) => `${leanModalX(i)},${leanModalY(p.value)}`).join(' '));
const leanReasonMax = computed(() => Math.max(1, ...leanDetail.value.reasons.map((item) => item.value))); const leanRankRows = computed(() => [...leanDetail.value.rows].sort((a, b) => Number(b[leanModalKey.value] || 0) - Number(a[leanModalKey.value] || 0))); const leanRankMax = computed(() => Math.max(1, ...leanRankRows.value.map((row) => Number(row[leanModalKey.value] || 0))));
const openLeanModal = (key) => { leanModalKey.value = key; leanModalTab.value = 'trend'; };
watch(costModal, (value) => { costDetail.value.rows = value ? (costDetail.value.detailRows || costDetail.value.rows) : (costDetail.value.chartRows || costDetail.value.rows); });
const costFormula = (key) => ({ material: 'Σ（原料實際用量 × 原料單價）', labor: 'Σ（直接作業工時 × 作業員時薪）', overhead: '廠房電費＋設備折舊＋間接人員薪資＋製造耗材', quality: '不良品成本＋報廢品成本＋重工成本＋計畫外額外領料成本' }[key] || '—');
const costAxisMax = computed(() => Math.max(1, Math.ceil(Math.max(...costDetail.value.rows.map((r) => Number(r.total || 0)), 0) / 5) * 5)); const costTicks = computed(() => Array.from({ length: 6 }, (_, index) => costAxisMax.value * index / 5)); const costY = (rowOrValue, key, index) => { const value = typeof rowOrValue === 'number' ? rowOrValue : (key === 'total' ? rowOrValue.total : Number(rowOrValue[key] || 0)); const keys = ['material', 'labor', 'overhead', 'quality']; const prior = typeof rowOrValue === 'number' || key === 'total' ? 0 : keys.slice(0, index).reduce((sum, item) => sum + Number(rowOrValue[item] || 0), 0); return 360 - (prior + value) / costAxisMax.value * 280; }; const costH = (row, key) => Number(row[key] || 0) / costAxisMax.value * 280; const openCostModal = (row) => { costModal.value = row; };
const leanStatusClass = (status) => status === '達標' || status === '正常' ? 'lean-safe' : status === '警告' || status === '待設定標準' ? 'lean-warning' : 'lean-over';
const qualityCountMax = computed(() => Math.max(1, ...qualityDetail.value.abnormalReasons.map((item) => Number(item.count || 0))));
const qualityCountTicks = computed(() => Array.from({ length: 6 }, (_, index) => Math.round(qualityCountMax.value * index / 5)));
const qualityBarWidth = 86;
const qualityBarCenter = (index) => 105 + index * 120;
const qualityBarX = (index) => qualityBarCenter(index) - qualityBarWidth / 2;
const qualityCountY = (value) => 330 - Number(value || 0) / qualityCountMax.value * 290;
const qualityPercentY = (value) => 330 - Number(value || 0) / 100 * 290;
const qualityParetoPolyline = computed(() => qualityDetail.value.abnormalReasons.map((item, index) => `${qualityBarCenter(index)},${qualityPercentY(item.cumulativePercent)}`).join(' '));
const efficiencyOutputMax = computed(() => Math.max(1, ...efficiencyDetail.value.trend.map((item) => Number(item.output || 0))));
const efficiencyHoursMax = computed(() => Math.max(1, ...efficiencyDetail.value.trend.map((item) => Number(item.laborHours || 0))));
const niceEfficiencyStep = (maxValue, intervalCount = 5) => {
  const rawStep = Math.max(1, Number(maxValue || 0)) / intervalCount;
  const magnitude = 10 ** Math.floor(Math.log10(rawStep));
  const normalized = rawStep / magnitude;
  const factor = normalized <= 1 ? 1 : normalized <= 2 ? 2 : normalized <= 2.5 ? 2.5 : normalized <= 5 ? 5 : 10;
  return Math.max(1, Math.ceil(factor * magnitude));
};
const efficiencyOutputStep = computed(() => niceEfficiencyStep(efficiencyOutputMax.value));
const efficiencyHoursStep = computed(() => niceEfficiencyStep(efficiencyHoursMax.value));
const efficiencyOutputAxisMax = computed(() => efficiencyOutputStep.value * 5);
const efficiencyHoursAxisMax = computed(() => efficiencyHoursStep.value * 5);
const efficiencyOutputTicks = computed(() => Array.from({ length: 6 }, (_, index) => Math.round(efficiencyOutputStep.value * index)));
const efficiencyHoursTicks = computed(() => Array.from({ length: 6 }, (_, index) => Math.round(efficiencyHoursStep.value * index)));
const efficiencyBarCenter = (index) => 100 + index * (580 / Math.max(1, efficiencyDetail.value.trend.length - 1));
const efficiencyBarWidth = computed(() => Math.min(36, 560 / Math.max(14, efficiencyDetail.value.trend.length)));
const efficiencyBarX = (index) => efficiencyBarCenter(index) - efficiencyBarWidth.value / 2;
const efficiencyOutputY = (value) => 330 - Number(value || 0) / efficiencyOutputAxisMax.value * 290;
const efficiencyHoursY = (value) => 330 - Number(value || 0) / efficiencyHoursAxisMax.value * 290;
const efficiencyHoursPolyline = computed(() => efficiencyDetail.value.trend.map((item, index) => `${efficiencyBarCenter(index)},${efficiencyHoursY(item.laborHours)}`).join(' '));
const formatEfficiencyNumber = (value) => Number(value || 0).toFixed(2);
const efficiencyDateLabel = (value) => { const [year, month, day] = value.split('-'); return efficiencyDetail.value.trend.length > 10 ? `${year}/${month}` : `${month}/${day}`; };
const efficiencyPointTooltip = (item) => { const [, month, day] = String(item.date || '').split('-'); return `${Number(month) || month}月${Number(day) || day}日 工時：${formatEfficiencyNumber(item.laborHours)} 小時`; };
const formatMaterialDate = (value) => { const [year, month, day] = value.slice(0, 10).split('-').map(Number); return `${year}/${month}/${day}`; };
const resourceDateSelectionLabel = (value) => value ? `已選取日期：${formatMaterialDate(value)}` : '當前未選取日期';
const personnelSourceNote = computed(() => personnelDate.value ? `目前顯示人員資料：${formatMaterialDate(personnelDetail.value.date || personnelDate.value)}` : `${personnelDetail.value.isFallback ? '今日尚未匯入，顯示最新可用資料：' : '目前顯示人員資料：'}${formatMaterialDate(personnelDetail.value.date || '')}`);
const equipmentSourceNote = computed(() => equipmentDate.value ? `目前顯示設備資料：${formatMaterialDate(equipmentDetail.value.date || equipmentDate.value)}` : `${equipmentDetail.value.isFallback ? '今日尚未匯入，顯示最新可用資料：' : '目前顯示設備資料：'}${formatMaterialDate(equipmentDetail.value.date || '')}`);
const materialDateRangeLabel = computed(() => {
  if (!hasSelectedDateRange.value) {
    if (materialDetail.value.date) return formatMaterialDate(materialDetail.value.date);
    return materialDate.value ? formatMaterialDate(materialDate.value) : '今日';
  }
  const start = formatMaterialDate(filters.startDate);
  const [, endMonth, endDay] = filters.endDate.slice(0, 10).split('-').map(Number);
  const [startYear, startMonth] = filters.startDate.slice(0, 10).split('-').map(Number);
  const [endYear] = filters.endDate.slice(0, 10).split('-').map(Number);
  if (filters.startDate === filters.endDate) return start;
  return endYear === startYear && endMonth === startMonth ? `${start}-${endMonth}/${endDay}` : `${start}-${formatMaterialDate(filters.endDate)}`;
});
const hasSelectedDateRange = computed(() => Boolean(filters.startDate && filters.endDate));
const resourceDateRangeLabel = computed(() => {
  if (!hasSelectedDateRange.value) return '';
  const start = formatMaterialDate(filters.startDate);
  if (filters.startDate === filters.endDate) return start;
  const [, endMonth, endDay] = filters.endDate.slice(0, 10).split('-').map(Number);
  const [startYear, startMonth] = filters.startDate.slice(0, 10).split('-').map(Number);
  const [endYear] = filters.endDate.slice(0, 10).split('-').map(Number);
  return endYear === startYear && endMonth === startMonth ? `${start}-${endMonth}/${endDay}` : `${start}-${formatMaterialDate(filters.endDate)}`;
});
const resourceDateNote = (label, detail) => {
  if (hasSelectedDateRange.value) return `目前顯示${label}資料：${resourceDateRangeLabel.value}`;
  const sourceDate = detail?.date || detail?.updatedAt || detail?.start_time;
  if (detail?.isFallback) return `今日尚未匯入資料，顯示最新一筆可用資料：${formatMaterialDate(sourceDate)}`;
  return `目前顯示${label}資料：${formatMaterialDate(sourceDate || '')}`;
};
const resourceDetailTitle = computed(() => activeResourceMetric.value === 'material' ? `原料詳細資料（${materialDateRangeLabel.value}）` : activeResourceMetric.value === 'equipment' ? '設備詳細資料' : activeResourceMetric.value === 'environment' ? '環境詳細資料' : activeResourceMetric.value === 'process' ? '製程詳細資料' : '人員詳細資料');
const materialPoints = computed(() => materialDetail.value.points || []);
const scatterXMax = computed(() => Math.max(30, Math.ceil(Math.max(...materialPoints.value.map((point) => point.remainingShelfLifeDays), 0) / 30) * 30));
const scatterYMax = computed(() => Math.max(3, Math.max(...materialPoints.value.map((point) => point.inspectionAbnormalCount), 0)));
const scatterXTicks = computed(() => Array.from({ length: 6 }, (_, index) => Math.round(scatterXMax.value * index / 5)));
const scatterYTicks = computed(() => Array.from({ length: scatterYMax.value + 1 }, (_, index) => index));
const scatterX = (value) => 66 + value / scatterXMax.value * 584;
const scatterY = (value) => 330 - value / scatterYMax.value * 310;
const showMaterialLabels = computed(() => materialPoints.value.length <= 12);
const materialPointTooltip = (point) => `原料名稱：${point.materialName}\n部門／單位：${point.department}／${point.unit}\n工作站：${point.station}\n工單：${point.workOrder}\n日期：${point.date}\n剩餘保存期限：${point.remainingShelfLifeDays} 天\n品管檢驗異常：${point.inspectionAbnormalCount} 次`;
const selectedEnvironmentItem = computed(() => environmentDetail.value.items?.find((item) => item.key === selectedEnvironmentMetric.value) || { label: '環境指標', unit: '' });
const trendPoints = computed(() => (environmentTrend.value.points || []).map((point) => ({ label: point.label, value: point.value ?? point[selectedEnvironmentMetric.value] })).filter((point) => Number.isFinite(point.value)));
const trendLabelIndices = computed(() => {
  const lastIndex = trendPoints.value.length - 1;
  if (lastIndex <= 6) return Array.from({ length: lastIndex + 1 }, (_, index) => index);
  return [0, Math.round(lastIndex / 2), lastIndex];
});
const trendTarget = computed(() => Number(environmentTrend.value.target));
const hasTrendTarget = computed(() => Number.isFinite(trendTarget.value));
const trendValues = computed(() => [
  ...trendPoints.value.map((point) => point.value),
  ...(hasTrendTarget.value ? [trendTarget.value] : []),
]);
const trendYMin = computed(() => Math.floor((Math.min(...trendValues.value) - 2) / 5) * 5);
const trendYMax = computed(() => Math.ceil((Math.max(...trendValues.value) + 2) / 5) * 5);
const trendTicks = computed(() => Array.from({ length: 5 }, (_, index) => Math.round(trendYMin.value + (trendYMax.value - trendYMin.value) * index / 4)));
const trendX = (index) => trendPoints.value.length < 2 ? 339 : 58 + index / (trendPoints.value.length - 1) * 562;
const trendY = (value) => 310 - (value - trendYMin.value) / Math.max(1, trendYMax.value - trendYMin.value) * 290;
const trendPolyline = computed(() => trendPoints.value.map((point, index) => `${trendX(index)},${trendY(point.value)}`).join(' '));
const processAllItems = computed(() => processTimeline.value.items || []);
const processItemsPerPage = 6;
const processPageCount = computed(() => Math.max(1, Math.ceil(processAllItems.value.length / processItemsPerPage)));
const processTimelineItems = computed(() => processAllItems.value.slice((processPage.value - 1) * processItemsPerPage, processPage.value * processItemsPerPage));
const processPageStart = computed(() => processTimelineItems.value.length ? (processPage.value - 1) * processItemsPerPage + 1 : 0);
const processPageEnd = computed(() => (processPage.value - 1) * processItemsPerPage + processTimelineItems.value.length);
const processMaxMinutes = computed(() => Math.max(1, ...processTimelineItems.value.map(item => Number(item.total_minutes || 0))));
const processChartHeight = computed(() => 460);
const processChartBottom = 390;
const processChartTop = 30;
const processPlotHeight = processChartBottom - processChartTop;
const processBarSlotWidth = computed(() => 780 / Math.max(1, processTimelineItems.value.length));
const processBarWidth = computed(() => Math.max(12, Math.min(100, processBarSlotWidth.value * 0.68)));
const processDurationTicks = computed(() => [0, 0.25, 0.5, 0.75, 1].map((ratio) => processMaxMinutes.value * ratio));
const processDurationY = (minutes) => processChartBottom - (Number(minutes || 0) / processMaxMinutes.value) * processPlotHeight;
const processBarCenter = (index) => 70 + processBarSlotWidth.value * (index + 0.5);
const processBarX = (index) => processBarCenter(index) - processBarWidth.value / 2;
const processStackY = (item, status) => {
  if (status === 'processing') return processDurationY(item.processing_minutes);
  if (status === 'waiting') return processDurationY(Number(item.processing_minutes || 0) + Number(item.waiting_minutes || 0));
  return processDurationY(item.total_minutes);
};
const processStackHeight = (minutes) => Math.max(0, Number(minutes || 0) / processMaxMinutes.value * processPlotHeight);
const formatProcessDuration = (minutes) => Number(minutes || 0) < 60 ? `${Number(minutes || 0).toFixed(1)} 分鐘` : `${(Number(minutes || 0) / 60).toFixed(2)} 小時`;
const processTimelineRange = computed(() => { const total = processAllItems.value.reduce((sum, item) => sum + Number(item.total_minutes || 0), 0); return total > 0 ? `總時間 ${formatProcessDuration(total)}` : ''; });
const fetchSummary = async () => {
  const params = new URLSearchParams();

  // 一般篩選條件
  if (filters.department) params.set('department', filters.department);
  if (filters.unit) params.set('unit', filters.unit);
  if (filters.station) params.set('station', filters.station);
  if (filters.workOrderType) params.set('workOrderType', filters.workOrderType);
  if (filters.product) params.set('product', filters.product);
  if (filters.workOrder) params.set('workOrder', filters.workOrder);

  // 開始日期、結束日期必須成對送出
  if (filters.startDate && filters.endDate) {
    params.set('startDate', filters.startDate);
    params.set('endDate', filters.endDate);
  }

  const response = await fetch(
    `/api/monitoring/summary?${params.toString()}`
  );

  if (!response.ok) throw new Error('無法取得監控分數');

  const payload = await response.json();

  resourceItems.value = payload.resource.items;
  performanceItems.value = payload.performance.items;
};
const fetchQualityDetail = async () => {
  if (!filters.startDate || !filters.endDate) {
    qualityDetail.value = { available: false, kpis: [], abnormalReasons: [], startDate: '', endDate: '' };
    return;
  }
  const params = resourceParams(true);
  const response = await fetch(`/api/monitoring/performance/quality-detail?${params.toString()}`);
  if (!response.ok) throw new Error('無法取得品質詳細資料');
  qualityDetail.value = await response.json();
};
const fetchEfficiencyDetail = async () => {
  if (!filters.startDate || !filters.endDate) { efficiencyDetail.value = { available: false, kpis: [], trend: [] }; return; }
  const response = await fetch(`/api/monitoring/performance/efficiency-detail?${resourceParams(true).toString()}`);
  if (!response.ok) throw new Error('無法取得效率詳細資料');
  efficiencyDetail.value = await response.json();
};
const fetchDeliveryDetail = async () => {
  if (!filters.startDate || !filters.endDate) { deliveryDetail.value = { available: false, totals: {}, rows: [] }; return; }
  const response = await fetch(`/api/monitoring/performance/delivery-detail?${resourceParams(true).toString()}`);
  if (!response.ok) throw new Error('無法取得交期詳細資料');
  deliveryDetail.value = await response.json();
};
const fetchLeanDetail = async () => { if (!filters.startDate || !filters.endDate) { leanDetail.value = { available: false, cards: [], rows: [], trend: {}, reasons: [] }; return; } const response = await fetch(`/api/monitoring/performance/lean-detail?${resourceParams(true).toString()}`); if (!response.ok) throw new Error('無法取得精實詳細資料'); leanDetail.value = await response.json(); };
const fetchCostDetail = async () => { if (!filters.startDate || !filters.endDate) { costDetail.value.available = false; return; } const response = await fetch(`/api/monitoring/performance/cost-detail?${resourceParams(true).toString()}`); if (!response.ok) throw new Error('無法取得成本詳細資料'); const payload = await response.json(); payload.chartRows = payload.rows; costDetail.value = payload; };
const selectPerformanceMetric = async (key) => {
  activePerformanceMetric.value = key;
  if (key === 'quality') {
    try { await fetchQualityDetail(); } catch (error) { console.error(error); }
  } else if (key === 'efficiency') {
    try { await fetchEfficiencyDetail(); } catch (error) { console.error(error); }
  } else if (key === 'delivery') {
    try { await fetchDeliveryDetail(); } catch (error) { console.error(error); }
  } else if (key === 'lean') {
    try { await fetchLeanDetail(); } catch (error) { console.error(error); }
  } else if (key === 'cost') {
    try { await fetchCostDetail(); } catch (error) { console.error(error); }
  }
};

const resourceParams = (includeDateRange = false) => {
  const params = new URLSearchParams();
  if (filters.department) params.set('department', filters.department);
  if (filters.unit) params.set('unit', filters.unit);
  if (filters.station) params.set('station', filters.station);
  if (filters.workOrderType) params.set('workOrderType', filters.workOrderType);
  if (filters.product) params.set('product', filters.product);
  if (filters.workOrder) params.set('workOrder', filters.workOrder);
  if (includeDateRange && filters.startDate && filters.endDate) {
    params.set('startDate', filters.startDate);
    params.set('endDate', filters.endDate);
  }
  return params;
};

const fetchResourceDetail = async (key = activeResourceMetric.value) => {
  const params = resourceParams(['material', 'process', 'environment'].includes(key));
  if (key === 'material' && !hasSelectedDateRange.value) params.set('materialDate', materialDate.value);
  if (key === 'personnel' && personnelDate.value) params.set('personnelDate', personnelDate.value);
  if (key === 'equipment' && equipmentDate.value) params.set('equipmentDate', equipmentDate.value);
  const response = await fetch(
    `/api/monitoring/resources/${key}/detail?${params.toString()}`
  );
  if (!response.ok) throw new Error(`無法取得${key}詳細資料`);

  const payload = await response.json();
  if (key === 'personnel') {
    personnelDetail.value = payload;
    personnelLastUpdated.value = payload.updatedAt?.slice(11, 19) || new Date().toLocaleTimeString('zh-TW', { hour12: false });
  } else if (key === 'equipment') {
    equipmentDetail.value = payload;
  } else if (key === 'material') {
    materialDetail.value = payload;
  } else if (key === 'environment') {
    environmentDetail.value = payload;
  } else if (key === 'process') {
    processTimeline.value = payload;
    processPage.value = 1;
  }
};

const fetchEnvironmentTrend = async () => {
  if (!selectedEnvironmentMetric.value) return;

  const params = new URLSearchParams({
    type: selectedEnvironmentMetric.value
  });

  if (filters.department) params.set('department', filters.department);
  if (filters.unit) params.set('unit', filters.unit);
  if (filters.station) params.set('station', filters.station);
  if (filters.workOrder) params.set('workOrder', filters.workOrder);

  // 日期一定要成對
  if (filters.startDate && filters.endDate) {
    params.set('startDate', filters.startDate);
    params.set('endDate', filters.endDate);
  }

  const response = await fetch(
    `/api/monitoring/environment/trend?${params.toString()}`
  );

  if (!response.ok) throw new Error('無法取得環境趨勢資料');

  environmentTrend.value = await response.json();
};

const personnelLabels = { production: '在班', on_duty: '上崗', not_reported: '未上崗／缺席／異常下崗', resting: '正常休息' };
const equipmentStatusLabels = { abnormal: '進行中（異常）', normal: '進行中（正常）', waiting: '等待中／排程', completed: '今日已完工' };
const personnelStatusLabel = computed(() => personnelLabels[personnelModalStatus.value] || '');
const equipmentStatusLabel = computed(() => equipmentStatusLabels[equipmentModalStatus.value] || '');
const selectedPersonnel = computed(() => (personnelDetail.value.members || []).filter((person) => person.status === personnelModalStatus.value));
const selectedEquipment = computed(() => (equipmentDetail.value.details || []).filter((equipment) => equipment.status === equipmentModalStatus.value));
const selectedWorkLogs = computed(() => selectedPerson.value ? (personnelDetail.value.workLogs || []).filter((log) => log.personId === selectedPerson.value.id) : []);
const footprintHours = [8, 9, 10, 11, 12, 13, 14, 15, 16, 17];
const timeToMinutes = (value) => { const [hour, minute] = value.split(':').map(Number); return hour * 60 + minute; };
const logPercent = (log) => (timeToMinutes(log.end) - timeToMinutes(log.start)) / 540 * 100;
const footprintClass = (log) => ({ '工單生產': 'work', '換料／準備': 'setup', '閒置／待命': 'idle', '休息／下崗': 'break' }[log.type] || 'idle');
const openPersonnelList = (status) => { personnelModalStatus.value = status; };
const openEquipmentList = (status) => { equipmentModalStatus.value = status; };
const openEnvironmentTrend = async (key) => {
  selectedEnvironmentMetric.value = key;
  environmentTrend.value = { available: false, points: [], title: '載入中' };
  try { await fetchEnvironmentTrend(); } catch (error) { console.error(error); }
};
const selectResourceMetric = async (key) => {
  activeResourceMetric.value = key;
  try { await fetchResourceDetail(key); } catch (error) { console.error(error); }
};
const signed = (value) => `${Number(value || 0) > 0 ? '+' : ''}${Number(value || 0)}`;
const closeProcessDetail = () => { selectedProcessItem.value = null; processDetail.value = { available: false, loading: false, kpis: {}, details: [] }; };
const openProcessDetail = async (item) => {
  selectedProcessItem.value = item;
  processDetail.value = { available: false, loading: true, kpis: {}, details: [] };
  const params = resourceParams(true);
  params.set('level', item.type);
  params.set('itemId', item.id);
  if (item.workOrderId) params.set('workOrderId', item.workOrderId);
  try {
    const response = await fetch(`/api/monitoring/process/detail?${params.toString()}`);
    if (!response.ok) throw new Error('無法取得製程詳細資料');
    processDetail.value = await response.json();
  } catch (error) {
    console.error(error);
    processDetail.value = { available: false, loading: false, kpis: {}, details: [] };
  }
};
const refreshPersonnel = () => fetchResourceDetail('personnel').catch(console.error);
const refreshEquipment = () => fetchResourceDetail('equipment').catch(console.error);
const refreshMaterial = () => fetchResourceDetail('material').catch(console.error);
const changeProcessPage = (direction) => {
  processPage.value = Math.min(processPageCount.value, Math.max(1, processPage.value + direction));
};
const formatMinutes = (minutes) => `${Math.floor(minutes / 60)}:${String(minutes % 60).padStart(2, '0')}`;

const personnelPercent = (status) => {
  const counts = personnelDetail.value.counts || {};
  const total = Object.values(counts).reduce((sum, value) => sum + value, 0);
  if (!total) return 25;
  const minimumZeroWidth = 8;
  const zeroCount = Object.keys(personnelLabels).filter((key) => !Number(counts[key] || 0)).length;
  const nonZeroTotal = total || 1;
  return counts[status] ? (100 - zeroCount * minimumZeroWidth) * counts[status] / nonZeroTotal : minimumZeroWidth;
};
const equipmentBars = computed(() => [{ key: 'abnormal', label: '進行中（異常）', value: equipmentDetail.value.counts.abnormal || 0 }, { key: 'normal', label: '進行中（正常）', value: equipmentDetail.value.counts.normal || 0 }, { key: 'waiting', label: '等待中／排程', value: equipmentDetail.value.counts.waiting || 0 }, { key: 'completed', label: '今日已完工', value: equipmentDetail.value.counts.completed || 0 }]);
const equipmentPercent = (value) => { const max = Math.max(...equipmentBars.value.map((item) => item.value), 1); return value / max * 100; };

const loadMonitoringRecords = async () => {
  const response = await fetch('/api/monitoring/records');
  if (!response.ok) throw new Error('無法取得監控資料');
  monitoringRecords.value = await response.json();
};
const radarPoint = (index, score) => {
  const angle = ((-90 + (index * 72)) * Math.PI) / 180;
  const radius = score;
  return { x: 165 + (Math.cos(angle) * radius), y: 165 + (Math.sin(angle) * radius) };
};
const radarLabelPoint = (index) => {
  const point = radarPoint(index, 123);
  return { x: point.x, y: point.y + 5 };
};
const radarGrid = (level) => performanceItems.value.map((_, index) => {
  const point = radarPoint(index, level);
  return `${point.x},${point.y}`;
}).join(' ');
const radarPolygon = computed(() => performanceItems.value.map((item, index) => {
  const point = radarPoint(index, item.score);
  return `${point.x},${point.y}`;
}).join(' '));
const radarTooltip = computed(() => {
  const item = performanceItems.value.find((metric) => metric.key === hoveredPerformanceMetric.value);
  if (!item) return null;
  const index = performanceItems.value.findIndex((metric) => metric.key === item.key);
  const point = radarPoint(index, item.score);
  return {
    label: item.label,
    score: item.score,
    x: Math.max(4, Math.min(204, point.x + 10)),
    y: Math.max(4, Math.min(296, point.y - 32)),
  };
});
const handleStartDateChange = () => {
  if (filters.startDate && !filters.endDate) {
    filters.endDate = filters.startDate;
  }

  if (
    filters.startDate &&
    filters.endDate &&
    filters.endDate < filters.startDate
  ) {
    filters.endDate = filters.startDate;
  }
};

const handleEndDateChange = () => {
  if (filters.endDate && !filters.startDate) {
    filters.startDate = filters.endDate;
  }

  if (
    filters.startDate &&
    filters.endDate &&
    filters.endDate < filters.startDate
  ) {
    filters.startDate = filters.endDate;
  }
};

const resetUnit = () => { filters.unit = ''; filters.station = ''; filters.workOrderType = ''; filters.product = ''; filters.workOrder = ''; };
const resetStation = () => { filters.station = ''; filters.workOrderType = ''; filters.product = ''; filters.workOrder = ''; };
const resetType = () => { filters.product = ''; filters.workOrder = ''; };
const resetProduct = () => { filters.workOrder = ''; };
const resetWorkOrder = () => { filters.workOrder = ''; };
const clearFilters = () => {
  filters.department = '';
  filters.unit = '';
  filters.station = '';
  filters.workOrderType = '';
  filters.product = '';
  filters.workOrder = '';
  filters.startDate = '';
  filters.endDate = '';
  filters.timePeriod = '';
};
onMounted(async () => {
  try {
    await loadMonitoringRecords();
    await fetchSummary();
    await fetchResourceDetail(activeResourceMetric.value);
    if (activePerformanceMetric.value === 'efficiency') await fetchEfficiencyDetail();
    if (activePerformanceMetric.value === 'delivery') await fetchDeliveryDetail();
    if (activePerformanceMetric.value === 'lean') await fetchLeanDetail();
    if (activePerformanceMetric.value === 'cost') await fetchCostDetail();
  } catch (error) {
    console.error('Failed to load monitoring data:', error);
  }
});
const resourceLoading = ref(false);
const clearResourceDetails = () => {
  personnelDetail.value = {
    available: false,
    counts: {},
    members: [],
    workLogs: [],
  };

  equipmentDetail.value = {
    available: false,
    counts: {},
    details: [],
  };

  materialDetail.value = {
    available: false,
    points: [],
  };

  environmentDetail.value = {
    available: false,
    items: [],
  };

  environmentTrend.value = {
    available: false,
    points: [],
    title: '',
  };

  processTimeline.value = {
    available: false,
    items: [],
    title: '',
  };

  processDetail.value = {
    available: false,
    loading: false,
    kpis: {},
    details: [],
  };

  selectedProcessItem.value = null;
  selectedEnvironmentMetric.value = null;
  personnelModalStatus.value = null;
  equipmentModalStatus.value = null;
  selectedPerson.value = null;

  processPage.value = 1;
};
watch(filters, async () => {
  resourceLoading.value = true;
  try {
    await fetchSummary();

    await fetchResourceDetail(activeResourceMetric.value);
    if (activePerformanceMetric.value === 'efficiency') await fetchEfficiencyDetail();
    if (activePerformanceMetric.value === 'delivery') await fetchDeliveryDetail();
    if (activePerformanceMetric.value === 'lean') await fetchLeanDetail();
    if (activePerformanceMetric.value === 'cost') await fetchCostDetail();

    if (
      activeResourceMetric.value === 'environment' &&
      selectedEnvironmentMetric.value
    ) {
      await fetchEnvironmentTrend();
    }

  } catch (error) {
    console.error('更新製造資源資料失敗:', error);
  }
}, { deep: true });
</script>

<style scoped>
.current-status { color: #222222; padding: 20px; }
h2 { color: #222222; font-family: 'Inter', sans-serif; font-size: 22px; margin: 0 0 24px; }
h3 { font-size: 18px; margin: 0; }
.filters { display: grid; gap: 18px; margin-bottom: 12px; }
.filter-row { display: grid; gap: 16px; }
.primary-filters { grid-template-columns: repeat(4, minmax(145px, 1fr)); max-width: 900px; }
.time-filters { align-items: end; grid-template-columns: minmax(330px, 1.8fr) minmax(145px, .8fr) auto; max-width: 760px; }
.clear-filters { align-self: end; background: #fff; border: 1px solid #777; border-radius: 8px; color: #222; cursor: pointer; font: inherit; font-weight: 700; padding: 9px 12px; }
label { color: #222222; display: grid; font-weight: 700; gap: 7px; }
select, input { background: #fff; border: 1px solid #bbb; border-radius: 8px; color: #222222; font: inherit; padding: 9px 12px; }
select.placeholder { color: #939292; }
select option { color: #222222; }
.date-range { align-items: center; display: grid; gap: 9px; grid-template-columns: 1fr auto 1fr; }
.date-control { position: relative; }
.date-control input { box-sizing: border-box; width: 100%; }
.date-control input.empty { color: transparent; }
.date-placeholder { color: #939292; left: 12px; pointer-events: none; position: absolute; top: 10px; }
.data-note { color: #222222; font-size: 14px; margin: 16px 0 28px; }
.monitoring-layout { display: grid; gap: 28px; grid-template-columns: repeat(2, minmax(0, 1fr)); }
.resource-card, .performance-card, .detail-card, .formula-card { background: #fff; border: 1px solid #e8e8e8; border-radius: 10px; box-shadow: 0 2px 5px rgba(0, 0, 0, .06); padding: 22px; }
.resource-date-filter { align-items: center; display: flex; flex-wrap: wrap; gap: 8px 12px; margin: 14px 0 0; }.resource-date-filter label { align-items: center; display: flex; gap: 8px; }.resource-date-filter input { padding: 6px 9px; }.resource-date-selection { color: #586772; font-size: 13px; }
.personnel-dashboard { border-top: 1px solid #e8e8e8; margin-top: 20px; padding-top: 18px; }
.equipment-dashboard { border-top: 1px solid #e8e8e8; margin-top: 20px; padding-top: 18px; }.equipment-chart { max-width: 720px; }.equipment-row { align-items: center; display: grid; gap: 12px; grid-template-columns: 120px 1fr 52px; margin: 16px 0; }.equipment-status-button { background: none; border: 0; color: #222; cursor: pointer; font: inherit; font-weight: 700; padding: 4px 0; text-align: left; }.equipment-status-button:hover, .equipment-status-button:focus { color: #0969b3; text-decoration: underline; }.equipment-track { background: #edf0f2; height: 32px; overflow: hidden; }.equipment-row i { display: block; height: 100%; min-width: 2px; transition: width .2s ease; }.equipment-row b { color: #34495e; font-weight: 600; }.equipment-chart > p { color: #4d5964; margin: 18px 0 0; text-align: center; }.equipment-row .abnormal { background: #d0043a; }.equipment-row .normal { background: #17752b; }.equipment-row .waiting { background: #3d6288; }.equipment-row .completed { background: #10ad91; }.equipment-state { align-items: center; display: inline-flex; font-weight: 700; gap: 4px; white-space: nowrap; }.equipment-state::before { background: currentColor; border-radius: 50%; content: ''; height: 12px; width: 12px; }.equipment-state.abnormal { color: #d0043a; }.equipment-state.normal { color: #17752b; }.equipment-state.waiting { color: #3d6288; }.equipment-state.completed { color: #10ad91; }
.material-dashboard { border-top: 1px solid #e8e8e8; margin-top: 20px; padding-top: 18px; }.material-date-filter { align-items: center; display: flex; gap: 8px; margin: 0 0 10px; width: fit-content; }.material-date-filter input { padding: 6px 9px; }.material-hint, .material-count { color: #4d5964; font-size: 13px; margin: 0 0 10px; }.material-count { margin: 2px 0 0; text-align: right; }.material-scatter { display: block; height: auto; max-width: 100%; overflow: visible; width: 100%; }.scatter-grid { stroke: #dce3e8; stroke-dasharray: 3 3; }.scatter-axis { stroke: #697782; stroke-width: 1.5; }.scatter-tick { fill: #586772; font-size: 12px; }.scatter-axis-label { fill: #27343c; font-size: 14px; font-weight: 700; }.scatter-point circle { fill: rgba(41, 124, 184, .62); stroke: #145a8d; stroke-width: 1.5; cursor: help; }.scatter-point:hover circle { fill: #df6b45; stroke: #8b2e16; r: 9; }.scatter-point text { fill: #27343c; font-size: 11px; font-weight: 700; pointer-events: none; }
.process-dashboard { border-top: 1px solid #e8e8e8; margin-top: 20px; padding-top: 18px; }.process-heading { align-items: baseline; display: flex; flex-wrap: wrap; gap: 8px 16px; justify-content: space-between; }.process-heading h4 { font-size: 17px; margin: 0; }.process-heading span, .process-hint { color: #586772; font-size: 13px; }.process-hint { margin: 10px 0 0; }.process-legend { display: flex; flex-wrap: wrap; gap: 12px 20px; margin-top: 12px; }.process-legend span { align-items: center; display: inline-flex; gap: 6px; }.process-legend-dot { border-radius: 50%; display: inline-block; height: 10px; width: 10px; }.process-timeline { display: block; height: auto; margin-top: 14px; max-width: 100%; width: 100%; }.process-grid { stroke: #dde5e9; stroke-dasharray: 3 3; }.process-axis { stroke: #65737d; stroke-width: 1.5; }.process-label { fill: #27343c; font-size: 13px; font-weight: 700; }.process-track { fill: #f0f3f5; }.process-bar { stroke-width: 1; }.process-processing { fill: #28a12a; stroke: #16751e; background: #28a12a; }.process-waiting { fill: #f6a33b; stroke: #bf7415; background: #f6a33b; }.process-abnormal { fill: #e55b63; stroke: #b9333c; background: #e55b63; }.process-tick { fill: #53636f; font-size: 11px; }.process-axis-label { fill: #27343c; font-size: 13px; font-weight: 700; }.process-pagination { align-items: center; display: flex; gap: 12px; justify-content: flex-end; margin-top: 12px; }.process-pagination button { background: #fff; border: 1px solid #9ba8b0; border-radius: 6px; cursor: pointer; font: inherit; padding: 6px 10px; }.process-pagination button:disabled { color: #9ba8b0; cursor: not-allowed; }
.environment-dashboard { border-top: 1px solid #e8e8e8; margin-top: 20px; padding-top: 18px; }.environment-rings { display: grid; gap: 18px 24px; grid-template-columns: repeat(2, minmax(0, 1fr)); justify-items: center; }.environment-ring-card { color: #1d9729; text-align: center; }.environment-ring-card.warning { color: #ff8a36; }.environment-ring-card.danger { color: #d83b3b; }.environment-ring { align-items: center; background: conic-gradient(currentColor calc(var(--progress) * 1%), #e9edf0 0); border-radius: 50%; display: flex; height: min(132px, 23vw); justify-content: center; min-height: 112px; min-width: 112px; padding: 9px; width: min(132px, 23vw); }.environment-ring > div { align-items: center; background: #fff; border-radius: 50%; display: flex; flex-direction: column; height: 100%; justify-content: center; width: 100%; }.environment-ring strong { font-size: clamp(14px, 1.6vw, 18px); line-height: 1.2; }.environment-ring b { font-size: clamp(20px, 2.3vw, 27px); line-height: 1.18; }.environment-ring span { font-size: clamp(13px, 1.4vw, 16px); font-weight: 700; }.environment-ring small { font-size: clamp(10px, 1.1vw, 12px); font-weight: 700; margin-top: 3px; }
.environment-ring-card { border: 2px solid transparent; border-radius: 12px; cursor: pointer; padding: 6px; transition: background .2s ease, transform .2s ease; }.environment-ring-card.selected { background: #eef7ff; border-color: currentColor; box-shadow: 0 3px 12px rgba(23, 61, 89, .16); }.environment-ring-card:focus-visible .environment-ring { outline: 3px solid #173d59; outline-offset: 3px; }.environment-ring-card:hover .environment-ring { filter: brightness(.95); transform: scale(1.04); }.environment-trend-modal { max-width: 780px; }.environment-trend-chart { display: block; height: auto; margin-top: 18px; max-width: 100%; width: 100%; }.trend-grid { stroke: #dfe5e9; stroke-dasharray: 3 3; }.trend-axis { stroke: #65737d; stroke-width: 1.5; }.trend-axis-label { fill: #27343c; font-size: 13px; font-weight: 700; }.trend-tick { fill: #53636f; font-size: 11px; }.trend-line { fill: none; stroke: #ff6b7d; stroke-width: 3; }.trend-dot { fill: #ff6b7d; stroke: #fff; stroke-width: 1.5; }
.personnel-dashboard h4 { font-size: 17px; margin: 0 0 6px; }
.standard-status-card { align-items: center; border: 1px solid; border-radius: 10px; display: flex; gap: 12px; margin: 12px 0; padding: 12px 14px; }.standard-status-card.normal { background: #eaf8ee; border-color: #63b77b; color: #176b35; }.standard-status-card.abnormal { background: #fff0f0; border-color: #dc6262; color: #a82828; }.standard-status-card.unavailable { background: #f3f4f6; border-color: #aeb7c1; color: #59636e; }.standard-status-icon { align-items: center; border: 2px solid currentColor; border-radius: 50%; display: inline-flex; flex: 0 0 auto; font-size: 18px; font-weight: 800; height: 28px; justify-content: center; width: 28px; }.standard-status-card div { display: grid; gap: 3px; }.standard-status-card strong { font-size: 16px; }.standard-status-card span:not(.standard-status-icon) { font-size: 13px; }.equipment-standard-grid { display: grid; gap: 10px; grid-template-columns: repeat(auto-fit, minmax(260px, 1fr)); }.equipment-standard-grid .standard-status-card { margin: 0; }
.live-source-note { color: #586772; font-size: 13px; margin: 0 0 12px; }
.attendance-summary { color: #444; margin: -5px 0 14px; }.attendance-summary strong { color: #222; font-size: 18px; }
.personnel-stack { display: flex; height: 44px; overflow: hidden; border-radius: 4px; background: #eee; }
.personnel-hint { color: #666; font-size: 13px; margin: -8px 0 8px; }.personnel-stack button { align-items: center; border: 0; color: #17211d; cursor: pointer; display: flex; font: inherit; font-weight: 700; justify-content: center; min-width: 0; padding: 0; }.personnel-stack button:hover { filter: brightness(.9); outline: 2px solid #222; outline-offset: -2px; }
.production { background: #4fbd85; }.on-duty { background: #f2c94c; }.not-reported { background: #d9534f; }.resting { background: #c9c9c9; }
.personnel-legend { display: flex; flex-wrap: wrap; gap: 10px; margin: 10px 0 18px; font-size: 13px; }.personnel-legend span:nth-child(1) { color: #31885e; }.personnel-legend span:nth-child(2) { color: #b48600; }.personnel-legend span:nth-child(3) { color: #b5312e; }.personnel-legend span:nth-child(4) { color: #777; }
.personnel-legend button { background: none; border: 0; cursor: pointer; font: inherit; padding: 0; }.personnel-legend button:nth-child(1) { color: #31885e; }.personnel-legend button:nth-child(2) { color: #b48600; }.personnel-legend button:nth-child(3) { color: #b5312e; }.personnel-legend button:nth-child(4) { color: #777; }.personnel-modal-backdrop { align-items: center; background: rgba(0,0,0,.48); display: flex; inset: 0; justify-content: center; position: fixed; z-index: 10; }.personnel-modal { background: #fff; border-radius: 18px; max-width: 880px; padding: 28px; position: relative; width: min(90vw, 880px); }.modal-close { background: none; border: 0; cursor: pointer; font-size: 28px; position: absolute; right: 16px; top: 10px; }.refresh-button { margin-bottom: 12px; }.personnel-list { max-height: 360px; overflow-y: auto; }.personnel-list table { border-collapse: collapse; width: 100%; }.personnel-list th, .personnel-list td { border-bottom: 1px solid #ddd; padding: 12px 8px; text-align: left; white-space: nowrap; }.person-name { background: none; border: 0; color: #2474c6; cursor: pointer; font: inherit; font-weight: 700; padding: 0; }.person-name:hover, .person-name:focus { color: #083f7a; text-decoration: underline; }.footprint-legend { display: flex; flex-wrap: wrap; gap: 14px; margin: 16px 0; }.footprint-legend span:nth-child(1), .work { color: #257e52; }.footprint-legend span:nth-child(2), .setup { color: #a77b00; }.footprint-legend span:nth-child(3), .idle { color: #777; }.footprint-legend span:nth-child(4), .break { color: #555; }.footprint-track { display: flex; height: 76px; overflow: hidden; }.footprint-item { border: 0; border-right: 2px solid #fff; color: #15231b; cursor: pointer; font-size: 12px; min-width: 0; padding: 6px; }.footprint-item strong, .footprint-item span { display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }.footprint-item.work { background: #55ba85; }.footprint-item.setup { background: #f2ca4e; }.footprint-item.idle { background: #c8c8c8; }.footprint-item.break { background: #8e8e8e; }.footprint-item.abnormal { background: #e95454; }.footprint-axis { display: flex; justify-content: space-between; margin-top: 6px; font-size: 12px; }
.personnel-rings { display: grid; gap: 12px; grid-template-columns: repeat(2, 1fr); }.personnel-rings > div { border: 1px solid #ddd; border-radius: 8px; padding: 16px 8px; text-align: center; }.personnel-rings .progress-ring { align-items: center; background: conic-gradient(#55b98a calc(var(--progress) * 1%), #e5e5e5 0); border-radius: 50%; color: #378b67; display: inline-flex; font-size: 20px; height: 112px; justify-content: center; width: 112px; }.personnel-rings .progress-ring span { align-items: center; background: #fff; border-radius: 50%; display: flex; height: 88px; justify-content: center; width: 88px; }
.section-heading { align-items: flex-start; display: flex; justify-content: space-between; }
.section-heading p { color: #222222; font-size: 14px; margin: 7px 0 0; }
.process-label { cursor: pointer; } 
.process-label:hover, .process-label:focus { fill: #0867ab; text-decoration: underline; }
.process-detail-modal { max-width: 1040px; width: min(94vw, 1040px); }
.process-detail-modal h3 { margin: 0 38px 20px 0; text-align: center; }
.process-kpis { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); }
.process-kpi { align-items: center; border: 1px solid #cfd7dd; display: flex; flex-direction: column; gap: 12px; justify-content: center; min-height: 118px; padding: 14px; text-align: center; }
.process-kpi:first-child { border-radius: 10px 0 0 10px; }.process-kpi:last-child { border-radius: 0 10px 10px 0; }
.process-kpi.time { background: #fbe1e1; }.process-kpi.material { background: #e2effc; }.process-kpi.waiting { background: #fff0e3; }
.process-kpi strong { font-size: 14px; }.process-kpi b { font-size: 19px; }.process-kpi span { color: #5c6870; font-size: 13px; }.process-kpi .negative { color: #b6333c; }.process-kpi .positive { color: #168047; }
.over-issue-formula { align-items: center; display: flex; font-size: 14px; justify-content: center; margin: 18px 0 10px; text-align: center; }.over-issue-formula span { border-bottom: 1px solid #333; padding: 0 5px; }
.process-detail-table { border: 1px solid #cbd3d8; max-height: 310px; overflow-y: auto; overflow-x: hidden; }
.process-detail-table table { border-collapse: collapse; table-layout: fixed; width: 100%; }
.process-detail-table th { background: #3c3c3c; color: #fff; position: sticky; top: 0; }
.process-detail-table th, .process-detail-table td { border: 1px solid #c9c9c9; font-size: clamp(10px, 1.1vw, 12px); overflow-wrap: anywhere; padding: 7px 4px; text-align: center; vertical-align: middle; white-space: normal; word-break: break-word; }
.process-detail-table th:nth-child(1) { width: 9%; }.process-detail-table th:nth-child(2) { width: 11%; }.process-detail-table th:nth-child(3) { width: 12%; }.process-detail-table th:nth-child(4) { width: 6%; }.process-detail-table th:nth-child(5) { width: 10%; }.process-detail-table th:nth-child(6) { width: 8%; }.process-detail-table th:nth-child(7) { width: 32%; }.process-detail-table th:nth-child(8) { width: 12%; }
.process-detail-table tbody tr:nth-child(even) { background: #f7f9fa; }
@media (max-width: 720px) { .process-detail-modal { padding: 18px 12px; width: min(98vw, 1040px); }.process-kpis { grid-template-columns: 1fr; }.process-kpi { min-height: auto; }.process-kpi:first-child, .process-kpi:last-child { border-radius: 10px; }.over-issue-formula { font-size: 11px; }.process-detail-table th, .process-detail-table td { font-size: 9px; padding: 5px 2px; } }
.section-heading strong { color: #222222; font-size: 14px; }
.bar-chart { margin-top: 28px; }
.bar-row { align-items: center; display: grid; gap: 12px; grid-template-columns: 46px 1fr 74px; margin: 16px 0; }
.metric-label { border-radius: 5px; color: #222222; cursor: pointer; font-weight: 700; padding: 5px; }
.metric-label.active { background: #f3caa9; color: #8c3f0d; }
.bar-track { background: #ececec; border-radius: 4px; height: 28px; overflow: hidden; }
.bar-fill { border-radius: 4px; height: 100%; transition: width .25s ease; }
.bar-fill.good { background: #1ca052; }
.bar-fill.warning { background: #e68400; }
.bar-fill.danger { background: #d32f2f; }
.bar-value { color: #222222; font-size: 13px; }
.radar-chart { display: block; height: 310px; margin: 18px auto 0; max-width: 100%; width: 310px; }
.quality-dashboard { border-top: 1px solid #e8e8e8; margin-top: 14px; padding-top: 16px; }
.quality-kpi-grid { display: grid; gap: 10px; grid-template-columns: repeat(6, minmax(0, 1fr)); }
.quality-kpi-card { background: #fff; border: 1px solid #cfd5da; border-radius: 5px; min-height: 108px; padding: 10px 6px; text-align: center; }.quality-kpi-card.quality-standard-normal { background: #eaf8ee; border-color: #63b77b; color: #176b35; }.quality-kpi-card.quality-standard-abnormal { background: #fff0f0; border-color: #dc6262; color: #a82828; }
.quality-kpi-card strong, .quality-kpi-card small, .quality-kpi-card b { display: block; }
.quality-kpi-card strong, .quality-kpi-card small, .quality-kpi-card b, .quality-kpi-card span { display: block; }.quality-kpi-card strong { font-size: 17px; }.quality-kpi-card small { font-size: 11px; line-height: 1.3; margin: 7px 0; }.quality-kpi-card b { font-size: 21px; font-weight: 500; }.quality-kpi-card span { font-size: 12px; font-weight: 700; margin-top: 6px; }
.quality-pareto-chart { display: block; height: auto; margin-top: 16px; max-width: 100%; width: 100%; }.quality-axis { stroke: #65737d; stroke-width: 1.4; }.quality-grid { stroke: #dfe5e9; stroke-dasharray: 3 3; }.quality-tick { fill: #53636f; font-size: 11px; }.quality-bar { fill: #2879ae; }.quality-value { fill: #27343c; font-size: 12px; }.quality-label { fill: #27343c; font-size: 11px; }.quality-pareto-line { fill: none; stroke: #d8892b; stroke-width: 3; }.quality-pareto-dot { fill: #d8892b; }.quality-axis-label { fill: #27343c; font-size: 12px; font-weight: 700; }.quality-range { color: #586772; font-size: 12px; margin: 4px 0 0; }
@media (max-width: 900px) { .quality-kpi-grid { grid-template-columns: repeat(3, minmax(0, 1fr)); } }
.efficiency-dashboard { border-top: 1px solid #e8e8e8; margin-top: 14px; padding-top: 16px; }.efficiency-kpi-grid { display: grid; gap: 12px; grid-template-columns: repeat(3, 1fr); }.efficiency-kpi-card { background: #e4eef8; border-radius: 12px; padding: 14px; text-align: center; }.efficiency-kpi-card.standard-normal { background: #eaf8ee; border: 1px solid #63b77b; }.efficiency-kpi-card.standard-abnormal { background: #fff0f0; border: 1px solid #dc6262; }.efficiency-kpi-card strong, .efficiency-kpi-card b, .efficiency-kpi-card span, .efficiency-kpi-card small { display: block; }.efficiency-kpi-card strong { color: #294d78; font-size: 18px; }.efficiency-kpi-card.standard-normal strong { color: #176b35; }.efficiency-kpi-card.standard-abnormal strong { color: #a82828; }.efficiency-kpi-card b { font-size: 22px; margin: 7px 0; }.efficiency-kpi-card span { font-weight: 700; }.efficiency-kpi-card small { margin-top: 5px; }.warning-text { color: #e09a24; }.efficiency-kpi-card.standard-abnormal .warning-text { color: #a82828; }.efficiency-chart { display: block; height: auto; margin-top: 18px; max-width: 100%; width: 100%; }.efficiency-bar { fill: #78a8d2; stroke: #437eb6; }.efficiency-line { fill: none; stroke: #31567f; stroke-width: 3; }
.delivery-dashboard { border-top: 1px solid #e8e8e8; margin-top: 14px; padding-top: 16px; }.delivery-bullets { display: grid; gap: 12px; grid-template-columns: repeat(3, 1fr); }.delivery-bullet { background: #f1f5f8; border-radius: 8px; padding: 12px; }.delivery-bullet strong, .delivery-bullet b { display: block; }.delivery-bullet b { font-size: 22px; margin: 6px 0; }.bullet-track { background: #d5dadd; border-radius: 3px; height: 18px; overflow: hidden; }.bullet-track span { display: block; height: 100%; }.bullet-track .planned { background: #2c79b9; }.bullet-track .completed, .bullet-track .good { background: #35aa68; }.delivery-table-wrap { margin-top: 18px; max-height: 360px; overflow: auto; }.delivery-table { border-collapse: collapse; min-width: 760px; width: 100%; }.delivery-table th, .delivery-table td { border: 1px solid #ccd4da; padding: 8px 6px; text-align: center; white-space: nowrap; }.delivery-table th { background: #3c3c3c; color: #fff; position: sticky; top: 0; }.delivery-table tbody tr:nth-child(even) { background: #f7f9fa; }
.lean-card-grid { display: grid; gap: 14px; grid-template-columns: repeat(2, minmax(0, 1fr)); }.lean-card { background: #f1f2f3; border: 1px solid #555; border-radius: 8px; cursor: pointer; min-width: 0; padding: 14px; text-align: left; }.lean-card strong, .lean-card span, .lean-card em { display: block; margin-bottom: 8px; }.lean-card em { font-style: normal; font-weight: 700; }.lean-safe { color: #168047; }.lean-warning { color: #c69200; }.lean-over { color: #d71919; }.lean-target-value { color: #168047; }.lean-modal { max-height: 82vh; max-width: 780px; overflow: hidden; width: min(92vw, 780px); }.lean-modal-content { max-height: calc(82vh - 90px); overflow: auto; padding-right: 8px; }.lean-tabs { display: flex; gap: 12px; margin-bottom: 18px; }.lean-tabs button { background: #fff; border: 1px solid #bbb; border-radius: 8px; flex: 0 0 180px; min-height: 44px; padding: 10px 18px; }.lean-tabs button.active { background: #e7e7e7; font-weight: 700; }.lean-modal-chart { height: auto; min-width: 620px; width: 100%; }.lean-modal-chart polyline { fill: none; stroke: #23608f; stroke-width: 3; }.lean-modal-chart circle { fill: #23608f; }.lean-axis { stroke: #65737d; }.lean-grid { stroke: #dfe5e9; stroke-dasharray: 3 3; }.lean-tick { fill: #53636f; font-size: 11px; }.lean-target-line { stroke: #168047; stroke-width: 2; }.lean-target-label { fill: #168047; font-size: 11px; }.lean-date-label, .lean-axis-label { fill: #53636f; font-size: 11px; }.lean-reason-list div { align-items: center; display: flex; gap: 12px; margin: 14px 0; }.lean-reason-list span { min-width: 150px; }.lean-reason-list b { background: #286898; color: white; display: block; padding: 7px; }
.cost-chart-wrap { overflow-x: auto; }.cost-chart { min-width: 760px; width: 100%; }.cost-chart text { fill: #374151; font-size: 12px; }.cost-column { cursor: pointer; }.cost-label { font-size: 11px; }.cost-axis-label, .cost-tick { fill: #53636f; font-size: 11px; }.cost-grid { stroke: #dfe5e9; stroke-dasharray: 3 3; }.cost-material, .cost-0 { fill: #2ca02c; }.cost-labor, .cost-1 { fill: #2574a9; }.cost-overhead, .cost-2 { fill: #ff8c00; }.cost-quality, .cost-3 { fill: #d93636; }
.radar-grid, .radar-axis { fill: none; stroke: #b7b7b7; stroke-width: 1; }
.radar-value { fill: rgba(64, 119, 210, .3); stroke: #326ac5; stroke-width: 2; }
.radar-point { fill: #326ac5; }
.radar-hit-area { fill: transparent; cursor: pointer; }
.radar-label { cursor: pointer; fill: #222222; font-size: 14px; font-weight: 700; outline: none; }
.radar-label.active { fill: #8c3f0d; }
.radar-label-bg { fill: #f3caa9; }
.radar-tooltip rect { fill: #222222; }
.radar-tooltip text { fill: #ffffff; font-size: 13px; }
.radar-empty { height: 310px; margin: 18px auto 0; max-width: 100%; width: 310px; }
dl { margin: 22px 0 0; }
dl div { border-bottom: 1px solid #eee; padding: 12px 0; }
dt { color: #222222; font-size: 13px; }
dd { margin: 4px 0 0; }
.detail-placeholder { color: #222222; font-size: 14px; line-height: 1.6; margin-top: 24px; }
.selection-display { background: #fff3e9; border-left: 4px solid #b65c1f; color: #5d422e; margin: 18px 0; padding: 10px 12px; }
.formula-card { margin-top: 28px; }
.formula-card p { color: #777; font-size: 14px; }
.formula-card ul { line-height: 1.7; margin: 12px 0 0; padding-left: 20px; }
.formula-card li { margin-bottom: 8px; }
@media (max-width: 900px) { .primary-filters { grid-template-columns: repeat(2, minmax(145px, 1fr)); } .monitoring-layout { grid-template-columns: 1fr; } }
@media (max-width: 520px) { .primary-filters, .time-filters { grid-template-columns: 1fr; } .date-range { grid-template-columns: 1fr; } .date-range span { text-align: center; } .bar-row { grid-template-columns: 42px 1fr; } .bar-value { grid-column: 2; } }
.trend-legend-box {
  fill: #ffffff;
  fill-opacity: 0.95;
  stroke: #cfd7dd;
  stroke-width: 1;
}

.trend-legend-line {
  stroke-width: 2;
}

.trend-legend-line.actual {
  stroke: #e55b63;
}


.trend-legend-text {
  fill: #27343c;
  font-size: 9px;
}
.efficiency-kpi-card strong { min-height: 22px; }.efficiency-kpi-card b { min-height: 27px; }.efficiency-kpi-card span { min-height: 20px; }.efficiency-kpi-card small { line-height: 1.3; min-height: 18px; }.efficiency-kpi-card .positive { color: #168047; }
.efficiency-kpi-card strong, .efficiency-kpi-card b, .efficiency-kpi-card span, .efficiency-kpi-card small { white-space: nowrap; }
.cost-column rect { width: 38px; }
<style>
.lean-card-grid { gap: 18px; }
.efficiency-kpi-card strong { font-size: 17px; }.efficiency-kpi-card b { font-size: 21px; }.efficiency-kpi-card small { font-size: 11px; }
.lean-card { background: linear-gradient(145deg, #ffffff 0%, #f4f6f8 100%); border: 1px solid #d4d9de; border-radius: 14px; box-shadow: 0 5px 14px rgba(42, 52, 62, .10); padding: 20px 22px; position: relative; transition: box-shadow .2s ease, transform .2s ease; }
.lean-card::before { background: #5c6770; border-radius: 14px 14px 0 0; content: ''; height: 4px; left: 0; position: absolute; right: 0; top: 0; }
.lean-card:nth-child(1)::before { background: #3d82b8; }.lean-card:nth-child(2)::before { background: #3b9b67; }.lean-card:nth-child(3)::before { background: #d29a2e; }.lean-card:nth-child(4)::before { background: #bd5c5c; }
.lean-card:hover { box-shadow: 0 9px 20px rgba(42, 52, 62, .16); transform: translateY(-2px); }
.lean-card strong { color: #27323a; font-size: 17px; letter-spacing: .02em; line-height: 1.45; margin-bottom: 16px; }.lean-card span { color: #64717a; font-size: 14px; }.lean-card span b { font-size: 24px; font-weight: 750; margin-left: 4px; }.lean-card em { background: #e7f4eb; border-radius: 999px; display: inline-block; font-size: 13px; margin-top: 5px; padding: 5px 12px; }.lean-card .lean-warning { background: #fff5d8; }.lean-card .lean-over { background: #fde7e7; }
.lean-card-grid + .delivery-table-wrap { margin-top: 22px; }
@media (max-width: 720px) { .lean-card-grid { grid-template-columns: 1fr; }.lean-card { padding: 17px; } }
.efficiency-chart { min-height: 0; }.efficiency-chart .quality-tick { font-size: 18px; }.efficiency-chart .quality-label { font-size: 16px; font-weight: 600; }.efficiency-chart .quality-axis-label { font-size: 17px; font-weight: 700; }.efficiency-chart .quality-value { font-size: 15px; font-weight: 600; }
.delivery-bullets .delivery-bullet:nth-child(1) { background: #eef3f7; }.delivery-bullets .delivery-bullet:nth-child(2) { background: #eef8f1; }.delivery-bullets .delivery-bullet:nth-child(3) { background: #fff7e8; }.delivery-bullet small { color: #5f6b73; font-size: 14px; }
.lean-modal:has(.cost-total) .delivery-table th:nth-child(3), .lean-modal:has(.cost-total) .delivery-table td:nth-child(3) { display: none; }
.lean-modal:has(.cost-total) .delivery-table th:first-child { width: 58%; }.lean-modal:has(.cost-total) .delivery-table th:nth-child(2) { width: 42%; }.lean-modal:has(.cost-total) .delivery-table th, .lean-modal:has(.cost-total) .delivery-table td { font-size: 14px; padding: 11px 14px; text-align: left; }.lean-modal:has(.cost-total) .delivery-table th:nth-child(2), .lean-modal:has(.cost-total) .delivery-table td:nth-child(2) { text-align: right; }.cost-total { background: #f1f2f3; border-left: 4px solid #555; font-size: 18px; font-weight: 700; padding: 10px 14px; }
.cost-chart { min-width: 760px; }
.lean-modal:has(.cost-total) .delivery-table { min-width: 1100px; }.lean-modal:has(.cost-total) .delivery-table th:nth-child(3), .lean-modal:has(.cost-total) .delivery-table td:nth-child(3) { display: table-cell; }.lean-modal:has(.cost-total) .delivery-table th, .lean-modal:has(.cost-total) .delivery-table td { white-space: nowrap; }
.cost-column:nth-of-type(8) { transform: translateX(35px); }.cost-column:nth-of-type(9) { transform: translateX(70px); }.cost-column:nth-of-type(10) { transform: translateX(105px); }.cost-column:nth-of-type(11) { transform: translateX(140px); }.cost-column:nth-of-type(12) { transform: translateX(175px); }.cost-column:nth-of-type(13) { transform: translateX(210px); }.cost-column:nth-of-type(14) { transform: translateX(245px); }.cost-column:nth-of-type(15) { transform: translateX(280px); }.cost-column:nth-of-type(16) { transform: translateX(315px); }.cost-column:nth-of-type(17) { transform: translateX(350px); }.cost-column:nth-of-type(18) { transform: translateX(385px); }.cost-column:nth-of-type(19) { transform: translateX(420px); }.cost-column:nth-of-type(20) { transform: translateX(455px); }.cost-column:nth-of-type(21) { transform: translateX(490px); }.cost-column:nth-of-type(22) { transform: translateX(525px); }.cost-column:nth-of-type(23) { transform: translateX(560px); }.cost-column:nth-of-type(24) { transform: translateX(595px); }
.trend-target-line { stroke: #2e7d32; stroke-dasharray: 7 5; stroke-width: 2.5; }
.trend-legend-line.target { stroke: #2e7d32; stroke-dasharray: 5 3; stroke-width: 2.5; }
.trend-target-label { fill: #1f6c2a; font-size: 12px; font-weight: 700; }
</style>
