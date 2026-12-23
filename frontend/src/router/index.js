import { createRouter, createWebHistory } from 'vue-router'

const routes = [
  { path: '/', redirect: '/dashboard' },
  {
    path: '/dashboard',
    name: 'Dashboard',
    component: () => import('@/views/Dashboard.vue'),
    meta: { title: '系统首页' },
  },
  {
    path: '/students',
    name: 'StudentView',
    component: () => import('@/views/StudentView.vue'),
    meta: { title: '学生管理' },
  },
  {
    path: '/classes',
    name: 'ClassView',
    component: () => import('@/views/ClassView.vue'),
    meta: { title: '班级管理' },
  },
  {
    path: '/classes/change-id',
    name: 'ChangeClass',
    component: () => import('@/views/ChangeClass.vue'),
    meta: { title: '班号修改' },
  },
  {
    path: '/departments',
    name: 'DepartmentView',
    component: () => import('@/views/DepartmentView.vue'),
    meta: { title: '系管理' },
  },
  {
    path: '/departments/check-count',
    name: 'CheckDepartment',
    component: () => import('@/views/CheckDepartment.vue'),
    meta: { title: '系人数核验' },
  },
  {
    path: '/clubs',
    name: 'ClubView',
    component: () => import('@/views/ClubView.vue'),
    meta: { title: '学会管理' },
  },
  {
    path: '/clubs/statistics',
    name: 'ClubStatistics',
    component: () => import('@/views/ClubStatistics.vue'),
    meta: { title: '学会人数统计' },
  },
  {
    path: '/:pathMatch(.*)*',
    name: 'NotFound',
    component: () => import('@/views/NotFound.vue'),
    meta: { title: '页面不存在' },
  },
]

const router = createRouter({
  history: createWebHistory(),
  routes,
})

router.afterEach((to) => {
  document.title = to.meta?.title ? `${to.meta.title} · StudentMS` : 'StudentMS'
})

export default router