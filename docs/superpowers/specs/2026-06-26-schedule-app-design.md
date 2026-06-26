# 作息规划管理助手 — 设计文档

> 课题27：自定义作息时间表、早睡早起提醒、午休/学习时段规划、作息打卡、睡眠质量记录、作息规律分析、优化建议

**平台：** HarmonyOS (ArkUI/ArkTS) + Node.js/Express + MySQL
**主题：** 暮光韵律 (Twilight Rhythm) — 深色底 + 晨光金强调
**日期：** 2026-06-26

## 一、架构概览

基于现有代码裁剪重构：保留日程/打卡/统计/用户模块，去掉生日/纪念日，新增睡眠记录和作息分析。

## 二、前端页面 (6页)

| 页面 | 文件 | 说明 |
|------|------|------|
| 首页 | `SchedulePage.ets` | DayArc日弧 + 今日作息列表 + 快速打卡 |
| 模板编辑 | `EditSchedule.ets` | 作息模板增删改 |
| 打卡页 | `CheckinPage.ets` | 每日作息打卡 |
| 睡眠记录 | `SleepPage.ets` | 录入入睡/起床时间，自动算时长 |
| 分析页 | `StatsPage.ets` | 统计图表 + 规则型优化建议 |
| 设置页 | `SettingsPage.ets` | 提醒开关 + 用户信息 |

## 三、后端路由

| 路径 | 方法 | 说明 |
|------|------|------|
| `/api/auth/*` | POST | 注册登录 |
| `/api/schedules` | CRUD | 作息模板管理 |
| `/api/schedules/:id/checkin` | POST | 单项作息打卡 |
| `/api/sleep` | GET/POST | 睡眠记录 |
| `/api/stats` | GET | 作息统计 |
| `/api/suggestions` | GET | 优化建议(规则型) |
| `/api/users/profile` | GET/PUT | 用户资料 |
| `/api/notifications` | GET/PUT | 提醒管理 |

## 四、数据库

| 表 | 核心字段 |
|----|---------|
| `users` | id, username, password_hash |
| `schedules` | id, user_id, name, type, start_time, end_time, remind_before_min |
| `schedule_checkins` | id, schedule_id, date, status |
| `sleep_records` | id, user_id, date, sleep_time, wake_time, duration_min |
| `notifications` | id, user_id, schedule_id, remind_time, is_read |

## 五、UI 主题

采用 design-doc.md 中的暮光韵律深色配色：twilight-deep(#16142B)、dawn-gold(#D4A24C)、morning-sky(#72B5D8)、dusk-rose(#C87B8C)、moon-white(#E9E4F0)
