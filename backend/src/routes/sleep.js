/**
 * 睡眠记录 + 作息计划 API 路由
 * 职责：睡眠录入/查询、作息计划管理、周数据统计
 * 访问路径：/api/sleep
 */

const express = require('express');
const router = express.Router();
const pool = require('../db');

// ===================== 预设评语映射 =====================
const QUALITY_COMMENTS = {
  1: '睡眠很差，建议今晚早点休息',
  2: '睡眠较差，注意调整作息节奏',
  3: '睡眠一般，还有提升空间',
  4: '睡眠良好，继续保持',
  5: '睡眠优秀，精力充沛'
};

// ===================== 睡眠记录 =====================

/**
 * POST /api/sleep
 * 记录睡眠（入睡 + 起床 + 质量评分），自动计算时长
 * 请求体：{ date, sleep_time, wake_time, quality, note }
 */
router.post('/', async (req, res, next) => {
  try {
    const { date, sleep_time, wake_time, quality, note } = req.body;

    if (!date || !sleep_time || !wake_time) {
      return res.status(400).json({ code: 400, message: '日期、入睡时间和起床时间不能为空' });
    }

    // 校验质量评分
    const q = parseInt(quality) || 0;
    if (q < 0 || q > 5) {
      return res.status(400).json({ code: 400, message: '质量评分必须在1-5之间' });
    }

    // 计算睡眠时长（分钟）
    const [sleepH, sleepM] = sleep_time.split(':').map(Number);
    const [wakeH, wakeM] = wake_time.split(':').map(Number);
    let durationMin = (wakeH * 60 + wakeM) - (sleepH * 60 + sleepM);
    if (durationMin < 0) durationMin += 24 * 60; // 跨天
    if (durationMin < 0 || durationMin > 1440) {
      return res.status(400).json({ code: 400, message: '睡眠时间范围不合理' });
    }

    if (typeof note === 'string' && note.length > 200) {
      return res.status(400).json({ code: 400, message: '备注最多200个字符' });
    }

    const qualityComment = q > 0 ? (QUALITY_COMMENTS[q] || '') : '';

    const [result] = await pool.promise().query(
      `INSERT INTO sleep_records (user_id, record_date, sleep_time, wake_time, duration_min, quality, note)
       VALUES (?, ?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE sleep_time=VALUES(sleep_time), wake_time=VALUES(wake_time),
       duration_min=VALUES(duration_min), quality=VALUES(quality), note=VALUES(note)`,
      [req.userId, date, sleep_time, wake_time, durationMin, q, note || null]
    );

    res.status(201).json({
      code: 201,
      message: '记录成功',
      data: {
        id: result.insertId,
        date,
        sleep_time,
        wake_time,
        duration_min: durationMin,
        hours: Math.floor(durationMin / 60),
        minutes: durationMin % 60,
        quality: q,
        quality_comment: qualityComment
      }
    });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/sleep
 * 查询睡眠记录，支持按月份筛选
 * 查询参数：month=YYYY-MM, limit=N
 */
router.get('/', async (req, res, next) => {
  try {
    const { month, limit } = req.query;
    let whereClause = 'WHERE user_id = ?';
    let params = [req.userId];

    if (month) {
      whereClause += ' AND DATE_FORMAT(record_date, "%Y-%m") = ?';
      params.push(month);
    }

    const queryLimit = parseInt(limit) || 30;

    const [rows] = await pool.promise().query(
      `SELECT id, record_date, sleep_time, wake_time, duration_min, quality, note, created_at
       FROM sleep_records ${whereClause}
       ORDER BY record_date DESC
       LIMIT ?`,
      [...params, queryLimit]
    );

    const records = rows.map(r => ({
      ...r,
      hours: Math.floor(r.duration_min / 60),
      minutes: r.duration_min % 60,
      quality_comment: r.quality > 0 ? (QUALITY_COMMENTS[r.quality] || '') : ''
    }));

    if (month) {
      const [statsResult] = await pool.promise().query(
        `SELECT
          COUNT(*) AS record_count,
          ROUND(AVG(duration_min), 0) AS avg_duration_min,
          MAX(duration_min) AS max_duration_min,
          MIN(duration_min) AS min_duration_min,
          ROUND(AVG(quality), 1) AS avg_quality
        FROM sleep_records
        WHERE user_id = ? AND DATE_FORMAT(record_date, "%Y-%m") = ?`,
        [req.userId, month]
      );
      const stats = statsResult[0];
      return res.json({
        code: 200,
        data: {
          records,
          summary: {
            record_count: stats.record_count,
            avg_duration_min: stats.avg_duration_min || 0,
            avg_hours: stats.avg_duration_min ? Math.floor(stats.avg_duration_min / 60) : 0,
            avg_minutes: stats.avg_duration_min ? Math.round(stats.avg_duration_min % 60) : 0,
            max_duration_min: stats.max_duration_min || 0,
            min_duration_min: stats.min_duration_min || 0,
            avg_quality: stats.avg_quality || 0
          }
        }
      });
    }

    res.json({ code: 200, data: { records } });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/sleep/latest
 * 获取最近一条睡眠记录
 */
router.get('/latest', async (req, res, next) => {
  try {
    const [rows] = await pool.promise().query(
      `SELECT id, record_date, sleep_time, wake_time, duration_min, quality, note, created_at
       FROM sleep_records
       WHERE user_id = ?
       ORDER BY record_date DESC
       LIMIT 1`,
      [req.userId]
    );

    if (rows.length === 0) {
      return res.json({ code: 200, data: null });
    }

    const r = rows[0];
    res.json({
      code: 200,
      data: {
        ...r,
        hours: Math.floor(r.duration_min / 60),
        minutes: r.duration_min % 60,
        quality_comment: r.quality > 0 ? (QUALITY_COMMENTS[r.quality] || '') : ''
      }
    });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/sleep/weekly
 * 获取最近7天睡眠数据（供柱状图使用）
 * 返回每天的时长和时长小时数
 */
router.get('/weekly', async (req, res, next) => {
  try {
    // 生成最近7天的日期列表
    const days = [];
    const dayLabels = ['日', '一', '二', '三', '四', '五', '六'];
    for (let i = 6; i >= 0; i--) {
      const d = new Date();
      d.setDate(d.getDate() - i);
      const dateStr = d.getFullYear() + '-' +
        String(d.getMonth() + 1).padStart(2, '0') + '-' +
        String(d.getDate()).padStart(2, '0');
      days.push({
        date: dateStr,
        label: dayLabels[d.getDay()],
        dayNum: d.getDate()
      });
    }

    // 查询这7天的睡眠记录
    const startDate = days[0].date;
    const endDate = days[6].date;
    const [rows] = await pool.promise().query(
      `SELECT record_date, duration_min, quality, sleep_time, wake_time
       FROM sleep_records
       WHERE user_id = ? AND record_date BETWEEN ? AND ?
       ORDER BY record_date ASC`,
      [req.userId, startDate, endDate]
    );

    // 按日期建立 map
    const recordMap = {};
    for (const r of rows) {
      const dateKey = new Date(r.record_date).toISOString().split('T')[0];
      recordMap[dateKey] = r;
    }

    // 组装每天的柱状图数据
    const weeklyData = days.map(day => {
      const record = recordMap[day.date];
      if (record) {
        return {
          date: day.date,
          label: day.label,
          dayNum: day.dayNum,
          duration_min: record.duration_min,
          hours: Math.round(record.duration_min / 60 * 10) / 10,
          quality: record.quality || 0,
          sleep_time: String(record.sleep_time).substring(0, 5),
          wake_time: String(record.wake_time).substring(0, 5),
          has_record: true
        };
      }
      return {
        date: day.date,
        label: day.label,
        dayNum: day.dayNum,
        duration_min: 0,
        hours: 0,
        quality: 0,
        sleep_time: '',
        wake_time: '',
        has_record: false
      };
    });

    // 计算周统计
    const recordedDays = weeklyData.filter(d => d.has_record);
    const avgDuration = recordedDays.length > 0
      ? Math.round(recordedDays.reduce((s, d) => s + d.duration_min, 0) / recordedDays.length)
      : 0;

    res.json({
      code: 200,
      data: {
        days: weeklyData,
        record_count: recordedDays.length,
        avg_duration_min: avgDuration,
        avg_hours: Math.round(avgDuration / 60 * 10) / 10
      }
    });
  } catch (err) {
    next(err);
  }
});

// ===================== 作息计划 CRUD =====================

/**
 * GET /api/sleep/schedules
 * 获取用户的所有作息计划
 */
router.get('/schedules', async (req, res, next) => {
  try {
    const [rows] = await pool.promise().query(
      `SELECT id, name, wake_time, sleep_time, is_active, created_at
       FROM sleep_schedules
       WHERE user_id = ?
       ORDER BY is_active DESC, created_at ASC`,
      [req.userId]
    );

    const schedules = rows.map(r => ({
      ...r,
      wake_time: String(r.wake_time).substring(0, 5),
      sleep_time: String(r.sleep_time).substring(0, 5)
    }));

    res.json({ code: 200, data: schedules });
  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/sleep/schedules
 * 创建新作息计划
 * 请求体：{ name, wake_time, sleep_time }
 */
router.post('/schedules', async (req, res, next) => {
  try {
    const { name, wake_time, sleep_time } = req.body;

    if (!name || !wake_time || !sleep_time) {
      return res.status(400).json({ code: 400, message: '名称、起床时间和入睡时间不能为空' });
    }
    if (name.length > 50) {
      return res.status(400).json({ code: 400, message: '名称最多50个字符' });
    }

    const [result] = await pool.promise().query(
      'INSERT INTO sleep_schedules (user_id, name, wake_time, sleep_time) VALUES (?, ?, ?, ?)',
      [req.userId, name, wake_time, sleep_time]
    );

    res.status(201).json({
      code: 201,
      message: '创建成功',
      data: { id: result.insertId, name, wake_time, sleep_time, is_active: 0 }
    });
  } catch (err) {
    next(err);
  }
});

/**
 * PUT /api/sleep/schedules/:id
 * 更新作息计划
 * 请求体：{ name?, wake_time?, sleep_time? }
 */
router.put('/schedules/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const { name, wake_time, sleep_time } = req.body;

    // 验证归属
    const [existing] = await pool.promise().query(
      'SELECT id FROM sleep_schedules WHERE id = ? AND user_id = ?',
      [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '计划不存在' });
    }

    const updates = [];
    const params = [];
    if (name) { updates.push('name = ?'); params.push(name); }
    if (wake_time) { updates.push('wake_time = ?'); params.push(wake_time); }
    if (sleep_time) { updates.push('sleep_time = ?'); params.push(sleep_time); }

    if (updates.length === 0) {
      return res.status(400).json({ code: 400, message: '没有需要更新的字段' });
    }

    params.push(id, req.userId);
    await pool.promise().query(
      `UPDATE sleep_schedules SET ${updates.join(', ')} WHERE id = ? AND user_id = ?`,
      params
    );

    res.json({ code: 200, message: '更新成功' });
  } catch (err) {
    next(err);
  }
});

/**
 * PUT /api/sleep/schedules/:id/activate
 * 切换激活状态（同时取消其他计划的激活）
 */
router.put('/schedules/:id/activate', async (req, res, next) => {
  try {
    const { id } = req.params;

    // 验证归属
    const [existing] = await pool.promise().query(
      'SELECT id FROM sleep_schedules WHERE id = ? AND user_id = ?',
      [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '计划不存在' });
    }

    // 先取消所有激活
    await pool.promise().query(
      'UPDATE sleep_schedules SET is_active = 0 WHERE user_id = ?',
      [req.userId]
    );
    // 激活指定计划
    await pool.promise().query(
      'UPDATE sleep_schedules SET is_active = 1 WHERE id = ? AND user_id = ?',
      [id, req.userId]
    );

    res.json({ code: 200, message: '已激活' });
  } catch (err) {
    next(err);
  }
});

/**
 * DELETE /api/sleep/schedules/:id
 * 删除作息计划
 */
router.delete('/schedules/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const [result] = await pool.promise().query(
      'DELETE FROM sleep_schedules WHERE id = ? AND user_id = ?',
      [id, req.userId]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ code: 404, message: '计划不存在' });
    }

    res.json({ code: 200, message: '已删除' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
