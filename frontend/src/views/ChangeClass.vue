<template>
  <section class="b-page change-class">
    <header class="b-page__header">
      <div>
        <h2 class="b-page__title">班号修改</h2>
        <p class="b-page__subtitle">
          同一个班修改班号，不是把学生转到另一个班；学生随外键级联更新，人数由数据库维护。
        </p>
      </div>
      <el-button
        data-testid="classes-refresh"
        :loading="classesLoading"
        :disabled="classesLoading || submitting || confirmVisible"
        @click="loadClasses"
      >
        {{ classesLoading ? '刷新中…' : '刷新班级列表' }}
      </el-button>
    </header>

    <el-alert
      v-if="classesError && !classesLoaded"
      class="b-alert"
      type="error"
      show-icon
      :closable="false"
      data-testid="classes-error"
      title="班级列表加载失败"
    >
      <div class="b-alert__body">
        <span>{{ classesError }}</span>
        <el-button data-testid="classes-retry" size="small" :disabled="classesLoading" @click="loadClasses">
          重试
        </el-button>
      </div>
    </el-alert>

    <el-alert
      v-if="classesStale"
      class="b-alert"
      type="warning"
      show-icon
      :closable="false"
      data-testid="classes-stale"
      title="班级列表可能不是最新"
    >
      <div class="b-alert__body">
        <span>{{ classesError || '请刷新班级列表后再操作。' }}</span>
        <el-button data-testid="classes-stale-retry" size="small" :disabled="classesLoading" @click="loadClasses">
          刷新列表
        </el-button>
      </div>
    </el-alert>

    <el-alert
      v-if="hasNoClasses && !classesStale"
      class="b-alert"
      type="info"
      show-icon
      :closable="false"
      data-testid="classes-empty"
      title="暂无班级"
      description="当前班级列表为空，请刷新或先在班级管理中创建班级。"
    />

    <el-card class="b-card" shadow="never">
      <template #header>
        <div class="b-card__header">
          <div class="b-card__heading">
            <span class="b-card__title">修改班号</span>
            <el-tag v-if="classesLoaded" size="small" effect="plain" type="info">
              共 {{ classTotal }} 个班级
            </el-tag>
          </div>
          <span class="b-muted">旧班号来自真实班级列表</span>
        </div>
      </template>

      <el-form
        data-testid="change-form"
        class="b-form"
        label-position="top"
        :disabled="formDisabled"
        @submit.prevent="submitChange"
      >
        <el-form-item label="旧班号">
          <el-select
            v-model="oldClassId"
            data-testid="old-class-select"
            class="b-control"
            filterable
            clearable
            :loading="classesLoading"
            :disabled="formDisabled"
            placeholder="请选择要修改的旧班级"
            @change="handleOldChange"
          >
            <el-option
              v-for="item in classes"
              :key="item.class_id"
              :label="`${item.class_id} · ${item.major_name} · ${item.enrollment_year}`"
              :value="item.class_id"
            />
          </el-select>
          <div class="b-help">
            <template v-if="classesLoading">正在加载班级列表…</template>
            <template v-else-if="classesStale">班级列表需要刷新后才能继续提交。</template>
            <template v-else-if="classesLoaded">
              可输入班号、专业或年份筛选；列表按分页接口完整加载。
            </template>
            <template v-else>正在准备班级列表…</template>
          </div>
        </el-form-item>

        <el-form-item label="新班号">
          <el-input
            v-model="newClassId"
            data-testid="new-class-input"
            class="b-control"
            clearable
            autocomplete="off"
            placeholder="请输入新班号，最多20个字符"
            :disabled="formDisabled"
            @input="handleNewInput"
            @keyup.enter="submitChange"
          />
          <div class="b-help">
            最多20个字符。是否冲突、是否与旧号等价（大小写/首尾空格）由数据库判断，前端不做大小写转换。
          </div>
        </el-form-item>

        <el-alert
          v-if="formError"
          class="b-form-error"
          data-testid="change-form-error"
          type="error"
          show-icon
          :closable="false"
          :title="formError"
        />

        <div class="b-actions">
          <el-button
            data-testid="change-submit"
            type="primary"
            :loading="submitting"
            :disabled="formDisabled"
            @click="submitChange"
          >
            确认修改
          </el-button>
          <el-button data-testid="change-reset" :disabled="formDisabled" @click="resetForm">
            清空
          </el-button>
        </div>
      </el-form>
    </el-card>

    <el-alert
      v-if="changeError"
      class="b-alert"
      data-testid="change-error"
      :type="changeUncertain ? 'warning' : 'error'"
      show-icon
      :closable="false"
      :title="changeUncertain ? '结果尚未确认，请刷新核对' : '班号修改失败'"
    >
      <div class="b-alert__body">
        <span>{{ changeError }}</span>
      </div>
      <div v-if="changeUncertain" class="b-help b-help--alert">
        请求可能已经到达数据库；页面不会自动重试。请刷新班级列表并核对后再操作。
      </div>
    </el-alert>

    <el-card v-if="changeResult" data-testid="change-result" class="b-card result-card" shadow="never">
      <template #header>
        <div class="b-card__header">
          <div class="b-card__heading">
            <span class="b-card__title">本次修改结果</span>
            <el-tag size="small" type="success">成功</el-tag>
          </div>
          <span class="b-muted">以下为本页实际提交的班号与数据库返回人数</span>
        </div>
      </template>

      <el-descriptions :column="1" border>
        <el-descriptions-item label="旧班号">{{ changeResult.oldClassId }}</el-descriptions-item>
        <el-descriptions-item label="新班号">{{ changeResult.newClassId }}</el-descriptions-item>
        <el-descriptions-item label="修改后人数">
          {{ changeResult.studentCount }}
        </el-descriptions-item>
      </el-descriptions>
    </el-card>

    <el-dialog
      v-model="confirmVisible"
      title="确认修改班号"
      width="min(520px, 92vw)"
      :close-on-click-modal="false"
      :close-on-press-escape="!submitting"
      :show-close="!submitting"
      @closed="handleDialogClosed"
    >
      <p class="b-confirm-text">
        确认将同一个班的班号从
        <strong>{{ pending?.oldClassId }}</strong>
        改为
        <strong>{{ pending?.newClassId }}</strong>
        ？
      </p>
      <p class="b-help">
        确认后会调用数据库存储过程；成功时学生随外键级联同步更新，班级和系人数不变。
      </p>
      <template #footer>
        <el-button data-testid="confirm-cancel" :disabled="submitting" @click="cancelConfirm">
          取消
        </el-button>
        <el-button
          data-testid="confirm-submit"
          type="primary"
          :loading="submitting"
          @click="confirmChange"
        >
          确认修改
        </el-button>
      </template>
    </el-dialog>
  </section>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import { changeClassId, getAllClasses } from '@/api/advanced'

