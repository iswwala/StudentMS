<template>
  <div class="test-shell">
    <header class="test-header">
      <div class="test-brand">
        <span class="test-brand__name">StudentMS</span>
        <span class="test-brand__tag">B 页面独立测试入口</span>
      </div>
      <nav class="test-nav" aria-label="B 页面测试导航">
        <router-link to="/clubs/statistics">学会人数统计</router-link>
        <router-link to="/classes/change-id">班号修改</router-link>
      </nav>
    </header>
    <main class="test-main">
      <router-view />
    </main>
    <footer class="test-footer">
      独立测试入口，使用真实 B 页面/服务/测试库；不代表 C 公共布局与路由已完成集成。
    </footer>
  </div>
</template>

<style scoped>
.test-shell {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background: #f4f6f9;
  color: var(--el-text-color-primary);
  font-family:
    -apple-system, BlinkMacSystemFont, 'Segoe UI', 'PingFang SC', 'Microsoft YaHei', sans-serif;
}

.test-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  flex-wrap: wrap;
  padding: 14px 28px;
  background: #1f2d3d;
  color: #fff;
}

.test-brand {
  display: flex;
  align-items: baseline;
  gap: 10px;
  flex-wrap: wrap;
}

.test-brand__name {
  font-size: 18px;
  font-weight: 700;
  letter-spacing: 0.02em;
}

.test-brand__tag {
  font-size: 12px;
  color: #b9c4d0;
}

.test-nav {
  display: flex;
  align-items: center;
  gap: 18px;
  flex-wrap: wrap;
}

.test-nav a {
  color: #dbe4ee;
  font-size: 14px;
  text-decoration: none;
  padding: 6px 4px;
  border-bottom: 2px solid transparent;
}

.test-nav a.router-link-active {
  color: #fff;
  border-bottom-color: #409eff;
}

.test-main {
  width: min(1180px, 100%);
  margin: 0 auto;
  padding: 24px 28px 12px;
  flex: 1;
  box-sizing: border-box;
}

.test-footer {
  padding: 12px 28px 18px;
  color: #8a94a3;
  font-size: 12px;
  text-align: center;
}

@media (max-width: 640px) {
  .test-header {
    padding: 12px 16px;
  }

  .test-main {
    padding: 16px 14px 8px;
  }

  .test-footer {
    padding: 10px 14px 14px;
    text-align: left;
  }
}
</style>
