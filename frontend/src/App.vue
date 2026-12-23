<template>
  <el-container class="app-shell">
    <el-aside :width="collapsed ? '64px' : '220px'" class="app-aside">
      <div class="brand" :class="{ 'brand--mini': collapsed }">
        <span class="brand-logo">🎓</span>
        <span v-if="!collapsed" class="brand-name">StudentMS</span>
      </div>
      <el-menu
        :default-active="activeMenu"
        :collapse="collapsed"
        :collapse-transition="false"
        router
        class="app-menu"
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

        <el-menu-item index="/clubs/statistics">
          <el-icon><DataAnalysis /></el-icon>
          <template #title>学会人数统计</template>
        </el-menu-item>

        <el-menu-item index="/classes/change-id">
          <el-icon><Switch /></el-icon>
          <template #title>班号修改</template>
        </el-menu-item>

        <el-menu-item index="/departments/check-count">
          <el-icon><Checked /></el-icon>
          <template #title>系人数核验</template>
        </el-menu-item>
      </el-menu>
    </el-aside>

    <el-container>
      <el-header class="app-header">
        <el-button text class="collapse-btn" @click="collapsed = !collapsed">
          <el-icon :size="18">
            <Fold v-if="!collapsed" />
            <Expand v-else />
          </el-icon>
        </el-button>
        <span class="header-title">{{ currentTitle }}</span>
        <div class="toolbar-spacer" />
        <el-tag type="success" effect="plain" size="small" round>
          数据库课程设计
        </el-tag>
      </el-header>

      <el-main class="app-main">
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

const currentTitle = computed(() => route.meta?.title || '学生管理系统')
</script>

<style scoped>
.app-shell {
  height: 100vh;
}

.app-aside {
  background: #16233d;
  transition: width 0.2s ease;
  overflow-x: hidden;
}

.brand {
  height: 56px;
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 0 18px;
  color: #fff;
  border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  white-space: nowrap;
}

.brand--mini {
  justify-content: center;
  padding: 0;
}

.brand-logo {
  font-size: 20px;
}

.brand-name {
  font-size: 16px;
  font-weight: 700;
  letter-spacing: 0.5px;
}

.app-menu {
  border-right: none;
  background: transparent;
}

.app-menu :deep(.el-menu-item) {
  color: #b6c2d9;
}

.app-menu :deep(.el-menu-item:hover) {
  background: rgba(255, 255, 255, 0.06);
  color: #fff;
}

.app-menu :deep(.el-menu-item.is-active) {
  background: linear-gradient(90deg, rgba(47, 95, 208, 0.9), rgba(47, 95, 208, 0.35));
  color: #fff;
}

.app-header {
  height: 56px;
  display: flex;
  align-items: center;
  gap: 8px;
  background: #fff;
  border-bottom: 1px solid var(--sms-border);
  padding: 0 16px;
}

.collapse-btn {
  padding: 6px;
}

.header-title {
  font-size: 15px;
  font-weight: 600;
}

.app-main {
  padding: 0;
  overflow-y: auto;
  background: var(--sms-bg);
}
</style>