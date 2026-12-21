import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import assert from 'node:assert/strict'
import { chromium } from 'playwright-core'

const __dirname = path.dirname(fileURLToPath(import.meta.url))
const ROOT = path.resolve(__dirname, '../../..')
const PY = path.join(ROOT, 'backend', '.venv', 'Scripts', 'python.exe')
const DB_HELPER = path.join(__dirname, 'db_helper.py')
const WEB = process.env.B_WEB_BASE || 'http://127.0.0.1:5173'
const API = process.env.B_API_BASE || 'http://127.0.0.1:8000'
const CHROME = process.env.CHROME_PATH || 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe'
const SHOTS = path.join(__dirname, 'screenshots')
const LOGS = path.join(__dirname, 'logs')
fs.mkdirSync(SHOTS, { recursive: true })
fs.mkdirSync(LOGS, { recursive: true })

const logLines = []
const results = []
let browser

function log(message) {
  const line = `[${new Date().toISOString()}] ${message}`
  console.log(line)
  logLines.push(line)
}

function runDbHelper(args) {
  const env = { ...process.env, PYTHONUTF8: '1', PYTHONIOENCODING: 'utf-8' }
  return execFileSync(PY, [DB_HELPER, ...args], {
    cwd: ROOT,
    encoding: 'utf8',
    env,
  })
}

async function resetDb() {
  runDbHelper(['--reset'])
}

async function checkDb() {
  return JSON.parse(runDbHelper(['--check']))
}

async function api(pathname, options = {}) {
  const response = await fetch(`${API}${pathname}`, {
    method: options.method || 'GET',
    headers: { 'Content-Type': 'application/json', ...(options.headers || {}) },
    body: options.body === undefined ? undefined : JSON.stringify(options.body),
  })
  const text = await response.text()
  let payload = null
  try {
    payload = JSON.parse(text)
  } catch {
    payload = text
  }
  if (!response.ok) {
    throw new Error(`API ${options.method || 'GET'} ${pathname} -> ${response.status}: ${text}`)
  }
  return payload
}

function attachMonitors(page) {
  const consoleErrors = []
  const pageErrors = []
  const failedRequests = []
  const apiRequests = []
  page.on('console', (message) => {
    if (message.type() === 'error') consoleErrors.push(message.text())
  })
  page.on('pageerror', (error) => pageErrors.push(String(error)))
  page.on('requestfailed', (request) => {
    failedRequests.push({
      method: request.method(),
      url: request.url(),
      error: request.failure()?.errorText || 'unknown',
    })
  })
  page.on('request', (request) => {
    if (request.url().includes('/api/')) {
      apiRequests.push({ method: request.method(), url: request.url() })
    }
  })
  return { consoleErrors, pageErrors, failedRequests, apiRequests }
}

async function withPage(fn, viewport = { width: 1280, height: 900 }) {
  const context = await browser.newContext({ viewport, locale: 'zh-CN' })
  const page = await context.newPage()
  page.setDefaultTimeout(15000)
  const monitors = attachMonitors(page)
  try {
    return await fn({ page, context, ...monitors })
  } finally {
    await context.close()
  }
}

async function openStats(page) {
  await page.goto(`${WEB}/clubs/statistics`, { waitUntil: 'domcontentloaded' })
  await page.waitForSelector(
    '[data-testid=stats-table], [data-testid=stats-empty], [data-testid=stats-initial-error]',
  )
}

async function waitStatsRows(page, count = 3) {
  await page.locator('[data-testid=stats-table] .el-table__row').nth(count - 1).waitFor()
  assert.equal(await page.locator('[data-testid=stats-table] .el-table__row').count(), count)
}

async function waitFormEnabled(page) {
  await page.waitForFunction(
    () => {
      const input = document.querySelector('[data-testid=old-class-select] input')
      return Boolean(input && !input.disabled)
    },
    null,
    { timeout: 15000 },
  )
}

async function openChange(page) {
  const responsePromise = page.waitForResponse(
    (response) =>
      response.url().includes('/api/classes?') &&
      response.request().method() === 'GET' &&
      response.status() === 200,
  )
  await page.goto(`${WEB}/classes/change-id`, { waitUntil: 'domcontentloaded' })
  await responsePromise
  await waitFormEnabled(page)
}

