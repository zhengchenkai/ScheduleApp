/**
 * 作息时间表数据模型
 * 字段名与后端 schedules 表对应
 */
export interface Schedule {
  id: number;
  title: string;
  wake_time: string;  // "HH:mm:ss" 格式
  sleep_time: string;
  nap_start: string;
  nap_end: string;
  type: number;       // 1=早起 2=午休 3=晚睡
  is_active: number;
  created_at: string;
  updated_at: string;
}
