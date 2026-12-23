<template>
  <div class="page">
    <div class="page-head">
      <div>
        <h1 class="page-title">学会管理</h1>
        <p class="page-sub">
          学会基本信息维护；人数由视图 v_ClubStudentCount 实时统计。
        </p>
      </div>
      <el-button v-if="activeTab === 'list'" type="primary" @click="openCreate">
        <el-icon><Plus /></el-icon>
        <span>新增学会</span>
      </el-button>
      <el-button v-else :loading="statsLoading" @click="loadStatistics">
        <el-icon><Refresh /></el-icon>
        <span>刷新</span>
      </el-button>
    </div>

    <el-tabs v-model="activeTab" class="page-tabs">
      <!-- ============ 学会列表 ============ -->
      <el-tab-pane label="学会列表" name="list">
        <div class="filter-bar">
          <el-input
            v-model="query.keyword"
            placeholder="按学会号或学会名搜索"
            clearable
            @keyup.enter="reload(true)"
            @clear="reload(true)"
          />
          <el-button @click="reload(true)">查询</el-button>
          <el-button text class="refresh-btn" @click="reload(false)">刷新</el-button>
        </div>

        <div class="panel">
      <el-table
        v-loading="loading"
        :data="rows"
        border
        stripe
        empty-text="暂无学会数据"
        style="width: 100%"
      >
        <el-table-column prop="club_id" label="学会编号" width="110" />
        <el-table-column prop="club_name" label="学会名称" min-width="180" />
        <el-table-column label="成立年份" width="90" align="center">
          <template #default="{ row }">{{ row.establish_year ?? '—' }}</template>
        </el-table-column>
        <el-table-column label="学会地点" min-width="160">
          <template #default="{ row }">
            <span v-if="row.location">{{ row.location }}</span>
            <span v-else class="muted">—</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="150" align="right" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" size="small" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" size="small" @click="confirmDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

          <div class="pager">
            <el-pagination
              v-model:current-page="query.page"
              v-model:page-size="query.page_size"
              :page-sizes="[10, 20, 50, 100]"
              :total="total"
              layout="total, sizes, prev, pager, next, jumper"
              background
              @current-change="reload(false)"
              @size-change="reload(true)"
            />
          </div>
        </div>
      </el-tab-pane>

      <!-- ============ 学会人数统计（原独立页面，并入此处） ============ -->
      <el-tab-pane label="学会人数统计" name="statistics">
        <el-alert
          v-if="statsError"
          type="error"
          :closable="false"
          show-icon
          :title="statsStale ? '刷新失败，以下为上一次成功加载的数据' : statsError"
          style="margin-bottom: 12px"
        >
          <template #default>
            <el-button link type="primary" size="small" @click="loadStatistics">重试</el-button>
          </template>
        </el-alert>

        <div class="panel">
          <el-table
            v-loading="statsLoading"
            :data="statsRows"
            border
            stripe
            row-key="club_id"
            empty-text="暂无学会数据"
            style="width: 100%"
          >
            <el-table-column prop="club_id" label="学会编号" width="130" />
            <el-table-column prop="club_name" label="学会名称" min-width="220" />
            <el-table-column label="学生人数" width="120" align="right">
              <template #default="{ row }">
                <span :class="{ 'count-zero': Number(row.student_count) === 0 }">
                  {{ row.student_count ?? 0 }}
                </span>
              </template>
            </el-table-column>
          </el-table>

          <p v-if="statsLoaded && !statsError" class="stats-foot">
            共 {{ statsRows.length }} 个学会，其中 {{ emptyCount }} 个没有成员；入会人次
            {{ totalMembers }}。
          </p>
        </div>
      </el-tab-pane>
    </el-tabs>

    <el-dialog
      v-model="dialogVisible"
      :title="isEdit ? '编辑学会' : '新增学会'"
      width="520px"
      :close-on-click-modal="false"
      @closed="resetForm"
    >
      <el-form ref="formRef" :model="form" :rules="rules" label-width="100px">
        <el-form-item label="学会编号" prop="club_id">
          <el-input
            v-model="form.club_id"
            :disabled="isEdit"
            placeholder="例如 CL01"
            maxlength="20"
          />
        </el-form-item>
        <el-form-item label="学会名称" prop="club_name">
          <el-input v-model="form.club_name" placeholder="学会名称" maxlength="100" />
        </el-form-item>
        <el-form-item label="成立年份" prop="establish_year">
          <el-input-number
            v-model="form.establish_year"
            :min="1900"
            :max="2200"
            :value-on-clear="null"
            controls-position="right"
            placeholder="可为空"
            style="width: 100%"
          />
        </el-form-item>
        <el-form-item label="学会地点" prop="location">
          <el-input
            v-model="form.location"
            placeholder="可为空，例如 体育馆"
            maxlength="200"
            clearable
          />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="submitting" @click="submit">
          {{ isEdit ? '保存' : '确定' }}
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { createClub, deleteClub, getClubs, getClubStatistics, updateClub } from '@/api/clubs'

const route = useRoute()

// 当前标签页：list（学会列表）| statistics（学会人数统计）
const activeTab = ref('list')

