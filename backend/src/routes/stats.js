/**
 * 作息统计和建议 API 路由
 * 职责：作息规律分析 + 规则型优化建议
 * 访问路径：/api/stats 和 /api/suggestions
 */

const express = require('express');
const router = express.Router();
const pool = require('../db');

/**
 * GET /api/stats/rhythm
 * 作息规律分析 — 返回本月睡眠/起床统计 + 规律性评估
 * 查询参数：month=YYYY-MM（默认当月）
 */
router.get('/rhythm', async (req, res, next) => {
  try {
    let month = req.query.month;
    if (!month) {
      const now = new Date();
      month = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
    }

    // 查询当月睡眠记录
    const [sleepRecords] = await pool.promise().query(
      `SELECT record_date, sleep_time, wake_time, duration_min
       FROM sleep_records
       WHERE user_id = ? AND DATE_FORMAT(record_date, "%Y-%m") = ?
       ORDER BY record_date ASC`,
      [req.userId, month]
    );

    if (sleepRecords.length === 0) {
      return res.json({
        code: 200,
        data: {
          record_count: 0,
          message: '暂无睡眠记录，录入数据后可查看作息分析'
        }
      });
    }

    // 计算平均入睡/起床时间
    let totalSleepMinutes = 0;
    let totalWakeMinutes = 0;
    let totalDuration = 0;
    for (const r of sleepRecords) {
      const [sh, sm] = String(r.sleep_time).substring(0, 5).split(':').map(Number);
      const [wh, wm] = String(r.wake_time).substring(0, 5).split(':').map(Number);
      totalSleepMinutes += sh * 60 + sm;
      totalWakeMinutes += wh * 60 + wm;
      totalDuration += r.duration_min;
    }
    const n = sleepRecords.length;
    const avgSleepMin = Math.round(totalSleepMinutes / n);
    const avgWakeMin = Math.round(totalWakeMinutes / n);
    const avgDuration = Math.round(totalDuration / n);

    // 计算入睡/起床时间的方差（规律性指标）
    let sleepVariance = 0;
    let wakeVariance = 0;
    for (const r of sleepRecords) {
      const [sh, sm] = String(r.sleep_time).substring(0, 5).split(':').map(Number);
      const [wh, wm] = String(r.wake_time).substring(0, 5).split(':').map(Number);
      const sleepMin = sh * 60 + sm;
      const wakeMin = wh * 60 + wm;
      sleepVariance += (sleepMin - avgSleepMin) ** 2;
      wakeVariance += (wakeMin - avgWakeMin) ** 2;
    }
    sleepVariance = Math.round(sleepVariance / n);
    wakeVariance = Math.round(wakeVariance / n);

    // 规律性评分（方差越小越规律，<900分钟² 为良好）
    let rhythmScore;
    if (sleepVariance < 400 && wakeVariance < 400) {
      rhythmScore = '优秀';
    } else if (sleepVariance < 900 && wakeVariance < 900) {
      rhythmScore = '良好';
    } else if (sleepVariance < 2500 && wakeVariance < 2500) {
      rhythmScore = '一般';
    } else {
      rhythmScore = '较差';
    }

    // 每周趋势
    const weeklyTrend = [];
    const weekLabels = ['第1周', '第2周', '第3周', '第4周', '第5周'];
    for (let w = 0; w < 5; w++) {
      const weekRecords = sleepRecords.filter(r => {
        const d = new Date(r.record_date);
        const weekOfMonth = Math.ceil(d.getDate() / 7);
        return weekOfMonth === w + 1;
      });
      if (weekRecords.length > 0) {
        const weekAvg = Math.round(weekRecords.reduce((s, r) => s + r.duration_min, 0) / weekRecords.length);
        weeklyTrend.push({ week: weekLabels[w], avg_duration: Math.round(weekAvg / 60 * 10) / 10 });
      }
    }

    res.json({
      code: 200,
      data: {
        record_count: n,
        avg_sleep_time: `${String(Math.floor(avgSleepMin / 60)).padStart(2, '0')}:${String(avgSleepMin % 60).padStart(2, '0')}`,
        avg_wake_time: `${String(Math.floor(avgWakeMin / 60)).padStart(2, '0')}:${String(avgWakeMin % 60).padStart(2, '0')}`,
        avg_duration_min: avgDuration,
        avg_duration_hours: Math.floor(avgDuration / 60),
        avg_duration_minutes: avgDuration % 60,
        sleep_variance: sleepVariance,
        wake_variance: wakeVariance,
        rhythm_score: rhythmScore,
        weekly_trend: weeklyTrend
      }
    });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/suggestions
 * 根据睡眠数据生成规则型优化建议
 * 查询历史数据，匹配预设规则库
 */
router.get('/', async (req, res, next) => {
  try {
    // 获取最近30天的睡眠记录
    const [records] = await pool.promise().query(
      `SELECT record_date, sleep_time, wake_time, duration_min
       FROM sleep_records
       WHERE user_id = ?
       ORDER BY record_date DESC
       LIMIT 30`,
      [req.userId]
    );

    const suggestions = [];
    if (records.length === 0) {
      return res.json({
        code: 200,
        data: { suggestions: [] }
      });
    }

    // 计算平均睡眠时长
    const avgDuration = Math.round(records.reduce((s, r) => s + r.duration_min, 0) / records.length);
    const avgHours = avgDuration / 60;

    // 规则1：睡眠时长评估
    if (avgHours < 6) {
      suggestions.push({
        category: 'sleep',
        suggestion: `最近平均睡眠仅 ${avgHours.toFixed(1)} 小时，建议目标设为 7-8 小时。长期睡眠不足会影响记忆力和免疫力。`,
        severity: 'warning'
      });
    } else if (avgHours >= 6 && avgHours < 7) {
      suggestions.push({
        category: 'sleep',
        suggestion: `最近平均睡眠 ${avgHours.toFixed(1)} 小时，距离推荐的 7-8 小时还差一点。试着提前 30 分钟放下手机。`,
        severity: 'info'
      });
    } else if (avgHours >= 7 && avgHours <= 9) {
      suggestions.push({
        category: 'sleep',
        suggestion: `睡眠时长 ${avgHours.toFixed(1)} 小时，保持在健康范围。继续保持！`,
        severity: 'good'
      });
    } else if (avgHours > 9) {
      suggestions.push({
        category: 'sleep',
        suggestion: `平均睡眠 ${avgHours.toFixed(1)} 小时，偏长。过长的睡眠可能与睡眠质量不高有关，建议关注深度睡眠。`,
        severity: 'info'
      });
    }

    // 规则2：入睡时间规律性
    if (records.length >= 5) {
      const sleepTimes = records.map(r => {
        const [h, m] = String(r.sleep_time).substring(0, 5).split(':').map(Number);
        return h * 60 + m;
      });
      let maxDiff = 0;
      for (let i = 0; i < sleepTimes.length - 1; i++) {
        for (let j = i + 1; j < sleepTimes.length && j < i + 3; j++) {
          const diff = Math.abs(sleepTimes[i] - sleepTimes[j]);
          if (diff > maxDiff) maxDiff = diff;
        }
      }
      if (maxDiff > 120) {
        suggestions.push({
          category: 'rhythm',
          suggestion: '入睡时间波动较大（超过2小时），不规律的入睡时间会打乱生物钟。建议固定每晚入睡时间，周末也尽量保持一致。',
          severity: 'warning'
        });
      }
    }

    // 规则3：晚睡检测
    const lateSleepCount = records.filter(r => {
      const [h] = String(r.sleep_time).substring(0, 5).split(':').map(Number);
      return h >= 0 && h < 6; // 凌晨0-6点入睡属晚睡
    }).length;
    if (lateSleepCount >= records.length * 0.5) {
      suggestions.push({
        category: 'wake',
        suggestion: `近30天中 ${lateSleepCount} 天在凌晨后才入睡。长期熬夜会增加心血管风险。建议逐步提前入睡时间，每次提前15分钟，慢慢调整。`,
        severity: 'warning'
      });
    }

    // 规则4：早起检测
    const earlyWakeCount = records.filter(r => {
      const [h] = String(r.wake_time).substring(0, 5).split(':').map(Number);
      return h >= 5 && h < 7;
    }).length;
    if (earlyWakeCount >= records.length * 0.6) {
      suggestions.push({
        category: 'wake',
        suggestion: `你有 ${earlyWakeCount} 天早起成功（5-7点起床），早起习惯不错！早起的核心是前一晚按时睡，保持这个节奏。`,
        severity: 'good'
      });
    }

    // 规则5：午休建议
    if (avgHours < 7) {
      suggestions.push({
        category: 'nap',
        suggestion: '睡眠时长偏短时，建议安排 20-30 分钟的午休。短午休能恢复精力，又不影响夜间入睡。避免超过 45 分钟以免进入深睡。',
        severity: 'info'
      });
    }

    // 规则6：学习时段建议
    const avgWakeHour = records.reduce((s, r) => {
      const [h] = String(r.wake_time).substring(0, 5).split(':').map(Number);
      return s + h;
    }, 0) / records.length;
    suggestions.push({
      category: 'study',
      suggestion: `你通常 ${Math.round(avgWakeHour)} 点左右起床。上午 9-11 点是大脑最清醒的时段之一，适合安排需要高度专注的学习任务。`,
      severity: 'info'
    });

    // 保存建议到数据库（先删旧建议，再插入新建议，避免重复）
    await pool.promise().query(
      'DELETE FROM suggestions WHERE user_id = ?', [req.userId]
    );
    for (const s of suggestions) {
      await pool.promise().query(
        'INSERT INTO suggestions (user_id, category, suggestion) VALUES (?, ?, ?)',
        [req.userId, s.category, s.suggestion]
      );
    }

    res.json({ code: 200, data: { suggestions } });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/suggestions/history
 * 获取历史建议记录
 * 查询参数：limit=N（默认20）
 */
router.get('/history', async (req, res, next) => {
  try {
    const limit = parseInt(req.query.limit) || 20;
    const [rows] = await pool.promise().query(
      `SELECT id, category, suggestion, is_read, created_at
       FROM suggestions
       WHERE user_id = ?
       ORDER BY created_at DESC
       LIMIT ?`,
      [req.userId, limit]
    );
    res.json({ code: 200, data: rows });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
