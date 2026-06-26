/**
 * 日程 API 路由
 * 职责：处理日程的增删改查、完成状态切换
 * 访问路径：/api/events
 */

const express = require('express');
const router = express.Router();
const pool = require('../db');

/** 将 HH:MM 格式补全为 HH:MM:SS，兼容 MySQL TIME 列 */
function normalizeTime(time) {
  if (!time) return null;
  const parts = time.split(':');
  if (parts.length === 2) return time + ':00';
  return time;
}

/**
 * GET /api/events
 * 查询日程列表，支持按日期或月份筛选
 * 查询参数：
 *   - date=YYYY-MM-DD  获取指定日期的日程
 *   - month=YYYY-MM    获取指定月份的所有日程
 */
router.get('/', async (req, res, next) => {
  try {
    const { date, month } = req.query;
    let whereClause = 'WHERE user_id = ?';
    let params = [req.userId];

    if (date) {
      whereClause += ' AND event_date = ?';
      params.push(date);
    } else if (month) {
      whereClause += ' AND DATE_FORMAT(event_date, "%Y-%m") = ?';
      params.push(month);
    }

    const [rows] = await pool.promise().query(
      `SELECT * FROM events ${whereClause} ORDER BY event_date ASC, start_time ASC`,
      params
    );

    res.json({ code: 200, data: rows });
  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/events
 * 创建新日程
 * 请求体：{ title, event_date, start_time, end_time, category, note }
 */
router.post('/', async (req, res, next) => {
  try {
    const { title, event_date, start_time, end_time, category, note } = req.body;

    if (!title || !event_date) {
      return res.status(400).json({ code: 400, message: '日程标题和日期不能为空' });
    }
    if (typeof title === 'string' && title.length > 100) {
      return res.status(400).json({ code: 400, message: '标题最多100个字符' });
    }
    if (typeof note === 'string' && note.length > 500) {
      return res.status(400).json({ code: 400, message: '备注最多500个字符' });
    }
    if (typeof category === 'string' && category.length > 20) {
      return res.status(400).json({ code: 400, message: '分类最多20个字符' });
    }
    if (!start_time) {
      return res.status(400).json({ code: 400, message: '请选择开始时间' });
    }
    if (!end_time) {
      return res.status(400).json({ code: 400, message: '请选择结束时间' });
    }
    const normStart = normalizeTime(start_time);
    const normEnd = normalizeTime(end_time);
    if (normEnd <= normStart) {
      return res.status(400).json({ code: 400, message: '结束时间必须晚于开始时间' });
    }

    const [result] = await pool.promise().query(
      `INSERT INTO events (title, event_date, start_time, end_time, category, note, user_id)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [title, event_date, normStart, normEnd, category || '通用', note || null, req.userId]
    );

    res.status(201).json({ code: 201, message: '创建成功', data: { id: result.insertId } });
  } catch (err) {
    next(err);
  }
});

/**
 * PUT /api/events/:id
 * 更新日程信息
 * 请求体：{ title, event_date, start_time, end_time, category, note }
 */
router.put('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const { title, event_date, start_time, end_time, category, note } = req.body;

    const [existing] = await pool.promise().query(
      'SELECT id FROM events WHERE id = ? AND user_id = ?', [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '日程不存在' });
    }

    const fields = {};
    if (title !== undefined) fields.title = title;
    if (event_date !== undefined) fields.event_date = event_date;
    if (start_time !== undefined) fields.start_time = normalizeTime(start_time);
    if (end_time !== undefined) fields.end_time = normalizeTime(end_time);
    if (category !== undefined) fields.category = category;
    if (note !== undefined) fields.note = note;

    if (start_time !== undefined && !start_time) {
      return res.status(400).json({ code: 400, message: '开始时间不能为空' });
    }
    if (end_time !== undefined && !end_time) {
      return res.status(400).json({ code: 400, message: '结束时间不能为空' });
    }
    if (fields.start_time && fields.end_time && fields.end_time <= fields.start_time) {
      return res.status(400).json({ code: 400, message: '结束时间必须晚于开始时间' });
    }

    const keys = Object.keys(fields);
    if (keys.length === 0) {
      return res.status(400).json({ code: 400, message: '没有需要更新的字段' });
    }

    const setClause = keys.map(k => `${k}=?`).join(', ');
    const values = keys.map(k => fields[k]);

    await pool.promise().query(
      `UPDATE events SET ${setClause} WHERE id=? AND user_id=?`,
      [...values, id, req.userId]
    );

    res.json({ code: 200, message: '更新成功' });
  } catch (err) {
    next(err);
  }
});

/**
 * DELETE /api/events/:id
 * 删除日程
 */
router.delete('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;

    const [existing] = await pool.promise().query(
      'SELECT id FROM events WHERE id = ? AND user_id = ?', [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '日程不存在' });
    }

    await pool.promise().query('DELETE FROM events WHERE id = ? AND user_id = ?', [id, req.userId]);
    res.json({ code: 200, message: '删除成功' });
  } catch (err) {
    next(err);
  }
});

/**
 * PUT /api/events/:id/complete
 * 切换日程完成状态（已完成↔未完成）
 */
router.put('/:id/complete', async (req, res, next) => {
  try {
    const { id } = req.params;

    const [existing] = await pool.promise().query(
      'SELECT is_completed FROM events WHERE id = ? AND user_id = ?', [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '日程不存在' });
    }

    const newStatus = existing[0].is_completed ? 0 : 1;
    await pool.promise().query(
      'UPDATE events SET is_completed = ? WHERE id = ? AND user_id = ?',
      [newStatus, id, req.userId]
    );

    res.json({ code: 200, message: '状态已更新', data: { is_completed: newStatus } });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
