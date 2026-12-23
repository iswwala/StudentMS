<template>
  <div class="page notfound">
    <h2 class="page-title">404 · 页面不存在</h2>
    <p class="page-desc">你访问的地址没有对应的页面。</p>
    <el-button type="primary" @click="router.push('/dashboard')">返回系统首页</el-button>
  </div>
</template>

<script setup>
import { useRouter } from 'vue-router'
const router = useRouter()
</script>

<style scoped>
.notfound {
  text-align: center;
  padding-top: 80px;
}

.notfound .page-desc {
  margin-bottom: 20px;
}
</style>