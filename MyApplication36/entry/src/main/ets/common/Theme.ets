/**
 * 暮光韵律 Twilight Rhythm 配色常量
 * 设计令牌：深色天幕底 + 晨光金主强调 + 晨光蓝/暮光玫瑰辅助
 * 所有页面通过 import { Theme } from '../common/Theme' 引用
 */

export class Theme {
  // 主背景与表面
  static readonly TWILIGHT_DEEP: string = '#16142B';   // 深夜天幕 — 主背景
  static readonly TWILIGHT_CARD: string = '#1E1B36';   // 卡片表面 — 比背景稍亮
  static readonly SURFACE_LIGHT: string = '#252040';   // 输入框/选中态背景
  static readonly CARD_BORDER: string = '#2A2742';     // 卡片/分割线边框

  // 强调色
  static readonly DAWN_GOLD: string = '#D4A24C';       // 晨光金 — CTA按钮、选中态、高亮
  static readonly MORNING_SKY: string = '#72B5D8';     // 晨光蓝 — 早起相关元素
  static readonly DUSK_ROSE: string = '#C87B8C';       // 暮光玫瑰 — 入睡相关元素

  // 文字
  static readonly MOON_WHITE: string = '#E9E4F0';      // 月光白 — 主文字色
  static readonly TEXT_MUTED: string = '#8A8699';      // 弱化文字

  // 功能色
  static readonly SUCCESS: string = '#4CAF50';
  static readonly SUCCESS_LIGHT: string = '#1B3A1B';
  static readonly DANGER: string = '#FF6B6B';
  static readonly DANGER_LIGHT: string = '#3A1B1B';
  static readonly WARNING: string = '#FFA726';

  // 兼容旧代码的别名
  static readonly PRIMARY: string = '#D4A24C';
  static readonly PRIMARY_DARK: string = '#B8892E';
  static readonly PRIMARY_LIGHT: string = '#252040';
  static readonly PRIMARY_BG: string = '#16142B';
  static readonly CARD: string = '#1E1B36';
  static readonly TEXT_PRIMARY: string = '#E9E4F0';
  static readonly TEXT_SECONDARY: string = '#8A8699';
  static readonly TEXT_LIGHT: string = '#5A5670';
  static readonly DIVIDER: string = '#2A2742';
  static readonly SHADOW: string = '#0D000000';
  static readonly SHADOW_LIGHT: string = '#08000000';
}
