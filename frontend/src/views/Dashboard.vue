<template>
  <div class="page">
    <div class="page-header">
      <div>
        <h2 class="page-title">系统首页</h2>
        <p class="page-desc">
          学生管理系统总览。数据来自后端各列表接口的 <code>total</code> 与学会人数统计视图。
        </p>
      </div>
      <el-button :loading="loading" @click="loadAll">
        <el-icon><Refresh /></el-icon>
        <span>刷新数据</span>
      </el-button>
    </div>

    <!-- 统计卡片 -->
    <el-row :gutter="16">
      <el-col v-for="card in statCards" :key="card.key" :xs="24" :sm="12" :lg="6">
        <div class="stat-card" :class="`stat-card--${card.theme}`" @click="card.to && router.push(card.to)">
          <div class="stat-icon">
            <el-icon :size="26"><component :is="card.icon" /></el-icon>
          </div>
          <div class="stat-body">
            <div class="stat-label">{{ card.label }}</div>
            <div class="stat-value">
              <span v-if="loading && !loaded">—</span>
              <span v-else>{{ card.value }}</span>
              <span class="stat-unit">{{ card.unit }}</span>
            </div>
          </div>
        </div>
      </el-col>
    </el-row>

    <el-row :gutter="16" style="margin-top: 16px">
      <!-- 各学会人数 -->
      <el-col :xs="24" :lg="12">
        <div class="card">
          <div class="toolbar" style="margin-bottom: 12px">
            <h3 class="card-title" style="margin: 0">
              <el-icon><DataAnalysis /></el-icon>
              <span>各学会人数（视图 v_ClubStudentCount）</span>
            </h3>
          </div>
          <el-table
            v-loading="loading"
            :data="clubStats"
            border
            stripe
            empty-text="暂无学会数据"
            max-height="320"
          >
            <el-table-column prop="club_id" label="学会编号" width="110" />
            <el-table-column prop="club_name" label="学会名称" min-width="140" />
            <el-table-column label="人数" width="100" align="center">
              <template #default="{ row }">
                <el-tag :type="row.student_count > 0 ? 'primary' : 'info'" effect="light" round>
                  {{ row.student_count }}
                </el-tag>
              </template>
            </el-table-column>
          </el-table>
        </div>
      </el-col>

      <!-- 各系人数 -->
      <el-col :xs="24" :lg="12">
        <div class="card">
          <h3 class="card-title">
            <el-icon><OfficeBuilding /></el-icon>
            <span>各系人数（触发器维护）</span>
          </h3>
          <el-table
            v-loading="loading"
            :data="deptStats"
            border
            stripe
            empty-text="暂无系数据"
            max-height="320"
          >
            <el-table-column prop="dept_id" label="系号" width="110" />
            <el-table-column prop="dept_name" label="系名" min-width="180" />
            <el-table-column label="人数" width="100" align="center">
              <template #default="{ row }">
                <el-tag type="primary" effect="light" round>{{ row.student_count }}</el-tag>
              </template>
            </el-table-column>
          </el-table>
        </div>
      </el-col>
    </el-row>

    <!-- 快捷入口 -->
    <div class="card">
      <h3 class="card-title">
        <el-icon><Star /></el-icon>
        <span>高级数据库对象功能</span>
      </h3>
      <div class="shortcut-grid">
        <div class="shortcut" @click="router.push('/clubs/statistics')">
          <el-icon :size="22"><DataAnalysis /></el-icon>
          <div>
            <div class="shortcut-title">学会人数统计</div>
            <div class="shortcut-desc">读取视图 v_ClubStudentCount</div>
          </div>
        </div>
        <div class="shortcut" @click="router.push('/classes/change-id')">
          <el-icon :size="22"><Switch /></el-icon>
          <div>
            <div class="shortcut-title">班号修改</div>
            <div class="shortcut-desc">调用存储过程 sp_ChangeClassID</div>
          </div>
        </div>
        <div class="shortcut" @click="router.push('/departments/check-count')">
          <el-icon :size="22"><Checked /></el-icon>
          <div>
            <div class="shortcut-title">系人数核验</div>
            <div class="shortcut-desc">游标存储过程 sp_CheckDepartmentCount</div>
          </div>
        </div>
        <div class="shortcut" @click="router.push('/students')">
          <el-icon :size="22"><User /></el-icon>
          <div>
            <div class="shortcut-title">学生管理</div>
            <div class="shortcut-desc">触发学生触发器维护人数</div>
          </div>
        </div>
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
import { getClubs, getClubStatistics } from '@/api/clubs'

