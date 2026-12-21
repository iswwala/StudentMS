/**
 * 独立测试入口专用的 Axios 实例。
 * 只用于验证 B 页面；C 的公共 frontend/src/api/index.js 仍保持未实现。
 *
 * 按对接文档：baseURL 留空，开发/preview 通过 Vite 代理 /api；
 * timeout=10000；response 拦截器返回 {code,message,data} 包装（页面模块再统一解包）。
 *
 * 文档要求响应拦截器统一展示后端中文 message；B 页面的错误由页面内联横幅展示，
 * B API 请求携带 silentError 以避免重复提示。C 的公共实例应识别同一配置。
 */
import axios from 'axios'
import { ElMessage } from 'element-plus'

const api = axios.create({
  baseURL: '',
  timeout: 10000,
})

api.interceptors.response.use(
  (response) => response.data,
  (error) => {
    if (!error?.config?.silentError) {
      const message =
        error?.response?.data?.message || '无法连接服务器，请确认后端已启动'
      ElMessage.error(message)
    }
    return Promise.reject(error)
  },
)

export default api
