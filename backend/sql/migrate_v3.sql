-- 作息APP v3 升级脚本
-- 新增作息计划表（支持多个计划，手动切换激活）
-- 使用方法: mysql -u root -p < migrate_v3.sql

USE rest_schedule;

-- ==================== 10. 作息计划表 ====================
CREATE TABLE IF NOT EXISTS sleep_schedules (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL COMMENT '用户ID',
  name VARCHAR(50) NOT NULL COMMENT '计划名称(工作日/周末等)',
  wake_time TIME NOT NULL COMMENT '目标起床时间',
  sleep_time TIME NOT NULL COMMENT '目标入睡时间',
  is_active TINYINT(1) DEFAULT 0 COMMENT '是否激活: 0未激活 1激活',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作息计划表';
