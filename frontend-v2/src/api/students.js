/** 学生模块接口 */
import api from '@/api/index'

export function getStudents(params = {}) {
  return api.get('/api/students', { params }).then((res) => res.data)
}

export function getStudent(studentId) {
  return api.get(`/api/students/${encodeURIComponent(studentId)}`).then((res) => res.data)
}

export function createStudent(payload) {
  return api.post('/api/students', payload).then((res) => res.data)
}

export function updateStudent(studentId, payload) {
  return api
    .put(`/api/students/${encodeURIComponent(studentId)}`, payload)
    .then((res) => res.data)
}

export function deleteStudent(studentId) {
  return api.delete(`/api/students/${encodeURIComponent(studentId)}`).then((res) => res.data)
}

/** 取某个班级的全部学生（按 total 分页循环） */
export async function getStudentsByClass(classId) {
  const items = []
  let page = 1
  while (true) {
    const data = await getStudents({ class_id: classId, page, page_size: 1000 })
    const pageItems = Array.isArray(data?.items) ? data.items : []
    items.push(...pageItems)
    if (items.length >= Number(data?.total || 0) || pageItems.length === 0) break
    page += 1
    if (page > 1000) break
  }
  return items
}

/** 取全部学生（按 total 分页循环） */
export async function getAllStudents(extraParams = {}) {
  const items = []
  let page = 1
  while (true) {
    const data = await getStudents({ ...extraParams, page, page_size: 1000 })
    const pageItems = Array.isArray(data?.items) ? data.items : []
    items.push(...pageItems)
    if (items.length >= Number(data?.total || 0) || pageItems.length === 0) break
    page += 1
    if (page > 1000) break
  }
  return items
}