const router = useRouter()

const loading = ref(false)
const loaded = ref(false)

const counts = ref({ students: 0, classes: 0, departments: 0, clubs: 0 })
const clubStats = ref([])
const deptStats = ref([])

const statCards = computed(() => [
  {
    key: 'students',
    label: '学生总数',
    value: counts.value.students,
    unit: '人',
    icon: 'User',
    theme: 'blue',
    to: '/students',
  },
  {
    key: 'classes',
    label: '班级总数',
    value: counts.value.classes,
    unit: '个',
    icon: 'School',
    theme: 'green',
    to: '/classes',
  },
  {
    key: 'departments',
    label: '系总数',
    value: counts.value.departments,
    unit: '个',
    icon: 'OfficeBuilding',
    theme: 'orange',
    to: '/departments',
  },
  {
    key: 'clubs',
    label: '学会总数',
    value: counts.value.clubs,
    unit: '个',
    icon: 'Flag',
    theme: 'purple',
    to: '/clubs',
  },
])

async function loadAll() {
  loading.value = true
  try {
    // 用 page_size=1 只取 total，比较轻量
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

    clubStats.value = await getClubStatistics().catch(() => [])
    loaded.value = true
  } finally {
    loading.value = false
  }
}

onMounted(loadAll)
</script>

<style scoped>
.stat-card {
  display: flex;
  align-items: center;
  gap: 14px;
  background: #fff;
  border: 1px solid var(--sms-border);
  border-radius: 12px;
  padding: 18px;
  margin-bottom: 16px;
  cursor: pointer;
  transition: transform 0.15s ease, box-shadow 0.15s ease;
}

.stat-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 6px 18px rgba(31, 41, 55, 0.08);
}

.stat-icon {
  width: 52px;
  height: 52px;
  border-radius: 12px;
  display: flex;
  align-items: center;
  justify-content: center;
  color: #fff;
  flex-shrink: 0;
}

.stat-card--blue .stat-icon {
  background: linear-gradient(135deg, #4b7bec, #2f5fd0);
}
.stat-card--green .stat-icon {
  background: linear-gradient(135deg, #38c172, #1f9d55);
}
.stat-card--orange .stat-icon {
  background: linear-gradient(135deg, #f6993f, #e07b26);
}
.stat-card--purple .stat-icon {
  background: linear-gradient(135deg, #9561e2, #7e3ff2);
}

.stat-label {
  color: var(--sms-text-muted);
  font-size: 13px;
  margin-bottom: 4px;
}

.stat-value {
  font-size: 26px;
  font-weight: 700;
  line-height: 1.1;
}

.stat-unit {
  font-size: 13px;
  font-weight: 400;
  color: var(--sms-text-muted);
  margin-left: 3px;
}

.shortcut-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(240px, 1fr));
  gap: 12px;
}

.shortcut {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 14px 16px;
  border: 1px solid var(--sms-border);
  border-radius: 10px;
  cursor: pointer;
  transition: all 0.15s ease;
  color: var(--sms-primary);
}

.shortcut:hover {
  border-color: var(--sms-primary);
  background: #f5f8ff;
}

.shortcut-title {
  font-weight: 600;
  font-size: 14px;
  color: var(--sms-text);
}

.shortcut-desc {
  font-size: 12px;
  color: var(--sms-text-muted);
  margin-top: 2px;
}

code {
  background: #eef2ff;
  color: #3346b0;
  padding: 1px 5px;
  border-radius: 4px;
  font-size: 12px;
}
</style>