<template>
  <div class="page">
    <div class="page-head">
      <div>
        <h1 class="page-title">系管理</h1>
        <p class="page-sub">
          系基本信息维护；人数由触发器维护。人数不一致时可在「系人数核验」中修正。
        </p>
      </div>
      <el-button v-if="activeTab === 'list'" type="primary" @click="openCreate">
        <el-icon><Plus /></el-icon>
        <span>新增系</span>
      </el-button>
      <el-button v-else type="primary" :loading="running" @click="runCheck">
        <el-icon><VideoPlay /></el-icon>
        <span>开始核验</span>
      </el-button>
    </div>

    <el-tabs v-model="activeTab" class="page-tabs">
      <!-- ============ 系列表 ============ -->
      <el-tab-pane label="系列表" name="list">
        <div class="filter-bar">
          <el-input
            v-model="query.keyword"
            placeholder="按系号或系名搜索"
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
        empty-text="暂无系数据"
        style="width: 100%"
      >
        <el-table-column prop="dept_id" label="系号" width="90" />
        <el-table-column prop="dept_name" label="系名称" min-width="180" />
        <el-table-column label="办公室地点" min-width="140">
          <template #default="{ row }">
            <span v-if="row.office_location">{{ row.office_location }}</span>
            <span v-else class="muted">—</span>
          </template>
        </el-table-column>
        <el-table-column label="人数" width="80" align="center">
          <template #default="{ row }">{{ row.student_count }}</template>
        </el-table-column>
        <el-table-column prop="dorm_area" label="默认宿舍区" width="110" />
        <el-table-column label="操作" width="200" align="right" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" size="small" @click="goClasses(row)">班级</el-button>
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

      <!-- ============ 系人数核验（原独立页面，并入此处） ============ -->
      <el-tab-pane label="系人数核验" name="check-count">
        <el-alert
          v-if="checkState === 'empty'"
          type="success"
          :closable="false"
          show-icon
          title="核验完成，所有系人数一致，无需修正"
          style="margin-bottom: 12px"
        />
        <el-alert
          v-else-if="checkState === 'fixed'"
          type="warning"
          :closable="false"
          show-icon
          :title="`核验完成，已自动修正 ${fixList.length} 个系的人数`"
          style="margin-bottom: 12px"
        />

        <div v-if="checkState === 'fixed'" class="panel" style="margin-bottom: 12px">
          <h3 class="panel-title" style="margin-bottom: 12px">被修正的系</h3>
          <el-table :data="fixList" border stripe style="width: 100%">
            <el-table-column prop="dept_id" label="系号" width="110" />
            <el-table-column prop="dept_name" label="系名" min-width="200" />
            <el-table-column label="原人数" width="100" align="right">
              <template #default="{ row }">
                <span class="count-bad">{{ row.original_count }}</span>
              </template>
            </el-table-column>
            <el-table-column label="实际人数" width="100" align="right">
              <template #default="{ row }">
                <span class="count-good">{{ row.actual_count }}</span>
              </template>
            </el-table-column>
            <el-table-column label="变化" width="90" align="right">
              <template #default="{ row }">
                {{ row.actual_count - row.original_count > 0 ? '+' : '' }}{{
                  row.actual_count - row.original_count
                }}
              </template>
            </el-table-column>
          </el-table>
          <p class="hint-text">以上系的 Department.StudentCount 已在数据库中改为实际人数。</p>
        </div>

        <div class="panel">
          <div class="panel-head">
            <h3 class="panel-title">当前各系人数</h3>
            <el-button text size="small" :loading="listLoading" @click="loadAllDepartments">
              刷新
            </el-button>
          </div>
          <el-table
            v-loading="listLoading"
            :data="allDepts"
            border
            stripe
            empty-text="暂无系数据"
            style="width: 100%"
          >
            <el-table-column prop="dept_id" label="系号" width="110" />
            <el-table-column prop="dept_name" label="系名" min-width="200" />
            <el-table-column label="人数（StudentCount）" min-width="160" align="right">
              <template #default="{ row }">{{ row.student_count }}</template>
            </el-table-column>
            <el-table-column prop="dorm_area" label="默认宿舍区" width="120" />
          </el-table>
        </div>

        <div class="panel">
          <h3 class="panel-title" style="margin-bottom: 8px">验证自动修正</h3>
          <p class="hint-text" style="margin: 0 0 8px">
            正常核验结果为空。想演示自动修正，先在 MySQL 中改坏一个系的人数，再点「开始核验」：
          </p>
          <pre class="code-block">UPDATE Department SET StudentCount = 99 WHERE DeptID = 'D01';</pre>
          <p class="hint-text" style="margin: 8px 0 0">
            核验后会返回该系的原人数与实际人数，并把它改回实际值。
          </p>
        </div>
      </el-tab-pane>
    </el-tabs>

    <el-dialog
      v-model="dialogVisible"
      :title="isEdit ? '编辑系' : '新增系'"
      width="520px"
      :close-on-click-modal="false"
      @closed="resetForm"
    >
      <el-form ref="formRef" :model="form" :rules="rules" label-width="100px">
        <el-form-item label="系号" prop="dept_id">
          <el-input
            v-model="form.dept_id"
            :disabled="isEdit"
            placeholder="例如 D01"
            maxlength="20"
          />
        </el-form-item>
        <el-form-item label="系名称" prop="dept_name">
          <el-input v-model="form.dept_name" placeholder="系名称" maxlength="100" />
        </el-form-item>
        <el-form-item label="办公室地点" prop="office_location">
          <el-input
            v-model="form.office_location"
            placeholder="可为空，例如 教学楼A-301"
            maxlength="200"
            clearable
          />
        </el-form-item>
        <el-form-item label="默认宿舍区" prop="dorm_area">
          <el-input v-model="form.dorm_area" placeholder="例如 1号楼" maxlength="100" />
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
import { onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  checkDepartmentCount,
  createDepartment,
  deleteDepartment,
  getAllDepartments,
  getDepartments,
  updateDepartment,
} from '@/api/departments'

