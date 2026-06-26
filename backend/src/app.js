/**
 * 作息APP - 后端服务入口
 * 职责：创建Express应用、挂载中间件、注册路由、启动服务
 */

require('dotenv').config();
const express = require('express');
const cors = require('cors');
const rateLimit = require('express-rate-limit');
const requireAuth = require('./middleware/auth');

const app = express();
const PORT = parseInt(process.env.PORT) || 3000;

// 中间件：解析JSON请求体（限制50KB）、限制CORS来源
app.use(cors({
  origin: ['http://localhost:5173', 'http://127.0.0.1:5173'],
  credentials: true
}));
app.use(express.json({ limit: '50kb' }));

// 登录接口限流：15分钟内最多20次
const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 20,
  message: { code: 429, message: '请求过于频繁，请稍后再试' }
});

// 注册认证路由（公开，无需鉴权）
app.use('/api/auth', loginLimiter, require('./routes/auth'));

// 以下路由均需鉴权
app.use('/api/events', requireAuth, require('./routes/events'));
app.use('/api/goals', requireAuth, require('./routes/goals'));
app.use('/api/goal-checkins', requireAuth, require('./routes/goalCheckins'));
app.use('/api/sleep', requireAuth, require('./routes/sleep'));
app.use('/api/users', requireAuth, require('./routes/users'));
app.use('/api/stats', requireAuth, require('./routes/stats'));
app.use('/api/suggestions', requireAuth, require('./routes/stats'));
app.use('/api/notifications', requireAuth, require('./routes/notifications'));

// 全局错误处理中间件（不向客户端暴露内部错误细节）
app.use((err, req, res, next) => {
  console.error('[服务器错误]', err.message);
  res.status(500).json({ code: 500, message: '服务器内部错误' });
});

app.listen(PORT, () => {
  console.log(`作息APP后端服务已启动: http://localhost:${PORT}`);
});
