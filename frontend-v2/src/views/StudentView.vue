<template>
  <div class="page">
    <div class="page-head">
      <div>
        <h1 class="page-title">学生列表</h1>
        <p class="page-sub">
          新增、修改、删除后，班级与系的人数由数据库触发器自动维护。
        </p>
      </div>
      <el-button type="primary" @click="openCreate">
        <el-icon><Plus /></el-icon>
        <span>新增学生</span>
      </el-button>
    </div>

    <div class="filter-bar">
      <el-input
        v-model="query.keyword"
        placeholder="按学号或姓名搜索"
        clearable
        @keyup.enter="reload(true)"
        @clear="reload(true)"
      />
      <el-select
        v-model="query.class_id"
        placeholder="按班级筛选"
        clearable
        filterable
        @change="reload(true)"
      >
        <el-option
          v-for="c in classOptions"
          :key="c.class_id"
          :label="`${c.class_id} · ${c.major_name} · ${c.enrollment_year}`"
          :value="c.class_id"
        />
      </el-select>
      <el-button @click="reload(true)">查询</el-button>
      <el-button text class="refresh-btn" @click="reload(false)">刷新</el-button>
    </div>

    <div v-if="query.class_id" class="filter-active">
      <el-tag closable size="small" effect="plain" @close="clearFilter">
        当前班级：{{ query.class_id }}
        <template v-if="classInfo(query.class_id)">
          （{{ classInfo(query.class_id).major_name }} {{ classInfo(query.class_id).enrollment_year }}）
        </template>
      </el-tag>
      <span>共 {{ total }} 名学生</span>
      <el-button link type="primary" size="small" @click="clearFilter">清除筛选</el-button>
    </div>

    <div class="panel">
      <el-table
        v-loading="loading"
        :data="rows"
        border
        stripe
        empty-text="暂无学生数据"
        style="width: 100%"
      >
        <el-table-column prop="student_id" label="学号" width="110" />
        <el-table-column prop="student_name" label="姓名" width="110" />
        <el-table-column label="年龄" width="70" align="center">
          <template #default="{ row }">
            {{ row.age === null || row.age === undefined ? '—' : row.age }}
          </template>
        </el-table-column>
        <el-table-column label="所属班级" min-width="180">
          <template #default="{ row }">
            <span class="mono">{{ row.class_id }}</span>
            <span v-if="classInfo(row.class_id)" class="muted">
              · {{ classInfo(row.class_id).major_name }}
              {{ classInfo(row.class_id).enrollment_year }}
            </span>
          </template>
        </el-table-column>
        <el-table-column label="所属系" min-width="160">
          <template #default="{ row }">
            <span class="mono">{{ deptIdOf(row) || '—' }}</span>
            <span v-if="deptNameOf(row)" class="muted"> · {{ deptNameOf(row) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="宿舍区" width="150">
          <template #default="{ row }">
            <span>{{ dormAreaOf(row) || '—' }}</span>
            <span v-if="isOverride(row)" class="text-warn"> 特殊</span>
            <span v-else class="muted"> 默认</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="170" align="right" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" size="small" @click="openDetail(row)">
              详情
            </el-button>
            <el-button link type="primary" size="small" @click="openEdit(row)">
              编辑
            </el-button>
            <el-button link type="danger" size="small" @click="confirmDelete(row)">
              删除
            </el-button>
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

    <!-- 新增 / 编辑 -->
    <el-dialog
      v-model="dialogVisible"
      :title="isEdit ? '编辑学生' : '新增学生'"
      width="520px"
      :close-on-click-modal="false"
      @closed="resetForm"
    >
      <el-form ref="formRef" :model="form" :rules="rules" label-width="100px">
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
          <el-select v-model="form.class_id" filterable placeholder="请选择班级" style="width: 100%">
            <el-option
              v-for="c in classOptions"
              :key="c.class_id"
              :label="`${c.class_id} · ${c.major_name} · 当前 ${c.student_count} 人`"
              :value="c.class_id"
            />
          </el-select>
          <div v-if="isEdit" class="form-hint">修改所属班级即转班，人数由触发器自动调整。</div>
        </el-form-item>
        <el-form-item label="宿舍区" prop="dorm_area_override">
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
          {{ isEdit ? '保存' : '确定' }}
        </el-button>
      </template>
    </el-dialog>

    <!-- 详情：学生 → 班级 → 系 一次看全 -->
    <el-dialog
      v-model="detailVisible"
      title="学生详情"
      width="560px"
      :close-on-click-modal="false"
    >
      <div v-if="detailRow" class="detail">
        <section class="detail-group">
          <h3 class="detail-title">基本信息</h3>
          <dl class="detail-list">
            <dt>学号</dt>
            <dd class="mono">{{ detailRow.student_id }}</dd>
            <dt>姓名</dt>
            <dd>{{ detailRow.student_name }}</dd>
            <dt>年龄</dt>
            <dd>{{ detailRow.age === null || detailRow.age === undefined ? '—' : detailRow.age }}</dd>
            <dt>宿舍区</dt>
            <dd>
              {{ dormAreaOf(detailRow) || '—' }}
              <el-tag
                v-if="isOverride(detailRow)"
                size="small"
                type="warning"
                effect="plain"
              >
                个人设置
              </el-tag>
              <el-tag v-else size="small" type="info" effect="plain">继承系默认</el-tag>
            </dd>
          </dl>
        </section>

        <section class="detail-group">
          <h3 class="detail-title">所属班级</h3>
          <dl class="detail-list">
            <dt>班号</dt>
            <dd class="mono">{{ detailRow.class_id }}</dd>
            <dt>专业</dt>
            <dd>{{ classInfo(detailRow.class_id)?.major_name || '—' }}</dd>
            <dt>入学年份</dt>
            <dd>{{ classInfo(detailRow.class_id)?.enrollment_year ?? '—' }}</dd>
            <dt>班级人数</dt>
            <dd>{{ classInfo(detailRow.class_id)?.student_count ?? '—' }} 人</dd>
          </dl>
        </section>

        <section class="detail-group">
          <h3 class="detail-title">所属系</h3>
          <dl class="detail-list">
            <dt>系号</dt>
            <dd class="mono">{{ deptIdOf(detailRow) || '—' }}</dd>
            <dt>系名称</dt>
            <dd>{{ deptNameOf(detailRow) || '—' }}</dd>
            <dt>办公室</dt>
            <dd>{{ deptInfo(detailRow)?.office_location || '—' }}</dd>
            <dt>系人数</dt>
            <dd>{{ deptInfo(detailRow)?.student_count ?? '—' }} 人</dd>
            <dt>系默认宿舍区</dt>
            <dd>{{ deptInfo(detailRow)?.dorm_area || '—' }}</dd>
          </dl>
        </section>

        <p class="detail-source">
          宿舍区来源：
          <template v-if="isOverride(detailRow)">
            学生个人设置（DormAreaOverride = {{ detailRow.dorm_area_override }}）
          </template>
          <template v-else>
            沿 Student → Class → Department 取系默认值
          </template>
        </p>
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

const detailVisible = ref(false)
const detailRow = ref(null)

const query = reactive({ page: 1, page_size: 10, keyword: '', class_id: '' })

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

function classInfo(classId) {
  return classOptions.value.find((c) => c.class_id === classId) || null
}

function deptIdOf(row) {
  return classInfo(row?.class_id)?.dept_id || ''
}

function deptInfo(row) {
  const deptId = deptIdOf(row)
  return deptId ? deptOptions.value.find((d) => d.dept_id === deptId) || null : null
}

function deptNameOf(row) {
  return deptInfo(row)?.dept_name || ''
}

function isOverride(row) {
  return Boolean(row?.dorm_area_override)
}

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
    /* 全局已提示 */
  }
}

