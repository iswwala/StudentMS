/**
 * 公共 Axios 实例。
 *
 * 按 docs/API_Documentation.md 1.2 节：
 *   - baseURL 留空，开发/预览时由 Vite 代理 /api 到后端；
 *   - timeout 10000；
 *   - 响应拦截器返回 {code, message, data} 包装，业务代码取 res.data。
 *
 * silentError：B 页面（学会统计、班号修改）的请求会带该配置，
 * 它们自行用页面内联横幅展示错误，这里不再重复弹全局提示。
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