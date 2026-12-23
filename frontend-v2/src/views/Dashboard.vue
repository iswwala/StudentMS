<template>
  <div class="page">
    <div class="page-head">
      <div>
        <h1 class="page-title">系统首页</h1>
        <p class="page-sub">数据来自各列表接口的 total 与学会人数统计视图。</p>
      </div>
      <el-button :loading="loading" @click="loadAll">刷新</el-button>
    </div>

    <div class="stat-row">
      <div v-for="card in statCards" :key="card.key" class="stat-item" @click="card.to && router.push(card.to)">
        <div class="stat-label">{{ card.label }}</div>
        <div class="stat-value">{{ card.value }}<span class="stat-unit">{{ card.unit }}</span></div>
      </div>
    </div>

    <div class="panel">
      <div class="panel-head">
        <h3 class="panel-title">各学会人数</h3>
        <el-button
          text
          size="small"
          @click="router.push({ path: '/clubs', query: { tab: 'statistics' } })"
        >
          查看统计
        </el-button>
      </div>
      <el-table v-loading="loading" :data="clubStats" border stripe empty-text="暂无学会数据">
        <el-table-column prop="club_id" label="学会编号" width="120" />
        <el-table-column prop="club_name" label="学会名称" min-width="200" />
        <el-table-column label="人数" width="90" align="right">
          <template #default="{ row }">{{ row.student_count }}</template>
        </el-table-column>
      </el-table>
    </div>

    <div class="panel">
      <div class="panel-head">
        <h3 class="panel-title">各系人数</h3>
        <el-button text size="small" @click="router.push('/departments')">查看系列表</el-button>
      </div>
      <el-table v-loading="loading" :data="deptStats" border stripe empty-text="暂无系数据">
        <el-table-column prop="dept_id" label="系号" width="120" />
        <el-table-column prop="dept_name" label="系名" min-width="200" />
        <el-table-column label="人数" width="90" align="right">
          <template #default="{ row }">{{ row.student_count }}</template>
        </el-table-column>
      </el-table>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { getStudents } from '@/api/students'
import { getClasses } from '@/api/classes'
import { getAllDepartments } from '@/api/departments'
import { getClubs, getClubStatistics } from '@/api/clubs'

const router = useRouter()

const loading = ref(false)
const counts = ref({ students: 0, classes: 0, departments: 0, clubs: 0 })
const clubStats = ref([])
const deptStats = ref([])

const statCards = computed(() => [
  { key: 'students', label: '学生总数', value: counts.value.students, unit: '人', to: '/students' },
  { key: 'classes', label: '班级总数', value: counts.value.classes, unit: '个', to: '/classes' },
  { key: 'departments', label: '系总数', value: counts.value.departments, unit: '个', to: '/departments' },
  { key: 'clubs', label: '学会总数', value: counts.value.clubs, unit: '个', to: '/clubs' },
])

async function loadAll() {
  loading.value = true
  try {
    const [s, c, d, cl] = await Promise.all([
      getStudents({ page: 1, page_size: 1 }).catch(() => null),
      getClasses({ page: 1, page_size: 1 }).catch(() => null),
      getAllDepartments().catch(() => []),
      getClubs({ page: 1, page_size: 1 }).catch(() => null),
    ])
    counts.value = {
      students: Number(s?.total || 0),
      classes: Number(c?.total || 0),
      departments: Array.isArray(d) ? d.length : 0,
      clubs: Number(cl?.total || 0),
    }
    deptStats.value = Array.isArray(d) ? d : []
    clubStats.value = (await getClubStatistics().catch(() => [])) || []
  } finally {
    loading.value = false
  }
}

onMounted(loadAll)
</script>

<style scoped>
.stat-row {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 12px;
  margin-bottom: 12px;
}

.stat-item {
  background: var(--c-surface);
  border: 1px solid var(--c-border);
  border-radius: var(--radius);
  padding: 14px 16px;
  cursor: pointer;
  transition: border-color var(--transition);
}

.stat-item:hover {
  border-color: var(--c-border-strong);
}

.stat-label {
  font-size: 12px;
  color: var(--c-text-secondary);
  margin-bottom: 6px;
}

.stat-value {
  font-size: 22px;
  font-weight: 600;
  line-height: 1.2;
}

.stat-unit {
  font-size: 12px;
  font-weight: 400;
  color: var(--c-text-secondary);
  margin-left: 3px;
}

@media (max-width: 900px) {
  .stat-row {
    grid-template-columns: repeat(2, 1fr);
  }
}
</style>