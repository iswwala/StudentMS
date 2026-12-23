<template>
  <div class="page">
    <div class="page-header">
      <div>
        <h2 class="page-title">系管理</h2>
        <p class="page-desc">
          系人数 <code>student_count</code> 由触发器维护，只读展示。系下还有班级时不能删除。
          人数与实际不符时，请到「系人数核验」页面调用存储过程修正。
        </p>
      </div>
      <el-button type="primary" @click="openCreate">
        <el-icon><Plus /></el-icon>
        <span>新增系</span>
      </el-button>
    </div>

    <div class="card">
      <div class="toolbar">
        <el-input
          v-model="query.keyword"
          placeholder="按系号或系名搜索"
          clearable
          style="width: 240px"
          @keyup.enter="reload(true)"
          @clear="reload(true)"
        />
        <el-button @click="reload(true)">
          <el-icon><Search /></el-icon>
          <span>查询</span>
        </el-button>
        <div class="toolbar-spacer" />
        <el-button type="success" plain @click="router.push('/departments/check-count')">
          <el-icon><Checked /></el-icon>
          <span>系人数核验</span>
        </el-button>
        <el-button text @click="reload(false)">
          <el-icon><Refresh /></el-icon>
          <span>刷新</span>
        </el-button>
      </div>

      <el-table
        v-loading="loading"
        :data="rows"
        border
        stripe
        empty-text="暂无系数据"
        style="width: 100%"
      >
        <el-table-column prop="dept_id" label="系号" width="120" />
        <el-table-column prop="dept_name" label="系名称" min-width="200" />
        <el-table-column label="办公室地点" min-width="180">
          <template #default="{ row }">
            <span v-if="row.office_location">{{ row.office_location }}</span>
            <span v-else class="muted">—</span>
          </template>
        </el-table-column>
        <el-table-column label="系人数" width="110" align="center">
          <template #default="{ row }">
            <el-tag :type="row.student_count > 0 ? 'primary' : 'info'" effect="light" round>
              {{ row.student_count }} 人
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="dorm_area" label="默认宿舍区" min-width="130" />
        <el-table-column label="操作" width="210" align="center" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="primary" @click="goClasses(row)">查看班级</el-button>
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
      :title="isEdit ? '编辑系' : '新增系'"
      width="520px"
      :close-on-click-modal="false"
      @closed="resetForm"
    >
      <el-form ref="formRef" :model="form" :rules="rules" label-width="110px">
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
          {{ isEdit ? '保存修改' : '确定新增' }}
        </el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  createDepartment,
  deleteDepartment,
  getDepartments,
  updateDepartment,
} from '@/api/departments'

const router = useRouter()

const loading = ref(false)
const submitting = ref(false)
const rows = ref([])
const total = ref(0)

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
      { type: 'warning', confirmButtonText: '确定删除', cancelButtonText: '取消' },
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

defineExpose({ reload })

onMounted(() => reload(true))
</script>

<style scoped>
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