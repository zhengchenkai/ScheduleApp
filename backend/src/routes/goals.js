/**
 * 打卡目标 API 路由
 * 职责：处理打卡目标的增删改查
 * 访问路径：/api/goals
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
 * GET /api/goals
 * 获取所有活跃目标
 * 查询参数：
 *   - category=健康  按分类筛选（可选）
 */
router.get('/', async (req, res, next) => {
  try {
    const { category } = req.query;
    let whereClause = 'WHERE is_active = 1 AND user_id = ?';
    let params = [req.userId];

    if (category) {
      whereClause += ' AND category = ?';
      params.push(category);
    }

    const [rows] = await pool.promise().query(
      `SELECT * FROM goals ${whereClause} ORDER BY target_time ASC`,
      params
    );

    res.json({ code: 200, data: rows });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/goals/:id
 * 获取单个目标详情
 */
router.get('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const [rows] = await pool.promise().query(
      `SELECT * FROM goals WHERE id = ? AND user_id = ?`, [id, req.userId]
    );
    if (rows.length === 0) {
      return res.status(404).json({ code: 404, message: '目标不存在' });
    }
    res.json({ code: 200, data: rows[0] });
  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/goals
 * 创建自定义打卡目标
 * 请求体：{ name, icon, target_time, category, color, start_date, end_date, note }
 */
router.post('/', async (req, res, next) => {
  try {
    const { name, icon, target_time, category, color, start_date, end_date, note } = req.body;

    if (!name) {
      return res.status(400).json({ code: 400, message: '目标名称不能为空' });
    }
    if (typeof name === 'string' && name.length > 50) {
      return res.status(400).json({ code: 400, message: '目标名称最多50个字符' });
    }
    if (typeof note === 'string' && note.length > 500) {
      return res.status(400).json({ code: 400, message: '备注最多500个字符' });
    }
    if (typeof icon === 'string' && icon.length > 20) {
      return res.status(400).json({ code: 400, message: '图标最多20个字符' });
    }
    if (typeof category === 'string' && category.length > 20) {
      return res.status(400).json({ code: 400, message: '分类最多20个字符' });
    }
    if (typeof color === 'string' && color.length > 10) {
      return res.status(400).json({ code: 400, message: '颜色最多10个字符' });
    }
    if (!end_date) {
      return res.status(400).json({ code: 400, message: '请选择结束日期' });
    }
    if (start_date && end_date < start_date) {
      return res.status(400).json({ code: 400, message: '结束日期不能早于开始日期' });
    }

    const [result] = await pool.promise().query(
      `INSERT INTO goals (name, icon, target_time, category, color, start_date, end_date, note, user_id)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [name, icon || 'clock', normalizeTime(target_time), category || '健康', color || '#7B68EE',
       start_date || null, end_date || null, note || null, req.userId]
    );

    res.status(201).json({ code: 201, message: '创建成功', data: { id: result.insertId } });
  } catch (err) {
    next(err);
  }
});

/**
 * PUT /api/goals/:id
 * 更新目标信息
 * 请求体：{ name, icon, target_time, category, color, is_active }
 */
router.put('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const { name, icon, target_time, category, color, is_active, start_date, end_date, note } = req.body;

    const [existing] = await pool.promise().query(
      'SELECT id FROM goals WHERE id = ? AND user_id = ?', [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '目标不存在' });
    }

    const fields = {};
    if (name !== undefined) fields.name = name;
    if (icon !== undefined) fields.icon = icon;
    if (target_time !== undefined) fields.target_time = normalizeTime(target_time);
    if (category !== undefined) fields.category = category;
    if (color !== undefined) fields.color = color;
    if (is_active !== undefined) fields.is_active = is_active;
    if (start_date !== undefined) fields.start_date = start_date || null;
    if (end_date !== undefined) fields.end_date = end_date || null;
    if (note !== undefined) fields.note = note || null;

    if (end_date !== undefined && !end_date) {
      return res.status(400).json({ code: 400, message: '结束日期不能为空' });
    }
    if (fields.start_date && fields.end_date && fields.end_date < fields.start_date) {
      return res.status(400).json({ code: 400, message: '结束日期不能早于开始日期' });
    }

    const keys = Object.keys(fields);
    if (keys.length === 0) {
      return res.status(400).json({ code: 400, message: '没有需要更新的字段' });
    }

    const setClause = keys.map(k => `${k}=?`).join(', ');
    const values = keys.map(k => fields[k]);

    await pool.promise().query(
      `UPDATE goals SET ${setClause} WHERE id=? AND user_id=?`,
      [...values, id, req.userId]
    );

    res.json({ code: 200, message: '更新成功' });
  } catch (err) {
    next(err);
  }
});

/**
 * DELETE /api/goals/:id
 * 删除打卡目标（关联的打卡记录会因外键CASCADE自动删除）
 */
router.delete('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;

    const [existing] = await pool.promise().query(
      'SELECT id FROM goals WHERE id = ? AND user_id = ?', [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '目标不存在' });
    }

    await pool.promise().query('DELETE FROM goals WHERE id = ? AND user_id = ?', [id, req.userId]);
    res.json({ code: 200, message: '删除成功' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
