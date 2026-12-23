<template>
  <div class="page">
    <h1 class="page-title">404 · 页面不存在</h1>
    <p class="page-sub">你访问的地址没有对应的页面。</p>
    <el-button type="primary" style="margin-top: 16px" @click="router.push('/dashboard')">
      返回系统首页
    </el-button>
  </div>
</template>

<script setup>
import { useRouter } from 'vue-router'
const router = useRouter()
</script>

<style scoped>
.page {
  padding-top: 80px;
}
</style>