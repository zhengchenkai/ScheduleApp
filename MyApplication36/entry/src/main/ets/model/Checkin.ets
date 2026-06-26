/**
 * 打卡记录数据模型
 * 字段名与后端 checkins 表对应
 */
export interface Checkin {
  id: number;
  schedule_id: number;
  schedule_title: string;  // 关联的作息标题（后端 JOIN 查询返回）
  check_date: string;      // "YYYY-MM-DDTHH:mm:ss.000Z" 格式
  actual_wake: string;
  actual_sleep: string;
  sleep_quality: number;   // 1-5
  mood: string;
  note: string;
  created_at: string;
}
