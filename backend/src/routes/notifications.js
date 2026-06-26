/**
 * 通知 API 路由
 * 职责：获取通知列表（系统通知 + 自动生成的日程到期通知）、标记已读
 * 访问路径：/api/notifications
 */

const express = require('express');
const router = express.Router();
const pool = require('../db');

/**
 * GET /api/notifications
 * 获取所有通知（数据库存储的 + 自动生成的日程到期通知）
 */
router.get('/', async (req, res, next) => {
  try {
    // 1. 获取数据库中存储的通知（系统通知等）
    const [stored] = await pool.promise().query(
      'SELECT id, title, content, type, is_read, created_at FROM notifications WHERE user_id = ? ORDER BY created_at DESC',
      [req.userId]
    );

    // 2. 自动生成日程到期通知（今天和明天的未完成日程）
    const [upcomingEvents] = await pool.promise().query(
      `SELECT e.title, e.event_date, e.start_time, e.category
       FROM events e
       WHERE e.event_date BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 1 DAY)
         AND e.is_completed = 0
         AND e.user_id = ?
       ORDER BY e.event_date ASC, e.start_time ASC`,
      [req.userId]
    );

    const scheduleNotifications = [];
    const today = new Date();
    const todayStr = today.getFullYear() + '-' +
      String(today.getMonth() + 1).padStart(2, '0') + '-' +
      String(today.getDate()).padStart(2, '0');

    for (let i = 0; i < upcomingEvents.length; i++) {
      const event = upcomingEvents[i];
      const eventDateStr = new Date(event.event_date).toISOString().split('T')[0];
      const isToday = eventDateStr === todayStr;
      const prefix = isToday ? '今日日程' : '明日日程';
      const timeStr = event.start_time
        ? event.start_time.toString().substring(0, 5)
        : '';
      const timeInfo = timeStr ? ' ' + timeStr : '';
      const catInfo = event.category ? ' [' + event.category + ']' : '';

      const notif = {
        id: -1 * (i + 1),
        title: prefix + ': ' + event.title,
        content: event.title + timeInfo + catInfo + (isToday ? ' 今天到期' : ' 明天到期'),
        type: 'schedule',
        is_read: 0,
        created_at: new Date().toISOString()
      };
      scheduleNotifications.push(notif);
    }

    // 3. 合并：日程到期通知排前面，存储的通知排后面
    const all = scheduleNotifications.concat(stored);

    // 4. 未读数量
    let unreadCount = scheduleNotifications.length;
    for (let i = 0; i < stored.length; i++) {
      if (stored[i].is_read === 0) {
        unreadCount++;
      }
    }

    res.json({
      code: 200,
      data: { notifications: all, unread_count: unreadCount }
    });
  } catch (err) {
    next(err);
  }
});

/**
 * PUT /api/notifications/:id/read
 * 标记单条通知为已读
 */
router.put('/:id/read', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (id > 0) {
      await pool.promise().query(
        'UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?',
        [id, req.userId]
      );
    }
    res.json({ code: 200, message: '已标记为已读' });
  } catch (err) {
    next(err);
  }
});

/**
 * PUT /api/notifications/read-all
 * 标记所有通知为已读
 */
router.put('/read-all', async (req, res, next) => {
  try {
    await pool.promise().query('UPDATE notifications SET is_read = 1 WHERE user_id = ?', [req.userId]);
    res.json({ code: 200, message: '全部已读' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
