<template>
  <div class="page">
    <div class="page-header">
      <div>
        <h2 class="page-title">学生管理</h2>
        <p class="page-desc">
          新增 / 修改（含转班）/ 删除学生后，所在班级与所属系的人数由数据库触发器
          <code>trg_Student_*</code> 自动维护，本页面只展示接口返回的人数。
          点击「详情」可一次查看该学生的班级、系、宿舍区等完整信息。
        </p>
      </div>
      <el-button type="primary" @click="openCreate">
        <el-icon><Plus /></el-icon>
        <span>新增学生</span>
      </el-button>
    </div>

    <div class="card">
      <div class="toolbar">
        <el-input
          v-model="query.keyword"
          placeholder="按学号或姓名搜索"
          clearable
          style="width: 220px"
          @keyup.enter="reload(true)"
          @clear="reload(true)"
        />
        <el-select
          v-model="query.class_id"
          placeholder="按班级筛选"
          clearable
          filterable
          style="width: 240px"
          @change="reload(true)"
        >
          <el-option
            v-for="c in classOptions"
            :key="c.class_id"
            :label="`${c.class_id} · ${c.major_name} · ${c.enrollment_year}`"
            :value="c.class_id"
          />
        </el-select>
        <el-button @click="reload(true)">
          <el-icon><Search /></el-icon>
          <span>查询</span>
        </el-button>
        <div class="toolbar-spacer" />
        <el-button text @click="reload(false)">
          <el-icon><Refresh /></el-icon>
          <span>刷新</span>
        </el-button>
      </div>

      <!-- 当前筛选条件提示（从班级/学会页跳转过来时显示） -->
      <div v-if="query.class_id" class="filter-bar">
        <el-tag closable type="primary" effect="light" @close="clearFilter">
          当前筛选班级：{{ query.class_id }}
          <template v-if="classLabel(query.class_id)">（{{ classLabel(query.class_id) }}）</template>
        </el-tag>
        <span class="hint">共 {{ total }} 名学生</span>
        <el-button link type="primary" size="small" @click="clearFilter">清除筛选</el-button>
      </div>

      <el-table
        v-loading="loading"
        :data="rows"
        border
        stripe
        empty-text="暂无学生数据"
        style="width: 100%"
      >
        <el-table-column prop="student_id" label="学号" width="130" />
        <el-table-column prop="student_name" label="姓名" width="140" />
        <el-table-column label="年龄" width="90" align="center">
          <template #default="{ row }">
            <span>{{ row.age === null || row.age === undefined ? '—' : row.age }}</span>
          </template>
        </el-table-column>
        <el-table-column label="所属班级" min-width="200">
          <template #default="{ row }">
            <span class="mono">{{ row.class_id }}</span>
            <span class="muted" v-if="classLabel(row.class_id)">
              · {{ classLabel(row.class_id) }}
            </span>
          </template>
        </el-table-column>
        <el-table-column label="所属系" min-width="180">
          <template #default="{ row }">
            <span class="mono">{{ deptIdOf(row) || '—' }}</span>
            <span class="muted" v-if="deptNameOf(row)"> · {{ deptNameOf(row) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="宿舍区" min-width="150">
          <template #default="{ row }">
            <span :class="{ 'dorm-override': isOverride(row) }">
              {{ dormAreaOf(row) || '—' }}
            </span>
            <span v-if="isOverride(row)" class="tag-override">特殊</span>
            <span v-else class="muted">继承系默认</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="200" align="center" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openDetail(row)">详情</el-button>
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" @click="confirmDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pagination-bar">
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

    <!-- 新增 / 编辑对话框 -->
    <el-dialog
      v-model="dialogVisible"
      :title="isEdit ? '编辑学生' : '新增学生'"
      width="520px"
      :close-on-click-modal="false"
      @closed="resetForm"
    >
      <el-form ref="formRef" :model="form" :rules="rules" label-width="110px">
        <el-form-item label="学号" prop="student_id">
          <el-input
            v-model="form.student_id"
            :disabled="isEdit"
            placeholder="例如 S001"
            maxlength="20"
          />
        </el-form-item>
        <el-form-item label="姓名" prop="student_name">
          <el-input v-model="form.student_name" placeholder="学生姓名" maxlength="50" />
        </el-form-item>
        <el-form-item label="年龄" prop="age">
          <el-input-number
            v-model="form.age"
            :min="0"
            :max="150"
            :value-on-clear="null"
            controls-position="right"
            placeholder="可为空"
            style="width: 100%"
          />
        </el-form-item>
        <el-form-item label="所属班级" prop="class_id">
          <el-select
            v-model="form.class_id"
            filterable
            placeholder="请选择班级"
            style="width: 100%"
          >
            <el-option
              v-for="c in classOptions"
              :key="c.class_id"
              :label="`${c.class_id} · ${c.major_name} · 当前 ${c.student_count} 人`"
              :value="c.class_id"
            />
          </el-select>
          <div v-if="isEdit" class="hint">修改所属班级即“转班”，人数由触发器自动调整。</div>
        </el-form-item>
        <el-form-item label="宿舍区覆盖" prop="dorm_area_override">
          <el-input
            v-model="form.dorm_area_override"
            placeholder="留空则继承所属系的默认宿舍区"
            maxlength="100"
            clearable
          />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="submitting" @click="submit">
          {{ isEdit ? '保存修改' : '确定新增' }}
        </el-button>
      </template>
    </el-dialog>

    <!-- 学生详情对话框：一次展示 学生 → 班级 → 系 的完整信息 -->
    <el-dialog
      v-model="detailVisible"
      title="学生详细信息"
      width="720px"
      :close-on-click-modal="false"
    >
      <div v-if="detailRow" class="detail-wrap">
        <!-- 基本信息 -->
        <div class="detail-section">
          <div class="detail-section-title">
            <el-icon><User /></el-icon>
            <span>基本信息</span>
          </div>
          <el-descriptions :column="2" border size="small">
            <el-descriptions-item label="学号">
              <span class="mono">{{ detailRow.student_id }}</span>
            </el-descriptions-item>
            <el-descriptions-item label="姓名">{{ detailRow.student_name }}</el-descriptions-item>
            <el-descriptions-item label="年龄">
              {{ detailRow.age === null || detailRow.age === undefined ? '—' : detailRow.age }}
            </el-descriptions-item>
            <el-descriptions-item label="最终宿舍区">
              <span :class="{ 'dorm-override': isOverride(detailRow) }">
                {{ dormAreaOf(detailRow) || '—' }}
              </span>
              <el-tag v-if="isOverride(detailRow)" size="small" type="warning" effect="plain">
                个人特殊宿舍区
              </el-tag>
              <el-tag v-else size="small" type="info" effect="plain">
                继承所属系默认宿舍区
              </el-tag>
            </el-descriptions-item>
          </el-descriptions>
        </div>

        <!-- 班级信息 -->
        <div class="detail-section">
          <div class="detail-section-title">
            <el-icon><School /></el-icon>
            <span>所属班级信息</span>
          </div>
          <el-descriptions :column="2" border size="small">
            <el-descriptions-item label="班号">
              <span class="mono">{{ detailRow.class_id }}</span>
            </el-descriptions-item>
            <el-descriptions-item label="专业名称">
              {{ classInfo(detailRow.class_id)?.major_name || '—' }}
            </el-descriptions-item>
            <el-descriptions-item label="入学年份">
              {{ classInfo(detailRow.class_id)?.enrollment_year ?? '—' }}
            </el-descriptions-item>
            <el-descriptions-item label="班级人数">
              {{ classInfo(detailRow.class_id)?.student_count ?? '—' }} 人
            </el-descriptions-item>
          </el-descriptions>
        </div>

        <!-- 系信息 -->
        <div class="detail-section">
          <div class="detail-section-title">
            <el-icon><OfficeBuilding /></el-icon>
            <span>所属系信息</span>
          </div>
          <el-descriptions :column="2" border size="small">
            <el-descriptions-item label="系号">
              <span class="mono">{{ deptIdOf(detailRow) || '—' }}</span>
            </el-descriptions-item>
            <el-descriptions-item label="系名称">
              {{ deptNameOf(detailRow) || '—' }}
            </el-descriptions-item>
            <el-descriptions-item label="办公室地点">
              {{ deptInfo(detailRow)?.office_location || '—' }}
            </el-descriptions-item>
            <el-descriptions-item label="系人数">
              {{ deptInfo(detailRow)?.student_count ?? '—' }} 人
            </el-descriptions-item>
            <el-descriptions-item label="系默认宿舍区" :span="2">
              {{ deptInfo(detailRow)?.dorm_area || '—' }}
            </el-descriptions-item>
          </el-descriptions>
        </div>

        <div class="detail-path">
          <span class="detail-path-label">宿舍区来源：</span>
          <template v-if="isOverride(detailRow)">
            学生个人设置 <code>DormAreaOverride</code> = {{ detailRow.dorm_area_override }}
          </template>
          <template v-else>
            沿
            <span class="mono">Student</span> →
            <span class="mono">Class</span> →
            <span class="mono">Department</span>
            取默认值 = {{ deptInfo(detailRow)?.dorm_area || '—' }}
          </template>
        </div>
      </div>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  createStudent,
  deleteStudent,
  getAllStudents,
  getStudents,
  updateStudent,
} from '@/api/students'
import { getAllClasses } from '@/api/classes'
import { getAllDepartments } from '@/api/departments'

const route = useRoute()
const router = useRouter()

const loading = ref(false)
const submitting = ref(false)
const rows = ref([])
const total = ref(0)
const classOptions = ref([])
const deptOptions = ref([])

// 详情对话框
const detailVisible = ref(false)
const detailRow = ref(null)

const query = reactive({
  page: 1,
  page_size: 10,
  keyword: '',
  class_id: '',
})

const dialogVisible = ref(false)
const isEdit = ref(false)
const formRef = ref(null)
const editingId = ref('')

const form = reactive({
  student_id: '',
  student_name: '',
  age: null,
  class_id: '',
  dorm_area_override: '',
})

const rules = {
  student_id: [
    { required: true, message: '请输入学号', trigger: 'blur' },
    { max: 20, message: '学号最长 20 个字符', trigger: 'blur' },
  ],
  student_name: [
    { required: true, message: '请输入姓名', trigger: 'blur' },
    { max: 50, message: '姓名最长 50 个字符', trigger: 'blur' },
  ],
  class_id: [{ required: true, message: '请选择所属班级', trigger: 'change' }],
}

function classLabel(classId) {
  const hit = classOptions.value.find((c) => c.class_id === classId)
  return hit ? `${hit.major_name} ${hit.enrollment_year}` : ''
}

/** 取班级完整信息 */
function classInfo(classId) {
  return classOptions.value.find((c) => c.class_id === classId) || null
}

/** 学生所属系的编号：由 班级 -> 系 关联得到 */
function deptIdOf(row) {
  return classInfo(row?.class_id)?.dept_id || ''
}

/** 学生所属系的完整信息 */
function deptInfo(row) {
  const deptId = deptIdOf(row)
  if (!deptId) return null
  return deptOptions.value.find((d) => d.dept_id === deptId) || null
}

/** 学生所属系的名称 */
function deptNameOf(row) {
  return deptInfo(row)?.dept_name || ''
}

/** 是否使用了个人特殊宿舍区（与系默认不同） */
function isOverride(row) {
  return Boolean(row?.dorm_area_override)
}

/**
 * 学生的最终宿舍区：
 *   有 DormAreaOverride 用它，否则沿 Student -> Class -> Department.DormArea 取系默认值
 */
function dormAreaOf(row) {
  if (!row) return ''
  if (row.dorm_area_override) return row.dorm_area_override
  return deptInfo(row)?.dorm_area || ''
}

function openDetail(row) {
  detailRow.value = row
  detailVisible.value = true
}

async function loadClasses() {
  try {
    classOptions.value = await getAllClasses()
  } catch {
    // 全局拦截器已提示
  }
}

async function loadDepartments() {
  try {
    deptOptions.value = await getAllDepartments()
  } catch {
    // 全局拦截器已提示
  }
}

async function reload(resetPage = false) {
  if (resetPage) query.page = 1
  loading.value = true
  try {
    const params = { page: query.page, page_size: query.page_size }
    if (query.keyword) params.keyword = query.keyword
    if (query.class_id) params.class_id = query.class_id
    const data = await getStudents(params)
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
  form.student_id = ''
  form.student_name = ''
  form.age = null
  form.class_id = ''
  form.dorm_area_override = ''
  formRef.value?.clearValidate()
}

function openCreate() {
  isEdit.value = false
  resetForm()
  dialogVisible.value = true
}

function openEdit(row) {
  isEdit.value = true
  editingId.value = row.student_id
  form.student_id = row.student_id
  form.student_name = row.student_name
  form.age = row.age ?? null
  form.class_id = row.class_id
  form.dorm_area_override = row.dorm_area_override || ''
  dialogVisible.value = true
}

function buildPayload() {
  return {
    student_name: form.student_name,
    age: form.age,
    class_id: form.class_id,
    // 空字符串表示清空该可选字段
    dorm_area_override: form.dorm_area_override ? form.dorm_area_override : null,
  }
}

async function submit() {
  const valid = await formRef.value?.validate().catch(() => false)
  if (!valid) return

  submitting.value = true
  try {
    if (isEdit.value) {
      await updateStudent(editingId.value, buildPayload())
      ElMessage.success('修改成功，班级与系人数已由触发器更新')
    } else {
      await createStudent({ student_id: form.student_id, ...buildPayload() })
      ElMessage.success('新增成功，班级与系人数已由触发器更新')
    }
    dialogVisible.value = false
    await Promise.all([reload(false), loadClasses()])
  } catch {
    // 全局拦截器已展示后端中文提示
  } finally {
    submitting.value = false
  }
}

async function confirmDelete(row) {
  try {
    await ElMessageBox.confirm(
      `确定删除学生 ${row.student_id}（${row.student_name}）吗？该生的入会记录会一并删除，班级与系人数将自动 -1。`,
      '删除确认',
      { type: 'warning', confirmButtonText: '确定删除', cancelButtonText: '取消' },
    )
  } catch {
    return
  }

  try {
    await deleteStudent(row.student_id)
    ElMessage.success('删除成功，班级与系人数已由触发器更新')
    // 删掉当前页最后一条时回退一页
    if (rows.value.length === 1 && query.page > 1) query.page -= 1
    await Promise.all([reload(false), loadClasses()])
  } catch {
    // 全局拦截器已提示
  }
}

/**
 * 从路由 query 读取筛选条件（班级页/学会页跳转过来时带 class_id）。
 * 返回 true 表示 query 中带了筛选条件。
 */
function applyRouteQuery() {
  const q = route.query
  const classId = typeof q.class_id === 'string' ? q.class_id : ''
  query.class_id = classId
  query.keyword = typeof q.keyword === 'string' ? q.keyword : ''
  query.page = 1
  return Boolean(classId || query.keyword)
}

/** 清除筛选条件并同步移除地址栏 query */
function clearFilter() {
  query.keyword = ''
  query.class_id = ''
  query.page = 1
  router.replace({ path: '/students' })
  reload(true)
}

defineExpose({ reload, loadClasses, loadDepartments })

onMounted(async () => {
  applyRouteQuery()
  await Promise.all([loadClasses(), loadDepartments()])
  await reload(true)
})

// 同一页面内地址栏 query 变化（例如从侧栏再次跳转）时，重新应用筛选
watch(
  () => route.query.class_id,
  (val) => {
    if (typeof val === 'string' && val !== query.class_id) {
      query.class_id = val
      query.page = 1
      reload(true)
    }
  },
)
</script>

<style scoped>
.mono {
  font-family: Consolas, Monaco, monospace;
  font-weight: 600;
}

.muted {
  color: var(--sms-text-muted);
  font-size: 12px;
}

code {
  background: #eef2ff;
  color: #3346b0;
  padding: 1px 5px;
  border-radius: 4px;
  font-size: 12px;
}

/* 宿舍区列 */
.dorm-override {
  color: #b45309;
  font-weight: 600;
}

/* 筛选条件提示条 */
.filter-bar {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
  margin-bottom: 12px;
  padding: 8px 12px;
  background: #f5f8ff;
  border: 1px solid #dbe4f7;
  border-radius: 8px;
}

.tag-override {
  display: inline-block;
  margin-left: 6px;
  padding: 0 6px;
  font-size: 11px;
  line-height: 18px;
  color: #b45309;
  background: #fff7e6;
  border: 1px solid #f5d9a8;
  border-radius: 4px;
}

/* 详情对话框 */
.detail-wrap {
  display: flex;
  flex-direction: column;
  gap: 18px;
}

.detail-section-title {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-bottom: 8px;
  font-size: 14px;
  font-weight: 700;
  color: var(--sms-text);
}

.detail-path {
  padding: 10px 14px;
  background: #f7f9ff;
  border: 1px dashed #c8d6f5;
  border-radius: 8px;
  font-size: 13px;
  line-height: 1.8;
  color: #3b4a6b;
}

.detail-path-label {
  font-weight: 600;
  color: var(--sms-text-muted);
}
</style>