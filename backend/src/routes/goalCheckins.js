/**
 * 打卡记录 API 路由
 * 职责：处理打卡记录的提交、查询、取消和统计分析
 * 访问路径：/api/goal-checkins
 */

const express = require('express');
const router = express.Router();
const pool = require('../db');

/**
 * POST /api/goal-checkins
 * 提交一条打卡记录（如已存在则忽略——UNIQUE KEY 约束）
 * 请求体：{ goal_id, check_date, note }
 */
router.post('/', async (req, res, next) => {
  try {
    const { goal_id, check_date, note } = req.body;

    if (!goal_id || !check_date) {
      return res.status(400).json({ code: 400, message: '目标ID和打卡日期不能为空' });
    }
    if (!Number.isInteger(goal_id) || goal_id <= 0) {
      return res.status(400).json({ code: 400, message: '目标ID必须是正整数' });
    }
    if (typeof note === 'string' && note.length > 200) {
      return res.status(400).json({ code: 400, message: '备注最多200个字符' });
    }

    // 检查打卡日期是否在目标开始日期之前
    const [[goal]] = await pool.promise().query(
      'SELECT start_date, end_date FROM goals WHERE id = ?', [goal_id]
    );
    if (goal && goal.start_date) {
      const startDateStr = goal.start_date instanceof Date
        ? goal.start_date.toISOString().substring(0, 10)
        : String(goal.start_date).substring(0, 10);
      if (check_date < startDateStr) {
        return res.status(400).json({ code: 400, message: '打卡日期不能早于目标开始日期' });
      }
    }

    // 检查打卡日期不能是未来（只能打卡今天）
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const todayStr = today.getFullYear() + '-' +
      String(today.getMonth() + 1).padStart(2, '0') + '-' +
      String(today.getDate()).padStart(2, '0');
    if (check_date > todayStr) {
      return res.status(400).json({ code: 400, message: '不能超前打卡' });
    }

    // 使用 INSERT IGNORE 避免重复打卡报错
    const [result] = await pool.promise().query(
      `INSERT IGNORE INTO goal_checkins (goal_id, check_date, is_completed, note, user_id)
       VALUES (?, ?, 1, ?, ?)`,
      [goal_id, check_date, note || null, req.userId]
    );

    if (result.affectedRows > 0) {
      res.status(201).json({ code: 201, message: '打卡成功', data: { id: result.insertId } });
    } else {
      res.json({ code: 200, message: '今日已打卡', data: null });
    }
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/goal-checkins
 * 查询打卡记录
 * 查询参数：
 *   - month=YYYY-MM  获取指定月份的所有打卡记录
 *   - goal_id=N      筛选指定目标的打卡记录
 */
router.get('/', async (req, res, next) => {
  try {
    const { month, goal_id } = req.query;
    let whereClause = '';
    let params = [];
    let conditions = [];

    if (month) {
      conditions.push('DATE_FORMAT(gc.check_date, "%Y-%m") = ?');
      params.push(month);
    }
    if (goal_id) {
      conditions.push('gc.goal_id = ?');
      params.push(goal_id);
    }
    conditions.push('g.user_id = ?');
    params.push(req.userId);

    if (conditions.length > 0) {
      whereClause = 'WHERE ' + conditions.join(' AND ');
    }

    const [rows] = await pool.promise().query(
      `SELECT gc.id, gc.goal_id, gc.check_date,
              gc.is_completed, gc.note, gc.created_at,
              g.name AS goal_name, g.icon AS goal_icon, g.color AS goal_color, g.target_time
       FROM goal_checkins gc
       LEFT JOIN goals g ON gc.goal_id = g.id
       ${whereClause}
       ORDER BY gc.check_date DESC`,
      params
    );

    res.json({ code: 200, data: rows });
  } catch (err) {
    next(err);
  }
});

/**
 * DELETE /api/goal-checkins
 * 取消打卡（删除记录）
 * 查询参数：goal_id, date
 */
router.delete('/', async (req, res, next) => {
  try {
    const { goal_id, date } = req.query;

    if (!goal_id || !date) {
      return res.status(400).json({ code: 400, message: '目标ID和日期不能为空' });
    }

    const [checkin] = await pool.promise().query(
      'SELECT gc.id FROM goal_checkins gc JOIN goals g ON gc.goal_id = g.id WHERE gc.goal_id = ? AND gc.check_date = ? AND g.user_id = ?',
      [goal_id, date, req.userId]
    );
    if (checkin.length === 0) {
      return res.status(404).json({ code: 404, message: '打卡记录不存在' });
    }

    await pool.promise().query(
      'DELETE FROM goal_checkins WHERE goal_id = ? AND check_date = ?',
      [goal_id, date]
    );

    res.json({ code: 200, message: '已取消打卡' });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/goal-checkins/stats
 * 获取月度打卡统计数据
 * 查询参数：month=YYYY-MM（默认当月）
 * 返回：
 *   - 每个目标的打卡天数、连续天数、完成率
 *   - 月度总览统计
 */
router.get('/stats', async (req, res, next) => {
  try {
    let month = req.query.month;
    if (!month) {
      const now = new Date();
      month = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    }

    // 计算月份天数
    const [monthInfo] = await pool.promise().query(
      `SELECT DAY(LAST_DAY(?)) AS days_in_month`,
      [month + '-01']
    );
    const daysInMonth = monthInfo[0].days_in_month;

    // 各目标的打卡统计（不再在SQL中算completion_rate，改在JS中用 完成天数/目标总天数）
    const [goalStats] = await pool.promise().query(
      `SELECT
        g.id AS goal_id,
        g.name AS goal_name,
        g.icon AS goal_icon,
        g.color AS goal_color,
        g.target_time,
        g.start_date,
        g.end_date,
        COUNT(DISTINCT gc.check_date) AS checkin_count
      FROM goals g
      LEFT JOIN goal_checkins gc ON g.id = gc.goal_id
        AND DATE_FORMAT(gc.check_date, "%Y-%m") = ?
        AND (g.start_date IS NULL OR gc.check_date >= g.start_date)
      WHERE g.is_active = 1 AND g.user_id = ?
      GROUP BY g.id
      ORDER BY g.target_time ASC`,
      [month, req.userId]
    );

    // 计算每个目标的连续打卡天数 + 按目标总天数计算完成率
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const todayStr = today.getFullYear() + '-' +
      String(today.getMonth() + 1).padStart(2, '0') + '-' +
      String(today.getDate()).padStart(2, '0');

    const goalsWithStreak = [];
    for (const goal of goalStats) {
      const [checkinDates] = await pool.promise().query(
        `SELECT check_date FROM goal_checkins
         WHERE goal_id = ?
         ORDER BY check_date DESC`,
        [goal.goal_id]
      );

      let currentStreak = 0;
      let maxStreak = 0;
      let tempStreak = 0;
      let prevDate = null;

      for (const row of checkinDates) {
        const currentDate = new Date(row.check_date + 'T00:00:00');
        if (prevDate) {
          const diffDays = Math.round((prevDate - currentDate) / (1000 * 60 * 60 * 24));
          if (diffDays === 1) {
            tempStreak++;
          } else {
            maxStreak = Math.max(maxStreak, tempStreak);
            tempStreak = 1;
          }
        } else {
          tempStreak = 1;
        }
        prevDate = currentDate;
      }
      maxStreak = Math.max(maxStreak, tempStreak);

      // 当前连续天数：从最近一次打卡往前数连续天数
      currentStreak = 0;
      let expectedDiff = -1;
      for (const row of checkinDates) {
        const checkDate = new Date(row.check_date + 'T00:00:00');
        checkDate.setHours(0, 0, 0, 0);
        const diffDays = Math.round((today - checkDate) / (1000 * 60 * 60 * 24));
        if (expectedDiff === -1) {
          expectedDiff = diffDays;
          currentStreak = 1;
        } else if (diffDays === expectedDiff + 1) {
          currentStreak++;
          expectedDiff = diffDays;
        } else {
          break;
        }
      }

      // 目标总天数：从 start_date 到 end_date 的完整计划天数
      let totalDays = daysInMonth;
      if (goal.start_date && goal.start_date !== 'null') {
        const startDate = new Date(goal.start_date + 'T00:00:00');
        if (!isNaN(startDate.getTime())) {
          let endDate;
          if (goal.end_date && goal.end_date !== 'null') {
            endDate = new Date(goal.end_date + 'T00:00:00');
            if (isNaN(endDate.getTime())) {
              endDate = new Date(today);
            }
          } else {
            endDate = new Date(today);
          }
          const diffMs = endDate.getTime() - startDate.getTime();
          const diffDays = Math.round(diffMs / (1000 * 60 * 60 * 24)) + 1;
          if (diffDays > 0 && !isNaN(diffDays)) {
            totalDays = diffDays;
          }
        }
      }

      const completionRate = (totalDays > 0 && !isNaN(totalDays))
        ? Math.min(100, Math.round(goal.checkin_count / totalDays * 100))
        : 0;

      goalsWithStreak.push({
        ...goal,
        completion_rate: completionRate,
        total_days: totalDays,
        current_streak: currentStreak,
        max_streak: maxStreak,
        join_days: checkinDates.length > 0 ?
          (() => {
            const firstDate = new Date(checkinDates[checkinDates.length - 1].check_date + 'T00:00:00');
            firstDate.setHours(0, 0, 0, 0);
            return Math.round((today - firstDate) / (1000 * 60 * 60 * 24)) + 1;
          })() : 0
      });
    }

    // 月度总览 + 今日打卡统计
    const [[summary]] = await pool.promise().query(
      `SELECT
        COUNT(DISTINCT gc.goal_id) AS active_goals,
        COUNT(DISTINCT gc.check_date) AS checkin_days,
        COUNT(gc.id) AS total_checkins
       FROM goal_checkins gc
       LEFT JOIN goals g ON gc.goal_id = g.id
       WHERE DATE_FORMAT(gc.check_date, "%Y-%m") = ? AND g.is_active = 1 AND g.user_id = ?`,
      [month, req.userId]
    );

    // 今日打卡数
    const [[todayStats]] = await pool.promise().query(
      `SELECT COUNT(DISTINCT gc.goal_id) AS today_checkins
       FROM goal_checkins gc
       LEFT JOIN goals g ON gc.goal_id = g.id
       WHERE DATE_FORMAT(gc.check_date, '%Y-%m-%d') = ? AND g.is_active = 1 AND g.user_id = ?`,
      [todayStr, req.userId]
    );

    // 活跃目标总数
    const [[activeCount]] = await pool.promise().query(
      `SELECT COUNT(*) AS total_active_goals FROM goals WHERE is_active = 1 AND user_id = ?`,
      [req.userId]
    );

    res.json({
      code: 200,
      data: {
        goals: goalsWithStreak,
        summary: {
          ...(summary || { active_goals: 0, checkin_days: 0, total_checkins: 0 }),
          today_checkins: todayStats ? todayStats.today_checkins : 0,
          total_active_goals: activeCount ? activeCount.total_active_goals : 0
        },
        days_in_month: daysInMonth
      }
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
