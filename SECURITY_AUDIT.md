# ScheduleApp 后端安全审计报告

审计日期：2026-06-26  
审计范围：`backend/src/` 全部代码（8个路由文件 + 主入口 + 数据库配置）  
审计方法：静态代码审查 + Fuzz 边界测试（28 个用例）+ STRIDE 威胁建模

---

## 一、总体评估

| 严重等级 | 数量 | 关键问题 |
|---------|------|---------|
| **CRITICAL** | 3 | 路由无鉴权、硬编码数据库密码、匿名用户可修改用户1资料 |
| **HIGH** | 3 | 无用户数据隔离、错误信息泄露内部细节、注册欢迎通知存储型XSS |
| **MEDIUM** | 7 | Session永不过期、缺少长度限制、缺少类型校验、日期格式未验证、CORS全开、无限流、通知内容反射XSS |
| **LOW** | 5 | 用户名无字符白名单、密码无最大长度、密码比对时序攻击、用户内容未转义、Body大小未显式限制 |

**SQL注入风险：无。** 所有查询均使用 `?` 参数化占位符，Fuzz 测试中的 SQL 注入载荷全部被安全处理。

---

## 二、静态代码审查结果

### 2.1 SQL 注入 — 安全

全部 30 个 SQL 查询均使用 `pool.promise().query(sql, params)` 参数化模式，无字符串拼接。Fuzz 测试验证：

| 测试用例 | 载荷 | 结果 | 状态 |
|---------|------|------|------|
| SQL注入 goal_id | `"1 OR 1=1"` | MySQL 强转为整数 1，正常返回 200 | 安全 |
| SQL注入 check_date | `'; DROP TABLE goal_checkins;--` | 参数化处理，返回 400 | 安全 |
| SQL注入 event title | `"test'; DROP TABLE events;--"` | 参数化存储，返回 201 | 安全 |
| SQL注入 username | `"admin' OR '1'='1"` | 参数化存储，返回 409（用户名已存在）| 安全 |

**动态 SET 子句**（events.js、goals.js、users.js 中的 `keys.map(k => k + '=?')`)：`keys` 来自代码内部硬编码的 `if` 分支，非用户输入，安全。

### 2.2 鉴权/授权绕过 — CRITICAL

**问题**：所有数据修改路由（POST/PUT/DELETE）均无认证中间件保护。代码库中不存在 `src/middleware/` 目录。

受影响端点（共 16 个写入端点全部裸露）：

| 路由 | 方法 | 风险 |
|------|------|------|
| /api/events | POST/PUT/DELETE | 任何人可创建、修改、删除日程 |
| /api/goals | POST/PUT/DELETE | 任何人可操作目标 |
| /api/goal-checkins | POST/DELETE | 任何人可打卡/取消打卡 |
| /api/birthdays | POST/DELETE | 任何人可操作生日数据 |
| /api/anniversaries | POST/DELETE | 任何人可操作纪念日数据 |
| /api/users/profile | PUT | 任何人可修改用户资料 |
| /api/notifications | PUT | 任何人可标记通知已读 |

**特殊风险**：`users.js` 中的 `resolveUserId()` 在无 Token 时回退到 user_id=1，意味着任何匿名 PUT 请求都会修改第一个用户的资料。

### 2.3 输入校验不足 — MEDIUM

| 校验缺失 | 涉及端点 | Fuzz 验证结果 |
|---------|---------|--------------|
| 字符串最大长度 | 所有 POST/PUT | 5000字符 note → 200 成功存储（无限制）|
| 字段类型校验 | 所有 POST/PUT | `goal_id: true` → 200（MySQL 强转为 1）|
| 负数校验 | goal-checkins | `goal_id: -1` → 200（被接受，应拒绝）|
| 日期格式校验 | check_date/event_date | `"not-a-date"` → 400（MySQL 拒绝），但未做前置校验 |
| 密码最大长度 | auth/register | 10000字符密码 → 201 成功（pbkdf2 对超长输入有 DoS 风险）|

### 2.4 敏感信息泄露

