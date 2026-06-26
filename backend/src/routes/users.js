/**
 * 用户资料 API 路由
 * 职责：获取和更新用户个人信息（支持登录/未登录两种模式）
 * 访问路径：/api/users
 */

const express = require('express');
const router = express.Router();
const pool = require('../db');

/**
 * GET /api/users/profile
 * 获取用户资料
 */
router.get('/profile', async (req, res, next) => {
  try {
    const userId = req.userId;
    const [rows] = await pool.promise().query(
      `SELECT id, username, avatar, birthday, anniversary, created_at
       FROM users WHERE id = ?`,
      [userId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ code: 404, message: '用户不存在' });
    }

    res.json({ code: 200, data: rows[0] });
  } catch (err) {
    next(err);
  }
});

/**
 * PUT /api/users/profile
 * 更新用户资料
 * 请求体：{ username, birthday, anniversary, avatar }
 */
router.put('/profile', async (req, res, next) => {
  try {
    const userId = req.userId;
    const { username, birthday, anniversary, avatar } = req.body;

    // 输入验证
    if (username !== undefined && username.length > 20) {
      return res.status(400).json({ code: 400, message: '用户名不能超过20个字符' });
    }

    const dateRegex = /^\d{4}-\d{2}-\d{2}$/;
    if (birthday !== undefined && birthday && !dateRegex.test(birthday)) {
      return res.status(400).json({ code: 400, message: '生日格式不正确，应为 YYYY-MM-DD' });
    }
    if (anniversary !== undefined && anniversary && !dateRegex.test(anniversary)) {
      return res.status(400).json({ code: 400, message: '纪念日格式不正确，应为 YYYY-MM-DD' });
    }

    if (avatar !== undefined && avatar.length > 255) {
      return res.status(400).json({ code: 400, message: '头像路径不能超过255个字符' });
    }

    const fields = {};
    if (username !== undefined) fields.username = username;
    if (birthday !== undefined) fields.birthday = birthday || null;
    if (anniversary !== undefined) fields.anniversary = anniversary || null;
    if (avatar !== undefined) fields.avatar = avatar;

    const keys = Object.keys(fields);
    if (keys.length === 0) {
      return res.status(400).json({ code: 400, message: '没有需要更新的字段' });
    }

    const setClause = keys.map(k => `${k}=?`).join(', ');
    const values = keys.map(k => fields[k]);

    await pool.promise().query(
      `UPDATE users SET ${setClause} WHERE id = ?`,
      [...values, userId]
    );

    res.json({ code: 200, message: '更新成功' });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/users/stats
 * 获取用户统计数据（用于"我的"页面展示）
 * 返回：日程总数、坚持目标数、打卡天数
 */
router.get('/stats', async (req, res, next) => {
  try {
    const userId = req.userId;

    // 日程总数
    const [[{ event_count }]] = await pool.promise().query(
      'SELECT COUNT(*) AS event_count FROM events WHERE user_id = ?',
      [userId]
    );

    // 活跃目标数
    const [[{ goal_count }]] = await pool.promise().query(
      'SELECT COUNT(*) AS goal_count FROM goals WHERE is_active = 1 AND user_id = ?',
      [userId]
    );

    // 打卡天数
    const [[{ checkin_days }]] = await pool.promise().query(
      'SELECT COUNT(DISTINCT check_date) AS checkin_days FROM goal_checkins WHERE user_id = ?',
      [userId]
    );

    res.json({
      code: 200,
      data: { event_count, goal_count, checkin_days }
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
