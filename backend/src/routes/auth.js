/**
 * 认证 API 路由
 * 职责：用户注册、登录、登出、获取当前用户
 * 访问路径：/api/auth
 */

const express = require('express');
const crypto = require('crypto');
const pool = require('../db');

const router = express.Router();

/**
 * 生成密码哈希
 */
function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.pbkdf2Sync(password, salt, 10000, 64, 'sha256').toString('hex');
  return salt + ':' + hash;
}

/**
 * 验证密码
 */
function verifyPassword(password, stored) {
  if (!stored) return false;
  const parts = stored.split(':');
  if (parts.length !== 2) return false;
  const salt = parts[0];
  const hash = crypto.pbkdf2Sync(password, salt, 10000, 64, 'sha256').toString('hex');
  const hashBuf = Buffer.from(hash, 'hex');
  const storedBuf = Buffer.from(parts[1], 'hex');
  if (hashBuf.length !== storedBuf.length) return false;
  return crypto.timingSafeEqual(hashBuf, storedBuf);
}

/**
 * 生成认证令牌
 */
function generateToken() {
  return crypto.randomBytes(32).toString('hex');
}

/**
 * POST /api/auth/register
 * 注册新用户
 * 请求体：{ username, password }
 */
router.post('/register', async (req, res, next) => {
  try {
    const { username, password } = req.body;

    if (!username || !password) {
      return res.status(400).json({ code: 400, message: '用户名和密码不能为空' });
    }

    if (username.length < 2 || username.length > 20) {
      return res.status(400).json({ code: 400, message: '用户名长度需在2-20个字符' });
    }

    // 用户名只允许中文、字母、数字、下划线
    if (!/^[\u4e00-\u9fa5a-zA-Z0-9_]+$/.test(username)) {
      return res.status(400).json({ code: 400, message: '用户名只能包含中文、字母、数字和下划线' });
    }

    if (password.length < 6) {
      return res.status(400).json({ code: 400, message: '密码至少6位' });
    }

    if (password.length > 128) {
      return res.status(400).json({ code: 400, message: '密码不能超过128位' });
    }

    // 清理用户名中的HTML标签
    const sanitizedUsername = username.replace(/<[^>]*>/g, '');

    // 检查用户名是否已存在
    const [existing] = await pool.promise().query(
      'SELECT id FROM users WHERE username = ?',
      [sanitizedUsername]
    );

    if (existing.length > 0) {
      return res.status(409).json({ code: 409, message: '用户名已存在' });
    }

    // 创建用户
    const hashedPassword = hashPassword(password);
    const [result] = await pool.promise().query(
      'INSERT INTO users (username, password) VALUES (?, ?)',
      [sanitizedUsername, hashedPassword]
    );

    const userId = result.insertId;

    // 生成令牌
    const token = generateToken();
    await pool.promise().query(
      'INSERT INTO auth_sessions (user_id, token) VALUES (?, ?)',
      [userId, token]
    );

    // 插入欢迎通知
    await pool.promise().query(
      'INSERT INTO notifications (title, content, type, user_id) VALUES (?, ?, ?, ?)',
      ['欢迎加入伴时', 'Hi ' + sanitizedUsername + '，欢迎使用伴时！在这里管理你的日程、目标和习惯。', 'system', userId]
    );

    res.status(201).json({
      code: 201,
      message: '注册成功',
      data: { token, user: { id: userId, username: sanitizedUsername } }
    });
  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/auth/login
 * 用户登录
 * 请求体：{ username, password }
 */
router.post('/login', async (req, res, next) => {
  try {
    const { username, password } = req.body;

    if (!username || !password) {
      return res.status(400).json({ code: 400, message: '用户名和密码不能为空' });
    }

    const [rows] = await pool.promise().query(
      'SELECT id, username, password, avatar FROM users WHERE username = ?',
      [username]
    );

    if (rows.length === 0) {
      return res.status(401).json({ code: 401, message: '用户名或密码错误' });
    }

    const user = rows[0];

    if (!verifyPassword(password, user.password)) {
      return res.status(401).json({ code: 401, message: '用户名或密码错误' });
    }

    // 生成令牌
    const token = generateToken();
    await pool.promise().query(
      'INSERT INTO auth_sessions (user_id, token) VALUES (?, ?)',
      [user.id, token]
    );

    res.json({
      code: 200,
      message: '登录成功',
      data: {
        token,
        user: { id: user.id, username: user.username, avatar: user.avatar }
      }
    });
  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/auth/logout
 * 登出
 * Header: Authorization: Bearer <token>
 */
router.post('/logout', async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (authHeader && authHeader.startsWith('Bearer ')) {
      const token = authHeader.substring(7);
      await pool.promise().query('DELETE FROM auth_sessions WHERE token = ?', [token]);
    }
    res.json({ code: 200, message: '已登出' });
  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/auth/me
 * 获取当前登录用户
 * Header: Authorization: Bearer <token>
 */
router.get('/me', async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({ code: 401, message: '未登录' });
    }

    const token = authHeader.substring(7);
    const [rows] = await pool.promise().query(
      `SELECT u.id, u.username, u.avatar, u.birthday, u.anniversary, s.created_at AS session_created_at
       FROM users u
       JOIN auth_sessions s ON s.user_id = u.id
       WHERE s.token = ?`,
      [token]
    );

    if (rows.length === 0) {
      return res.status(401).json({ code: 401, message: '登录已过期' });
    }

    // 检查会话是否过期
    const SESSION_EXPIRE_MS = (parseInt(process.env.SESSION_EXPIRE_DAYS) || 7) * 24 * 60 * 60 * 1000;
    if ((Date.now() - new Date(rows[0].session_created_at).getTime()) > SESSION_EXPIRE_MS) {
      await pool.promise().query('DELETE FROM auth_sessions WHERE token = ?', [token]);
      return res.status(401).json({ code: 401, message: '登录已过期，请重新登录' });
    }

    const { session_created_at, ...userData } = rows[0];
    res.json({ code: 200, data: userData });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
