/**
 * 生日 API 路由
 * 职责：处理生日记录的增删查，支持"今日寿星"和"即将到来"筛选
 * 访问路径：/api/birthdays
 */

const express = require('express');
const router = express.Router();
const pool = require('../db');

/**
 * GET /api/birthdays
 * 获取所有生日记录
 * 返回数据包含：基本信息 + 距下次生日天数
 */
router.get('/', async (req, res, next) => {
  try {
    const [rows] = await pool.promise().query(
      `SELECT id, name, gender,
              DATE_FORMAT(birthday, '%Y-%m-%d') AS birthday,
              reminder, phone, created_at,
              DATEDIFF(
                DATE_ADD(
                  DATE(birthday),
                  INTERVAL (YEAR(CURDATE()) - YEAR(birthday) +
                    IF(DATE_FORMAT(birthday,'%m-%d') < DATE_FORMAT(CURDATE(),'%m-%d'), 1, 0)) YEAR
                ),
                CURDATE()
              ) AS days_until
       FROM birthdays
       WHERE user_id = ?
       ORDER BY days_until ASC, name ASC`,
      [req.userId]
    );

    // 分类：今日寿星 vs 即将到来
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
 * POST /api/birthdays
 * 添加生日记录
 * 请求体：{ name, gender, birthday, reminder, phone }
 */
router.post('/', async (req, res, next) => {
  try {
    const { name, gender, birthday, reminder, phone } = req.body;

    if (!name || !birthday) {
      return res.status(400).json({ code: 400, message: '姓名和生日不能为空' });
    }

    if (typeof name === 'string' && name.length > 50) {
      return res.status(400).json({ code: 400, message: '姓名最多50个字符' });
    }

    if (typeof phone === 'string' && phone.length > 20) {
      return res.status(400).json({ code: 400, message: '电话最多20个字符' });
    }

    if (typeof reminder === 'string' && reminder.length > 50) {
      return res.status(400).json({ code: 400, message: '提醒最多50个字符' });
    }

    const [result] = await pool.promise().query(
      `INSERT INTO birthdays (name, gender, birthday, reminder, phone, user_id)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [name, gender || '未知', birthday, reminder || null, phone || null, req.userId]
    );

    res.status(201).json({ code: 201, message: '添加成功', data: { id: result.insertId } });
  } catch (err) {
    next(err);
  }
});

/**
 * DELETE /api/birthdays/:id
 * 删除生日记录
 */
router.delete('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;

    const [existing] = await pool.promise().query(
      'SELECT id FROM birthdays WHERE id = ? AND user_id = ?', [id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ code: 404, message: '记录不存在' });
    }

    await pool.promise().query('DELETE FROM birthdays WHERE id = ? AND user_id = ?', [id, req.userId]);
    res.json({ code: 200, message: '删除成功' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
