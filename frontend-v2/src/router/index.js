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
    path: '/departments',
    name: 'DepartmentView',
    component: () => import('@/views/DepartmentView.vue'),
    meta: { title: '系管理' },
  },
  {
    path: '/clubs',
    name: 'ClubView',
    component: () => import('@/views/ClubView.vue'),
    meta: { title: '学会管理' },
  },

  /*
   * 以下三个高级功能已并入对应业务页面（标签页形式），
   * 旧地址保留为跳转，避免已有书签/链接失效。
   */
  {
    path: '/clubs/statistics',
    redirect: { path: '/clubs', query: { tab: 'statistics' } },
  },
  {
    path: '/classes/change-id',
    redirect: { path: '/classes', query: { tab: 'change-id' } },
  },
  {
    path: '/departments/check-count',
    redirect: { path: '/departments', query: { tab: 'check-count' } },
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