/**
 * 纪念日 API 路由
 * 职责：处理纪念日记录的增删查，支持"即将到来"筛选
 * 访问路径：/api/anniversaries
 */

const express = require('express');
const router = express.Router();
const pool = require('../db');

/**
 * GET /api/anniversaries
 * 获取所有纪念日记录
 * 返回数据包含：基本信息 + 距下次纪念日天数 + 已过年数
 */
router.get('/', async (req, res, next) => {
  try {
    const [rows] = await pool.promise().query(
      `SELECT id, name,
              DATE_FORMAT(anniversary_date, '%Y-%m-%d') AS anniversary_date,
              reminder, note, created_at,
              DATEDIFF(
                DATE_ADD(
                  DATE(anniversary_date),
                  INTERVAL (YEAR(CURDATE()) - YEAR(anniversary_date) +
                    IF(DATE_FORMAT(anniversary_date,'%m-%d') < DATE_FORMAT(CURDATE(),'%m-%d'), 1, 0)) YEAR
                ),
                CURDATE()
              ) AS days_until,
              YEAR(CURDATE()) - YEAR(anniversary_date) AS years_passed
       FROM anniversaries
       WHERE user_id = ?
       ORDER BY days_until ASC, name ASC`,
      [req.userId]
    );

    // 分类：今天纪念日 vs 即将到来
    const today = [];
    const upcoming = [];
    for (const row of rows) {
      if (row.days_until === 0) {
        today.push(row);
      } else {
        upcoming.push(row);
      }
    }

    res.json({ code: 200, data: { all: rows, today, upcoming } });
  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/anniversaries
 * 添加纪念日记录
 * 请求体：{ name, anniversary_date, reminder, note }
 */
router.post('/', async (req, res, next) => {
  try {
    const { name, anniversary_date, reminder, note } = req.body;

    if (!name || !anniversary_date) {
      return res.status(400).json({ code: 400, message: '名称和日期不能为空' });
    }

    if (typeof name === 'string' && name.length > 100) {
      return res.status(400).json({ code: 400, message: '名称最多100个字符' });
    }

    if (typeof note === 'string' && note.length > 500) {
      return res.status(400).json({ code: 400, message: '备注最多500个字符' });
    }

    if (typeof reminder === 'string' && reminder.length > 50) {
      return res.status(400).json({ code: 400, message: '提醒最多50个字符' });
    }

    const [result] = await pool.promise().query(
      `INSERT INTO anniversaries (name, anniversary_date, reminder, note, user_id)
       VALUES (?, ?, ?, ?, ?)`,
      [name, anniversary_date, reminder || null, note || null, req.userId]
    );

    res.status(201).json({ code: 201, message: '添加成功', data: { id: result.insertId } });
  } catch (err) {
    next(err);
  }
});

/**
 * DELETE /api/anniversaries/:id
 * 删除纪念日记录
 */
router.delete('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;

    const [existing] = await pool.promise().query(
      'SELECT id FROM anniversaries WHERE id = ? AND user_id = ?', [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '记录不存在' });
    }

    await pool.promise().query('DELETE FROM anniversaries WHERE id = ? AND user_id = ?', [id, req.userId]);
    res.json({ code: 200, message: '删除成功' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
