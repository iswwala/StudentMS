/** 学会模块接口（含学会人数统计视图） */
import api from '@/api/index'

export function getClubs(params = {}) {
  return api.get('/api/clubs', { params }).then((res) => res.data)
}

export function getClub(clubId) {
  return api.get(`/api/clubs/${encodeURIComponent(clubId)}`).then((res) => res.data)
}

export function createClub(payload) {
  return api.post('/api/clubs', payload).then((res) => res.data)
}

export function updateClub(clubId, payload) {
  return api
    .put(`/api/clubs/${encodeURIComponent(clubId)}`, payload)
    .then((res) => res.data)
}

export function deleteClub(clubId) {
  return api.delete(`/api/clubs/${encodeURIComponent(clubId)}`).then((res) => res.data)
}

/** 学会人数统计（读取视图 v_ClubStudentCount） */
export function getClubStatistics() {
  return api.get('/api/clubs/statistics').then((res) => res.data)
}

/** 取全部学会 */
export async function getAllClubs() {
  const items = []
  let page = 1
  while (true) {
    const data = await getClubs({ page, page_size: 1000 })
    const pageItems = Array.isArray(data?.items) ? data.items : []
    items.push(...pageItems)
    if (items.length >= Number(data?.total || 0) || pageItems.length === 0) break
    page += 1
    if (page > 1000) break
  }
  return items
}