<template>
  <section class="b-page club-stats">
    <header class="b-hero">
      <div class="b-hero__copy">
        <div class="b-eyebrow">
          <span class="b-eyebrow__dot" aria-hidden="true"></span>
          学生社团 · 实时人数总览
        </div>
        <h2 class="b-page__title">学会人数统计</h2>
        <p class="b-page__subtitle">
          查看各学会在册人数；没有学生的学会仍保留为 0。人数按入会计次，一名学生可以加入多个学会。
        </p>
      </div>
      <div class="b-hero__actions">
        <span v-if="lastUpdatedText" class="b-updated">上次成功：{{ lastUpdatedText }}</span>
        <el-button
          data-testid="stats-refresh"
          class="b-refresh-btn"
          :loading="loading"
          :disabled="loading"
          @click="loadStatistics"
        >
          <span class="b-btn-icon" aria-hidden="true">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
              <path d="M20 12a8 8 0 1 1-2.34-5.66" stroke-linecap="round" />
              <path d="M20 4v5h-5" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </span>
          {{ loading ? '刷新中…' : '刷新数据' }}
        </el-button>
      </div>
    </header>

    <el-alert
      v-if="initialError"
      class="b-alert"
      type="error"
      show-icon
      :closable="false"
      data-testid="stats-initial-error"
      title="学会统计加载失败"
    >
      <div class="b-alert__body">
        <span>{{ loadError }}</span>
        <el-button data-testid="stats-retry" class="b-alert-btn" size="small" :disabled="loading" @click="loadStatistics">
          重试
        </el-button>
      </div>
    </el-alert>

    <el-alert
      v-if="staleError"
      class="b-alert"
      type="warning"
      show-icon
      :closable="false"
      data-testid="stats-stale-alert"
      title="刷新失败，当前显示的是上次成功的数据"
    >
      <div class="b-alert__body">
        <span>
          {{ loadError }}
          <template v-if="lastUpdatedText">（上次成功：{{ lastUpdatedText }}）</template>
        </span>
        <el-button data-testid="stats-stale-retry" class="b-alert-btn" size="small" :disabled="loading" @click="loadStatistics">
          重试刷新
        </el-button>
      </div>
    </el-alert>

    <div v-if="hasLoaded" class="b-summary-grid" data-testid="stats-summary" aria-label="学会统计概览">
      <article class="b-summary-card b-summary-card--blue">
        <span class="b-summary-icon" aria-hidden="true">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
            <path d="M4 20V9l8-4 8 4v11" stroke-linecap="round" stroke-linejoin="round" />
            <path d="M9 20v-5h6v5M9 11h6" stroke-linecap="round" />
          </svg>
        </span>
        <div class="b-summary-body">
          <span class="b-summary-label">学会总数</span>
          <div class="b-summary-value">
            <strong data-testid="stats-total">{{ totalClubs }}</strong>
            <span>个</span>
          </div>
          <small>当前纳入统计的全部学会</small>
        </div>
      </article>

      <article class="b-summary-card b-summary-card--amber">
        <span class="b-summary-icon" aria-hidden="true">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
            <path d="M4 7h16M5.5 7l1 12h11l1-12M9 11v4M15 11v4" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </span>
        <div class="b-summary-body">
          <span class="b-summary-label">空学会</span>
          <div class="b-summary-value">
            <strong data-testid="stats-empty-clubs">{{ emptyClubs }}</strong>
            <span>个</span>
          </div>
          <small>暂无在册成员的学会</small>
        </div>
      </article>

      <article class="b-summary-card b-summary-card--teal">
        <span class="b-summary-icon" aria-hidden="true">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
            <path d="M16 20v-1.5a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4V20" stroke-linecap="round" />
            <circle cx="9" cy="7" r="3.5" />
            <path d="M22 20v-1.5a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75" stroke-linecap="round" />
          </svg>
        </span>
        <div class="b-summary-body">
          <span class="b-summary-label">入会人次</span>
          <div class="b-summary-value">
            <strong data-testid="stats-membership-count">{{ membershipCount }}</strong>
            <span>人次</span>
          </div>
          <small>同一学生可加入多个学会，非去重学生数</small>
        </div>
      </article>
    </div>

    <el-card v-if="!initialError" data-testid="stats-card" class="b-card stats-card" shadow="never">
      <template #header>
        <div class="b-card__header">
          <div class="b-card__heading">
            <span class="b-card__title">全部学会</span>
            <el-tag class="b-soft-tag" size="small" effect="plain">按学会编号排序</el-tag>
          </div>
          <span class="b-card__sub">共 {{ totalClubs }} 个学会</span>
        </div>
      </template>

      <div v-loading="loading" class="b-table-wrap" element-loading-text="加载中…">
        <el-table
          v-if="!showEmpty"
          data-testid="stats-table"
          class="b-table"
          :data="items"
          row-key="club_id"
          style="width: 100%"
        >
          <el-table-column prop="club_id" label="学会编号" min-width="130" />
          <el-table-column prop="club_name" label="学会名称" min-width="240" />
          <el-table-column prop="student_count" label="学生人数" min-width="120" align="right">
            <template #default="{ row }">
              <span class="b-count-pill" :class="{ 'is-zero': Number(row.student_count) === 0 }">
                {{ row.student_count ?? 0 }}
              </span>
            </template>
          </el-table-column>
        </el-table>
        <el-empty v-if="showEmpty" data-testid="stats-empty" :image-size="84" description="暂无学会数据" />
      </div>
    </el-card>
  </section>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import { getClubStatistics } from '@/api/advanced'

