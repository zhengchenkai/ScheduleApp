# 伴时 — 作息管理助手

> **伴时**是一款基于 HarmonyOS ArkTS 开发的作息规划管理 App，帮助用户记录睡眠、管理日程、打卡目标、分析作息规律并给出优化建议。
>
> 项目为《移动应用开发》课程实践项目，采用前后端分离架构：HarmonyOS 客户端 + Node.js / MySQL 后端。

---

## 功能一览

**日程管理**：创建/编辑日程事件，支持分类（通用/工作/学习/生活）、完成状态、日历视图。

**睡眠管理**：记录每日入睡/起床时间、睡眠质量评分（1–5 星）、预设评语；支持多套作息计划（如"工作日""周末"）手动切换激活；周柱状图可视化 + 月度统计。

**作息规律分析**：计算平均入睡/起床时间、时间方差，给出"优秀/良好/一般/较差"规律性评分，展示每周趋势。

**优化建议**：基于最近 30 天睡眠数据，按规则引擎生成睡眠时长、入睡规律、晚睡/早起、午休、学习时段等多维度建议。

**打卡目标**：自定义健康/学习/运动/情感类目标，每日打卡，查看完成进度。

**生日 / 纪念日**：记录亲友生日和重要纪念日，支持提醒设置。

**统计看板**：汇总日程完成率、打卡达成率、睡眠规律性等指标。

**账号系统**：注册/登录，PBKDF2 密码哈希，Bearer Token 会话认证，数据按 user_id 隔离。

---

## 技术栈

| 层次 | 技术 |
|------|------|
| **客户端** | HarmonyOS ArkTS / ArkUI（API 12+） |
| **后端** | Node.js + Express 4 |
| **数据库** | MySQL 8 + mysql2 驱动 |
| **认证** | PBKDF2 哈希 + auth_sessions 表（Opaque Token） |
| **网络** | @kit.NetworkKit (`http.createHttp`) |
| **IDE** | DevEco Studio（前端）+ 任意编辑器（后端） |

---

## 系统架构

```
┌─────────────────────────────────────────────────┐
│           HarmonyOS 客户端 (ArkUI)               │
│  15个页面 · HttpUtils封装 · AppStorage状态       │
└───────────────────────┬─────────────────────────┘
                        │ HTTPS / JSON
                        ▼
┌─────────────────────────────────────────────────┐
│           Express 后端 (Node.js)                 │
│  认证中间件 · 9组RESTful路由 · 全局错误处理      │
└───────────────────────┬─────────────────────────┘
                        │ mysql2
                        ▼
┌─────────────────────────────────────────────────┐
│           MySQL (rest_schedule)                  │
│  9张表：users/auth_sessions/events/goals/        │
│  goal_checkins/birthdays/anniversaries/          │
│  sleep_records/sleep_schedules/suggestions/...   │
└─────────────────────────────────────────────────┘
```

---

## 快速开始

### 环境要求

- **Node.js** ≥ 18
- **MySQL** ≥ 8.0
- **DevEco Studio**（用于编译/运行 HarmonyOS 客户端）
- 模拟器使用 `10.0.2.2` 访问本机后端；Previewer 使用 `localhost`

### 1. 启动后端

```bash
cd backend
npm install
```

复制 `.env.example`（如有）或手动创建 `.env`：

```env
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=你的密码
DB_NAME=rest_schedule
PORT=3000
```

初始化数据库：

```bash
mysql -u root -p < backend/sql/init.sql
mysql -u root -p < backend/sql/migrate_v2.sql
mysql -u root -p < backend/sql/migrate_v3.sql
```

启动服务：

```bash
npm start          # 普通启动
npm run dev        # 文件变更自动重启（--watch）
```

后端默认监听 `http://localhost:3000`。

### 2. 运行客户端

1. 用 DevEco Studio 打开 `MyApplication36/` 目录
2. 等待 `oh_modules` 依赖同步完成
3. 修改 `entry/src/main/ets/common/ApiConfig.ets` 中的 `BASE_URL`：
   - 模拟器：`http://10.0.2.2:3000/api`
   - Previewer：`http://localhost:3000/api`
4. 点击 **Run** 在模拟器或真机上运行

> 网络请求需要在 `entry/src/main/module.json5` 声明 `ohos.permission.INTERNET` 权限（已配置）。

---

## 项目结构

