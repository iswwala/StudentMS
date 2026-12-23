<template>
  <div class="page">
    <div class="page-header">
      <div>
        <h2 class="page-title">班级管理</h2>
        <p class="page-desc">
          班级人数 <code>student_count</code> 由触发器维护，只读展示。班级里还有学生时不能删除，
          也不能修改所属系，以免系人数失真。
        </p>
      </div>
      <el-button type="primary" @click="openCreate">
        <el-icon><Plus /></el-icon>
        <span>新增班级</span>
      </el-button>
    </div>

    <div class="card">
      <div class="toolbar">
        <el-input
          v-model="query.keyword"
          placeholder="按班号或专业名称搜索"
          clearable
          style="width: 240px"
          @keyup.enter="reload(true)"
          @clear="reload(true)"
        />
        <el-select
          v-model="query.dept_id"
          placeholder="按系筛选"
          clearable
          filterable
          style="width: 220px"
          @change="reload(true)"
        >
          <el-option
            v-for="d in deptOptions"
            :key="d.dept_id"
            :label="`${d.dept_id} · ${d.dept_name}`"
            :value="d.dept_id"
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

      <!-- 当前筛选条件提示（从系管理页跳转过来时显示） -->
      <div v-if="query.dept_id" class="filter-bar">
        <el-tag closable type="primary" effect="light" @close="clearFilter">
          当前筛选系：{{ query.dept_id }}
          <template v-if="deptLabel(query.dept_id)">（{{ deptLabel(query.dept_id) }}）</template>
        </el-tag>
        <span class="hint">共 {{ total }} 个班级</span>
        <el-button link type="primary" size="small" @click="clearFilter">清除筛选</el-button>
      </div>

      <el-table
        v-loading="loading"
        :data="rows"
        border
        stripe
        empty-text="暂无班级数据"
        style="width: 100%"
      >
        <el-table-column prop="class_id" label="班号" width="130" />
        <el-table-column prop="major_name" label="专业名称" min-width="200" />
        <el-table-column prop="enrollment_year" label="入学年份" width="110" align="center" />
        <el-table-column label="所属系" min-width="200">
          <template #default="{ row }">
            <span class="mono">{{ row.dept_id }}</span>
            <span class="muted" v-if="deptLabel(row.dept_id)">· {{ deptLabel(row.dept_id) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="班级人数" width="120" align="center">
          <template #default="{ row }">
            <el-tag :type="row.student_count > 0 ? 'primary' : 'info'" effect="light" round>
              {{ row.student_count }} 人
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="200" align="center" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="primary" @click="goStudents(row)">查看学生</el-button>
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

    <el-dialog
      v-model="dialogVisible"
      :title="isEdit ? '编辑班级' : '新增班级'"
      width="520px"
      :close-on-click-modal="false"
      @closed="resetForm"
    >
      <el-form ref="formRef" :model="form" :rules="rules" label-width="110px">
        <el-form-item label="班号" prop="class_id">
          <el-input
            v-model="form.class_id"
            :disabled="isEdit"
            placeholder="例如 C01"
            maxlength="20"
          />
          <div v-if="isEdit" class="hint">
            班号是主键，如需改班号请使用「班号修改」功能（调用存储过程）。
          </div>
        </el-form-item>
        <el-form-item label="专业名称" prop="major_name">
          <el-input v-model="form.major_name" placeholder="专业名称" maxlength="100" />
        </el-form-item>
        <el-form-item label="入学年份" prop="enrollment_year">
          <el-input-number
            v-model="form.enrollment_year"
            :min="1900"
            :max="2200"
            controls-position="right"
            style="width: 100%"
          />
        </el-form-item>
        <el-form-item label="所属系" prop="dept_id">
          <el-select
            v-model="form.dept_id"
            filterable
            placeholder="请选择系"
            :disabled="isEdit && editingHasStudents"
            style="width: 100%"
          >
            <el-option
              v-for="d in deptOptions"
              :key="d.dept_id"
              :label="`${d.dept_id} · ${d.dept_name}`"
              :value="d.dept_id"
            />
          </el-select>
          <div v-if="isEdit && editingHasStudents" class="hint hint-warn">
            该班级还有学生，不能修改所属系。
          </div>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="submitting" @click="submit">
          {{ isEdit ? '保存修改' : '确定新增' }}
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { createClass, deleteClass, getClasses, updateClass } from '@/api/classes'
import { getAllDepartments } from '@/api/departments'

const route = useRoute()
const router = useRouter()

const loading = ref(false)
const submitting = ref(false)
const rows = ref([])
const total = ref(0)
const deptOptions = ref([])

const query = reactive({ page: 1, page_size: 10, keyword: '', dept_id: '' })

const dialogVisible = ref(false)
const isEdit = ref(false)
const formRef = ref(null)
const editingId = ref('')
const editingHasStudents = computed(() => editingStudentCount.value > 0)
const editingStudentCount = ref(0)

const form = reactive({
  class_id: '',
  major_name: '',
  enrollment_year: new Date().getFullYear(),
  dept_id: '',
})

const rules = {
  class_id: [
    { required: true, message: '请输入班号', trigger: 'blur' },
    { max: 20, message: '班号最长 20 个字符', trigger: 'blur' },
  ],
  major_name: [
    { required: true, message: '请输入专业名称', trigger: 'blur' },
    { max: 100, message: '专业名称最长 100 个字符', trigger: 'blur' },
  ],
  enrollment_year: [{ required: true, message: '请输入入学年份', trigger: 'change' }],
  dept_id: [{ required: true, message: '请选择所属系', trigger: 'change' }],
}

function deptLabel(deptId) {
  const hit = deptOptions.value.find((d) => d.dept_id === deptId)
  return hit ? hit.dept_name : ''
}

async function loadDepts() {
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
    if (query.dept_id) params.dept_id = query.dept_id
    const data = await getClasses(params)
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
  editingStudentCount.value = 0
  form.class_id = ''
  form.major_name = ''
  form.enrollment_year = new Date().getFullYear()
  form.dept_id = ''
  formRef.value?.clearValidate()
}

function openCreate() {
  isEdit.value = false
  resetForm()
  dialogVisible.value = true
}

function openEdit(row) {
  isEdit.value = true
  editingId.value = row.class_id
  editingStudentCount.value = Number(row.student_count || 0)
  form.class_id = row.class_id
  form.major_name = row.major_name
  form.enrollment_year = row.enrollment_year
  form.dept_id = row.dept_id
  dialogVisible.value = true
}

function goStudents(row) {
  router.push({ path: '/students', query: { class_id: row.class_id } })
}

async function submit() {
  const valid = await formRef.value?.validate().catch(() => false)
  if (!valid) return

  submitting.value = true
  try {
    if (isEdit.value) {
      await updateClass(editingId.value, {
        major_name: form.major_name,
        enrollment_year: form.enrollment_year,
        dept_id: form.dept_id,
      })
      ElMessage.success('修改成功')
    } else {
      await createClass({
        class_id: form.class_id,
        major_name: form.major_name,
        enrollment_year: form.enrollment_year,
        dept_id: form.dept_id,
      })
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
      `确定删除班级 ${row.class_id}（${row.major_name}）吗？班级里还有学生时无法删除。`,
      '删除确认',
      { type: 'warning', confirmButtonText: '确定删除', cancelButtonText: '取消' },
    )
  } catch {
    return
  }
  try {
    await deleteClass(row.class_id)
    ElMessage.success('删除成功')
    if (rows.value.length === 1 && query.page > 1) query.page -= 1
    await reload(false)
  } catch {
    /* 全局已提示 */
  }
}

/** 从路由 query 读取筛选条件（系管理页跳转过来时带 dept_id） */
function applyRouteQuery() {
  const q = route.query
  const deptId = typeof q.dept_id === 'string' ? q.dept_id : ''
  query.dept_id = deptId
  query.keyword = typeof q.keyword === 'string' ? q.keyword : ''
  query.page = 1
  return Boolean(deptId || query.keyword)
}

/** 清除筛选条件并同步移除地址栏 query */
function clearFilter() {
  query.keyword = ''
  query.dept_id = ''
  query.page = 1
  router.replace({ path: '/classes' })
  reload(true)
}

defineExpose({ reload, loadDepts })

onMounted(async () => {
  applyRouteQuery()
  await loadDepts()
  await reload(true)
})

// 同一页面内地址栏 query 变化时重新应用筛选
watch(
  () => route.query.dept_id,
  (val) => {
    if (typeof val === 'string' && val !== query.dept_id) {
      query.dept_id = val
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
</style>