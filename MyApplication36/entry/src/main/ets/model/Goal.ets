/**
 * 打卡目标数据模型
 * 字段名与后端 goals 表对应
 */
export interface Goal {
  id: number;
  name: string;            // 目标名称(早起/早睡/喝水等)
  icon: string;            // 图标标识
  target_time: string;     // "HH:mm:ss" 格式
  category: string;        // 分类: 健康/学习/运动/情感
  color: string;           // 目标颜色
  start_date: string;      // 开始日期 YYYY-MM-DD
  end_date: string;        // 结束日期 YYYY-MM-DD
  note: string;            // 备注
  is_active: number;       // 0停用 1启用
  created_at: string;
}