const items = ref([])
const loading = ref(false)
const hasLoaded = ref(false)
const loadError = ref('')
const lastUpdatedAt = ref(null)

const initialError = computed(() => Boolean(loadError.value) && !hasLoaded.value)
const staleError = computed(() => Boolean(loadError.value) && hasLoaded.value)
const showEmpty = computed(() => hasLoaded.value && items.value.length === 0)
const totalClubs = computed(() => items.value.length)
const emptyClubs = computed(
  () => items.value.filter((item) => Number(item.student_count) === 0).length,
)
const membershipCount = computed(() =>
  items.value.reduce((sum, item) => sum + (Number(item.student_count) || 0), 0),
)
const lastUpdatedText = computed(() =>
  lastUpdatedAt.value
    ? new Date(lastUpdatedAt.value).toLocaleString('zh-CN', { hour12: false })
    : '',
)

async function loadStatistics() {
  if (loading.value) return
  loading.value = true
  try {
    const data = await getClubStatistics()
    items.value = Array.isArray(data) ? data : []
    hasLoaded.value = true
    loadError.value = ''
    lastUpdatedAt.value = new Date()
  } catch (error) {
    loadError.value = error?.message || '加载失败，请稍后重试'
  } finally {
    loading.value = false
  }
}

onMounted(loadStatistics)
</script>

<style scoped>
.b-page {
  --b-ink: #17233d;
  --b-muted: #667594;
  --b-primary: #2f5bea;
  --b-border: rgba(79, 105, 166, 0.14);
  --b-surface: rgba(255, 255, 255, 0.86);
  position: relative;
  isolation: isolate;
  overflow: hidden;
  padding: clamp(18px, 3.2vw, 34px);
  border-radius: 28px;
  background:
    radial-gradient(820px 360px at 100% -8%, rgba(103, 137, 255, 0.2), transparent 64%),
    radial-gradient(620px 300px at -8% 8%, rgba(74, 205, 197, 0.14), transparent 58%),
    linear-gradient(145deg, #f9fbff 0%, #f1f5ff 48%, #f8fcff 100%);
  box-shadow:
    0 24px 60px rgba(38, 62, 124, 0.1),
    inset 0 1px 0 rgba(255, 255, 255, 0.9);
  animation: b-rise 0.45s ease both;
}

.b-page::before {
  content: '';
  position: absolute;
  z-index: -1;
  width: 360px;
  height: 360px;
  right: -150px;
  top: -190px;
  border-radius: 50%;
  border: 1px solid rgba(73, 107, 214, 0.16);
  box-shadow: 0 0 0 34px rgba(73, 107, 214, 0.04), 0 0 0 72px rgba(73, 107, 214, 0.025);
  pointer-events: none;
}

.b-hero {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 22px;
  margin-bottom: 22px;
}

.b-hero__copy {
  max-width: 780px;
}

.b-eyebrow {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  padding: 5px 11px;
  border: 1px solid rgba(78, 107, 178, 0.14);
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.68);
  box-shadow: 0 4px 14px rgba(54, 78, 138, 0.06);
  color: #52638a;
  font-size: 12px;
  font-weight: 600;
  letter-spacing: 0.06em;
}

