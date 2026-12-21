/**
 * B 页面使用的接口封装。
 *
 * 依赖 C 公共实例 frontend/src/api/index.js；C 尚未提供该文件时，
 * 独立测试入口 frontend/tests/b-pages 会用 Vite alias 提供测试用 Axios 实例。
 * 页面不直接写 URL/端口，也不自行计算学会人数。
 */
import api from '@/api/index'

const CLASS_PAGE_SIZE = 1000

export class AdvancedApiError extends Error {
  constructor(message, { status = 0, code = 0, uncertain = false, cause = null } = {}) {
    super(message)
    this.name = 'AdvancedApiError'
    this.status = Number(status) || 0
    this.code = Number(code) || 0
    this.uncertain = Boolean(uncertain)
    this.cause = cause
  }
}

function findEnvelope(value) {
  if (!value || typeof value !== 'object') return null
  if (typeof value.code === 'number') return value
  if (value.data && typeof value.data === 'object' && typeof value.data.code === 'number') {
    return value.data
  }
  return null
}

function unwrap(response) {
  const envelope = findEnvelope(response)
  if (envelope) {
    if (envelope.code !== 200) {
      throw new AdvancedApiError(envelope.message || '请求失败', {
        status: envelope.code,
        code: envelope.code,
        uncertain: envelope.code >= 500,
      })
    }
    return envelope.data
  }

  // 兼容 C 的 axios 响应拦截器直接返回 data 的情况；仍只接受真实接口数据结构。
  if (Array.isArray(response)) return response
  if (response && Array.isArray(response.items) && 'total' in response) return response
  if (response && 'student_count' in response) return response

  throw new AdvancedApiError('服务返回格式不正确，请刷新核对', { uncertain: true })
}

function toApiError(error) {
  if (error instanceof AdvancedApiError) return error

  const response = error?.response
  const envelope = findEnvelope(response?.data) || findEnvelope(error)
  const status = Number(response?.status) || 0
  const code = Number(envelope?.code) || status
  const message = envelope?.message || error?.message || '请求失败'
  const uncertain =
    code >= 500 ||
    status >= 500 ||
    (!response && !envelope) ||
    error?.code === 'ECONNABORTED' ||
    error?.code === 'ERR_NETWORK'

  return new AdvancedApiError(message, { status, code, uncertain, cause: error })
}

async function request(promise) {
  try {
    return unwrap(await promise)
  } catch (error) {
    throw toApiError(error)
  }
}

export function getClubStatistics() {
  return request(api.get('/clubs/statistics')).then((data) => {
    if (!Array.isArray(data)) {
      throw new AdvancedApiError('学会统计返回格式不正确', { uncertain: true })
    }
    return data
  })
}

/**
 * 不假设一次请求能拿到全部班级：根据 total 按页循环，合并 items。
 * 使用 C 约定的 page / page_size（max 1000）和 {total, items} 包装。
 */
export async function getAllClasses() {
  const items = []
  let page = 1
  let total = 0

  while (true) {
    const data = await request(
      api.get('/classes', { params: { page, page_size: CLASS_PAGE_SIZE } }),
    )
    if (
      !data ||
      !Array.isArray(data.items) ||
      !Number.isFinite(Number(data.total)) ||
      Number(data.total) < 0
    ) {
      throw new AdvancedApiError('班级列表返回格式不正确', { uncertain: true })
    }

    const pageItems = data.items
    total = Number(data.total)
    items.push(...pageItems)

    if (items.length >= total || pageItems.length === 0) break
    page += 1
    if (page > 10000) {
      throw new AdvancedApiError('班级列表分页异常', { uncertain: true })
    }
  }

  return { items, total }
}

export function changeClassId(oldClassId, newClassId) {
  return request(
    api.post('/classes/change-id', {
      old_class_id: oldClassId,
      new_class_id: newClassId,
    }),
  ).then((data) => {
    if (!data || !Number.isFinite(Number(data.student_count))) {
      throw new AdvancedApiError('班号修改结果格式不正确，请刷新核对', { uncertain: true })
    }
    return { student_count: Number(data.student_count) }
  })
}
