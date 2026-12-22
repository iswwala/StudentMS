import { createRouter, createWebHistory } from 'vue-router'

const routes = [
  {
    path: '/',
    redirect: '/clubs/statistics',
  },
  {
    path: '/clubs/statistics',
    name: 'ClubStatistics',
    component: () => import('@/views/ClubStatistics.vue'),
  },
  {
    path: '/classes/change-id',
    name: 'ChangeClass',
    component: () => import('@/views/ChangeClass.vue'),
  },
  {
    path: '/:pathMatch(.*)*',
    redirect: '/clubs/statistics',
  },
]

export default createRouter({
  history: createWebHistory(),
  routes,
})
