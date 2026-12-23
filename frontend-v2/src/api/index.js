/**
 * 公共 Axios 实例（v2 独立版本，与 v1 互不依赖）。
 *
 * 按 docs/API_Documentation.md：
 *   - baseURL 留空，由 Vite 代理 /api 到后端 8000 端口；
 *   - timeout 10000；
 *   - 响应拦截器返回 {code, message, data} 包装，业务代码取 res.data。
 *
 * silentError：页面需要自展示内联错误时带上，避免再弹全局提示。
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