/** 系模块接口（含系人数核验游标存储过程） */
import api from '@/api/index'

export function getDepartments(params = {}) {
  return api.get('/api/departments', { params }).then((res) => res.data)
}

export function getDepartment(deptId) {
  return api.get(`/api/departments/${encodeURIComponent(deptId)}`).then((res) => res.data)
}

export function createDepartment(payload) {
  return api.post('/api/departments', payload).then((res) => res.data)
}

export function updateDepartment(deptId, payload) {
  return api
    .put(`/api/departments/${encodeURIComponent(deptId)}`, payload)
    .then((res) => res.data)
}

export function deleteDepartment(deptId) {
  return api.delete(`/api/departments/${encodeURIComponent(deptId)}`).then((res) => res.data)
}

/** 系人数核验（调用 sp_CheckDepartmentCount），返回差异列表或 [] */
export function checkDepartmentCount() {
  return api.post('/api/departments/check-count').then((res) => res.data)
}

/** 取全部系 */
export async function getAllDepartments() {
  const items = []
  let page = 1
  while (true) {
    const data = await getDepartments({ page, page_size: 1000 })
    const pageItems = Array.isArray(data?.items) ? data.items : []
    items.push(...pageItems)
    if (items.length >= Number(data?.total || 0) || pageItems.length === 0) break
    page += 1
    if (page > 1000) break
  }
  return items
}