<template>
  <div class="page">
    <div class="page-head">
      <div>
        <h1 class="page-title">系统首页</h1>
      </div>
      <el-button :loading="loading" @click="loadAll">刷新</el-button>
    </div>

    <div class="stat-row">
      <div
        v-for="card in statCards"
        :key="card.key"
        class="stat-item"
        @click="card.to && router.push(card.to)"
      >
        <div class="stat-label">{{ card.label }}</div>
        <div class="stat-value">{{ card.value }}<span class="stat-unit">{{ card.unit }}</span></div>
      </div>
    </div>

    <div class="entry-row">
      <div
        v-for="entry in entries"
        :key="entry.title"
        class="entry"
        @click="router.push(entry.to)"
      >
        <div class="entry-title">{{ entry.title }}</div>
        <div class="entry-desc">{{ entry.desc }}</div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { getStudents } from '@/api/students'
import { getClasses } from '@/api/classes'
import { getAllDepartments } from '@/api/departments'
import { getClubs } from '@/api/clubs'

const router = useRouter()

const loading = ref(false)
const counts = ref({ students: 0, classes: 0, departments: 0, clubs: 0 })

const statCards = computed(() => [
  { key: 'students', label: '学生总数', value: counts.value.students, unit: '人', to: '/students' },
  { key: 'classes', label: '班级总数', value: counts.value.classes, unit: '个', to: '/classes' },
  { key: 'departments', label: '系总数', value: counts.value.departments, unit: '个', to: '/departments' },
  { key: 'clubs', label: '学会总数', value: counts.value.clubs, unit: '个', to: '/clubs' },
])

const entries = [
  { title: '学生管理', desc: '查询、新增、修改、删除学生', to: '/students' },
  { title: '班级管理', desc: '班级信息维护、班号修改', to: '/classes' },
  { title: '系管理', desc: '系信息维护、系人数核验', to: '/departments' },
  { title: '学会管理', desc: '学会信息维护、学会人数统计', to: '/clubs' },
]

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
  margin-bottom: 16px;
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

.entry-row {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 12px;
}

.entry {
  background: var(--c-surface);
  border: 1px solid var(--c-border);
  border-radius: var(--radius);
  padding: 14px 16px;
  cursor: pointer;
  transition: border-color var(--transition);
}

.entry:hover {
  border-color: var(--c-border-strong);
}

.entry-title {
  font-size: 14px;
  font-weight: 600;
  margin-bottom: 4px;
}

.entry-desc {
  font-size: 12px;
  color: var(--c-text-secondary);
  line-height: 1.5;
}

@media (max-width: 900px) {
  .stat-row,
  .entry-row {
    grid-template-columns: repeat(2, 1fr);
  }
}
</style>