const loading = ref(false)
const submitting = ref(false)
const rows = ref([])
const total = ref(0)

// 学会人数统计（原独立页面数据）
const statsLoading = ref(false)
const statsLoaded = ref(false)
const statsStale = ref(false)
const statsError = ref('')
const statsRows = ref([])
const emptyCount = computed(
  () => statsRows.value.filter((i) => Number(i.student_count) === 0).length,
)
const totalMembers = computed(() =>
  statsRows.value.reduce((sum, i) => sum + (Number(i.student_count) || 0), 0),
)

const query = reactive({ page: 1, page_size: 10, keyword: '' })

const dialogVisible = ref(false)
const isEdit = ref(false)
const formRef = ref(null)
const editingId = ref('')

const form = reactive({
  club_id: '',
  club_name: '',
  establish_year: null,
  location: '',
})

const rules = {
  club_id: [
    { required: true, message: '请输入学会编号', trigger: 'blur' },
    { max: 20, message: '学会编号最长 20 个字符', trigger: 'blur' },
  ],
  club_name: [
    { required: true, message: '请输入学会名称', trigger: 'blur' },
    { max: 100, message: '学会名称最长 100 个字符', trigger: 'blur' },
  ],
}

async function reload(resetPage = false) {
  if (resetPage) query.page = 1
  loading.value = true
  try {
    const params = { page: query.page, page_size: query.page_size }
    if (query.keyword) params.keyword = query.keyword
    const data = await getClubs(params)
    rows.value = Array.isArray(data?.items) ? data.items : []
    total.value = Number(data?.total || 0)
  } catch {
    rows.value = []
    total.value = 0
  } finally {
    loading.value = false
  }
}

function resetForm() {
  editingId.value = ''
  form.club_id = ''
  form.club_name = ''
  form.establish_year = null
  form.location = ''
  formRef.value?.clearValidate()
}

function openCreate() {
  isEdit.value = false
  resetForm()
  dialogVisible.value = true
}

function openEdit(row) {
  isEdit.value = true
  editingId.value = row.club_id
  form.club_id = row.club_id
  form.club_name = row.club_name
  form.establish_year = row.establish_year ?? null
  form.location = row.location || ''
  dialogVisible.value = true
}

async function submit() {
  const valid = await formRef.value?.validate().catch(() => false)
  if (!valid) return
  submitting.value = true
  const base = {
    club_name: form.club_name,
    establish_year: form.establish_year,
    location: form.location ? form.location : null,
  }
  try {
    if (isEdit.value) {
      await updateClub(editingId.value, base)
      ElMessage.success('修改成功')
    } else {
      await createClub({ club_id: form.club_id, ...base })
      ElMessage.success('新增成功')
    }
    dialogVisible.value = false
    await reload(false)
  } catch {
    /* 全局已提示 */
  } finally {
    submitting.value = false
  }
}

async function confirmDelete(row) {
  try {
    await ElMessageBox.confirm(
      `确定删除学会 ${row.club_id}（${row.club_name}）吗？该学会的入会记录会一并删除。`,
      '删除确认',
      { type: 'warning', confirmButtonText: '删除', cancelButtonText: '取消' },
    )
  } catch {
    return
  }
  try {
    await deleteClub(row.club_id)
    ElMessage.success('删除成功')
    if (rows.value.length === 1 && query.page > 1) query.page -= 1
    await reload(false)
  } catch {
    /* 全局已提示 */
  }
}

/** 学会人数统计（读取视图 v_ClubStudentCount） */
async function loadStatistics() {
  statsLoading.value = true
  try {
    const data = await getClubStatistics()
    statsRows.value = Array.isArray(data) ? data : []
    statsError.value = ''
    statsStale.value = false
    statsLoaded.value = true
  } catch (e) {
    statsError.value = e?.response?.data?.message || '加载学会统计失败'
    if (statsRows.value.length > 0) statsStale.value = true
  } finally {
    statsLoading.value = false
  }
}

/** 根据路由 ?tab= 决定显示哪个标签页 */
function applyRouteTab() {
  const tab = route.query.tab
  if (tab === 'statistics') {
    activeTab.value = 'statistics'
    loadStatistics()
  } else {
    activeTab.value = 'list'
  }
}

onMounted(() => {
  applyRouteTab()
  reload(true)
})

// 同一页面内地址栏 ?tab= 变化时切换标签（如从旧地址重定向过来）
watch(
  () => route.query.tab,
  (tab) => {
    if (tab === 'statistics') {
      activeTab.value = 'statistics'
      loadStatistics()
    } else if (tab !== undefined) {
      activeTab.value = 'list'
    }
  },
)
</script>

<style scoped>
.refresh-btn {
  margin-left: auto;
}

.page-tabs {
  margin-top: -4px;
}

.page-tabs :deep(.el-tabs__header) {
  margin-bottom: 14px;
}

.page-tabs :deep(.el-tabs__item) {
  font-size: 13px;
  height: 38px;
  line-height: 38px;
}

.count-zero {
  color: var(--c-text-disabled);
}

.stats-foot {
  margin: 12px 0 0;
  font-size: 12px;
  color: var(--c-text-secondary);
}
</style>