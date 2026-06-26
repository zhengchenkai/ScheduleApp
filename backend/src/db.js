/**
 * 数据库连接模块
 * 使用mysql2连接池管理MySQL连接
 * 导出pool供路由层使用
 */

require('dotenv').config();
const mysql = require('mysql2');

// 数据库连接池配置（通过环境变量读取，见 .env 文件）
const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: parseInt(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME || 'rest_schedule',
  waitForConnections: true,
  connectionLimit: 10,
  charset: 'utf8mb4',
  timezone: '+08:00',       // 使用北京时间，避免 DATETIME 时区偏移
  dateStrings: ['DATE']     // DATE 列直接返回字符串，防止 mysql2 转 UTC 导致日期少一天
});

module.exports = pool;
