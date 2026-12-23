<template>
  <div class="page">
    <div class="page-header">
      <div>
        <h2 class="page-title">系人数核验</h2>
        <p class="page-desc">
          调用 MySQL 游标存储过程 <code>sp_CheckDepartmentCount()</code>，逐个核验系表中的人数与实际学生数。
          不一致的系会被自动修正，并返回「系号、系名、原人数、实际人数」。
        </p>
      </div>
      <el-button type="primary" :loading="running" @click="runCheck">
        <el-icon><VideoPlay /></el-icon>
        <span>开始核验</span>
      </el-button>
    </div>

    <!-- 结果提示 -->
    <el-alert
      v-if="resultState === 'empty'"
      type="success"
      :closable="false"
      show-icon
      title="核验完成，所有系人数一致，无需修正"
      class="result-alert"
    />
    <el-alert
      v-else-if="resultState === 'fixed'"
      type="warning"
      :closable="false"
      show-icon
      :title="`核验完成，已自动修正 ${fixList.length} 个系的人数`"
      class="result-alert"
    />

    <!-- 差异明细 -->
    <div v-if="resultState === 'fixed'" class="card">
      <h3 class="card-title">
        <el-icon><WarningFilled /></el-icon>
        <span>被修正的系（存储过程返回的差异明细）</span>
      </h3>
      <el-table :data="fixList" border stripe style="width: 100%">
        <el-table-column prop="dept_id" label="系号" width="130" />
        <el-table-column prop="dept_name" label="系名" min-width="200" />
        <el-table-column label="原人数" width="120" align="center">
          <template #default="{ row }">
            <span class="count-bad">{{ row.original_count }}</span>
          </template>
        </el-table-column>
        <el-table-column label="实际人数" width="120" align="center">
          <template #default="{ row }">
            <span class="count-good">{{ row.actual_count }}</span>
          </template>
        </el-table-column>
        <el-table-column label="变化" width="120" align="center">
          <template #default="{ row }">
            <el-tag :type="row.actual_count > row.original_count ? 'success' : 'danger'" effect="light">
              {{ row.actual_count > row.original_count ? '+' : '' }}{{
                row.actual_count - row.original_count
              }}
            </el-tag>
          </template>
        </el-table-column>
      </el-table>
      <p class="hint" style="margin-top: 12px">
        以上系的 <code>Department.StudentCount</code> 已在数据库中被改写为「实际人数」。
      </p>
    </div>

    <!-- 当前系人数总览 -->
    <div class="card">
      <div class="toolbar" style="margin-bottom: 14px">
        <h3 class="card-title" style="margin: 0">
          <el-icon><OfficeBuilding /></el-icon>
          <span>当前各系人数</span>
        </h3>
        <div class="toolbar-spacer" />
        <el-button text :loading="loadingList" @click="loadDepartments">
          <el-icon><Refresh /></el-icon>
          <span>刷新</span>
        </el-button>
      </div>

      <el-table
        v-loading="loadingList"
        :data="departments"
        border
        stripe
        empty-text="暂无系数据"
        style="width: 100%"
      >
        <el-table-column prop="dept_id" label="系号" width="130" />
        <el-table-column prop="dept_name" label="系名" min-width="220" />
        <el-table-column label="系人数（Department.StudentCount）" min-width="220" align="center">
          <template #default="{ row }">
            <el-tag type="primary" effect="light" round>{{ row.student_count }} 人</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="dorm_area" label="默认宿舍区" min-width="140" />
      </el-table>
    </div>

    <!-- 如何制造差异（演示用） -->
    <div class="card">
      <h3 class="card-title">
        <el-icon><InfoFilled /></el-icon>
        <span>如何验证这个功能能正常工作</span>
      </h3>
      <p class="hint">
        正常情况下核验结果为空（所有系人数一致）。想演示「自动修正」的效果，可以在 MySQL 中故意改坏某个系的人数，
        再回到本页面点击「开始核验」：
      </p>
      <pre class="code-block">-- 在 MySQL 中执行：把 D01 的人数改错
UPDATE Department SET StudentCount = 99 WHERE DeptID = 'D01';

-- 然后在本页面点击「开始核验」，应看到：
--   dept_id=D01, dept_name=计算机科学与技术系, original_count=99, actual_count=实际人数
-- 核验后 Department 表中 D01 的人数会被自动改回实际值。</pre>
    </div>
  </div>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { checkDepartmentCount, getAllDepartments } from '@/api/departments'

const running = ref(false)
const loadingList = ref(false)
const departments = ref([])
const fixList = ref([])
const resultState = ref('idle') // idle | empty | fixed | error

async function loadDepartments() {
  loadingList.value = true
  try {
    departments.value = await getAllDepartments()
  } catch {
    departments.value = []
  } finally {
    loadingList.value = false
  }
}

async function runCheck() {
  running.value = true
  try {
    const data = await checkDepartmentCount()
    fixList.value = Array.isArray(data) ? data : []
    resultState.value = fixList.value.length > 0 ? 'fixed' : 'empty'
    if (fixList.value.length > 0) {
      ElMessage.success(`核验完成，已修正 ${fixList.value.length} 个系的人数`)
    } else {
      ElMessage.success('核验完成，所有系人数一致')
    }
    // 修正后重新拉取系列表以展示最新人数
    await loadDepartments()
  } catch {
    resultState.value = 'error'
  } finally {
    running.value = false
  }
}

onMounted(loadDepartments)
</script>

<style scoped>
.result-alert {
  margin-bottom: 16px;
}

.count-bad {
  color: #d93025;
  font-weight: 700;
  text-decoration: line-through;
}

.count-good {
  color: #0f9d58;
  font-weight: 700;
}

.code-block {
  background: #f6f8fc;
  border: 1px solid var(--sms-border);
  border-radius: 8px;
  padding: 12px 14px;
  font-family: Consolas, Monaco, monospace;
  font-size: 12.5px;
  line-height: 1.8;
  color: #374151;
  overflow-x: auto;
  margin: 10px 0 0;
}

code {
  background: #eef2ff;
  color: #3346b0;
  padding: 1px 5px;
  border-radius: 4px;
  font-size: 12px;
}
</style>