async function selectOldClass(page, classId) {
  await page.locator('[data-testid=old-class-select]').click()
  const option = page.locator('.el-select-dropdown__item').filter({ hasText: classId }).first()
  await option.waitFor({ state: 'visible' })
  await option.click()
}

function newClassInput(page) {
  return page
    .locator('.b-form .el-form-item')
    .filter({ hasText: '新班号' })
    .locator('input')
    .first()
}

async function fillNewClass(page, value) {
  await newClassInput(page).fill(value)
}

async function openConfirm(page) {
  await page.locator('[data-testid=change-submit]').click()
  await page.locator('.el-dialog').waitFor({ state: 'visible' })
}

async function confirmChange(page) {
  await page.locator('[data-testid=confirm-submit]').click()
}

async function confirmChangeWithResponse(page) {
  const responsePromise = page.waitForResponse(
    (response) =>
      response.url().endsWith('/api/classes/change-id') &&
      response.request().method() === 'POST',
  )
  await confirmChange(page)
  return responsePromise
}

async function waitChangeResult(page) {
  await page.locator('[data-testid=change-result]').waitFor({ state: 'visible' })
}

async function waitChangeError(page) {
  await page.locator('[data-testid=change-error]').waitFor({ state: 'visible' })
  // 等确认弹窗关闭动画结束，避免截图/断言读到正在关闭的空 pending 内容。
  await page.locator('.el-dialog').waitFor({ state: 'hidden' })
}

async function screenshot(page, name) {
  // Wait for entry/fade animations and dialog overlays to settle so screenshots
  // show the real settled page rather than a transitional frame.
  await page.waitForTimeout(500)
  await page.screenshot({ path: path.join(SHOTS, name), fullPage: true })
}

async function scenarioWithMonitors(name, fn, options = {}) {
  try {
    await resetDb()
    const result = await withPage(async (ctx) => {
      const extra = await fn(ctx)
      if (ctx.pageErrors.length) {
        throw new Error(`pageerror: ${ctx.pageErrors.join(' | ')}`)
      }
      return {
        extra: extra || null,
        monitors: {
          consoleErrors: ctx.consoleErrors,
          pageErrors: ctx.pageErrors,
          failedRequests: ctx.failedRequests,
          apiRequests: ctx.apiRequests,
        },
      }
    }, options.viewport)
    results.push({
      name,
      passed: true,
      extra: result.extra,
      ...result.monitors,
    })
    log(`PASS ${name}`)
  } catch (error) {
    results.push({ name, passed: false, error: error.message, stack: error.stack })
    log(`FAIL ${name}: ${error.message}`)
  }
}

function visibleRowsText(page) {
  return page.locator('[data-testid=stats-table] .el-table__row').allInnerTexts()
}

function postCount(apiRequests) {
  return apiRequests.filter(
    (request) =>
      request.method === 'POST' && request.url.includes('/api/classes/change-id'),
  ).length
}

function assertRequestUrls(apiRequests) {
  assert.ok(apiRequests.length > 0, 'expected at least one API request')
  for (const request of apiRequests) {
    assert.ok(
      request.url.startsWith(`${WEB}/api/`),
      `unexpected API request URL (must be <web>/api/...): ${request.url}`,
    )
    assert.ok(!request.url.includes('/api/api/'), `duplicate /api prefix: ${request.url}`)
  }
}

function deferred() {
  let resolve
  const promise = new Promise((done) => {
    resolve = done
  })
  return { promise, resolve }
}