async function loadDepartments() {
  try {
    deptOptions.value = await getAllDepartments()
  } catch {
    /* 全局已提示 */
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
      ElMessage.success('修改成功')
    } else {
      await createStudent({ student_id: form.student_id, ...buildPayload() })
      ElMessage.success('新增成功')
    }
    dialogVisible.value = false
    await Promise.all([reload(false), loadClasses()])
  } catch {
    /* 全局已提示 */
  } finally {
    submitting.value = false
  }
}

async function confirmDelete(row) {
  try {
    await ElMessageBox.confirm(
      `确定删除学生 ${row.student_id}（${row.student_name}）吗？该生的入会记录会一并删除。`,
      '删除确认',
      { type: 'warning', confirmButtonText: '删除', cancelButtonText: '取消' },
    )
  } catch {
    return
  }
  try {
    await deleteStudent(row.student_id)
    ElMessage.success('删除成功')
    if (rows.value.length === 1 && query.page > 1) query.page -= 1
    await Promise.all([reload(false), loadClasses()])
  } catch {
    /* 全局已提示 */
  }
}

/** 从路由 query 读取筛选（班级页跳转过来时带 class_id） */
function applyRouteQuery() {
  const q = route.query
  query.class_id = typeof q.class_id === 'string' ? q.class_id : ''
  query.keyword = typeof q.keyword === 'string' ? q.keyword : ''
  query.page = 1
}

function clearFilter() {
  query.keyword = ''
  query.class_id = ''
  query.page = 1
  router.replace({ path: '/students' })
  reload(true)
}

onMounted(async () => {
  applyRouteQuery()
  await Promise.all([loadClasses(), loadDepartments()])
  await reload(true)
})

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
.refresh-btn {
  margin-left: auto;
}

.text-warn {
  color: var(--c-warning);
  font-size: 12px;
}

.form-hint {
  margin-top: 4px;
  font-size: 12px;
  color: var(--c-text-secondary);
  line-height: 1.5;
}

/* 详情：用分割线分组，不套卡片 */
.detail-group + .detail-group {
  margin-top: 14px;
  padding-top: 14px;
  border-top: 1px solid var(--c-border);
}

.detail-title {
  margin: 0 0 8px;
  font-size: 13px;
  font-weight: 600;
  color: var(--c-text);
}

.detail-list {
  display: grid;
  grid-template-columns: 92px 1fr;
  gap: 6px 12px;
  margin: 0;
  font-size: 13px;
  line-height: 1.6;
}

.detail-list dt {
  color: var(--c-text-secondary);
}

.detail-list dd {
  margin: 0;
  color: var(--c-text);
  word-break: break-all;
}

.detail-source {
  margin: 14px 0 0;
  padding-top: 12px;
  border-top: 1px solid var(--c-border);
  font-size: 12px;
  color: var(--c-text-secondary);
  line-height: 1.6;
}
</style>