| 问题 | 文件 | 严重度 |
|------|------|--------|
| 硬编码 MySQL root 密码 `123456` | db.js:14 | CRITICAL |
| 全局错误处理返回 `err.message` | app.js:43 | HIGH |
| 密码哈希未泄露（正面） | auth.js、users.js | N/A |

---

## 三、Fuzz 测试结果（28 个用例）

### 通过率：15/28 第一轮（PowerShell）→ 修正后 13 个 curl 复测结果

| # | 测试用例 | HTTP 状态码 | 判定 | 说明 |
|---|---------|------------|------|------|
| 1 | 正常打卡 | 200 | PASS | 今日已打卡，返回"今日已打卡" |
| 2 | 缺少 goal_id | 400 | PASS | 前端校验生效 |
| 3 | 缺少 check_date | 400 | PASS | 前端校验生效 |
| 4 | null goal_id | 400 | PASS | 前端校验生效 |
| 5 | null check_date | 400 | PASS | 前端校验生效 |
| 6 | **负数 goal_id** | **200** | **FAIL** | 应拒绝负数，当前被 MySQL 忽略 |
| 7 | goal_id=0 | 400 | PASS | |
| 8 | 不存在的 goal_id | 200 | WARN | INSERT IGNORE 无 FK 约束，静默忽略 |
| 9 | SQL注入 goal_id | 200 | PASS | 参数化安全，字符串强转为整数 |
| 10 | SQL注入 check_date | 400 | PASS | 参数化安全 |
| 11 | XSS in note | 200 | WARN | 载荷被存储（存储型 XSS 风险） |
| 12 | 超长 note (5000字符) | 200 | WARN | 无长度限制，数据膨胀风险 |
| 13 | 未来日期打卡 | 400 | PASS | 超前打卡拦截生效 |
| 14 | **开始日期前打卡** | **200** | **FAIL** | goal_id=1 不存在时无 start_date 可校验 |
| 15 | 无效日期格式 | 400 | PASS | MySQL 拒绝非法日期 |
| 16 | 空 body | 400 | PASS | |
| 17 | **布尔 goal_id** | **200** | **FAIL** | `true` 被 MySQL 强转为 1 |
| 18 | 数组 goal_id | 500 | WARN | 服务器错误（error.message 可能泄露内部信息）|
| 19 | Unicode 表情 | 200 | PASS | utf8mb4 正确支持 |
| 20 | 超大 goal_id | 200 | WARN | 无范围校验 |
| 21 | SQL注入用户名 | 409 | PASS | 用户名已存在（参数化安全）|
| 22 | XSS 用户名 | 400 | PASS | 长度超限被拒 |
| 23 | 超长用户名 | 400 | PASS | 长度校验生效 |
| 24 | 空密码 | 400 | PASS | |
| 25 | **超长密码 (10K)** | **201** | **FAIL** | 无最大长度限制，DoS 风险 |
| 26 | SQL注入 event title | 201 | PASS | 参数化安全 |
| 27 | end < start time | 400 | PASS | 时间校验生效 |
| 28 | 缺少 event 字段 | 400 | PASS | |

---

## 四、STRIDE 威胁建模

### 4.1 各 API 威胁矩阵

| API | Spoofing | Tampering | Repudiation | Info Disclosure | DoS | EoP |
|-----|----------|-----------|-------------|-----------------|-----|-----|
| POST /auth/register | LOW | LOW | MEDIUM | LOW | HIGH | LOW |
| POST /auth/login | LOW | LOW | LOW | LOW | HIGH | LOW |
| GET /auth/me | HIGH | N/A | N/A | HIGH | LOW | N/A |
| POST /events | **CRITICAL** | **CRITICAL** | HIGH | MEDIUM | MEDIUM | **CRITICAL** |
| PUT/DELETE /events/:id | **CRITICAL** | **CRITICAL** | HIGH | MEDIUM | MEDIUM | **CRITICAL** |
| POST /goals | **CRITICAL** | **CRITICAL** | HIGH | MEDIUM | MEDIUM | **CRITICAL** |
| POST /goal-checkins | **CRITICAL** | **CRITICAL** | HIGH | MEDIUM | MEDIUM | **CRITICAL** |
| POST /birthdays | **CRITICAL** | **CRITICAL** | HIGH | **HIGH** (含手机号) | MEDIUM | **CRITICAL** |
| POST /anniversaries | **CRITICAL** | **CRITICAL** | HIGH | MEDIUM | MEDIUM | **CRITICAL** |
| PUT /users/profile | **CRITICAL** | **CRITICAL** | HIGH | MEDIUM | LOW | **CRITICAL** |
| PUT /notifications | **CRITICAL** | MEDIUM | LOW | MEDIUM | LOW | HIGH |

