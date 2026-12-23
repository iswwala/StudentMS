<template>
  <el-container class="shell">
    <el-aside :width="collapsed ? '56px' : '210px'" class="aside">
      <div class="brand" :class="{ 'brand--mini': collapsed }">
        <span class="brand-name" v-if="!collapsed">学生管理系统</span>
        <span class="brand-mark" v-else>学</span>
      </div>

      <el-menu
        :default-active="activeMenu"
        :collapse="collapsed"
        :collapse-transition="false"
        router
        class="menu"
      >
        <el-menu-item index="/dashboard">
          <el-icon><HomeFilled /></el-icon>
          <template #title>系统首页</template>
        </el-menu-item>
        <el-menu-item index="/students">
          <el-icon><User /></el-icon>
          <template #title>学生管理</template>
        </el-menu-item>
        <el-menu-item index="/classes">
          <el-icon><School /></el-icon>
          <template #title>班级管理</template>
        </el-menu-item>
        <el-menu-item index="/departments">
          <el-icon><OfficeBuilding /></el-icon>
          <template #title>系管理</template>
        </el-menu-item>
        <el-menu-item index="/clubs">
          <el-icon><Flag /></el-icon>
          <template #title>学会管理</template>
        </el-menu-item>
      </el-menu>
    </el-aside>

    <el-container>
      <el-header class="header">
        <el-button text class="collapse-btn" @click="collapsed = !collapsed">
          <el-icon :size="16">
            <Fold v-if="!collapsed" />
            <Expand v-else />
          </el-icon>
        </el-button>
        <span class="header-title">{{ title }}</span>
      </el-header>

      <el-main class="main">
        <router-view />
      </el-main>
    </el-container>
  </el-container>
</template>

<script setup>
import { computed, ref } from 'vue'
import { useRoute } from 'vue-router'

const collapsed = ref(false)
const route = useRoute()
const activeMenu = computed(() => route.path)
const title = computed(() => route.meta?.title || '学生管理系统')
</script>

<style scoped>
.shell {
  height: 100vh;
}

.aside {
  background: #ffffff;
  border-right: 1px solid var(--c-border);
  overflow-x: hidden;
  transition: width var(--transition);
}

.brand {
  height: 56px;
  display: flex;
  align-items: center;
  padding: 0 16px;
  border-bottom: 1px solid var(--c-border);
}

.brand--mini {
  justify-content: center;
  padding: 0;
}

.brand-name {
  font-size: 15px;
  font-weight: 600;
  color: var(--c-text);
  white-space: nowrap;
}

.brand-mark {
  font-size: 15px;
  font-weight: 600;
  color: var(--c-primary);
}

.menu {
  border-right: none;
  background: transparent;
}

.menu :deep(.el-menu-item) {
  height: 40px;
  line-height: 40px;
  font-size: 13px;
  color: var(--c-text-secondary);
}

.menu :deep(.el-menu-item:hover) {
  background: #f5f6f8;
  color: var(--c-text);
}

.menu :deep(.el-menu-item.is-active) {
  background: var(--c-primary-soft);
  color: var(--c-primary);
  font-weight: 500;
}

.header {
  height: 56px;
  display: flex;
  align-items: center;
  gap: 8px;
  background: #ffffff;
  border-bottom: 1px solid var(--c-border);
  padding: 0 16px;
}

.collapse-btn {
  padding: 6px;
  color: var(--c-text-secondary);
}

.header-title {
  font-size: 14px;
  font-weight: 500;
}

.main {
  padding: 0;
  overflow-y: auto;
  background: var(--c-bg);
}
</style>