.b-eyebrow__dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: linear-gradient(135deg, #2f5bea, #46c6bf);
  box-shadow: 0 0 0 4px rgba(47, 91, 234, 0.1);
}

.b-page__title {
  margin: 13px 0 9px;
  font-size: clamp(28px, 3.1vw, 36px);
  font-weight: 800;
  line-height: 1.15;
  letter-spacing: -0.025em;
  color: #17233d;
  background: linear-gradient(118deg, #17233d 8%, #2d4d9f 68%, #2f5bea 100%);
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
}

.b-page__subtitle {
  max-width: 720px;
  margin: 0;
  color: var(--b-muted);
  font-size: 14px;
  line-height: 1.8;
}

.b-hero__actions {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  gap: 10px;
  flex-shrink: 0;
}

.b-updated {
  padding: 5px 10px;
  border: 1px solid rgba(78, 107, 178, 0.12);
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.56);
  color: #7785a3;
  font-size: 12px;
  line-height: 1.4;
  white-space: nowrap;
}

.b-refresh-btn {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  min-height: 40px;
  padding: 9px 16px;
  border: 1px solid rgba(47, 91, 234, 0.18);
  border-radius: 12px;
  background: rgba(255, 255, 255, 0.88);
  color: #284bc4;
  font-weight: 600;
  box-shadow: 0 8px 20px rgba(47, 91, 234, 0.1);
}

.b-refresh-btn:hover,
.b-refresh-btn:focus-visible {
  border-color: rgba(47, 91, 234, 0.34);
  background: #fff;
  color: #1f3ea8;
}

.b-btn-icon {
  display: inline-flex;
  width: 16px;
  height: 16px;
}

.b-btn-icon svg {
  width: 100%;
  height: 100%;
}

.b-alert {
  margin-bottom: 16px;
  border-radius: 16px;
  border: 1px solid rgba(255, 255, 255, 0.62);
  box-shadow: 0 8px 22px rgba(78, 98, 146, 0.06);
}

.b-alert__body {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
  margin-top: 4px;
}

.b-alert-btn {
  border-radius: 10px;
}

.b-summary-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
  margin-bottom: 18px;
}

.b-summary-card {
  position: relative;
  display: flex;
  align-items: flex-start;
  gap: 14px;
  min-height: 116px;
  padding: 18px;
  overflow: hidden;
  border: 1px solid rgba(255, 255, 255, 0.78);
  border-radius: 20px;
  background: var(--b-surface);
  box-shadow: 0 14px 34px rgba(48, 73, 137, 0.08);
  transition: transform 0.22s ease, box-shadow 0.22s ease;
}

.b-summary-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 18px 38px rgba(48, 73, 137, 0.12);
}

.b-summary-card::after {
  content: '';
  position: absolute;
  right: -28px;
  bottom: -34px;
  width: 110px;
  height: 110px;
  border-radius: 50%;
  background: rgba(47, 91, 234, 0.05);
  pointer-events: none;
}

