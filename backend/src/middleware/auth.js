/**
 * 鉴权中间件
 * 职责：验证 Bearer Token，提取用户ID，检查会话过期
 * 使用方式：app.use('/api/xxx', requireAuth, router)
 */

const pool = require('../db');

const SESSION_EXPIRE_MS = (parseInt(process.env.SESSION_EXPIRE_DAYS) || 7) * 24 * 60 * 60 * 1000;

async function requireAuth(req, res, next) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ code: 401, message: '未登录' });
  }

  const token = authHeader.substring(7);
  try {
    const [rows] = await pool.promise().query(
      'SELECT user_id, created_at FROM auth_sessions WHERE token = ?',
      [token]
    );

    if (rows.length === 0) {
      return res.status(401).json({ code: 401, message: '登录已过期，请重新登录' });
    }

    // 检查会话是否过期
    const createdAt = new Date(rows[0].created_at);
    const now = new Date();
    if ((now - createdAt) > SESSION_EXPIRE_MS) {
      // 清除过期会话
      await pool.promise().query('DELETE FROM auth_sessions WHERE token = ?', [token]);
      return res.status(401).json({ code: 401, message: '登录已过期，请重新登录' });
    }

    // 将用户ID挂载到 req 上，供后续路由使用
    req.userId = rows[0].user_id;
    next();
  } catch (err) {
    console.error('[鉴权中间件] 数据库错误:', err.message);
    return res.status(500).json({ code: 500, message: '服务器内部错误' });
  }
}

module.exports = requireAuth;
