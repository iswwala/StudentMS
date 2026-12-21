/**
 * 独立测试入口专用的 Axios 实例。
 * 只用于验证 B 页面；C 的公共 frontend/src/api/index.js 仍保持未实现。
 *
 * 约定与 C 的 API 文档一致：baseURL=/api、timeout=10000、response 拦截器
 * 返回 {code,message,data} 包装（页面模块再统一解包）。
 */
import axios from 'axios'

const api = axios.create({
  baseURL: '/api',
  timeout: 10000,
})

api.interceptors.response.use(
  (response) => response.data,
  (error) => Promise.reject(error),
)

export default api