async function main() {
  // 确认服务可达（不打印任何凭据）。
  const health = await fetch(`${API}/api/health`)
  assert.equal(health.status, 200)
  const web = await fetch(WEB)
  assert.equal(web.status, 200)

  browser = await chromium.launch({
    executablePath: CHROME,
    headless: true,
  })
  log(`Chrome executable: ${CHROME}`)

  await scenarioWithMonitors('navigation-direct-reload', async ({ page, apiRequests }) => {
    await openStats(page)
    await waitStatsRows(page)
    await page.getByRole('link', { name: '班号修改' }).click()
    await page.waitForURL('**/classes/change-id')
    await page.locator('[data-testid=old-class-select]').waitFor()
    await page.reload({ waitUntil: 'domcontentloaded' })
    await page.locator('[data-testid=old-class-select]').waitFor()
    await page.getByRole('link', { name: '学会人数统计' }).click()
    await page.waitForURL('**/clubs/statistics')
    await waitStatsRows(page)
    await page.reload({ waitUntil: 'domcontentloaded' })
    await waitStatsRows(page)
    assertRequestUrls(apiRequests)
    return { title: await page.locator('.b-page__title').innerText(), requestUrls: apiRequests.map((r) => r.url) }
  })

  await scenarioWithMonitors('statistics-normal-empty-club', async ({ page }) => {
    await openStats(page)
    await waitStatsRows(page)
    const rows = await visibleRowsText(page)
    assert.ok(rows.some((text) => text.includes('K01') && text.includes('2')))
    assert.ok(rows.some((text) => text.includes('K02') && text.includes('1')))
    assert.ok(rows.some((text) => text.includes('K03') && text.includes('0')))
    assert.equal(rows.length, 3)
    await page.locator('[data-testid=stats-summary]').waitFor()
    assert.equal(await page.locator('[data-testid=stats-total]').innerText(), '3')
    assert.equal(await page.locator('[data-testid=stats-empty-clubs]').innerText(), '1')
    assert.equal(await page.locator('[data-testid=stats-membership-count]').innerText(), '3')
    await screenshot(page, 'stats-normal.png')
    return { rows }
  })

  await scenarioWithMonitors('statistics-refresh-failure-keeps-old-data', async ({ page }) => {
    await openStats(page)
    await waitStatsRows(page)
    const fail = async (route) =>
      route.fulfill({
        status: 500,
        contentType: 'application/json',
        body: JSON.stringify({ code: 500, message: '数据库操作失败，请稍后重试', data: null }),
      })
    await page.route('**/api/clubs/statistics', fail)
    await page.locator('[data-testid=stats-refresh]').click()
    await page.locator('[data-testid=stats-stale-alert]').waitFor()
    await waitStatsRows(page)
    assert.ok((await page.locator('[data-testid=stats-stale-alert]').innerText()).includes('刷新失败'))
    await screenshot(page, 'stats-stale.png')
    await page.unroute('**/api/clubs/statistics', fail)
    await page.locator('[data-testid=stats-stale-retry]').click()
    await page.locator('[data-testid=stats-stale-alert]').waitFor({ state: 'detached' })
    await waitStatsRows(page)
    return { staleRecovered: true }
  })

  await scenarioWithMonitors('statistics-initial-failure-retry', async ({ page }) => {
    const fail = async (route) =>
      route.fulfill({
        status: 500,
        contentType: 'application/json',
        body: JSON.stringify({ code: 500, message: '数据库操作失败，请稍后重试', data: null }),
      })
    await page.route('**/api/clubs/statistics', fail)
    await openStats(page)
    await page.locator('[data-testid=stats-initial-error]').waitFor()
    assert.equal(await page.locator('[data-testid=stats-table]').count(), 0)
    assert.equal(await page.locator('.el-message--error').count(), 0)
    await screenshot(page, 'stats-initial-error.png')
    await page.unroute('**/api/clubs/statistics', fail)
    await page.locator('[data-testid=stats-retry]').click()
    await waitStatsRows(page)
    return { retryRecovered: true }
  })

  await scenarioWithMonitors('statistics-no-clubs', async ({ page }) => {
    await openStats(page)
    await waitStatsRows(page)
    for (const clubId of ['K01', 'K02', 'K03']) {
      await api(`/api/clubs/${clubId}`, { method: 'DELETE' })
    }
    await page.locator('[data-testid=stats-refresh]').click()
    await page.locator('[data-testid=stats-empty]').waitFor()
    assert.equal(await page.locator('[data-testid=stats-table]').count(), 0)
    assert.equal(await page.locator('[data-testid=stats-total]').innerText(), '0')
    assert.equal(await page.locator('[data-testid=stats-empty-clubs]').innerText(), '0')
    assert.equal(await page.locator('[data-testid=stats-membership-count]').innerText(), '0')
    await screenshot(page, 'stats-empty.png')
    await resetDb()
    await page.locator('[data-testid=stats-refresh]').click()
    await waitStatsRows(page)
    return { emptyState: true, recovered: true }
  })

  await scenarioWithMonitors('change-class-list-and-search', async ({ page }) => {
    await openChange(page)
    await page.locator('[data-testid=old-class-select]').click()
    await page.locator('.el-select-dropdown__item').first().waitFor()
    const allOptions = await page.locator('.el-select-dropdown__item').allInnerTexts()
    assert.ok(allOptions.some((text) => text.includes('C01')))
    assert.ok(allOptions.some((text) => text.includes('C04')))
    assert.ok(allOptions.some((text) => text.includes('C01') && text.includes('当前 2 人')))

    const searchInput = page.locator('[data-testid=old-class-select] input').first()
    await searchInput.fill('C02')
    await page.locator('.el-select-dropdown__item').filter({ hasText: 'C02' }).first().waitFor()
    const visible = await page.locator('.el-select-dropdown__item:visible').allInnerTexts()
    assert.ok(visible.some((text) => text.includes('C02')))
    assert.ok(!visible.some((text) => text.includes('C01')))
    await page.keyboard.press('Escape')
    return { allOptions }
  })

  await scenarioWithMonitors('change-class-list-failure-retry', async ({ page }) => {
    const fail = async (route) =>
      route.fulfill({
        status: 500,
        contentType: 'application/json',
        body: JSON.stringify({ code: 500, message: '数据库操作失败，请稍后重试', data: null }),
      })
    await page.route(/\/api\/classes\?/, fail)
    await page.goto(`${WEB}/classes/change-id`, { waitUntil: 'domcontentloaded' })
    await page.locator('[data-testid=classes-error]').waitFor()
    await page.unroute(/\/api\/classes\?/, fail)
    const responsePromise = page.waitForResponse(
      (response) =>
        response.url().includes('/api/classes?') &&
        response.request().method() === 'GET' &&
        response.status() === 200,
    )
    await page.locator('[data-testid=classes-retry]').click()
    await responsePromise
    await waitFormEnabled(page)
    return { retryRecovered: true }
  })

  await scenarioWithMonitors('change-validation-empty-and-overlong', async ({ page }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, '')
    await page.locator('[data-testid=change-submit]').click()
    await page.locator('[data-testid=change-form-error]').waitFor()
    assert.ok((await page.locator('[data-testid=change-form-error]').innerText()).includes('请输入新班号'))
    assert.equal(await page.locator('.el-dialog').count(), 0)
    await fillNewClass(page, '   ')
    await page.locator('[data-testid=change-submit]').click()
    await page.locator('[data-testid=change-form-error]').waitFor()
    assert.ok((await page.locator('[data-testid=change-form-error]').innerText()).includes('请输入新班号'))
    assert.equal(await page.locator('.el-dialog').count(), 0)
    await fillNewClass(page, 'X'.repeat(21))
    await page.locator('[data-testid=change-submit]').click()
    await page.locator('[data-testid=change-form-error]').waitFor()
    assert.ok((await page.locator('[data-testid=change-form-error]').innerText()).includes('不能超过20个字符'))
    return { frontendValidation: true }
  })

  await scenarioWithMonitors('change-confirm-cancel', async ({ page, apiRequests }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01R')
    await openConfirm(page)
    const dialogText = await page.locator('.el-dialog').innerText()
    assert.ok(dialogText.includes('C01'))
    assert.ok(dialogText.includes('C01R'))
    assert.ok((await page.locator('[data-testid=confirm-current-count]').innerText()).includes('2 人'))
    await page.locator('[data-testid=confirm-cancel]').click()
    await page.locator('.el-dialog').waitFor({ state: 'hidden' })
    assert.equal(postCount(apiRequests), 0)
    assert.equal(await page.locator('[data-testid=change-result]').count(), 0)
    const db = await checkDb()
    assert.equal(db.classes.C01, 2)
    return { cancelled: true, postRequests: postCount(apiRequests) }
  })

  await scenarioWithMonitors('change-success-form-update-db-check', async ({ page, apiRequests }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01R')
    await openConfirm(page)
    const dialogText = await page.locator('.el-dialog').innerText()
    assert.ok(dialogText.includes('C01'))
    assert.ok(dialogText.includes('C01R'))
    await page.waitForTimeout(300)
    await screenshot(page, 'change-confirm-dialog.png')
    await page.evaluate(() => {
      window.__classIdEvents = []
      window.addEventListener('studentms:class-id-changed', (event) => {
        window.__classIdEvents.push(event.detail)
      })
    })
    const successResponse = await confirmChangeWithResponse(page)
    assert.equal(successResponse.status(), 200)
    await waitChangeResult(page)
    await waitFormEnabled(page)
    await page.locator('[data-testid=change-student-list]').waitFor()
    const studentRows = await page.locator('[data-testid=change-student-row]').allInnerTexts()
    assert.equal(studentRows.length, 2)
    assert.ok(studentRows.some((text) => text.includes('S01')))
    assert.ok(studentRows.some((text) => text.includes('S02')))
    const classIdEvents = await page.evaluate(() => window.__classIdEvents)
    assert.deepEqual(classIdEvents[0], { old_class_id: 'C01', new_class_id: 'C01R' })
    const resultText = await page.locator('[data-testid=change-result]').innerText()
    assert.ok(resultText.includes('C01'))
    assert.ok(resultText.includes('C01R'))
    assert.ok(resultText.includes('2'))
    assert.ok(resultText.includes('受影响学生'))
    assert.equal(await newClassInput(page).inputValue(), '')
    assert.ok((await page.locator('[data-testid=old-class-select]').innerText()).includes('C01R'))
    assert.ok((await page.locator('[data-testid=selected-class-card]').innerText()).includes('C01R'))
    assert.ok((await page.locator('[data-testid=selected-class-card]').innerText()).includes('2'))
    assert.ok(
      apiRequests.some(
        (request) =>
          request.method === 'GET' &&
          request.url.startsWith(`${WEB}/api/students?`) &&
          request.url.includes('class_id=C01R'),
      ),
      `expected refreshed student list request, got ${JSON.stringify(apiRequests)}`,
    )
    assertRequestUrls(apiRequests)

    const db = await checkDb()
    assert.equal(db.classes.C01R, 2)
    assert.equal(db.classes.C01, undefined)
    assert.equal(db.students.S01.class_id, 'C01R')
    assert.equal(db.students.S02.class_id, 'C01R')
    assert.equal(db.departments.D01, 3)
    assert.equal(db.clubs.K01, 2)
    assert.deepEqual(db.consistency, {
      v1_class_mismatches: 0,
      v2_dept_mismatches: 0,
      v3_club_mismatches: 0,
      v3b_missing_clubs: 0,
    })
    assert.equal(postCount(apiRequests), 1)
    await screenshot(page, 'change-success.png')
    return {
      resultText,
      studentRows,
      classIdEvents,
      requestUrls: apiRequests.map((request) => request.url),
      db,
      postRequests: postCount(apiRequests),
    }
  })

  await scenarioWithMonitors('change-double-click-and-request-guard', async ({ page, apiRequests }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01R')
    await page.route('**/api/classes/change-id', async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 500))
      await route.continue()
    })
    await page.evaluate(() => {
      const button = document.querySelector('[data-testid=change-submit]')
      button.click()
      button.click()
    })
    await page.locator('.el-dialog').waitFor({ state: 'visible' })
    await page.evaluate(() => {
      const button = document.querySelector('[data-testid=confirm-submit]')
      button.click()
      button.click()
    })
    await waitChangeResult(page)
    await page.unroute('**/api/classes/change-id')
    assert.equal(postCount(apiRequests), 1)
    return { postRequests: postCount(apiRequests) }
  })

  await scenarioWithMonitors('change-new-operation-does-not-reuse-result', async ({ page }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01R')
    await openConfirm(page)
    await confirmChange(page)
    await waitChangeResult(page)
    await waitFormEnabled(page)

    await fillNewClass(page, 'C01S')
    await page.locator('[data-testid=change-result]').waitFor({ state: 'detached' })
    await openConfirm(page)
    assert.equal(await page.locator('[data-testid=change-result]').count(), 0)
    await page.locator('[data-testid=confirm-cancel]').click()
    await page.locator('.el-dialog').waitFor({ state: 'hidden' })
    assert.equal(await page.locator('[data-testid=change-result]').count(), 0)
    return { staleResultCleared: true }
  })

  await scenarioWithMonitors('change-new-exists', async ({ page }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C02')
    await openConfirm(page)
    const conflictResponse = await confirmChangeWithResponse(page)
    assert.equal(conflictResponse.status(), 409)
    await waitChangeError(page)
    const text = await page.locator('[data-testid=change-error]').innerText()
    assert.ok(text.includes('新班号已存在'))
    assert.equal(await page.locator('[data-testid=change-result]').count(), 0)
    // B 页面使用内联错误；silentError 必须阻止测试实例的全局 toast，避免重复提示。
    assert.equal(await page.locator('.el-message--error').count(), 0)
    await screenshot(page, 'change-conflict.png')
    return { error: text }
  })

  await scenarioWithMonitors('change-same-id', async ({ page }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01')
    await openConfirm(page)
    const sameResponse = await confirmChangeWithResponse(page)
    assert.equal(sameResponse.status(), 400)
    await waitChangeError(page)
    const text = await page.locator('[data-testid=change-error]').innerText()
    assert.ok(text.includes('新旧班号不能相同'))
    return { error: text }
  })

  await scenarioWithMonitors('change-old-class-missing', async ({ page }) => {
    await openChange(page)
    await api('/api/classes/C04', { method: 'DELETE' })
    await selectOldClass(page, 'C04')
    await fillNewClass(page, 'C04R')
    await openConfirm(page)
    const missingResponse = await confirmChangeWithResponse(page)
    assert.equal(missingResponse.status(), 404)
    await waitChangeError(page)
    const text = await page.locator('[data-testid=change-error]').innerText()
    assert.ok(text.includes('班级不存在'))
    await page.locator('[data-testid=classes-stale]').waitFor()
    assert.equal(await page.locator('[data-testid=change-result]').count(), 0)
    await screenshot(page, 'change-old-missing.png')
    return { error: text }
  })

  await scenarioWithMonitors('change-old-class-missing-400-doc', async ({ page, apiRequests }) => {
    // 公共 API 文档 v1.0 把“旧班号不存在”列为 400；B 当前实现为 404。
    // 页面必须兼容公共 400（按 message 识别），不能只认 HTTP 404。
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01R')
    await page.route('**/api/classes/change-id', async (route) => {
      await route.fulfill({
        status: 400,
        contentType: 'application/json',
        body: JSON.stringify({ code: 400, message: '旧班号不存在', data: null }),
      })
    })
    await openConfirm(page)
    const legacyResponse = await confirmChangeWithResponse(page)
    assert.equal(legacyResponse.status(), 400)
    await waitChangeError(page)
    const text = await page.locator('[data-testid=change-error]').innerText()
    assert.ok(text.includes('旧班号不存在'))
    await page.locator('[data-testid=classes-stale]').waitFor()
    assert.equal(await page.locator('[data-testid=change-result]').count(), 0)
    assert.equal(await page.locator('.el-message--error').count(), 0)
    await page.unroute('**/api/classes/change-id')
    assertRequestUrls(apiRequests)
    return { error: text, legacy400Compatible: true }
  })

  await scenarioWithMonitors('change-success-list-refresh-failure', async ({ page }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01R')
    let failClassRefresh = true
    const handler = async (route) => {
      if (failClassRefresh) {
        await route.fulfill({
          status: 500,
          contentType: 'application/json',
          body: JSON.stringify({ code: 500, message: '数据库操作失败，请稍后重试', data: null }),
        })
      } else {
        await route.continue()
      }
    }
    await page.route(/\/api\/classes\?/, handler)
    await openConfirm(page)
    const refreshFailureResponse = await confirmChangeWithResponse(page)
    assert.equal(refreshFailureResponse.status(), 200)
    await waitChangeResult(page)
    await page.locator('[data-testid=classes-stale]').waitFor()
    assert.equal(await page.locator('[data-testid=change-error]').count(), 0)
    await screenshot(page, 'change-list-refresh-failure.png')
    failClassRefresh = false
    await page.unroute(/\/api\/classes\?/, handler)
    const refreshPromise = page.waitForResponse(
      (response) =>
        response.url().includes('/api/classes?') &&
        response.request().method() === 'GET' &&
        response.status() === 200,
    )
    await page.locator('[data-testid=classes-stale-retry]').click()
    await refreshPromise
    await page.locator('[data-testid=classes-stale]').waitFor({ state: 'detached' })
    await waitFormEnabled(page)
    assert.ok((await page.locator('[data-testid=old-class-select]').innerText()).includes('C01R'))
    return { successKept: true, refreshRecovered: true }
  })

  await scenarioWithMonitors('change-student-list-refresh-failure', async ({ page }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01R')
    let failStudents = true
    const handler = async (route) => {
      if (failStudents) {
        await route.fulfill({
          status: 500,
          contentType: 'application/json',
          body: JSON.stringify({ code: 500, message: '数据库操作失败，请稍后重试', data: null }),
        })
      } else {
        await route.continue()
      }
    }
    await page.route(/\/api\/students\?/, handler)
    await openConfirm(page)
    const response = await confirmChangeWithResponse(page)
    assert.equal(response.status(), 200)
    await waitChangeResult(page)
    await page.locator('[data-testid=change-students-error]').waitFor()
    assert.equal(await page.locator('[data-testid=change-error]').count(), 0)
    assert.ok((await page.locator('[data-testid=change-result]').innerText()).includes('C01R'))
    failStudents = false
    await page.unroute(/\/api\/students\?/, handler)
    await page.locator('[data-testid=change-students-retry]').click()
    await page.locator('[data-testid=change-student-list]').waitFor()
    assert.equal(await page.locator('[data-testid=change-student-row]').count(), 2)
    return { successKept: true, studentRefreshRecovered: true }
  })

  await scenarioWithMonitors('change-timeout-uncertain-no-auto-retry', async ({ page, apiRequests }) => {
    await openChange(page)
    await selectOldClass(page, 'C01')
    await fillNewClass(page, 'C01R')
    await page.route('**/api/classes/change-id', async (route) => {
      await route.abort('timedout')
    })
    await openConfirm(page)
    await confirmChange(page)
    await waitChangeError(page)
    const text = await page.locator('[data-testid=change-error]').innerText()
    assert.ok(text.includes('结果尚未确认，请刷新核对'))
    assert.equal(await page.locator('[data-testid=change-result]').count(), 0)
    assert.equal(postCount(apiRequests), 1)
    await page.waitForTimeout(800)
    assert.equal(postCount(apiRequests), 1)
    await page.locator('[data-testid=classes-stale]').waitFor()
    await screenshot(page, 'change-uncertain.png')
    await page.unroute('**/api/classes/change-id')
    return { uncertain: true, postRequests: postCount(apiRequests) }
  })

  await scenarioWithMonitors('loading-and-refresh-states', async ({ page }) => {
    const statsGate = deferred()
    const statsRequest = page.waitForRequest((request) =>
      request.url().includes('/api/clubs/statistics'),
    )
    const statsHandler = async (route) => {
      await statsGate.promise
      await route.continue()
    }
    await page.route('**/api/clubs/statistics', statsHandler)
    await page.goto(`${WEB}/clubs/statistics`, { waitUntil: 'domcontentloaded' })
    await statsRequest
    await page.locator('[data-testid=stats-refresh]').waitFor()
    assert.equal(await page.locator('[data-testid=stats-summary]').count(), 0)
    await page.waitForFunction(
      () => {
        const button = document.querySelector('[data-testid=stats-refresh]')
        return Boolean(button && (button.disabled || button.classList.contains('is-loading')))
      },
      null,
      { timeout: 5000 },
    )
    assert.ok((await page.locator('.el-loading-mask').count()) > 0)
    statsGate.resolve()
    await waitStatsRows(page)
    await page.unroute('**/api/clubs/statistics', statsHandler)

    const refreshGate = deferred()
    const refreshHandler = async (route) => {
      await refreshGate.promise
      await route.continue()
    }
    await page.route('**/api/clubs/statistics', refreshHandler)
    await page.locator('[data-testid=stats-refresh]').click()
    await page.waitForFunction(
      () => {
        const button = document.querySelector('[data-testid=stats-refresh]')
        return Boolean(button && (button.disabled || button.classList.contains('is-loading')))
      },
      null,
      { timeout: 5000 },
    )
    refreshGate.resolve()
    await page.waitForFunction(
      () => {
        const button = document.querySelector('[data-testid=stats-refresh]')
        return Boolean(button && !button.disabled && !button.classList.contains('is-loading'))
      },
      null,
      { timeout: 5000 },
    )
    await page.unroute('**/api/clubs/statistics', refreshHandler)

    const classesGate = deferred()
    const classesRequest = page.waitForRequest((request) =>
      request.url().includes('/api/classes?'),
    )
    const classesHandler = async (route) => {
      await classesGate.promise
      await route.continue()
    }
    await page.route(/\/api\/classes\?/, classesHandler)
    await page.goto(`${WEB}/classes/change-id`, { waitUntil: 'domcontentloaded' })
    await classesRequest
    await page.locator('[data-testid=classes-refresh]').waitFor()
    await page.waitForFunction(
      () => {
        const button = document.querySelector('[data-testid=classes-refresh]')
        return Boolean(button && (button.disabled || button.classList.contains('is-loading')))
      },
      null,
      { timeout: 5000 },
    )
    classesGate.resolve()
    await waitFormEnabled(page)
    await page.unroute(/\/api\/classes\?/, classesHandler)
    return { statsLoading: true, refreshDisabled: true, classListLoading: true }
  })

  await scenarioWithMonitors(
    'narrow-viewport-usable',
    async ({ page }) => {
      await openStats(page)
      await waitStatsRows(page)
      assert.ok(
        await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1),
      )
      await screenshot(page, 'stats-narrow.png')
      await page.goto(`${WEB}/classes/change-id`, { waitUntil: 'domcontentloaded' })
      await page.locator('[data-testid=classes-refresh]').waitFor()
      await waitFormEnabled(page)
      assert.ok(
        await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1),
      )
      await screenshot(page, 'change-narrow.png')
      return { narrow: true }
    },
    { viewport: { width: 600, height: 900 } },
  )

  await resetDb()
  const baseDb = await checkDb()
  assert.deepEqual(baseDb.classes, { C01: 2, C02: 1, C03: 1, C04: 0 })
  assert.deepEqual(baseDb.departments, { D01: 3, D02: 1 })
  assert.deepEqual(baseDb.clubs, { K01: 2, K02: 1, K03: 0 })
  assert.deepEqual(baseDb.consistency, {
    v1_class_mismatches: 0,
    v2_dept_mismatches: 0,
    v3_club_mismatches: 0,
    v3b_missing_clubs: 0,
  })
  fs.writeFileSync(path.join(LOGS, 'db_base_after_tests.json'), JSON.stringify(baseDb, null, 2), 'utf8')

  const failed = results.filter((item) => !item.passed)
  const summary = {
    web: WEB,
    api: API,
    chrome: CHROME,
    passed: results.length - failed.length,
    failed: failed.length,
    results,
    baseDb,
  }
  fs.writeFileSync(path.join(LOGS, 'browser_results.json'), JSON.stringify(summary, null, 2), 'utf8')
  fs.writeFileSync(path.join(LOGS, 'browser_test.log'), logLines.join('\n') + '\n', 'utf8')
  const observedApiUrls = [
    ...new Set(
      results.flatMap((result) =>
        (result.apiRequests || []).map((request) => `${request.method} ${request.url}`),
      ),
    ),
  ].sort()
  fs.writeFileSync(
    path.join(LOGS, 'api_request_urls.txt'),
    observedApiUrls.join('\n') + '\n',
    'utf8',
  )
  log(`Summary: ${summary.passed} passed, ${summary.failed} failed`)
  log(`Observed API URLs: ${observedApiUrls.length}`)
  if (failed.length) {
    console.error('Failed scenarios:', failed.map((item) => item.name))
    process.exitCode = 1
  }
}

try {
  await main()
} finally {
  if (browser) await browser.close()
}