const route = useRoute()
const router = useRouter()

// 当前标签页：list（系列表）| check-count（系人数核验）
const activeTab = ref('list')

const loading = ref(false)
const submitting = ref(false)
const rows = ref([])
const total = ref(0)

// 系人数核验（原独立页面数据）
const running = ref(false)
const listLoading = ref(false)
const allDepts = ref([])
const fixList = ref([])
const checkState = ref('idle') // idle | empty | fixed | error

const query = reactive({ page: 1, page_size: 10, keyword: '' })

const dialogVisible = ref(false)
const isEdit = ref(false)
const formRef = ref(null)
const editingId = ref('')

const form = reactive({
  dept_id: '',
  dept_name: '',
  office_location: '',
  dorm_area: '',
})

const rules = {
  dept_id: [
    { required: true, message: '请输入系号', trigger: 'blur' },
    { max: 20, message: '系号最长 20 个字符', trigger: 'blur' },
  ],
  dept_name: [
    { required: true, message: '请输入系名称', trigger: 'blur' },
    { max: 100, message: '系名称最长 100 个字符', trigger: 'blur' },
  ],
  dorm_area: [
    { required: true, message: '请输入默认宿舍区', trigger: 'blur' },
    { max: 100, message: '宿舍区最长 100 个字符', trigger: 'blur' },
  ],
}

async function reload(resetPage = false) {
  if (resetPage) query.page = 1
  loading.value = true
  try {
    const params = { page: query.page, page_size: query.page_size }
    if (query.keyword) params.keyword = query.keyword
    const data = await getDepartments(params)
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
  form.dept_id = ''
  form.dept_name = ''
  form.office_location = ''
  form.dorm_area = ''
  formRef.value?.clearValidate()
}

function openCreate() {
  isEdit.value = false
  resetForm()
  dialogVisible.value = true
}

function openEdit(row) {
  isEdit.value = true
  editingId.value = row.dept_id
  form.dept_id = row.dept_id
  form.dept_name = row.dept_name
  form.office_location = row.office_location || ''
  form.dorm_area = row.dorm_area
  dialogVisible.value = true
}

function goClasses(row) {
  router.push({ path: '/classes', query: { dept_id: row.dept_id } })
}

async function submit() {
  const valid = await formRef.value?.validate().catch(() => false)
  if (!valid) return
  submitting.value = true
  const base = {
    dept_name: form.dept_name,
    office_location: form.office_location ? form.office_location : null,
    dorm_area: form.dorm_area,
  }
  try {
    if (isEdit.value) {
      await updateDepartment(editingId.value, base)
      ElMessage.success('修改成功')
    } else {
      await createDepartment({ dept_id: form.dept_id, ...base })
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
      `确定删除系 ${row.dept_id}（${row.dept_name}）吗？系下还有班级时无法删除。`,
      '删除确认',
      { type: 'warning', confirmButtonText: '删除', cancelButtonText: '取消' },
    )
  } catch {
    return
  }
  try {
    await deleteDepartment(row.dept_id)
    ElMessage.success('删除成功')
    if (rows.value.length === 1 && query.page > 1) query.page -= 1
    await reload(false)
  } catch {
    /* 全局已提示 */
  }
}

/* ---------- 系人数核验（原 CheckDepartment 页面逻辑） ---------- */

async function loadAllDepartments() {
  listLoading.value = true
  try {
    allDepts.value = await getAllDepartments()
  } catch {
    allDepts.value = []
  } finally {
    listLoading.value = false
  }
}

async function runCheck() {
  running.value = true
  try {
    const data = await checkDepartmentCount()
    fixList.value = Array.isArray(data) ? data : []
    checkState.value = fixList.value.length > 0 ? 'fixed' : 'empty'
    if (fixList.value.length > 0) {
      ElMessage.success(`核验完成，已修正 ${fixList.value.length} 个系的人数`)
    } else {
      ElMessage.success('核验完成，所有系人数一致')
    }
    await loadAllDepartments()
    await reload(false)
  } catch {
    checkState.value = 'error'
  } finally {
    running.value = false
  }
}

/** 根据路由 ?tab= 决定显示哪个标签页 */
function applyRouteTab() {
  const tab = route.query.tab
  if (tab === 'check-count') {
    activeTab.value = 'check-count'
    loadAllDepartments()
  } else {
    activeTab.value = 'list'
  }
}

onMounted(() => {
  applyRouteTab()
  reload(true)
})

// 地址栏 ?tab= 变化时切换标签（如从旧地址重定向过来）
watch(
  () => route.query.tab,
  (tab) => {
    if (tab === 'check-count') {
      activeTab.value = 'check-count'
      loadAllDepartments()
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

.hint-text {
  font-size: 12px;
  color: var(--c-text-secondary);
  line-height: 1.6;
}

.count-bad {
  color: var(--c-text-disabled);
  text-decoration: line-through;
}

.count-good {
  color: var(--c-success);
  font-weight: 600;
}

.code-block {
  margin: 0;
  padding: 10px 12px;
  background: #f2f4f7;
  border: 1px solid var(--c-border);
  border-radius: var(--radius-sm);
  font-family: Consolas, 'Courier New', monospace;
  font-size: 12.5px;
  line-height: 1.7;
  overflow-x: auto;
}
</style>