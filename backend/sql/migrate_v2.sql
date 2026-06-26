-- 作息APP v2 升级脚本
-- 新增睡眠记录表、作息建议表
-- 使用方法: mysql -u root -p < migrate_v2.sql

USE rest_schedule;

-- ==================== 8. 睡眠记录表 ====================
CREATE TABLE IF NOT EXISTS sleep_records (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL COMMENT '用户ID',
  record_date DATE NOT NULL COMMENT '记录日期',
  sleep_time TIME NOT NULL COMMENT '实际入睡时间',
  wake_time TIME NOT NULL COMMENT '实际起床时间',
  duration_min INT NOT NULL COMMENT '睡眠时长(分钟)',
  quality TINYINT UNSIGNED DEFAULT 0 COMMENT '自评质量1-5',
  note VARCHAR(200) DEFAULT NULL COMMENT '备注',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  UNIQUE KEY uniq_user_date (user_id, record_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='睡眠记录表';

-- ==================== 9. 作息优化建议表 ====================
CREATE TABLE IF NOT EXISTS suggestions (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL COMMENT '用户ID',
  category VARCHAR(20) NOT NULL COMMENT '建议分类: sleep/wake/nap/study/rhythm',
  suggestion VARCHAR(500) NOT NULL COMMENT '建议内容',
  is_read TINYINT(1) DEFAULT 0 COMMENT '是否已读',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作息优化建议表';
