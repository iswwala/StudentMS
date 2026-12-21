import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

const root = path.dirname(fileURLToPath(import.meta.url))
const publicSrc = path.resolve(root, '../../src')
const testApiIndex = path.resolve(root, 'src/api/index.js')

export default defineConfig({
  plugins: [vue()],
  resolve: {
    alias: [
      // C 的公共 api/index.js 尚为空文件；独立测试入口用测试用 Axios 实例替代。
      { find: '@/api/index', replacement: testApiIndex },
      { find: '@', replacement: publicSrc },
    ],
  },
  css: {
    // 公共 frontend/package.json 目前是空文件；测试入口禁用自动 PostCSS 配置搜索，
    // 避免 Vite 向上读取空 package.json。页面只使用 Element Plus + 普通 scoped CSS。
    postcss: { plugins: [] },
  },
  server: {
    host: '127.0.0.1',
    port: 5173,
    strictPort: true,
    proxy: {
      '/api': {
        target: 'http://127.0.0.1:8010',
        changeOrigin: true,
      },
    },
  },
  preview: {
    host: '127.0.0.1',
    port: 5173,
    strictPort: true,
    proxy: {
      '/api': {
        target: 'http://127.0.0.1:8010',
        changeOrigin: true,
      },
    },
  },
  build: {
    outDir: 'dist',
    emptyOutDir: true,
  },
})
