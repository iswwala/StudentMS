<template>
  <section class="b-page club-stats">
    <header class="b-page__header">
      <div>
        <h2 class="b-page__title">学会人数统计</h2>
        <p class="b-page__subtitle">
          直接读取数据库视图 v_ClubStudentCount，不在前端重新计算人数。
        </p>
      </div>
      <el-button
        data-testid="stats-refresh"
        type="primary"
        :loading="loading"
        :disabled="loading"
        @click="loadStatistics"
      >
        {{ loading ? '刷新中…' : '刷新' }}
      </el-button>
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
        <el-button data-testid="stats-retry" size="small" :disabled="loading" @click="loadStatistics">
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
        <el-button data-testid="stats-stale-retry" size="small" :disabled="loading" @click="loadStatistics">
          重试刷新
        </el-button>
      </div>
    </el-alert>

    <el-card v-if="!initialError" data-testid="stats-card" class="b-card" shadow="never">
      <template #header>
        <div class="b-card__header">
          <div class="b-card__heading">
            <span class="b-card__title">全部学会</span>
            <el-tag size="small" effect="plain" type="info">v_ClubStudentCount</el-tag>
          </div>
          <span v-if="lastUpdatedText" class="b-muted">上次成功：{{ lastUpdatedText }}</span>
        </div>
      </template>

      <div v-loading="loading" class="b-table-wrap" element-loading-text="加载中…">
        <el-table
          v-if="!showEmpty"
          data-testid="stats-table"
          :data="items"
          stripe
          style="width: 100%"
          row-key="club_id"
        >
          <el-table-column prop="club_id" label="学会编号" min-width="130" />
          <el-table-column prop="club_name" label="学会名称" min-width="240" />
          <el-table-column prop="student_count" label="学生人数" min-width="120" align="right">
            <template #default="{ row }">
              <span class="b-number">{{ row.student_count ?? 0 }}</span>
            </template>
          </el-table-column>
        </el-table>
        <el-empty v-if="showEmpty" data-testid="stats-empty" description="暂无学会数据" />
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
  padding: 4px 0;
}

.b-page__header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 16px;
  margin-bottom: 18px;
}

.b-page__title {
  margin: 0 0 6px;
  font-size: 20px;
  font-weight: 600;
  color: var(--el-text-color-primary);
}

.b-page__subtitle {
  margin: 0;
  font-size: 13px;
  line-height: 1.6;
  color: var(--el-text-color-secondary);
}

.b-alert {
  margin-bottom: 16px;
}

.b-alert__body {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
  margin-top: 4px;
}

.b-card {
  border-radius: 10px;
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
  gap: 8px;
}

.b-card__title {
  font-weight: 600;
  color: var(--el-text-color-primary);
}

.b-muted {
  font-size: 12px;
  color: var(--el-text-color-secondary);
}

.b-table-wrap {
  min-height: 160px;
}

.b-number {
  font-variant-numeric: tabular-nums;
  font-weight: 600;
}

@media (max-width: 640px) {
  .b-page__header {
    flex-direction: column;
    align-items: stretch;
  }

  .b-page__header > .el-button {
    align-self: flex-start;
  }
}
</style>
