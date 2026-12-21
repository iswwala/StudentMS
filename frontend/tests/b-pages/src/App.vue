<template>
  <div class="test-shell">
    <header class="test-header">
      <div class="test-brand">
        <span class="test-brand__name">StudentMS</span>
        <span class="test-brand__tag">B独立演示 · 非公共前端</span>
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
      B独立演示（真实后端 + 测试库）；C 公共布局与路由尚未集成，本入口不是正式公共前端。
    </footer>
  </div>
</template>

<style scoped>
.test-shell {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background:
    radial-gradient(900px 430px at 8% 0%, rgba(204, 219, 255, 0.45), transparent 58%),
    #f4f7fc;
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
  background:
    radial-gradient(520px 180px at 85% -20%, rgba(84, 128, 255, 0.22), transparent 65%),
    linear-gradient(110deg, #18243a, #243756);
  color: #fff;
  box-shadow: 0 8px 24px rgba(24, 36, 58, 0.14);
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
  padding: 3px 8px;
  border: 1px solid rgba(255, 255, 255, 0.14);
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.08);
  color: #c6d3e5;
  font-size: 11px;
  letter-spacing: 0.03em;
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
  border-bottom-color: #7fb0ff;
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
