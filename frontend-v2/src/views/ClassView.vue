<template>
  <div class="page">
    <div class="page-head">
      <div>
        <h1 class="page-title">班级管理</h1>
        <p class="page-sub">
          班级基本信息维护；人数由触发器维护。班号修改通过存储过程 sp_ChangeClassID 完成。
        </p>
      </div>
      <el-button v-if="activeTab === 'list'" type="primary" @click="openCreate">
        <el-icon><Plus /></el-icon>
        <span>新增班级</span>
      </el-button>
    </div>

    <el-tabs v-model="activeTab" class="page-tabs">
      <!-- ============ 班级列表 ============ -->
      <el-tab-pane label="班级列表" name="list">
        <div class="filter-bar">
          <el-input
            v-model="query.keyword"
            placeholder="按班号或专业名称搜索"
            clearable
            @keyup.enter="reload(true)"
            @clear="reload(true)"
          />
          <el-select
            v-model="query.dept_id"
            placeholder="按系筛选"
            clearable
            filterable
            @change="reload(true)"
          >
            <el-option
              v-for="d in deptOptions"
              :key="d.dept_id"
              :label="`${d.dept_id} · ${d.dept_name}`"
              :value="d.dept_id"
            />
          </el-select>
          <el-button @click="reload(true)">查询</el-button>
          <el-button text class="refresh-btn" @click="reload(false)">刷新</el-button>
        </div>

        <div v-if="query.dept_id" class="filter-active">
      <el-tag closable size="small" effect="plain" @close="clearFilter">
        当前系：{{ query.dept_id }}
        <template v-if="deptLabel(query.dept_id)">（{{ deptLabel(query.dept_id) }}）</template>
      </el-tag>
      <span>共 {{ total }} 个班级</span>
      <el-button link type="primary" size="small" @click="clearFilter">清除筛选</el-button>
    </div>

    <div class="panel">
      <el-table
        v-loading="loading"
        :data="rows"
        border
        stripe
        empty-text="暂无班级数据"
        style="width: 100%"
      >
        <el-table-column prop="class_id" label="班号" width="110" />
        <el-table-column prop="major_name" label="专业名称" min-width="180" />
        <el-table-column
          prop="enrollment_year"
          label="入学年份"
          width="90"
          align="center"
        />
        <el-table-column label="所属系" min-width="170">
          <template #default="{ row }">
            <span class="mono">{{ row.dept_id }}</span>
            <span v-if="deptLabel(row.dept_id)" class="muted"> · {{ deptLabel(row.dept_id) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="人数" width="80" align="center">
          <template #default="{ row }">{{ row.student_count }}</template>
        </el-table-column>
        <el-table-column label="操作" width="200" align="right" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" size="small" @click="goStudents(row)">学生</el-button>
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

      <!-- ============ 班号修改（原独立页面，并入此处） ============ -->
      <el-tab-pane label="班号修改" name="change-id">
        <div class="change-wrap">
          <p class="hint-block">
            调用存储过程 sp_ChangeClassID。只改同一个班的班号，学生仍属于原班，人数不变。
          </p>
          <el-form ref="changeFormRef" :model="changeForm" :rules="changeRules" label-width="80px">
            <el-form-item label="旧班号" prop="old_class_id">
              <el-select
                v-model="changeForm.old_class_id"
                filterable
                placeholder="选择要改号的班级"
                style="width: 100%"
              >
                <el-option
                  v-for="c in allClasses"
                  :key="c.class_id"
                  :label="`${c.class_id} · ${c.major_name} · ${c.enrollment_year} · ${c.student_count} 人`"
                  :value="c.class_id"
                />
              </el-select>
            </el-form-item>
            <el-form-item label="新班号" prop="new_class_id">
              <el-input
                v-model="changeForm.new_class_id"
                placeholder="输入新班号，最多 20 个字符"
                maxlength="20"
                clearable
              />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" :loading="changeSubmitting" @click="submitChange">
                确认修改
              </el-button>
              <el-button @click="resetChange">清空</el-button>
            </el-form-item>
          </el-form>

          <p v-if="changeForm.old_class_id && changeSelectedClass" class="class-info">
            当前班级：{{ changeForm.old_class_id }} · {{ changeSelectedClass.major_name }} ·
            {{ changeSelectedClass.enrollment_year }} 级 · {{ changeSelectedClass.student_count }} 人
          </p>
        </div>

        <el-alert
          v-if="changeResult"
          type="success"
          :closable="false"
          show-icon
          style="margin-top: 12px"
          :title="`班号修改成功：${changeResult.oldClassId} → ${changeResult.newClassId}，该班 ${changeResult.student_count} 人`"
        >
          <template #default>
            <span class="result-note">学生仍属于同一个班，班级和系人数保持不变。</span>
          </template>
        </el-alert>

        <el-alert
          v-if="changeError"
          type="error"
          :closable="false"
          show-icon
          style="margin-top: 12px"
          :title="changeError"
        />
      </el-tab-pane>
    </el-tabs>

    <el-dialog
      v-model="dialogVisible"
      :title="isEdit ? '编辑班级' : '新增班级'"
      width="520px"
      :close-on-click-modal="false"
      @closed="resetForm"
    >
      <el-form ref="formRef" :model="form" :rules="rules" label-width="100px">
        <el-form-item label="班号" prop="class_id">
          <el-input
            v-model="form.class_id"
            :disabled="isEdit"
            placeholder="例如 C01"
            maxlength="20"
          />
          <div v-if="isEdit" class="form-hint">班号是主键，改班号请用「班号修改」。</div>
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
          <div v-if="isEdit && editingHasStudents" class="form-hint form-hint--warn">
            该班级还有学生，不能修改所属系。
          </div>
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
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  changeClassId,
  createClass,
  deleteClass,
  getAllClasses,
  getClasses,
  updateClass,
} from '@/api/classes'
import { getAllDepartments } from '@/api/departments'

const route = useRoute()
const router = useRouter()

// 当前标签页：list（班级列表）| change-id（班号修改）
const activeTab = ref('list')

const loading = ref(false)
const submitting = ref(false)
const rows = ref([])
const total = ref(0)
const deptOptions = ref([])

// 班号修改（原独立页面数据）
const changeFormRef = ref(null)
const changeForm = reactive({ old_class_id: '', new_class_id: '' })
const changeRules = {
  old_class_id: [{ required: true, message: '请选择旧班号', trigger: 'change' }],
  new_class_id: [
    { required: true, message: '请输入新班号', trigger: 'blur' },
    { max: 20, message: '新班号最长 20 个字符', trigger: 'blur' },
  ],
}
const allClasses = ref([])
const changeSubmitting = ref(false)
const changeResult = ref(null)
const changeError = ref('')
const changeSelectedClass = computed(
  () => allClasses.value.find((c) => c.class_id === changeForm.old_class_id) || null,
)

const query = reactive({ page: 1, page_size: 10, keyword: '', dept_id: '' })

const dialogVisible = ref(false)
const isEdit = ref(false)
const formRef = ref(null)
const editingId = ref('')
const editingStudentCount = ref(0)
const editingHasStudents = computed(() => editingStudentCount.value > 0)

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
  return deptOptions.value.find((d) => d.dept_id === deptId)?.dept_name || ''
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
      { type: 'warning', confirmButtonText: '删除', cancelButtonText: '取消' },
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

function applyRouteQuery() {
  const q = route.query
  query.dept_id = typeof q.dept_id === 'string' ? q.dept_id : ''
  query.keyword = typeof q.keyword === 'string' ? q.keyword : ''
  query.page = 1
}

function clearFilter() {
  query.keyword = ''
  query.dept_id = ''
  query.page = 1
  router.replace({ path: '/classes' })
  reload(true)
}

/* ---------- 班号修改（原 ChangeClass 页面逻辑） ---------- */

async function loadAllClassesForChange() {
  try {
    allClasses.value = await getAllClasses()
  } catch {
    /* 全局已提示 */
  }
}

function resetChange() {
  changeForm.old_class_id = ''
  changeForm.new_class_id = ''
  changeResult.value = null
  changeError.value = ''
  changeFormRef.value?.clearValidate()
}

async function submitChange() {
  const valid = await changeFormRef.value?.validate().catch(() => false)
  if (!valid) return

  const oldId = changeForm.old_class_id
  const newId = changeForm.new_class_id.trim()
  if (oldId === newId) {
    changeError.value = '新班号不能与旧班号相同'
    return
  }

  try {
    await ElMessageBox.confirm(
      `确定把班级 ${oldId} 的班号改为 ${newId} 吗？该班学生将随新班号同步变更。`,
      '确认修改',
      { type: 'warning', confirmButtonText: '确认修改', cancelButtonText: '取消' },
    )
  } catch {
    return
  }

  changeSubmitting.value = true
  changeError.value = ''
  changeResult.value = null
  try {
    const data = await changeClassId(oldId, newId)
    changeResult.value = {
      oldClassId: oldId,
      newClassId: newId,
      student_count: data.student_count,
    }
    // 同步刷新：班级下拉与列表
    await Promise.all([loadAllClassesForChange(), reload(false)])
  } catch (e) {
    changeError.value = e?.response?.data?.message || e?.message || '班号修改失败'
  } finally {
    changeSubmitting.value = false
  }
}

/** 根据路由 ?tab= 决定显示哪个标签页 */
function applyRouteTab() {
  const tab = route.query.tab
  if (tab === 'change-id') {
    activeTab.value = 'change-id'
    loadAllClassesForChange()
  } else {
    activeTab.value = 'list'
  }
}

onMounted(async () => {
  applyRouteQuery()
  applyRouteTab()
  await loadDepts()
  await reload(true)
})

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

// 地址栏 ?tab= 变化时切换标签（如从旧地址重定向过来）
watch(
  () => route.query.tab,
  (tab) => {
    if (tab === 'change-id') {
      activeTab.value = 'change-id'
      loadAllClassesForChange()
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

/* 班号修改表单 */
.change-wrap {
  max-width: 520px;
}

.hint-block {
  margin: 0 0 14px;
  font-size: 12px;
  color: var(--c-text-secondary);
  line-height: 1.6;
}

.class-info {
  margin: 4px 0 0;
  padding-top: 12px;
  border-top: 1px solid var(--c-border);
  font-size: 13px;
  color: var(--c-text-secondary);
}

.result-note {
  font-size: 12px;
  color: var(--c-text-secondary);
}

.form-hint {
  margin-top: 4px;
  font-size: 12px;
  color: var(--c-text-secondary);
  line-height: 1.5;
}

.form-hint--warn {
  color: var(--c-warning);
}
</style>