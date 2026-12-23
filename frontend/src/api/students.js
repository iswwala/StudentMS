/**
 * 学生模块接口（对应后端 app/api/students.py）。
 * 全部返回 {code, message, data}，这里统一解包成 data。
 */
import api from '@/api/index'

/** 学生列表：支持 page / page_size / keyword / class_id */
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

/** 取全部学生（下拉/统计用），按 total 分页循环，不假设一次取完 */
export async function getAllStudents(extraParams = {}) {
  const items = []
  let page = 1
  const pageSize = 1000
  while (true) {
    const data = await getStudents({ ...extraParams, page, page_size: pageSize })
    const pageItems = Array.isArray(data?.items) ? data.items : []
    items.push(...pageItems)
    if (items.length >= Number(data?.total || 0) || pageItems.length === 0) break
    page += 1
    if (page > 1000) break
  }
  return items
}