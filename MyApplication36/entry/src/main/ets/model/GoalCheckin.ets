/**
 * 打卡记录数据模型
 * 字段名与后端 goal_checkins 表对应
 */
export interface GoalCheckin {
  id: number;
  goal_id: number;
  check_date: string;       // "YYYY-MM-DD" 格式
  is_completed: number;     // 1已完成
  note: string;
  created_at: string;
  // JOIN 查询返回的关联字段
  goal_name?: string;
  goal_icon?: string;
  goal_color?: string;
  target_time?: string;
}
