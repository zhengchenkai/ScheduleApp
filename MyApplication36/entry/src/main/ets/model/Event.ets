/**
 * 日程事件数据模型
 * 字段名与后端 events 表对应
 */
export interface Event {
  id: number;
  title: string;
  event_date: string;      // "YYYY-MM-DD" 格式
  start_time: string;       // "HH:mm:ss" 格式，可为空
  end_time: string;         // "HH:mm:ss" 格式，可为空
  category: string;         // 分类: 通用/工作/学习/生活
  note: string;
  is_completed: number;     // 0未完成 1已完成
  created_at: string;
  updated_at: string;
}
