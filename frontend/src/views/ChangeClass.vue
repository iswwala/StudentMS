<template>
  <section class="b-page change-class">
    <header class="b-hero">
      <div class="b-hero__copy">
        <div class="b-eyebrow">
          <span class="b-eyebrow__dot" aria-hidden="true"></span>
          班号管理 · 同班更名
        </div>
        <h2 class="b-page__title">班号修改</h2>
        <p class="b-page__subtitle">
          只修改同一个班的班号，学生仍属于原班；不会把学生转到另一个已有班级。
        </p>
        <div class="b-hero__chips" aria-label="操作特点">
          <span class="b-chip">同一班级</span>
          <span class="b-chip">学生随行</span>
          <span class="b-chip">人数不变</span>
        </div>
      </div>
      <div class="b-hero__actions">
        <el-button
          data-testid="classes-refresh"
          class="b-refresh-btn"
          :loading="classesLoading"
          :disabled="classesLoading || submitting || confirmVisible"
          @click="loadClasses"
        >
          <span class="b-btn-icon" aria-hidden="true">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
              <path d="M20 12a8 8 0 1 1-2.34-5.66" stroke-linecap="round" />
              <path d="M20 4v5h-5" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </span>
          {{ classesLoading ? '刷新中…' : '刷新班级' }}
        </el-button>
      </div>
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
        <el-button data-testid="classes-retry" class="b-alert-btn" size="small" :disabled="classesLoading" @click="loadClasses">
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
        <el-button data-testid="classes-stale-retry" class="b-alert-btn" size="small" :disabled="classesLoading" @click="loadClasses">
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

    <el-card class="b-card form-card" shadow="never">
      <template #header>
        <div class="b-card__header">
          <div class="b-card__heading">
            <span class="b-card__title">修改班号</span>
            <el-tag v-if="classesLoaded" class="b-soft-tag" size="small" effect="plain">
              共 {{ classTotal }} 个班级
            </el-tag>
          </div>
          <span class="b-card__sub">从当前班级列表中选择旧班号</span>
        </div>
      </template>

      <el-form
        data-testid="change-form"
        class="b-form"
        label-position="top"
        :disabled="formDisabled"
        @submit.prevent="submitChange"
      >
        <div class="b-form-grid">
          <el-form-item class="b-form-item">
            <template #label>
              <span class="b-step-label">
                <span class="b-step-index">1</span>
                选择旧班号
              </span>
            </template>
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
                :label="`${item.class_id} · ${item.major_name} · ${item.enrollment_year} · 当前 ${item.student_count ?? 0} 人`"
                :value="item.class_id"
              />
            </el-select>
            <div class="b-help">
              <template v-if="classesLoading">正在加载班级列表…</template>
              <template v-else-if="classesStale">班级列表需要刷新后才能继续提交。</template>
              <template v-else-if="classesLoaded">可按班号、专业或年份筛选。</template>
              <template v-else>正在准备班级列表…</template>
            </div>
          </el-form-item>

          <el-form-item class="b-form-item">
            <template #label>
              <span class="b-step-label">
                <span class="b-step-index">2</span>
                输入新班号
              </span>
            </template>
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
            <div class="b-help">最多 20 个字符；是否可用以提交后的结果为准。</div>
          </el-form-item>
        </div>

        <div v-if="selectedClass" class="b-current-card" data-testid="selected-class-card">
          <span class="b-current-card__icon" aria-hidden="true">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
              <path d="M4 20V9l8-4 8 4v11" stroke-linecap="round" stroke-linejoin="round" />
              <path d="M9 20v-5h6v5M9 11h6" stroke-linecap="round" />
            </svg>
          </span>
          <div class="b-current-card__body">
            <span class="b-current-card__eyebrow">当前班级</span>
            <strong>{{ selectedClass.class_id }}</strong>
            <span class="b-current-card__meta">{{ selectedClass.major_name }}</span>
            <span class="b-current-card__meta">{{ selectedClass.enrollment_year }} 级</span>
          </div>
          <div class="b-current-card__count">
            <span>当前人数</span>
            <strong>{{ selectedClass.student_count ?? 0 }}<small>人</small></strong>
          </div>
        </div>

        <div v-else class="b-current-card b-current-card--empty">
          <span class="b-current-card__icon" aria-hidden="true">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
              <path d="M4 20V9l8-4 8 4v11" stroke-linecap="round" stroke-linejoin="round" />
              <path d="M9 20v-5h6v5" stroke-linecap="round" />
            </svg>
          </span>
          <div class="b-current-card__body">
            <span class="b-current-card__eyebrow">当前班级</span>
            <span class="b-current-card__placeholder">选择旧班号后，这里会显示专业、入学年份与当前人数。</span>
          </div>
        </div>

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
            class="b-primary-btn"
            type="primary"
            :loading="submitting"
            :disabled="formDisabled"
            @click="submitChange"
          >
            <span v-if="!submitting" class="b-btn-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
                <path d="M12 20h9M16.5 3.5a2.1 2.1 0 0 1 3 3L8 18l-4 1 1-4Z" stroke-linecap="round" stroke-linejoin="round" />
              </svg>
            </span>
            {{ submitting ? '修改中…' : '确认修改' }}
          </el-button>
          <el-button data-testid="change-reset" class="b-secondary-btn" :disabled="formDisabled" @click="resetForm">
            清空
          </el-button>
        </div>
      </el-form>
    </el-card>

    <el-alert
      v-if="changeError"
      class="b-alert b-change-error"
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
        请求可能已提交；页面不会自动重试。请刷新班级列表并核对后再操作。
      </div>
    </el-alert>

    <el-card v-if="changeResult" data-testid="change-result" class="b-card result-card" shadow="never">
      <template #header>
        <div class="b-card__header">
          <div class="b-card__heading">
            <span class="b-card__title">本次修改结果</span>
            <el-tag class="b-success-tag" size="small" effect="plain">成功</el-tag>
          </div>
          <span class="b-card__sub">以下为本次提交的班号、系统返回人数与学生列表刷新结果</span>
        </div>
      </template>

      <div class="b-result">
        <span class="b-result__check" aria-hidden="true">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <path d="m5 12.5 4.2 4.2L19 6.8" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </span>
        <div class="b-result__copy">
          <span class="b-result__eyebrow">改号成功</span>
          <h3>
            <span>{{ changeResult.oldClassId }}</span>
            <span class="b-result__arrow" aria-hidden="true">→</span>
            <span>{{ changeResult.newClassId }}</span>
          </h3>
          <p>学生仍属于同一个班，班级和系人数保持不变。</p>
        </div>
        <div class="b-result__count">
          <span>修改后人数</span>
          <strong>{{ changeResult.studentCount }}<small>人</small></strong>
        </div>
      </div>

      <div class="b-students" data-testid="change-students">
        <div class="b-students__head">
          <div>
            <span class="b-students__title">受影响学生</span>
            <span class="b-students__sub">已按新班号刷新学生列表</span>
          </div>
          <el-button
            v-if="studentsError"
            data-testid="change-students-retry"
            class="b-secondary-btn"
            size="small"
            :loading="studentsLoading"
            :disabled="studentsLoading"
            @click="retryStudents"
          >
            重试刷新
          </el-button>
        </div>

        <div v-if="studentsLoading" class="b-students__state" data-testid="change-students-loading">
          正在刷新学生列表…
        </div>
        <div v-else-if="studentsError" class="b-students__state is-error" data-testid="change-students-error">
          学生列表刷新失败：{{ studentsError }}
        </div>
        <div v-else-if="!students.length" class="b-students__state" data-testid="change-students-empty">
          该班当前没有学生。
        </div>
        <div v-else class="b-student-list" data-testid="change-student-list">
          <span
            v-for="student in students"
            :key="student.student_id"
            class="b-student-chip"
            data-testid="change-student-row"
          >
            <strong>{{ student.student_id }}</strong>
            <span>{{ student.student_name }}</span>
          </span>
        </div>
      </div>
    </el-card>

    <el-dialog
      v-model="confirmVisible"
      title="确认修改班号"
      width="min(560px, 92vw)"
      :close-on-click-modal="false"
      :close-on-press-escape="!submitting"
      :show-close="!submitting"
      @closed="handleDialogClosed"
    >
      <div class="b-confirm">
        <div class="b-confirm__lead">
          确认将同一个班的班号从
          <strong data-testid="confirm-old">{{ pending?.oldClassId }}</strong>
          改为
          <strong data-testid="confirm-new">{{ pending?.newClassId }}</strong>
          ？
        </div>
        <div class="b-confirm__map">
          <div class="b-confirm__side">
            <span>旧班号</span>
            <strong>{{ pending?.oldClassId }}</strong>
          </div>
          <span class="b-confirm__arrow" aria-hidden="true">→</span>
          <div class="b-confirm__side b-confirm__side--new">
            <span>新班号</span>
            <strong>{{ pending?.newClassId }}</strong>
          </div>
        </div>
        <div
          v-if="pending && pending.studentCount !== null && pending.studentCount !== undefined"
          class="b-confirm__meta"
          data-testid="confirm-current-count"
        >
          当前人数
          <strong>{{ pending.studentCount }} 人</strong>
        </div>
        <p class="b-help">
          确认后学生会随班号同步更新，仍属于同一个班；班级和系人数保持不变。
        </p>
      </div>
      <template #footer>
        <div class="b-dialog-actions">
          <el-button data-testid="confirm-cancel" class="b-secondary-btn" :disabled="submitting" @click="cancelConfirm">
            取消
          </el-button>
          <el-button
            data-testid="confirm-submit"
            class="b-primary-btn"
            type="primary"
            :loading="submitting"
            @click="confirmChange"
          >
            {{ submitting ? '修改中…' : '确认修改' }}
          </el-button>
        </div>
      </template>
    </el-dialog>
  </section>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import { changeClassId, getAllClasses, getStudentsByClass } from '@/api/advanced'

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