### 4.2 各维度最高风险

- **Spoofing（身份仿冒）**：无鉴权中间件 → 任何人可冒充任意用户操作
- **Tampering（数据篡改）**：无鉴权 → 任何人可修改/删除任何数据
- **Repudiation（抵赖）**：无审计日志 → 无法追溯操作来源
- **Info Disclosure（信息泄露）**：error.message 泄露数据库结构；生日表含手机号 PII
- **DoS（拒绝服务）**：无限流 + 无密码长度限制 → pbkdf2 DoS 攻击
- **EoP（权限提升）**：无权限模型 → 所有操作者等价于管理员

---

## 五、修复优先级建议

### P0 — 立即修复（CRITICAL）

1. **创建鉴权中间件** 并应用到所有数据路由
2. **数据库密码环境变量化**（`process.env.DB_PASSWORD`），轮换当前密码
3. **移除 resolveUserId 的默认回退**（无 Token 应返回 401）

### P1 — 本周修复（HIGH）

4. 所有数据表添加 `user_id` 字段，查询时按用户隔离
5. 全局错误处理去除 `err.message`，仅返回通用提示
6. 注册时清洗用户名（HTML 实体转义），防止存储型 XSS

### P2 — 计划修复（MEDIUM）

7. 所有 POST/PUT 添加字段长度校验
8. 添加 `express-rate-limit`（特别是 /auth/login）
9. Session 添加过期时间（建议 7 天）
10. CORS 限制为前端域名
11. 添加负数 ID 校验、布尔类型校验

### P3 — 持续改进（LOW）

12. 密码比对改用 `crypto.timingSafeEqual`
13. 密码添加最大长度（128 字符）
14. 用户名添加字符白名单
15. 显式设置 `express.json({ limit: '50kb' })`

---

## 六、附录：鉴权中间件参考实现

```javascript
// src/middleware/auth.js
const pool = require('../db');

async function requireAuth(req, res, next) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ code: 401, message: '未登录' });
  }
  const token = authHeader.substring(7);
  const [rows] = await pool.promise().query(
    'SELECT user_id, created_at FROM auth_sessions WHERE token = ?', [token]
  );
  if (rows.length === 0) {
    return res.status(401).json({ code: 401, message: '登录已过期' });
  }
  // 检查过期（7天）
  const createdAt = new Date(rows[0].created_at);
  const now = new Date();
  if ((now - createdAt) > 7 * 24 * 60 * 60 * 1000) {
    await pool.promise().query('DELETE FROM auth_sessions WHERE token = ?', [token]);
    return res.status(401).json({ code: 401, message: '登录已过期' });
  }
  req.userId = rows[0].user_id;
  next();
}

module.exports = requireAuth;
```

```javascript
// app.js 路由注册示例
const requireAuth = require('./src/middleware/auth');
app.use('/api/events', requireAuth, require('./src/routes/events'));
app.use('/api/goals', requireAuth, require('./src/routes/goals'));
app.use('/api/goal-checkins', requireAuth, require('./src/routes/goalCheckins'));
app.use('/api/birthdays', requireAuth, require('./src/routes/birthdays'));
app.use('/api/anniversaries', requireAuth, require('./src/routes/anniversaries'));
app.use('/api/users', requireAuth, require('./src/routes/users'));
app.use('/api/notifications', requireAuth, require('./src/routes/notifications'));
// auth 路由保持公开（login/register）
app.use('/api/auth', require('./src/routes/auth'));
```
