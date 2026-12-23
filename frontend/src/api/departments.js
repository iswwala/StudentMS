/**
 * 系模块接口（对应后端 app/api/departments.py）。
 * 含系人数核验游标存储过程调用 POST /api/departments/check-count。
 */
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

/**
 * 系人数核验（调用游标存储过程 sp_CheckDepartmentCount）。
 * 返回被修正的系列表：[{dept_id, dept_name, original_count, actual_count}]
 * 无差异时返回空数组。
 */
export function checkDepartmentCount() {
  return api.post('/api/departments/check-count').then((res) => res.data)
}

/** 取全部系（下拉框用） */
export async function getAllDepartments() {
  const items = []
  let page = 1
  const pageSize = 1000
  while (true) {
    const data = await getDepartments({ page, page_size: pageSize })
    const pageItems = Array.isArray(data?.items) ? data.items : []
    items.push(...pageItems)
    if (items.length >= Number(data?.total || 0) || pageItems.length === 0) break
    page += 1
    if (page > 1000) break
  }
  return items
}