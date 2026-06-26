/**
 * DayArc 日弧签名组件
 * 职责：首页顶部半圆形时间线，映射 24 小时到 180° 圆弧
 * 功能：背景弧 + 活动弧段(起床→入睡) + 时间标记点 + 当前时间脉冲点
 * 空状态：呼吸动画 + ☾ 图标引导
 *
 * ArkTS 约束：build() 内不可有 const/let 声明或解构赋值，
 * 所有计算值通过 @State 预计算。
 */

import { Theme } from '../common/Theme';

@Component
export struct DayArc {
  @Prop wakeTime: string = '';      // 起床时间 HH:MM
  @Prop sleepTime: string = '';     // 入睡时间 HH:MM
  @Prop napStart: string = '';      // 午休开始 HH:MM
  @Prop napEnd: string = '';        // 午休结束 HH:MM

  @State pulseScale: number = 1;
  @State breathOpacity: number = 0.35;

  // ==== 预计算布局参数 ====
  @State containerWidth: number = 320;
  @State arcPadding: number = 24;
  @State arcHeight: number = 130;
  @State fullWidth: number = 272;
  @State cx: number = 160;
  @State cy: number = 130;
  @State r: number = 120;

  // ==== 预计算标记点坐标 ====
  @State wakeMarkerX: number = 0;
  @State wakeMarkerY: number = 0;
  @State sleepMarkerX: number = 0;
  @State sleepMarkerY: number = 0;
  @State napStartX: number = 0;
  @State napStartY: number = 0;
  @State napEndX: number = 0;
  @State napEndY: number = 0;
  @State currentDotX: number = 0;
  @State currentDotY: number = 0;
  @State currentHour: number = 0;

  // ==== 预计算弧线路径 ====
  @State activeArcPathCmd: string = '';

  /** 将 HH:MM 转为 0-24 的小时数 */
  private timeToHours(time: string): number {
    if (!time) return -1;
    const parts = time.substring(0, 5).split(':');
    return parseInt(parts[0]) + parseInt(parts[1]) / 60;
  }

  /** 小时数 → 圆弧角度（弧度）: 0点=π(左), 12点=0(右), 24点=2π→0 */
  private hourToAngle(hour: number): number {
    return Math.PI * (1 - hour / 24);
  }

  /** 角度 → X 坐标 */
  private angleToX(angle: number): number {
    return this.cx + this.r * Math.cos(angle);
  }

  /** 角度 → Y 坐标 */
  private angleToY(angle: number): number {
    return this.cy - this.r * Math.sin(angle);
  }

  /** 判断是否有作息计划 */
  private hasSchedule(): boolean {
    return this.wakeTime !== '' && this.sleepTime !== '';
  }

  /** 重新计算所有布局参数和标记点坐标 */
  private recomputeLayout(): void {
    this.arcPadding = 24;
    this.arcHeight = 130;
    this.fullWidth = this.containerWidth - this.arcPadding * 2;
    this.cx = this.fullWidth / 2 + this.arcPadding;
    this.cy = this.arcHeight;
    this.r = Math.min(this.fullWidth / 2, this.arcHeight - 10);

    // 起床标记点
    if (this.wakeTime !== '') {
      const a = this.hourToAngle(this.timeToHours(this.wakeTime));
      this.wakeMarkerX = this.angleToX(a);
      this.wakeMarkerY = this.angleToY(a);
    }

    // 入睡标记点
    if (this.sleepTime !== '') {
      const a = this.hourToAngle(this.timeToHours(this.sleepTime));
      this.sleepMarkerX = this.angleToX(a);
      this.sleepMarkerY = this.angleToY(a);
    }

    // 午休标记
    if (this.napStart !== '') {
      const a = this.hourToAngle(this.timeToHours(this.napStart));
      this.napStartX = this.angleToX(a);
      this.napStartY = this.angleToY(a);
    }
    if (this.napEnd !== '') {
      const a = this.hourToAngle(this.timeToHours(this.napEnd));
      this.napEndX = this.angleToX(a);
      this.napEndY = this.angleToY(a);
    }

    // 活跃弧段路径
    if (this.hasSchedule()) {
      const sa = this.hourToAngle(this.timeToHours(this.wakeTime));
      const ea = this.hourToAngle(this.timeToHours(this.sleepTime));
      const x1 = this.angleToX(sa);
      const y1 = this.angleToY(sa);
      const x2 = this.angleToX(ea);
      const y2 = this.angleToY(ea);
      this.activeArcPathCmd = `M ${x1} ${y1} A ${this.r} ${this.r} 0 0 0 ${x2} ${y2}`;
    } else {
      this.activeArcPathCmd = '';
    }

    // 当前时间点
    const now = new Date();
    this.currentHour = now.getHours() + now.getMinutes() / 60;
    const ca = this.hourToAngle(this.currentHour);
    this.currentDotX = this.angleToX(ca);
    this.currentDotY = this.angleToY(ca);
  }