const students = ref([])
const studentsLoading = ref(false)
const studentsError = ref('')

// 成功改号后，等列表刷新成功才把旧班号选择更新为新班号。
const pendingSelectOldClass = ref('')

const selectedClass = computed(
  () => classes.value.find((item) => item.class_id === oldClassId.value) || null,
)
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
  students.value = []
  studentsError.value = ''
}

async function loadStudentsForResult(classId = changeResult.value?.newClassId) {
  if (!classId) return false
  if (studentsLoading.value) return false
  studentsLoading.value = true
  studentsError.value = ''
  try {
    const data = await getStudentsByClass(classId)
    // 新一次操作开始会清空 changeResult；避免旧请求覆盖新界面。
    if (changeResult.value?.newClassId !== classId) return false
    students.value = data.items
    return true
  } catch (error) {
    if (changeResult.value?.newClassId === classId) {
      students.value = []
      studentsError.value = error?.message || '请稍后重试'
    }
    return false
  } finally {
    studentsLoading.value = false
  }
}

function retryStudents() {
  if (studentsLoading.value) return
  loadStudentsForResult()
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
    studentCount: selectedClass.value?.student_count ?? null,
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

function isOldClassMissing(error) {
  const status = Number(error?.status) || Number(error?.code)
  const message = String(error?.message || '')
  return status === 404 || /旧班号不存在|班级不存在/.test(message)
}

function isConcurrencyConflict(error) {
  const status = Number(error?.status) || Number(error?.code)
  const message = String(error?.message || '')
  return status === 409 && /操作冲突|刷新后重试/.test(message)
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
    if (changeResult.value?.newClassId === submitted.newClassId) {
      await loadStudentsForResult(submitted.newClassId)
    }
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
      if (isOldClassMissing(error)) {
        // 兼容公共文档 v1.0 的 400“旧班号不存在”和 B 当前的 404。
        classesStale.value = true
        classesError.value = '旧班号已不存在，请刷新班级列表核对。'
      } else if (isConcurrencyConflict(error)) {
        // 并发冲突由服务端回滚；不自动重试，提示刷新后再提交。
        classesStale.value = true
        classesError.value = '操作发生冲突，班级列表可能已变化，请刷新核对后再操作。'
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
  --b-ink: #17233d;
  --b-muted: #667594;
  --b-primary: #2f5bea;
  --b-border: rgba(79, 105, 166, 0.14);
  --b-surface: rgba(255, 255, 255, 0.86);
  position: relative;
  isolation: isolate;
  overflow: hidden;
  padding: clamp(18px, 3.2vw, 34px);
  border-radius: 28px;
  background:
    radial-gradient(820px 360px at 100% -8%, rgba(103, 137, 255, 0.2), transparent 64%),
    radial-gradient(620px 300px at -8% 8%, rgba(74, 205, 197, 0.14), transparent 58%),
    linear-gradient(145deg, #f9fbff 0%, #f1f5ff 48%, #f8fcff 100%);
  box-shadow:
    0 24px 60px rgba(38, 62, 124, 0.1),
    inset 0 1px 0 rgba(255, 255, 255, 0.9);
  animation: b-rise 0.45s ease both;
}

.b-page::before {
  content: '';
  position: absolute;
  z-index: -1;
  width: 360px;
  height: 360px;
  right: -150px;
  top: -190px;
  border-radius: 50%;
  border: 1px solid rgba(73, 107, 214, 0.16);
  box-shadow: 0 0 0 34px rgba(73, 107, 214, 0.04), 0 0 0 72px rgba(73, 107, 214, 0.025);
  pointer-events: none;
}

.b-hero {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 22px;
  margin-bottom: 22px;
}

.b-hero__copy {
  max-width: 780px;
}

.b-eyebrow {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  padding: 5px 11px;
  border: 1px solid rgba(78, 107, 178, 0.14);
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.68);
  box-shadow: 0 4px 14px rgba(54, 78, 138, 0.06);
  color: #52638a;
  font-size: 12px;
  font-weight: 600;
  letter-spacing: 0.06em;
}

.b-eyebrow__dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: linear-gradient(135deg, #2f5bea, #46c6bf);
  box-shadow: 0 0 0 4px rgba(47, 91, 234, 0.1);
}

.b-page__title {
  margin: 13px 0 9px;
  font-size: clamp(28px, 3.1vw, 36px);
  font-weight: 800;
  line-height: 1.15;
  letter-spacing: -0.025em;
  color: #17233d;
  background: linear-gradient(118deg, #17233d 8%, #2d4d9f 68%, #2f5bea 100%);
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
}

.b-page__subtitle {
  max-width: 720px;
  margin: 0;
  color: var(--b-muted);
  font-size: 14px;
  line-height: 1.8;
}

.b-hero__chips {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 14px;
}

.b-chip {
  padding: 5px 10px;
  border: 1px solid rgba(74, 107, 186, 0.14);
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.58);
  color: #52638a;
  font-size: 12px;
  font-weight: 600;
}

.b-hero__actions {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  gap: 10px;
  flex-shrink: 0;
}

.b-refresh-btn {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  min-height: 40px;
  padding: 9px 16px;
  border: 1px solid rgba(47, 91, 234, 0.18);
  border-radius: 12px;
  background: rgba(255, 255, 255, 0.88);
  color: #284bc4;
  font-weight: 600;
  box-shadow: 0 8px 20px rgba(47, 91, 234, 0.1);
}

.b-refresh-btn:hover,
.b-refresh-btn:focus-visible {
  border-color: rgba(47, 91, 234, 0.34);
  background: #fff;
  color: #1f3ea8;
}

.b-btn-icon {
  display: inline-flex;
  width: 16px;
  height: 16px;
}

.b-btn-icon svg {
  width: 100%;
  height: 100%;
}

.b-alert {
  margin-bottom: 16px;
  border-radius: 16px;
  border: 1px solid rgba(255, 255, 255, 0.62);
  box-shadow: 0 8px 22px rgba(78, 98, 146, 0.06);
}

.b-alert__body {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
  margin-top: 4px;
}

.b-alert-btn {
  border-radius: 10px;
}

.b-card {
  overflow: hidden;
  border: 1px solid var(--b-border);
  border-radius: 22px;
  background: rgba(255, 255, 255, 0.84);
  box-shadow: 0 18px 44px rgba(45, 68, 128, 0.08);
}

.b-card :deep(.el-card__header) {
  padding: 17px 22px;
  border-bottom: 1px solid rgba(83, 108, 168, 0.1);
  background: transparent;
}

.b-card :deep(.el-card__body) {
  padding: 20px 22px 22px;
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
  gap: 9px;
  flex-wrap: wrap;
}

.b-card__title {
  color: #1f2d4b;
  font-size: 16px;
  font-weight: 700;
}

.b-card__sub {
  color: #8590a8;
  font-size: 12px;
}

.b-soft-tag {
  border-color: rgba(66, 102, 207, 0.16);
  border-radius: 999px;
  background: #eff4ff;
  color: #4163c2;
  font-weight: 600;
}

.b-success-tag {
  border-color: rgba(24, 165, 116, 0.18);
  border-radius: 999px;
  background: #edfaf5;
  color: #0f8f63;
  font-weight: 600;
}

.b-form {
  max-width: 980px;
}

.b-form-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 18px;
}

.b-form-item {
  margin-bottom: 0;
}

.b-form :deep(.el-form-item__label) {
  width: 100%;
  height: auto;
  padding-bottom: 8px;
  line-height: 1.4;
}

.b-step-label {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  color: #34415f;
  font-size: 13px;
  font-weight: 700;
}

.b-step-index {
  display: inline-grid;
  place-items: center;
  width: 22px;
  height: 22px;
  border-radius: 50%;
  background: linear-gradient(135deg, #2f5bea, #5c8cff);
  color: #fff;
  font-size: 12px;
  font-weight: 700;
  box-shadow: 0 4px 10px rgba(47, 91, 234, 0.22);
}

.b-control {
  width: 100%;
}

.b-control :deep(.el-select__wrapper),
.b-control :deep(.el-input__wrapper) {
  min-height: 44px;
  border-radius: 12px;
  box-shadow: 0 0 0 1px rgba(74, 100, 161, 0.16) inset;
  background: rgba(255, 255, 255, 0.9);
}

.b-control :deep(.el-input__wrapper.is-focus),
.b-control :deep(.el-select__wrapper.is-focused) {
  box-shadow: 0 0 0 1px #5f83e8 inset, 0 0 0 4px rgba(63, 111, 255, 0.1);
}

.b-help {
  margin-top: 7px;
  color: #7b87a2;
  font-size: 12px;
  line-height: 1.6;
}

.b-help--alert {
  margin-top: 8px;
}

.b-current-card {
  display: flex;
  align-items: center;
  gap: 14px;
  margin-top: 18px;
  padding: 15px 17px;
  border: 1px solid rgba(72, 107, 204, 0.16);
  border-radius: 16px;
  background: linear-gradient(120deg, rgba(237, 243, 255, 0.92), rgba(246, 251, 255, 0.78));
}

.b-current-card--empty {
  border-style: dashed;
  border-color: rgba(83, 108, 168, 0.22);
  background: rgba(248, 250, 255, 0.7);
}

.b-current-card__icon {
  display: grid;
  place-items: center;
  flex: 0 0 42px;
  width: 42px;
  height: 42px;
  border-radius: 13px;
  background: linear-gradient(135deg, #2f5bea, #5d8cff);
  color: #fff;
  box-shadow: 0 8px 18px rgba(47, 91, 234, 0.2);
}

.b-current-card--empty .b-current-card__icon {
  background: #e9eefb;
  color: #7182ad;
  box-shadow: none;
}

.b-current-card__icon svg {
  width: 21px;
  height: 21px;
}

.b-current-card__body {
  display: flex;
  align-items: baseline;
  gap: 8px;
  flex-wrap: wrap;
  min-width: 0;
}

.b-current-card__eyebrow {
  width: 100%;
  color: #7b88a7;
  font-size: 11px;
  font-weight: 600;
  letter-spacing: 0.04em;
}

.b-current-card__body strong {
  color: #213867;
  font-size: 18px;
  font-weight: 800;
  letter-spacing: 0.01em;
}

.b-current-card__meta {
  color: #6e7d9d;
  font-size: 13px;
}

.b-current-card__placeholder {
  color: #7b88a7;
  font-size: 13px;
  line-height: 1.6;
}

.b-current-card__count {
  margin-left: auto;
  padding-left: 16px;
  border-left: 1px solid rgba(83, 108, 168, 0.14);
  text-align: right;
  white-space: nowrap;
}

.b-current-card__count span {
  display: block;
  color: #7b88a7;
  font-size: 11px;
}

.b-current-card__count strong {
  display: block;
  margin-top: 2px;
  color: #24345f;
  font-size: 24px;
  font-weight: 800;
  font-variant-numeric: tabular-nums;
}

.b-current-card__count small {
  margin-left: 3px;
  color: #7b88a7;
  font-size: 12px;
  font-weight: 500;
}

.b-form-error {
  margin-top: 16px;
}

.b-actions {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-top: 20px;
}

.b-primary-btn {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  min-height: 42px;
  padding: 10px 18px;
  border: none;
  border-radius: 12px;
  background: linear-gradient(135deg, #2f5bea, #4d82ff);
  color: #fff;
  font-weight: 700;
  box-shadow: 0 10px 22px rgba(47, 91, 234, 0.24);
}

.b-primary-btn:hover,
.b-primary-btn:focus-visible {
  background: linear-gradient(135deg, #264dcc, #4375f0);
  color: #fff;
}

.b-secondary-btn {
  border-radius: 12px;
  color: #52638a;
}

.b-change-error {
  margin-top: 16px;
}

.b-result {
  display: flex;
  align-items: center;
  gap: 16px;
  padding: 2px 4px;
}

.b-result__check {
  display: grid;
  place-items: center;
  flex: 0 0 50px;
  width: 50px;
  height: 50px;
  border-radius: 50%;
  background: linear-gradient(135deg, #10b981, #5ee0b0);
  color: #fff;
  box-shadow: 0 10px 22px rgba(16, 185, 129, 0.22);
}

.b-result__check svg {
  width: 25px;
  height: 25px;
}

.b-result__copy {
  min-width: 0;
}

.b-result__eyebrow {
  color: #0f8f63;
  font-size: 12px;
  font-weight: 700;
  letter-spacing: 0.06em;
}

.b-result__copy h3 {
  display: flex;
  align-items: center;
  gap: 9px;
  flex-wrap: wrap;
  margin: 3px 0 5px;
  color: #1f2d4b;
  font-size: 22px;
  font-weight: 800;
  letter-spacing: -0.01em;
}

.b-result__arrow {
  color: #8fa0c2;
  font-weight: 500;
}

.b-result__copy p {
  margin: 0;
  color: #7b88a7;
  font-size: 12px;
  line-height: 1.6;
}

.b-result__count {
  margin-left: auto;
  padding-left: 18px;
  border-left: 1px solid rgba(83, 108, 168, 0.14);
  text-align: right;
  white-space: nowrap;
}

.b-result__count span {
  display: block;
  color: #7b88a7;
  font-size: 11px;
}

.b-result__count strong {
  display: block;
  margin-top: 3px;
  color: #1f2d4b;
  font-size: 30px;
  font-weight: 800;
  line-height: 1;
  font-variant-numeric: tabular-nums;
}

.b-result__count small {
  margin-left: 4px;
  color: #7b88a7;
  font-size: 12px;
  font-weight: 500;
}

.b-students {
  margin-top: 18px;
  padding-top: 16px;
  border-top: 1px solid rgba(83, 108, 168, 0.12);
}

.b-students__head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
  margin-bottom: 10px;
}

.b-students__title {
  color: #33415f;
  font-size: 13px;
  font-weight: 700;
}

.b-students__sub {
  margin-left: 8px;
  color: #7b88a7;
  font-size: 11px;
}

.b-students__state {
  padding: 9px 11px;
  border-radius: 10px;
  background: #f6f8fd;
  color: #7b88a7;
  font-size: 12px;
}

.b-students__state.is-error {
  border: 1px solid rgba(239, 68, 68, 0.18);
  background: #fff6f6;
  color: #b42318;
}

.b-student-list {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.b-student-chip {
  display: inline-flex;
  align-items: baseline;
  gap: 6px;
  padding: 6px 10px;
  border: 1px solid rgba(80, 108, 172, 0.14);
  border-radius: 999px;
  background: #f7f9ff;
  color: #52638a;
  font-size: 12px;
}

.b-student-chip strong {
  color: #243867;
  font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
  font-size: 11px;
  font-weight: 700;
}

.b-confirm__lead {
  color: #33415f;
  font-size: 14px;
  line-height: 1.8;
}

.b-confirm__lead strong {
  color: #233d7a;
  font-weight: 800;
}

.b-confirm__map {
  display: flex;
  align-items: center;
  gap: 12px;
  margin: 16px 0 12px;
}

.b-confirm__side {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: 4px;
  min-width: 0;
  padding: 11px 13px;
  border: 1px solid rgba(80, 108, 172, 0.14);
  border-radius: 13px;
  background: #f7f9ff;
}

.b-confirm__side--new {
  border-color: rgba(47, 91, 234, 0.22);
  background: #f1f6ff;
}

.b-confirm__side span {
  color: #7b88a7;
  font-size: 11px;
}

.b-confirm__side strong {
  overflow-wrap: anywhere;
  color: #243867;
  font-size: 16px;
  font-weight: 800;
}

.b-confirm__arrow {
  color: #8fa0c2;
  font-size: 20px;
}

.b-confirm__meta {
  display: inline-flex;
  align-items: baseline;
  gap: 6px;
  margin-bottom: 10px;
  padding: 5px 10px;
  border-radius: 999px;
  background: #f5f7fc;
  color: #7b88a7;
  font-size: 12px;
}

.b-confirm__meta strong {
  color: #2d457d;
  font-size: 14px;
}

.b-dialog-actions {
  display: flex;
  justify-content: flex-end;
  gap: 10px;
}

@media (max-width: 760px) {
  .b-hero {
    flex-direction: column;
    gap: 16px;
  }

  .b-hero__actions {
    align-items: flex-start;
  }

  .b-form-grid {
    grid-template-columns: 1fr;
  }

  .b-result {
    align-items: flex-start;
    flex-wrap: wrap;
  }

  .b-result__count {
    width: 100%;
    margin-left: 66px;
    padding: 10px 0 0;
    border-top: 1px solid rgba(83, 108, 168, 0.12);
    border-left: none;
    text-align: left;
  }
}

@media (max-width: 520px) {
  .b-page {
    padding: 17px;
    border-radius: 22px;
  }

  .b-card :deep(.el-card__body) {
    padding: 17px;
  }

  .b-current-card {
    align-items: flex-start;
    flex-wrap: wrap;
  }

  .b-current-card__count {
    width: 100%;
    margin-left: 56px;
    padding: 8px 0 0;
    border-top: 1px solid rgba(83, 108, 168, 0.12);
    border-left: none;
    text-align: left;
  }

  .b-actions,
  .b-dialog-actions {
    flex-direction: column;
    align-items: stretch;
  }

  .b-actions .el-button,
  .b-dialog-actions .el-button {
    width: 100%;
    margin-left: 0;
  }

  .b-result__count {
    margin-left: 66px;
  }
}

@media (prefers-reduced-motion: reduce) {
  .b-page {
    animation: none;
  }
}

@keyframes b-rise {
  from {
    opacity: 0;
    transform: translateY(8px);
  }

  to {
    opacity: 1;
    transform: translateY(0);
  }
}
</style>
