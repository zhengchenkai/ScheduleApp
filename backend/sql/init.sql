-- 作息APP数据库初始化脚本（参考"指尖时光"UI设计，五页面架构）
-- 使用方法: mysql -u root -p < init.sql

-- 创建数据库
CREATE DATABASE IF NOT EXISTS rest_schedule
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE rest_schedule;

-- ==================== 1. 用户表 ====================
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL DEFAULT 'User',
  password VARCHAR(255) DEFAULT NULL COMMENT '密码哈希',
  avatar VARCHAR(255) DEFAULT '',
  birthday DATE DEFAULT NULL COMMENT '生日',
  anniversary DATE DEFAULT NULL COMMENT '纪念日',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

-- 插入默认用户
INSERT INTO users (username) VALUES ('默认用户')
  ON DUPLICATE KEY UPDATE username=username;

-- ==================== 认证会话表 ====================
CREATE TABLE IF NOT EXISTS auth_sessions (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL COMMENT '关联用户ID',
  token VARCHAR(64) NOT NULL COMMENT '认证令牌',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  UNIQUE KEY uniq_token (token)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='认证会话表';

-- ==================== 2. 事件表（日程/待办） ====================
CREATE TABLE IF NOT EXISTS events (
  id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(100) NOT NULL COMMENT '事件标题',
  event_date DATE NOT NULL COMMENT '事件日期',
  start_time TIME COMMENT '开始时间 HH:MM:SS',
  end_time TIME COMMENT '结束时间 HH:MM:SS',
  category VARCHAR(20) DEFAULT '通用' COMMENT '分类: 通用/工作/学习/生活',
  note VARCHAR(500) COMMENT '备注',
  is_completed TINYINT(1) DEFAULT 0 COMMENT '是否完成: 0未完成 1已完成',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='日程事件表';

-- 索引：加速按日期查询
CREATE INDEX idx_events_date ON events(event_date);

-- ==================== 3. 打卡目标表 ====================
CREATE TABLE IF NOT EXISTS goals (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(50) NOT NULL COMMENT '目标名称(早起/早睡/喝水等)',
  icon VARCHAR(20) DEFAULT 'clock' COMMENT '图标标识',
  target_time TIME COMMENT '目标时间',
  category VARCHAR(20) DEFAULT '健康' COMMENT '分类: 健康/学习/运动/情感',
  color VARCHAR(10) DEFAULT '#7B68EE' COMMENT '目标颜色',
  start_date DATE DEFAULT NULL COMMENT '开始日期',
  end_date DATE DEFAULT NULL COMMENT '结束日期',
  note VARCHAR(500) DEFAULT NULL COMMENT '备注',
  is_active TINYINT(1) DEFAULT 1 COMMENT '是否启用: 0停用 1启用',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='打卡目标表';

-- 新用户不预置目标，由用户自行创建

-- ==================== 4. 打卡记录表 ====================
CREATE TABLE IF NOT EXISTS goal_checkins (
  id INT AUTO_INCREMENT PRIMARY KEY,
  goal_id INT NOT NULL COMMENT '关联目标ID',
  check_date DATE NOT NULL COMMENT '打卡日期',
  is_completed TINYINT(1) DEFAULT 1 COMMENT '是否完成: 1已完成',
  note VARCHAR(200) COMMENT '备注',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (goal_id) REFERENCES goals(id) ON DELETE CASCADE,
  UNIQUE KEY uniq_goal_date (goal_id, check_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='打卡记录表';

-- 索引：加速按月份查询
CREATE INDEX idx_goal_checkins_date ON goal_checkins(check_date);

-- ==================== 5. 生日表 ====================
CREATE TABLE IF NOT EXISTS birthdays (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(50) NOT NULL COMMENT '姓名',
  gender VARCHAR(4) DEFAULT '未知' COMMENT '性别: 男/女/未知',
  birthday DATE NOT NULL COMMENT '生日日期',
  reminder VARCHAR(50) DEFAULT NULL COMMENT '提醒设置',
  phone VARCHAR(20) DEFAULT NULL COMMENT '手机号',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生日表';

-- ==================== 6. 纪念日表 ====================
CREATE TABLE IF NOT EXISTS anniversaries (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL COMMENT '纪念日名称',
  anniversary_date DATE NOT NULL COMMENT '纪念日日期',
  reminder VARCHAR(50) DEFAULT NULL COMMENT '提醒设置',
  note VARCHAR(500) DEFAULT NULL COMMENT '备注',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='纪念日表';

-- ==================== 7. 通知表 ====================
CREATE TABLE IF NOT EXISTS notifications (
  id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(100) NOT NULL COMMENT '通知标题',
  content VARCHAR(500) NOT NULL COMMENT '通知内容',
  type VARCHAR(20) DEFAULT 'system' COMMENT '类型: system/schedule',
  is_read TINYINT(1) DEFAULT 0 COMMENT '是否已读',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='通知表';