```
ScheduleApp/
├── MyApplication36/          # HarmonyOS ArkTS 客户端
│   ├── entry/
│   │   └── src/main/
│   │       ├── ets/
│   │       │   ├── common/      # HttpUtils / Auth / Theme / ApiConfig
│   │       │   ├── components/  # DayArc 等自定义组件
│   │       │   ├── model/       # Event / Goal / Checkin / Schedule 数据模型
│   │       │   └── pages/       # 15 个页面
│   │       └── resources/       # 图片 / 字符串 / 颜色
│   └── oh-package.json5
│
├── backend/                  # Node.js Express 后端
│   ├── sql/
│   │   ├── init.sql           # 基础建表
│   │   ├── migrate_v2.sql     # 扩展睡眠记录表
│   │   └── migrate_v3.sql     # 多作息计划表
│   ├── src/
│   │   ├── app.js             # Express 入口
│   │   ├── db.js              # MySQL 连接池
│   │   ├── middleware/auth.js # Bearer Token 鉴权
│   │   └── routes/            # 9 组路由
│   │       ├── auth.js        # 注册/登录/登出
│   │       ├── events.js      # 日程事件 CRUD
│   │       ├── goals.js       # 打卡目标
│   │       ├── goalCheckins.js# 打卡记录
│   │       ├── sleep.js       # 睡眠记录/作息计划/周数据
│   │       ├── stats.js       # 规律分析/优化建议
│   │       ├── birthdays.js   # 生日
│   │       ├── anniversaries.js # 纪念日
│   │       ├── users.js       # 用户资料
│   │       └── notifications.js # 通知
│   └── package.json
│
├── docs/                     # 设计文档
├── design-doc.md             # 视觉设计规范（暮光韵律主题）
├── SECURITY_AUDIT.md         # 安全审计记录
└── 实验要求/                  # 课程任务书、评审表、报告模板
```

---

## API 概览

所有接口返回格式 `{ code: 200, data: ... }` 或 `{ code: 4xx/5xx, message: '...' }`。

除 `POST /api/auth/register` 和 `POST /api/auth/login` 外，其他接口均需在请求头携带：

```
Authorization: Bearer <token>
```

| 模块 | 主要端点 | 说明 |
|------|---------|------|
| 认证 | `POST /auth/register`, `/auth/login`, `/auth/logout` | 账号注册/登录/登出 |
| 日程 | `GET/POST/PUT/DELETE /events` | 日程事件 CRUD |
| 目标 | `GET/POST/PUT/DELETE /goals` | 打卡目标管理 |
| 打卡 | `GET/POST /goal-checkins` | 打卡记录 |
| 睡眠 | `POST/GET /sleep`, `GET /sleep/latest`, `GET /sleep/weekly` | 睡眠记录 + 周柱状图数据 |
| 计划 | `GET/POST/PUT/DELETE /sleep/schedules`, `PUT /sleep/schedules/:id/activate` | 多作息计划 CRUD + 激活切换 |
| 分析 | `GET /stats/rhythm` | 作息规律评分 + 每周趋势 |
| 建议 | `GET /suggestions`, `GET /suggestions/history` | 规则型优化建议 |
| 生日 | `GET/POST/PUT/DELETE /birthdays` | 生日管理 |
| 纪念日 | `GET/POST/PUT/DELETE /anniversaries` | 纪念日管理 |
| 用户 | `GET/PUT /users/profile` | 个人资料 |
| 通知 | `GET /notifications` | 通知列表 |

---

## 设计主题

客户端采用 **暮光韵律（Twilight Rhythm）** 视觉主题，以昼夜节律为隐喻，核心元素：

| Token | 色值 | 语义 |
|-------|------|------|
| `--twilight-deep` | `#16142B` | 深夜天幕（主背景） |
| `--twilight-card` | `#1E1B36` | 卡片表面 |
| `--dawn-gold` | `#D4A24C` | 日出晨光（强调色） |
| `--morning-sky` | `#72B5D8` | 清晨天空（起床相关） |
| `--dusk-rose` | `#C87B8C` | 暮光玫瑰（入睡相关） |
| `--moon-white` | `#E9E4F0` | 月光白（主文字） |

详细设计规范见 [`design-doc.md`](./design-doc.md)。

---

## 课程相关

- 课程：《移动应用开发》
- 项目类型：个人实践项目
- 任务书、评审表、报告模板位于 `实验要求/` 目录

---

## 许可证

课程项目，仅供教学实践使用。