  aboutToAppear(): void {
    this.recomputeLayout();

    // 每分钟更新当前时间点位置
    setInterval(() => {
      this.recomputeLayout();
    }, 60000);

    // 脉冲动画
    setInterval(() => {
      this.pulseScale = this.pulseScale === 1 ? 2.0 : 1;
    }, 1500);

    // 呼吸动画
    setInterval(() => {
      this.breathOpacity = this.breathOpacity === 0.35 ? 0.7 : 0.35;
    }, 2200);
  }

  build() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        // === 背景弧（完整 180° 半圆） ===
        Shape() {
          Path()
            .commands(`M ${this.arcPadding} ${this.cy} A ${this.r} ${this.r} 0 0 0 ${this.arcPadding + this.fullWidth} ${this.cy}`)
            .stroke(Theme.CARD_BORDER)
            .strokeWidth(2)
            .fillOpacity(0)
        }
        .width(this.containerWidth)
        .height(this.arcHeight + 16)
        .opacity(this.hasSchedule() ? 1 : this.breathOpacity)

        // === 活动弧段（起床→入睡） ===
        if (this.hasSchedule() && this.activeArcPathCmd !== '') {
          Shape() {
            Path()
              .commands(this.activeArcPathCmd)
              .stroke(Theme.DAWN_GOLD)
              .strokeWidth(3)
              .fillOpacity(0)
          }
          .width(this.containerWidth)
          .height(this.arcHeight + 16)
        }

        // === 起床标记点 ===
        if (this.wakeTime !== '') {
          Column() {
            Circle({ width: 8, height: 8 })
              .fill(Theme.MORNING_SKY)
            Text(this.wakeTime.substring(0, 5))
              .fontSize(11)
              .fontColor(Theme.MORNING_SKY)
              .margin({ top: 4 })
          }
          .alignItems(HorizontalAlign.Center)
          .position({ x: this.wakeMarkerX - 16, y: this.wakeMarkerY - 24 })
        }

        // === 入睡标记点 ===
        if (this.sleepTime !== '') {
          Column() {
            Circle({ width: 8, height: 8 })
              .fill(Theme.DUSK_ROSE)
            Text(this.sleepTime.substring(0, 5))
              .fontSize(11)
              .fontColor(Theme.DUSK_ROSE)
              .margin({ top: 4 })
          }
          .alignItems(HorizontalAlign.Center)
          .position({ x: this.sleepMarkerX - 16, y: this.sleepMarkerY - 24 })
        }

        // === 午休标记 ===
        if (this.napStart !== '' && this.napEnd !== '') {
          Circle({ width: 5, height: 5 })
            .fill(Theme.DAWN_GOLD)
            .opacity(0.7)
            .position({ x: this.napStartX - 2, y: this.napStartY - 2 })
          Circle({ width: 5, height: 5 })
            .fill(Theme.DAWN_GOLD)
            .opacity(0.7)
            .position({ x: this.napEndX - 2, y: this.napEndY - 2 })
        }

        // === 当前时间脉冲光点 ===
        Circle({ width: 6, height: 6 })
          .fill(Theme.MOON_WHITE)
          .position({ x: this.currentDotX - 3, y: this.currentDotY - 3 })
          .scale({ x: this.pulseScale, y: this.pulseScale })
          .animation({ duration: 1500, curve: Curve.EaseInOut })

        // === 空状态：中心图标 + 引导文字 ===
        if (!this.hasSchedule()) {
          Column() {
            Text('☽')
              .fontSize(32)
              .fontColor(Theme.DAWN_GOLD)
              .opacity(this.breathOpacity)
              .animation({ duration: 2200, curve: Curve.EaseInOut })
            Text('创建作息计划')
              .fontSize(13)
              .fontColor(Theme.TEXT_MUTED)
              .margin({ top: 6 })
          }
          .alignItems(HorizontalAlign.Center)
          .position({ x: this.cx - 40, y: this.cy - 40 })
        }

        // === 时间标签（00:00 和 24:00） ===
        Text('00:00')
          .fontSize(10)
          .fontColor(Theme.TEXT_MUTED)
          .position({ x: this.arcPadding - 14, y: this.cy + 4 })

        Text('24:00')
          .fontSize(10)
          .fontColor(Theme.TEXT_MUTED)
          .position({ x: this.arcPadding + this.fullWidth - 14, y: this.cy + 4 })
      }
      .width(this.containerWidth)
      .height(this.arcHeight + 50)
      .onAreaChange((oldValue: Area, newValue: Area) => {
        this.containerWidth = newValue.width as number;
        this.recomputeLayout();
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }
}