.b-summary-icon {
  display: grid;
  place-items: center;
  flex: 0 0 46px;
  width: 46px;
  height: 46px;
  border-radius: 15px;
  color: #fff;
  background: linear-gradient(135deg, #2f5bea, #6a95ff);
  box-shadow: 0 9px 18px rgba(47, 91, 234, 0.22);
}

.b-summary-icon svg {
  width: 23px;
  height: 23px;
}

.b-summary-card--amber .b-summary-icon {
  background: linear-gradient(135deg, #f2a43c, #ffd07a);
  box-shadow: 0 9px 18px rgba(242, 164, 60, 0.2);
}

.b-summary-card--amber::after {
  background: rgba(242, 164, 60, 0.07);
}

.b-summary-card--teal .b-summary-icon {
  background: linear-gradient(135deg, #16a6a8, #63d9cf);
  box-shadow: 0 9px 18px rgba(22, 166, 168, 0.18);
}

.b-summary-card--teal::after {
  background: rgba(22, 166, 168, 0.07);
}

.b-summary-body {
  min-width: 0;
}

.b-summary-label {
  display: block;
  color: #73809d;
  font-size: 12px;
  font-weight: 600;
  letter-spacing: 0.04em;
}

.b-summary-value {
  display: flex;
  align-items: baseline;
  gap: 5px;
  margin-top: 5px;
  color: #1c2e58;
  line-height: 1;
}

.b-summary-value strong {
  font-size: 30px;
  font-weight: 800;
  font-variant-numeric: tabular-nums;
}

.b-summary-value span {
  color: #7482a1;
  font-size: 13px;
}

.b-summary-body small {
  display: block;
  margin-top: 8px;
  color: #8590a8;
  font-size: 11px;
  line-height: 1.45;
}

.b-card {
  overflow: hidden;
  border: 1px solid var(--b-border);
  border-radius: 22px;
  background: rgba(255, 255, 255, 0.84);
  box-shadow: 0 18px 44px rgba(45, 68, 128, 0.08);
}

.b-card :deep(.el-card__header) {
  padding: 17px 22px;
  border-bottom: 1px solid rgba(83, 108, 168, 0.1);
  background: transparent;
}

.b-card :deep(.el-card__body) {
  padding: 5px 8px 9px;
}

.b-card__header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
}

.b-card__heading {
  display: flex;
  align-items: center;
  gap: 9px;
  flex-wrap: wrap;
}

.b-card__title {
  color: #1f2d4b;
  font-size: 16px;
  font-weight: 700;
}

.b-soft-tag {
  border-color: rgba(66, 102, 207, 0.16);
  border-radius: 999px;
  background: #eff4ff;
  color: #4163c2;
  font-weight: 600;
}

.b-card__sub {
  color: #8590a8;
  font-size: 12px;
}

.b-table-wrap {
  min-height: 166px;
}

.b-table {
  --el-table-border-color: rgba(83, 108, 168, 0.1);
  --el-table-header-bg-color: #f7f9ff;
  --el-table-row-hover-bg-color: rgba(63, 111, 255, 0.05);
  border-radius: 14px;
}

.b-table :deep(.el-table__inner-wrapper::before) {
  display: none;
}

.b-table :deep(.el-table th.el-table__cell) {
  padding: 11px 0;
  border-bottom-color: rgba(83, 108, 168, 0.1);
  background: #f7f9ff;
  color: #7a87a3;
  font-size: 12px;
  font-weight: 700;
  letter-spacing: 0.04em;
}

.b-table :deep(.el-table td.el-table__cell) {
  padding: 11px 0;
  border-bottom-color: rgba(83, 108, 168, 0.08);
  color: #33415f;
  font-size: 13px;
}

.b-table :deep(.el-table__row:last-child td.el-table__cell) {
  border-bottom: none;
}

.b-table :deep(.el-table__row:hover > td.el-table__cell) {
  background: rgba(63, 111, 255, 0.05);
}

.b-count-pill {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-width: 40px;
  padding: 4px 11px;
  border-radius: 999px;
  background: #edf3ff;
  color: #2a4fb5;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
}

.b-count-pill.is-zero {
  background: #f3f5fa;
  color: #7d899f;
}

.b-table-wrap :deep(.el-empty) {
  padding: 30px 0 36px;
}

@media (max-width: 760px) {
  .b-hero {
    flex-direction: column;
    gap: 16px;
  }

  .b-hero__actions {
    align-items: flex-start;
    flex-direction: row;
    flex-wrap: wrap;
  }

  .b-summary-grid {
    grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
  }
}

@media (max-width: 520px) {
  .b-page {
    padding: 17px;
    border-radius: 22px;
  }

  .b-summary-grid {
    grid-template-columns: 1fr;
  }

  .b-summary-card {
    min-height: 0;
  }
}

@media (prefers-reduced-motion: reduce) {
  .b-page,
  .b-summary-card {
    animation: none;
    transition: none;
  }
}

@keyframes b-rise {
  from {
    opacity: 0;
    transform: translateY(8px);
  }

  to {
    opacity: 1;
    transform: translateY(0);
  }
}
</style>
