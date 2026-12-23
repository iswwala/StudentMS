/**
 * 班级模块接口（对应后端 app/api/classes.py）。
 * 含班号修改存储过程调用（同样是 POST /api/classes/change-id）。
 */
import api from '@/api/index'

export function getClasses(params = {}) {
  return api.get('/api/classes', { params }).then((res) => res.data)
}

export function getClass(classId) {
  return api.get(`/api/classes/${encodeURIComponent(classId)}`).then((res) => res.data)
}

export function createClass(payload) {
  return api.post('/api/classes', payload).then((res) => res.data)
}

export function updateClass(classId, payload) {
  return api
    .put(`/api/classes/${encodeURIComponent(classId)}`, payload)
    .then((res) => res.data)
}

export function deleteClass(classId) {
  return api.delete(`/api/classes/${encodeURIComponent(classId)}`).then((res) => res.data)
}

/** 班号修改（调用存储过程 sp_ChangeClassID），返回 {student_count} */
export function changeClassId(oldClassId, newClassId) {
  return api
    .post('/api/classes/change-id', {
      old_class_id: oldClassId,
      new_class_id: newClassId,
    })
    .then((res) => res.data)
}

/** 取全部班级（下拉框用） */
export async function getAllClasses() {
  const items = []
  let page = 1
  const pageSize = 1000
  while (true) {
    const data = await getClasses({ page, page_size: pageSize })
    const pageItems = Array.isArray(data?.items) ? data.items : []
    items.push(...pageItems)
    if (items.length >= Number(data?.total || 0) || pageItems.length === 0) break
    page += 1
    if (page > 1000) break
  }
  return items
}