const classes = ref([])
const classTotal = ref(0)
const classesLoading = ref(false)
const classesLoaded = ref(false)
const classesStale = ref(false)
const classesError = ref('')

const oldClassId = ref('')
const newClassId = ref('')
const formError = ref('')

const confirmVisible = ref(false)
const pending = ref(null)
const submitting = ref(false)

const changeResult = ref(null)
const changeError = ref('')
const changeUncertain = ref(false)

// 成功改号后，等列表刷新成功才把旧班号选择更新为新班号。
const pendingSelectOldClass = ref('')

const hasNoClasses = computed(
  () => classesLoaded.value && !classesStale.value && classes.value.length === 0,
)
const formDisabled = computed(
  () =>
    classesLoading.value ||
    !classesLoaded.value ||
    classesStale.value ||
    hasNoClasses.value ||
    submitting.value ||
    confirmVisible.value,
)

function handleOldChange() {
  if (classesLoading.value || submitting.value || confirmVisible.value) return
  formError.value = ''
  clearChangeFeedback()
}

function handleNewInput() {
  if (classesLoading.value || submitting.value || confirmVisible.value) return
  formError.value = ''
  clearChangeFeedback()
}

function clearChangeFeedback() {
  changeResult.value = null
  changeError.value = ''
  changeUncertain.value = false
}

function resetForm() {
  if (formDisabled.value) return
  oldClassId.value = ''
  newClassId.value = ''
  formError.value = ''
  clearChangeFeedback()
}

async function loadClasses() {
  if (classesLoading.value) return false
  classesLoading.value = true
  try {
    const data = await getAllClasses()
    const target = pendingSelectOldClass.value

    classes.value = data.items.slice().sort((a, b) => String(a.class_id).localeCompare(String(b.class_id)))
    classTotal.value = data.total
    classesLoaded.value = true
    classesStale.value = false
    classesError.value = ''
    pendingSelectOldClass.value = ''

    if (target && classes.value.some((item) => item.class_id === target)) {
      oldClassId.value = target
    } else if (oldClassId.value && !classes.value.some((item) => item.class_id === oldClassId.value)) {
      oldClassId.value = ''
    }
    return true
  } catch (error) {
    classesError.value = error?.message || '班级列表加载失败'
    if (classesLoaded.value) {
      classesStale.value = true
    } else {
      classes.value = []
      classTotal.value = 0
      classesLoaded.value = false
      oldClassId.value = ''
    }
    return false
  } finally {
    classesLoading.value = false
  }
}

