# 作息规划管理助手 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 基于现有代码重构，打造聚焦作息管理的暮光韵律主题 App

**Architecture:** 裁剪后端无关路由 + 新增睡眠记录/作息分析路由；前端重写 Theme + 新增 DayArc 组件 + 重写 6 个页面 build()

**Tech Stack:** HarmonyOS ArkUI/ArkTS + Node.js/Express + MySQL

## Global Constraints

- 页面数 ≥ 5 个
- 后端 API 支持 CRUD + 分页/筛选
- 关系型数据库 MySQL 持久化
- 前端仅修改 build() 样式，不改业务逻辑
- 主题色：twilight-deep(#16142B), dawn-gold(#D4A24C), morning-sky(#72B5D8), dusk-rose(#C87B8C), moon-white(#E9E4F0)

---
