<template>
  <div class="page">
    <div class="page-header">
      <div>
        <h2 class="page-title">学会管理</h2>
        <p class="page-desc">
          维护学会基本信息。学会人数由视图 <code>v_ClubStudentCount</code> 实时统计，
          请到「学会人数统计」页面查看。删除学会时会一并删除其入会记录。
        </p>
      </div>
      <el-button type="primary" @click="openCreate">
        <el-icon><Plus /></el-icon>
        <span>新增学会</span>
      </el-button>
    </div>

    <div class="card">
      <div class="toolbar">
        <el-input
          v-model="query.keyword"
          placeholder="按学会号或学会名搜索"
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
        <el-button type="success" plain @click="router.push('/clubs/statistics')">
          <el-icon><DataAnalysis /></el-icon>
          <span>学会人数统计</span>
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
        empty-text="暂无学会数据"
        style="width: 100%"
      >
        <el-table-column prop="club_id" label="学会编号" width="130" />
        <el-table-column prop="club_name" label="学会名称" min-width="200" />
        <el-table-column label="成立年份" width="110" align="center">
          <template #default="{ row }">
            <span>{{ row.establish_year ?? '—' }}</span>
          </template>
        </el-table-column>
        <el-table-column label="学会地点" min-width="180">
          <template #default="{ row }">
            <span v-if="row.location">{{ row.location }}</span>
            <span v-else class="muted">—</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="160" align="center" fixed="right">
          <template #default="{ row }">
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

    <el-dialog
      v-model="dialogVisible"
      :title="isEdit ? '编辑学会' : '新增学会'"
      width="520px"
      :close-on-click-modal="false"
      @closed="resetForm"
    >
      <el-form ref="formRef" :model="form" :rules="rules" label-width="110px">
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
import { createClub, deleteClub, getClubs, updateClub } from '@/api/clubs'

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
      `确定删除学会 ${row.club_id}（${row.club_name}）吗？该学会的所有入会记录会一并删除。`,
      '删除确认',
      { type: 'warning', confirmButtonText: '确定删除', cancelButtonText: '取消' },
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