function validateForm() {
  if (!oldClassId.value) return '请选择旧班号'
  const trimmedNew = newClassId.value.trim()
  if (!trimmedNew) return '请输入新班号'
  if (Array.from(trimmedNew).length > 20) return '新班号不能超过20个字符'
  return ''
}

function submitChange() {
  if (formDisabled.value) return

  // 新一次操作开始即清掉上一次的展示结果，避免把旧结果显示成新结果。
  clearChangeFeedback()
  formError.value = ''

  const error = validateForm()
  if (error) {
    formError.value = error
    return
  }

  pending.value = {
    oldClassId: oldClassId.value,
    newClassId: newClassId.value.trim(),
  }
  confirmVisible.value = true
}

function cancelConfirm() {
  if (submitting.value) return
  confirmVisible.value = false
  pending.value = null
}

function handleDialogClosed() {
  if (!submitting.value) pending.value = null
}

async function confirmChange() {
  if (submitting.value || !pending.value) return

  // 保存本次实际提交的班号；成功展示只用这两个值，不依赖后续列表刷新。
  const submitted = { ...pending.value }
  submitting.value = true
  formError.value = ''

  try {
    const data = await changeClassId(submitted.oldClassId, submitted.newClassId)
    changeResult.value = {
      oldClassId: submitted.oldClassId,
      newClassId: submitted.newClassId,
      studentCount: data.student_count,
    }
    changeError.value = ''
    changeUncertain.value = false
    confirmVisible.value = false
    pending.value = null
    newClassId.value = ''
    oldClassId.value = ''
    pendingSelectOldClass.value = submitted.newClassId
    await loadClasses()
  } catch (error) {
    confirmVisible.value = false
    pending.value = null
    if (error?.uncertain) {
      // 不改号重试；只提示结果不确定，并标记列表可能需要刷新核对。
      changeError.value = '结果尚未确认，请刷新核对'
      changeUncertain.value = true
      classesStale.value = true
      classesError.value = '班号修改结果尚未确认，班级列表可能已变化，请刷新核对后再操作。'
    } else {
      changeError.value = error?.message || '班号修改失败'
      changeUncertain.value = false
      if (Number(error?.status) === 404 || Number(error?.code) === 404) {
        classesStale.value = true
        classesError.value = '旧班号已不存在，请刷新班级列表核对。'
      }
    }
  } finally {
    submitting.value = false
  }
}

onMounted(loadClasses)
</script>

<style scoped>
.b-page {
  padding: 4px 0;
}

.b-page__header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 16px;
  margin-bottom: 18px;
}

.b-page__title {
  margin: 0 0 6px;
  font-size: 20px;
  font-weight: 600;
  color: var(--el-text-color-primary);
}

.b-page__subtitle {
  margin: 0;
  font-size: 13px;
  line-height: 1.6;
  color: var(--el-text-color-secondary);
}

.b-alert {
  margin-bottom: 16px;
}

.b-alert__body {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
  margin-top: 4px;
}

.b-card {
  margin-bottom: 16px;
  border-radius: 10px;
}

.b-card__header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
}

.b-card__heading {
  display: flex;
  align-items: center;
  gap: 8px;
}

.b-card__title {
  font-weight: 600;
  color: var(--el-text-color-primary);
}

.b-muted {
  font-size: 12px;
  color: var(--el-text-color-secondary);
}

.b-form {
  max-width: 720px;
}

.b-control {
  width: 100%;
}

.b-help {
  margin-top: 6px;
  font-size: 12px;
  line-height: 1.6;
  color: var(--el-text-color-secondary);
}

.b-help--alert {
  margin-top: 8px;
}

.b-form-error {
  margin-bottom: 16px;
}

.b-actions {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-top: 8px;
}

.b-confirm-text {
  margin: 0 0 10px;
  line-height: 1.8;
  color: var(--el-text-color-primary);
}

.result-card {
  margin-top: 4px;
}

@media (max-width: 640px) {
  .b-page__header {
    flex-direction: column;
    align-items: stretch;
  }

  .b-page__header > .el-button {
    align-self: flex-start;
  }

  .b-actions {
    flex-direction: column;
    align-items: stretch;
  }

  .b-actions .el-button {
    width: 100%;
  }
}
</style>
