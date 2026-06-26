/**
 * 作息管理页 — 睡眠可视化 + 周/月视图 + 质量评价 + 作息计划 + 规律分析 + 优化建议
 * API: /api/sleep, /api/sleep/weekly, /api/sleep/schedules, /api/stats/rhythm, /api/suggestions
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { router } from '@kit.ArkUI';

// ===================== 数据接口 =====================

interface SleepRecord {
  id: number;
  record_date: string;
  sleep_time: string;
  wake_time: string;
  duration_min: number;
  hours: number;
  minutes: number;
  quality: number;
  quality_comment: string;
  note: string;
}

interface WeeklyDay {
  date: string;
  label: string;
  dayNum: number;
  duration_min: number;
  hours: number;
  quality: number;
  sleep_time: string;
  wake_time: string;
  has_record: boolean;
}

interface SleepSchedule {
  id: number;
  name: string;
  wake_time: string;
  sleep_time: string;
  is_active: number;
  created_at: string;
}

interface RhythmData {
  record_count: number;
  avg_sleep_time: string;
  avg_wake_time: string;
  avg_duration_hours: number;
  avg_duration_minutes: number;
  rhythm_score: string;
  weekly_trend: RhythmWeek[];
  message?: string;
}

interface RhythmWeek {
  week: string;
  avg_duration: number;
}

interface SuggestionItem {
  category: string;
  suggestion: string;
  severity: string;
}

interface MonthSummary {
  record_count: number;
  avg_hours: number;
  avg_minutes: number;
  avg_quality: number;
}

interface WeeklyData {
  days: WeeklyDay[];
  record_count: number;
  avg_hours: number;
}

// ===================== 常量 =====================

const QUALITY_STARS: string[] = ['', '很差', '较差', '一般', '良好', '优秀'];
const QUALITY_COLORS: string[] = ['', '#E74C3C', '#E67E22', '#F1C40F', '#2ECC71', '#27AE60'];

// ===================== 页面组件 =====================

@Entry
@Component
struct SleepPage {
  // 视图控制
  @State viewMode: string = 'month';
  @State currentMonth: string = '';
  @State isLoading: boolean = true;

  // 睡眠数据
  @State records: Array<SleepRecord> = [];
  @State summary: MonthSummary = { record_count: 0, avg_hours: 0, avg_minutes: 0, avg_quality: 0 };
  @State weeklyData: WeeklyData = { days: [], record_count: 0, avg_hours: 0 };
  @State latestRecord: SleepRecord | null = null;

  // 分析数据
  @State rhythmData: RhythmData | null = null;
  @State suggestions: Array<SuggestionItem> = [];

  // 作息计划
  @State schedules: Array<SleepSchedule> = [];
  @State activeSchedule: SleepSchedule | null = null;
  @State showSchedulePanel: boolean = false;
  @State scheduleFormName: string = '';
  @State scheduleFormWake: string = '07:00';
  @State scheduleFormSleep: string = '23:00';
  @State editingScheduleId: number = 0;

  // 录入弹窗
  @State showRecordDialog: boolean = false;
  @State recordDate: string = '';
  @State recordSleepTime: string = '23:00';
  @State recordWakeTime: string = '07:00';
  @State recordQuality: number = 4;
  @State recordNote: string = '';

  // Canvas设置
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings);

  aboutToAppear(): void {
    const now: Date = new Date();
    this.currentMonth = now.getFullYear() + '-' +
      String(now.getMonth() + 1).padStart(2, '0');
    this.recordDate = now.getFullYear() + '-' +
      String(now.getMonth() + 1).padStart(2, '0') + '-' +
      String(now.getDate()).padStart(2, '0');
  }

  onPageShow(): void {
    this.loadAllData();
  }

  /** 加载全部数据 */
  async loadAllData(): Promise<void> {
    this.isLoading = true;
    try {
      await Promise.all([
        this.loadMonthlyRecords(),
        this.loadWeeklyData(),
        this.loadSchedules(),
        this.loadLatestRecord(),
        this.loadRhythmData(),
        this.loadSuggestions()
      ]);
    } catch (err) {
      console.error('[SleepPage] 数据加载失败');
    } finally {
      this.isLoading = false;
    }
  }

  /** 加载月度记录 */
  async loadMonthlyRecords(): Promise<void> {
    try {
      const res: Record<string, Object> = await HttpUtils.get('/sleep?month=' + this.currentMonth);
      if (res['code'] === 200) {
        const data: Record<string, Object> = res['data'] as Record<string, Object>;
        this.records = (data['records'] as Array<SleepRecord>) || [];
        const s: Record<string, Object> = data['summary'] as Record<string, Object>;
        if (s) {
          this.summary = {
            record_count: s['record_count'] as number,
            avg_hours: s['avg_hours'] as number,
            avg_minutes: s['avg_minutes'] as number,
            avg_quality: s['avg_quality'] as number
          };
        }
      }
    } catch (err) {
      console.error('[SleepPage] 月度记录加载失败');
    }
  }

  /** 加载周数据 */
  async loadWeeklyData(): Promise<void> {
    try {
      const res: Record<string, Object> = await HttpUtils.get('/sleep/weekly');
      if (res['code'] === 200) {
        const data: Record<string, Object> = res['data'] as Record<string, Object>;
        this.weeklyData = {
          days: (data['days'] as Array<WeeklyDay>) || [],
          record_count: data['record_count'] as number,
          avg_hours: data['avg_hours'] as number
        };
      }
    } catch (err) {
      console.error('[SleepPage] 周数据加载失败');
    }
  }

  /** 加载作息计划 */
  async loadSchedules(): Promise<void> {
    try {
      const res: Record<string, Object> = await HttpUtils.get('/sleep/schedules');
      if (res['code'] === 200) {
        this.schedules = (res['data'] as Array<SleepSchedule>) || [];
        const active: SleepSchedule | undefined = this.schedules.find((s: SleepSchedule) => s.is_active === 1);
        if (active) {
          this.activeSchedule = active;
        } else {
          this.activeSchedule = null;
        }
      }
    } catch (err) {
      console.error('[SleepPage] 作息计划加载失败');
    }
  }

  /** 加载最近记录 */
  async loadLatestRecord(): Promise<void> {
    try {
      const res: Record<string, Object> = await HttpUtils.get('/sleep/latest');
      if (res['code'] === 200) {
        const data: Record<string, Object> | null = res['data'] as Record<string, Object> | null;
        if (data) {
          this.latestRecord = data as SleepRecord;
        }
      }
    } catch (err) {
      console.error('[SleepPage] 最近记录加载失败');
    }
  }

  /** 加载作息规律分析 */
  async loadRhythmData(): Promise<void> {
    try {
      const res: Record<string, Object> = await HttpUtils.get('/stats/rhythm?month=' + this.currentMonth);
      if (res['code'] === 200) {
        const data: Record<string, Object> = res['data'] as Record<string, Object>;
        if (data['record_count'] as number > 0) {
          this.rhythmData = {
            record_count: data['record_count'] as number,
            avg_sleep_time: data['avg_sleep_time'] as string,
            avg_wake_time: data['avg_wake_time'] as string,
            avg_duration_hours: data['avg_duration_hours'] as number,
            avg_duration_minutes: data['avg_duration_minutes'] as number,
            rhythm_score: data['rhythm_score'] as string,
            weekly_trend: (data['weekly_trend'] as Array<RhythmWeek>) || [],
            message: data['message'] as string
          };
        } else {
          this.rhythmData = null;
        }
      }
    } catch (err) {
      console.error('[SleepPage] 规律分析加载失败');
    }
  }

  /** 加载优化建议 */
  async loadSuggestions(): Promise<void> {
    try {
      const res: Record<string, Object> = await HttpUtils.get('/suggestions');
      if (res['code'] === 200) {
        const data: Record<string, Object> = res['data'] as Record<string, Object>;
        this.suggestions = (data['suggestions'] as Array<SuggestionItem>) || [];
      }
    } catch (err) {
      console.error('[SleepPage] 建议加载失败');
    }
  }

  /** 提交睡眠记录 */
  async submitRecord(): Promise<void> {
    if (!this.recordDate || !this.recordSleepTime || !this.recordWakeTime) {
      AlertDialog.show({ message: '请填写日期、入睡时间和起床时间' });
      return;
    }
    try {
      const body: Record<string, Object> = {
        'date': this.recordDate,
        'sleep_time': this.recordSleepTime,
        'wake_time': this.recordWakeTime,
        'quality': this.recordQuality,
        'note': this.recordNote
      };
      const res: Record<string, Object> = await HttpUtils.post('/sleep', body);
      if (res['code'] === 201 || res['code'] === 200) {
        this.showRecordDialog = false;
        this.recordNote = '';
        this.loadAllData();
      }
    } catch (err) {
      AlertDialog.show({ message: '提交失败，请重试' });
    }
  }

  /** 创建/更新作息计划 */
  async saveSchedule(): Promise<void> {
    if (!this.scheduleFormName) {
      AlertDialog.show({ message: '请输入计划名称' });
      return;
    }
    try {
      const body: Record<string, Object> = {
        'name': this.scheduleFormName,
        'wake_time': this.scheduleFormWake,
        'sleep_time': this.scheduleFormSleep
      };
      if (this.editingScheduleId > 0) {
        const res: Record<string, Object> = await HttpUtils.put(
          '/sleep/schedules/' + String(this.editingScheduleId), body);
        if (res['code'] === 200) {
          this.showSchedulePanel = false;
          this.loadSchedules();
        }
      } else {
        const res: Record<string, Object> = await HttpUtils.post('/sleep/schedules', body);
        if (res['code'] === 201) {
          this.showSchedulePanel = false;
          this.loadSchedules();
        }
      }
    } catch (err) {
      AlertDialog.show({ message: '保存失败' });
    }
  }

  /** 激活作息计划 */
  async activateSchedule(id: number): Promise<void> {
    try {
      const res: Record<string, Object> = await HttpUtils.put(
        '/sleep/schedules/' + String(id) + '/activate', {});
      if (res['code'] === 200) {
        this.loadSchedules();
      }
    } catch (err) {
      console.error('[SleepPage] 激活计划失败');
    }
  }

  /** 删除作息计划 */
  async deleteSchedule(id: number): Promise<void> {
    try {
      const res: Record<string, Object> = await HttpUtils.del('/sleep/schedules/' + String(id));
      if (res['code'] === 200) {
        this.loadSchedules();
      }
    } catch (err) {
      console.error('[SleepPage] 删除计划失败');
    }
  }

  /** 格式化时长 */
  formatDuration(h: number, m: number): string {
    return h + 'h ' + m + 'min';
  }

  /** 绘制周柱状图 */
  drawWeeklyChart(): void {
    const ctx: CanvasRenderingContext2D = this.canvasCtx;
    const w: number = 320;
    const h: number = 160;
    ctx.clearRect(0, 0, w, h);

    const days: WeeklyDay[] = this.weeklyData.days;
    if (days.length === 0) return;

    const maxMin: number = 600; // 10小时为满格
    const barWidth: number = 24;
    const gap: number = (w - days.length * barWidth) / (days.length + 1);
    const chartH: number = h - 40; // 留出底部标签空间
    const baseY: number = h - 20;

    for (let i: number = 0; i < days.length; i++) {
      const day: WeeklyDay = days[i];
      const x: number = gap + i * (barWidth + gap);
      const barH: number = day.has_record ? Math.max(4, (day.duration_min / maxMin) * chartH) : 0;

      if (day.has_record) {
        // 绘制柱子（渐变效果用纯色模拟）
        ctx.fillStyle = day.quality >= 4 ? '#2ECC71' : (day.quality >= 3 ? '#F1C40F' : '#E67E22');
        const barY: number = baseY - barH;
        ctx.fillRect(x, barY, barWidth, barH);

        // 柱顶时长文字
        ctx.fillStyle = '#E9E4F0';
        ctx.font = '9px sans-serif';
        ctx.textAlign = 'center';
        const hoursStr: string = day.hours.toFixed(1) + 'h';
        ctx.fillText(hoursStr, x + barWidth / 2, barY - 4);
      } else {
        // 无记录 - 绘制虚线占位
        ctx.strokeStyle = '#3D3A5C';
        ctx.lineWidth = 1;
        ctx.setLineDash([3, 3]);
        ctx.beginPath();
        ctx.moveTo(x + barWidth / 2, baseY);
        ctx.lineTo(x + barWidth / 2, baseY - 20);
        ctx.stroke();
        ctx.setLineDash([]);
      }

      // 底部日期标签
      ctx.fillStyle = '#8E8BA0';
      ctx.font = '10px sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText(day.label, x + barWidth / 2, baseY + 14);
    }

    // 基线
    ctx.strokeStyle = '#3D3A5C';
    ctx.lineWidth = 0.5;
    ctx.beginPath();
    ctx.moveTo(0, baseY);
    ctx.lineTo(w, baseY);
    ctx.stroke();
  }

  /** 切换月份 */
  changeMonth(delta: number): void {
    const parts: string[] = this.currentMonth.split('-');
    let y: number = parseInt(parts[0]);
    let m: number = parseInt(parts[1]) + delta;
    if (m === 0) { y--; m = 12; }
    if (m > 12) { y++; m = 1; }
    this.currentMonth = y + '-' + String(m).padStart(2, '0');
    this.loadMonthlyRecords();
    this.loadRhythmData();
    this.loadSuggestions();
  }

  /** 打开录入弹窗 */
  openRecordDialog(): void {
    const now: Date = new Date();
    this.recordDate = now.getFullYear() + '-' +
      String(now.getMonth() + 1).padStart(2, '0') + '-' +
      String(now.getDate()).padStart(2, '0');
    this.recordSleepTime = '23:00';
    this.recordWakeTime = '07:00';
    this.recordQuality = 4;
    this.recordNote = '';
    this.showRecordDialog = true;
  }

  /** 打开计划编辑弹窗 */
  openScheduleEditor(schedule: SleepSchedule | null): void {
    if (schedule) {
      this.editingScheduleId = schedule.id;
      this.scheduleFormName = schedule.name;
      this.scheduleFormWake = schedule.wake_time;
      this.scheduleFormSleep = schedule.sleep_time;
    } else {
      this.editingScheduleId = 0;
      this.scheduleFormName = '';
      this.scheduleFormWake = '07:00';
      this.scheduleFormSleep = '23:00';
    }
    this.showSchedulePanel = true;
  }

  /** 获取建议颜色 */
  getSuggestionColor(severity: string): string {
    if (severity === 'warning') return Theme.DAWN_GOLD;
    if (severity === 'good') return '#2ECC71';
    return Theme.MORNING_SKY;
  }

  /** 获取规律评分颜色 */
  getScoreColor(score: string): string {
    if (score === '优秀') return '#27AE60';
    if (score === '良好') return '#2ECC71';
    if (score === '一般') return '#F1C40F';
    return '#E67E22';
  }

  goTo(url: string): void {
    router.replaceUrl({ url: url });
  }

  // ===================== BUILD =====================
  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        // ====== 顶部栏 ======
        Column() {
          Row().width('100%').height(28)
          Row() {
            Text('作息管理').fontSize(18).fontWeight(FontWeight.Bold)
              .fontColor(Theme.MOON_WHITE)
            Blank().layoutWeight(1)
            // 作息计划按钮
            Text('⏰ 作息计划').fontSize(12).fontColor(Theme.DAWN_GOLD)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(14)
              .border({ width: 1, color: Theme.DAWN_GOLD })
              .onClick(() => { this.showSchedulePanel = true; })
          }
          .width('100%').padding({ left: 16, right: 16 })

          // 月份导航（仅月视图显示）
          if (this.viewMode === 'month') {
            Row() {
              Text('‹').fontSize(22).fontColor(Theme.TEXT_MUTED).padding(8)
                .onClick(() => { this.changeMonth(-1); })
              Blank().layoutWeight(1)
              Text(this.currentMonth).fontSize(14).fontColor(Theme.MOON_WHITE)
              Blank().layoutWeight(1)
              Text('›').fontSize(22).fontColor(Theme.TEXT_MUTED).padding(8)
                .onClick(() => { this.changeMonth(1); })
            }
            .width('100%').padding({ left: 8, right: 8, top: 4 })
          }
        }
        .width('100%').backgroundColor(Theme.TWILIGHT_CARD)
        .padding({ bottom: 8 })

        Divider().color(Theme.CARD_BORDER).strokeWidth(0.5)

        // ====== 内容区 ======
        if (this.isLoading) {
          Column() {
            LoadingProgress().width(40).height(40).color(Theme.DAWN_GOLD)
          }
          .layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
        } else {
          Scroll() {
            Column() {
              // ====== 睡眠可视化卡片 ======
              this.buildSleepArcCard()

              // ====== 周/月切换Tab ======
              Row() {
                Text('本周').fontSize(13)
                  .fontColor(this.viewMode === 'week' ? Theme.TWILIGHT_DEEP : Theme.TEXT_MUTED)
                  .backgroundColor(this.viewMode === 'week' ? Theme.DAWN_GOLD : Theme.SURFACE_LIGHT)
                  .padding({ left: 20, right: 20, top: 8, bottom: 8 })
                  .borderRadius(16)
                  .onClick(() => { this.viewMode = 'week'; })
                Text('本月').fontSize(13)
                  .fontColor(this.viewMode === 'month' ? Theme.TWILIGHT_DEEP : Theme.TEXT_MUTED)
                  .backgroundColor(this.viewMode === 'month' ? Theme.DAWN_GOLD : Theme.SURFACE_LIGHT)
                  .padding({ left: 20, right: 20, top: 8, bottom: 8 })
                  .borderRadius(16).margin({ left: 12 })
                  .onClick(() => { this.viewMode = 'month'; })
              }
              .width('100%').justifyContent(FlexAlign.Center)
              .padding({ top: 16, bottom: 12 })

              // ====== 周视图 ======
              if (this.viewMode === 'week') {
                this.buildWeeklyView()
              }

              // ====== 月视图 ======
              if (this.viewMode === 'month') {
                this.buildMonthlyView()
              }

              // ====== 睡眠记录列表 ======
              this.buildRecordList()

              // ====== 月视图：规律分析 + 建议 ======
              if (this.viewMode === 'month') {
                this.buildRhythmSection()
                this.buildSuggestionSection()
              }
            }
            .width('100%').padding({ bottom: 144 })
          }
          .layoutWeight(1).width('100%').scrollBar(BarState.Off)
          .backgroundColor(Theme.TWILIGHT_DEEP)
        }

        // ====== 底部导航 ======
        Row() {
          Column() {
            Column().width('100%').height(6)
            Text('首页').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 })
          .onClick(() => this.goTo('pages/SchedulePage'))

          Column() {
            Column().width('100%').height(6)
            Text('分析').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 })
          .onClick(() => this.goTo('pages/StatsPage'))

          Column() {
            Column().width('100%').height(6)
            Text('打卡').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 })
          .onClick(() => this.goTo('pages/CheckinPage'))

          Column() {
            Column().width('100%').height(6).alignItems(HorizontalAlign.Center)
            Circle({ width: 4, height: 4 }).fill(Theme.DAWN_GOLD)
            Text('睡眠').fontSize(11).fontWeight(FontWeight.Medium)
              .fontColor(Theme.DAWN_GOLD).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 }).onClick(() => {})

          Column() {
            Column().width('100%').height(6)
            Text('我的').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 })
          .onClick(() => this.goTo('pages/ProfilePage'))
        }
        .width('100%').backgroundColor(Theme.TWILIGHT_CARD)
        .border({ width: { top: 0.5 }, color: Theme.CARD_BORDER })
      }
      .width('100%').height('100%')
      .backgroundColor(Theme.TWILIGHT_DEEP)

      // ====== FAB ======
      Column() {
        Text('+').fontSize(28).fontWeight(FontWeight.Bold).fontColor(Theme.TWILIGHT_DEEP)
      }
      .width(56).height(56).borderRadius(28)
      .backgroundColor(Theme.DAWN_GOLD)
      .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .margin({ right: 20, bottom: 80 })
      .shadow({ radius: 8, color: '#4DD4A24C', offsetX: 0, offsetY: 4 })
      .onClick(() => this.openRecordDialog())

      // ====== 录入弹窗 ======
      if (this.showRecordDialog) {
        this.buildRecordDialogOverlay()
      }

      // ====== 作息计划弹窗 ======
      if (this.showSchedulePanel) {
        this.buildSchedulePanelOverlay()
      }
    }
    .width('100%').height('100%')
  }

  // ===================== 子组件构建 =====================

  /** 睡眠可视化卡片 */
  @Builder buildSleepArcCard() {
    Column() {
      if (this.latestRecord) {
        Row() {
          // 入睡时间
          Column() {
            Text('🌙').fontSize(20)
            Text(this.latestRecord.sleep_time.substring(0, 5))
              .fontSize(16).fontWeight(FontWeight.Medium)
              .fontColor(Theme.DUSK_ROSE).margin({ top: 4 })
            Text('入睡').fontSize(10).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Center).layoutWeight(1)

          // 中间：睡眠时长
          Column() {
            Text(this.formatDuration(this.latestRecord.hours, this.latestRecord.minutes))
              .fontSize(28).fontWeight(FontWeight.Bold)
              .fontColor(Theme.MOON_WHITE)
            Text('睡眠时长').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 4 })
            // 质量星级
            if (this.latestRecord.quality > 0) {
              Row() {
                ForEach([1, 2, 3, 4, 5], (star: number) => {
                  Text(star <= this.latestRecord!.quality ? '★' : '☆')
                    .fontSize(14)
                    .fontColor(star <= this.latestRecord!.quality
                      ? QUALITY_COLORS[this.latestRecord!.quality]
                      : Theme.TEXT_LIGHT)
                })
              }
              .margin({ top: 6 })
            }
          }
          .alignItems(HorizontalAlign.Center).layoutWeight(2)

          // 起床时间
          Column() {
            Text('☀').fontSize(20)
            Text(this.latestRecord.wake_time.substring(0, 5))
              .fontSize(16).fontWeight(FontWeight.Medium)
              .fontColor(Theme.MORNING_SKY).margin({ top: 4 })
            Text('起床').fontSize(10).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Center).layoutWeight(1)
        }
        .width('100%').padding({ left: 16, right: 16, top: 16 })

        // 评语
        if (this.latestRecord.quality_comment.length > 0) {
          Text(this.latestRecord.quality_comment)
            .fontSize(12).fontColor(Theme.TEXT_MUTED)
            .margin({ top: 10 })
        }

        // 活跃计划信息
        if (this.activeSchedule) {
          Row() {
            Text('📋 ' + this.activeSchedule.name).fontSize(11)
              .fontColor(Theme.DAWN_GOLD)
            Text('  目标 ' + this.activeSchedule.sleep_time + '→' + this.activeSchedule.wake_time)
              .fontSize(11).fontColor(Theme.TEXT_MUTED)
          }
          .margin({ top: 10 })
        }
      } else {
        Column() {
          Text('🌙').fontSize(48).opacity(0.3)
          Text('暂无睡眠记录').fontSize(14).fontColor(Theme.TEXT_MUTED).margin({ top: 12 })
          Text('点击右下角 + 开始记录').fontSize(12)
            .fontColor(Theme.TEXT_LIGHT).margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Center).width('100%')
        .padding({ top: 24, bottom: 24 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 16, top: 8 })
    .margin({ left: 16, right: 16, top: 12 })
    .borderRadius(16)
    .backgroundColor(Theme.TWILIGHT_CARD)
    .border({ width: 1, color: Theme.CARD_BORDER })
  }

  /** 周视图：柱状图 */
  @Builder buildWeeklyView() {
    Column() {
      // 周统计摘要
      Row() {
        Column() {
          Text(String(this.weeklyData.record_count)).fontSize(20)
            .fontWeight(FontWeight.Bold).fontColor(Theme.DAWN_GOLD)
          Text('记录天数').fontSize(10).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center)

        Column() {
          Text(this.weeklyData.avg_hours.toFixed(1) + 'h').fontSize(20)
            .fontWeight(FontWeight.Bold).fontColor(Theme.MOON_WHITE)
          Text('平均时长').fontSize(10).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center)
      }
      .width('100%').padding({ top: 16, bottom: 8 })

      // Canvas 柱状图
      Canvas(this.canvasSettings)
        .width('100%').height(160)
        .padding({ left: 12, right: 12 })
        .onReady(() => {
          this.drawWeeklyChart();
        })

      // 每天的详细卡片
      ForEach(this.weeklyData.days, (day: WeeklyDay) => {
        Row() {
          Column() {
            Text(day.label + ' ' + String(day.dayNum)).fontSize(12)
              .fontWeight(FontWeight.Medium).fontColor(Theme.MOON_WHITE)
            Text(day.date.substring(5)).fontSize(10).fontColor(Theme.TEXT_MUTED)
          }
          .width(60)

          if (day.has_record) {
            Text('🌙' + day.sleep_time + ' → ☀' + day.wake_time)
              .fontSize(12).fontColor(Theme.TEXT_SECONDARY).layoutWeight(1)
            Text(day.hours.toFixed(1) + 'h').fontSize(13)
              .fontWeight(FontWeight.Bold).fontColor(Theme.DAWN_GOLD)
          } else {
            Text('无记录').fontSize(12).fontColor(Theme.TEXT_LIGHT)
              .layoutWeight(1)
          }
        }
        .width('100%').padding(10)
        .margin({ top: 4 })
        .borderRadius(8)
        .backgroundColor(Theme.SURFACE_LIGHT)
      })
    }
    .width('100%').padding({ left: 16, right: 16 })
  }

  /** 月视图：统计摘要 */
  @Builder buildMonthlyView() {
    Column() {
      Row() {
        Column() {
          Text(String(this.summary.record_count)).fontSize(20)
            .fontWeight(FontWeight.Bold).fontColor(Theme.DAWN_GOLD)
          Text('记录天数').fontSize(10).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center)

        Column() {
          Text(this.formatDuration(this.summary.avg_hours, this.summary.avg_minutes))
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor(Theme.MOON_WHITE)
          Text('平均时长').fontSize(10).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center)

        Column() {
          Text(this.summary.avg_quality > 0 ? this.summary.avg_quality.toFixed(1) : '-')
            .fontSize(20).fontWeight(FontWeight.Bold)
            .fontColor(QUALITY_COLORS[Math.round(this.summary.avg_quality)])
          Text('平均质量').fontSize(10).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center)
      }
      .width('100%').padding({ top: 16, bottom: 8 })
    }
    .width('100%').padding({ left: 16, right: 16 })
    .margin({ bottom: 8 })
    .borderRadius(12)
    .backgroundColor(Theme.TWILIGHT_CARD)
    .border({ width: 1, color: Theme.CARD_BORDER })
  }

  /** 睡眠记录列表 */
  @Builder buildRecordList() {
    Column() {
      Text(this.viewMode === 'week' ? '' : '睡眠记录').fontSize(14)
        .fontWeight(FontWeight.Medium).fontColor(Theme.MOON_WHITE)
        .margin({ left: 16, top: 16, bottom: 8 })
        .visibility(this.viewMode === 'month' ? Visibility.Visible : Visibility.Hidden)

      if (this.records.length === 0 && this.viewMode === 'month') {
        Text('本月暂无记录').fontSize(13).fontColor(Theme.TEXT_MUTED)
          .width('100%').textAlign(TextAlign.Center).padding(20)
      }

      ForEach(this.records, (item: SleepRecord) => {
        Row() {
          // 日期
          Column() {
            Text(item.record_date.substring(5)).fontSize(14)
              .fontWeight(FontWeight.Bold).fontColor(Theme.MOON_WHITE)
            Text(item.record_date.substring(0, 4)).fontSize(10)
              .fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Center).width(52)

          Divider().vertical(true).height(40).color(Theme.CARD_BORDER)
            .margin({ left: 8, right: 12 })

          // 睡眠信息
          Column() {
            Row() {
              Text('🌙').fontSize(13)
              Text(item.sleep_time.substring(0, 5)).fontSize(14)
                .fontWeight(FontWeight.Medium).fontColor(Theme.DUSK_ROSE)
                .margin({ left: 4 })
              Text(' → ').fontSize(12).fontColor(Theme.TEXT_MUTED)
              Text('☀').fontSize(13)
              Text(item.wake_time.substring(0, 5)).fontSize(14)
                .fontWeight(FontWeight.Medium).fontColor(Theme.MORNING_SKY)
                .margin({ left: 4 })
            }
            Row() {
              // 质量星级
              if (item.quality > 0) {
                ForEach([1, 2, 3, 4, 5], (star: number) => {
                  Text(star <= item.quality ? '★' : '☆')
                    .fontSize(11)
                    .fontColor(star <= item.quality
                      ? QUALITY_COLORS[item.quality]
                      : Theme.TEXT_LIGHT)
                })
                Text(' ' + QUALITY_STARS[item.quality]).fontSize(10)
                  .fontColor(Theme.TEXT_MUTED).margin({ left: 4 })
              }
            }
            .margin({ top: 3 })
          }
          .alignItems(HorizontalAlign.Start).layoutWeight(1)

          // 时长
          Text(this.formatDuration(item.hours, item.minutes))
            .fontSize(13).fontWeight(FontWeight.Bold)
            .fontColor(Theme.DAWN_GOLD).width(64).textAlign(TextAlign.End)
        }
        .width('100%').padding(12)
        .margin({ left: 16, right: 16, bottom: 6 })
        .borderRadius(12)
        .backgroundColor(Theme.TWILIGHT_CARD)
        .border({ width: 1, color: Theme.CARD_BORDER })
      })
    }
    .width('100%')
  }

  /** 作息规律分析 */
  @Builder buildRhythmSection() {
    Column() {
      Text('作息规律分析').fontSize(14).fontWeight(FontWeight.Medium)
        .fontColor(Theme.MOON_WHITE).margin({ bottom: 10 })

      if (this.rhythmData) {
        // 评分徽章
        Row() {
          Text('规律性').fontSize(12).fontColor(Theme.TEXT_SECONDARY)
          Blank().layoutWeight(1)
          Text(this.rhythmData.rhythm_score).fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getScoreColor(this.rhythmData.rhythm_score))
            .padding({ left: 12, right: 12, top: 4, bottom: 4 })
            .borderRadius(10)
            .backgroundColor(Theme.SURFACE_LIGHT)
        }
        .width('100%').margin({ bottom: 8 })

        // 平均入睡/起床
        Row() {
          Column() {
            Text('平均入睡').fontSize(10).fontColor(Theme.TEXT_MUTED)
            Text(this.rhythmData.avg_sleep_time).fontSize(16)
              .fontWeight(FontWeight.Bold).fontColor(Theme.DUSK_ROSE)
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          Column() {
            Text('平均起床').fontSize(10).fontColor(Theme.TEXT_MUTED)
            Text(this.rhythmData.avg_wake_time).fontSize(16)
              .fontWeight(FontWeight.Bold).fontColor(Theme.MORNING_SKY)
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          Column() {
            Text('平均时长').fontSize(10).fontColor(Theme.TEXT_MUTED)
            Text(this.rhythmData.avg_duration_hours + 'h ' +
              this.rhythmData.avg_duration_minutes + 'min')
              .fontSize(14).fontWeight(FontWeight.Bold)
              .fontColor(Theme.DAWN_GOLD).margin({ top: 2 })
          }
          .layoutWeight(1)
        }
        .width('100%').margin({ bottom: 8 })

        // 每周趋势
        if (this.rhythmData.weekly_trend.length > 0) {
          Text('每周趋势').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ bottom: 4 })
          ForEach(this.rhythmData.weekly_trend, (week: RhythmWeek) => {
            Row() {
              Text(week.week).fontSize(11).fontColor(Theme.TEXT_SECONDARY).width(50)
              Row()
                .width(Math.min(week.avg_duration / 10 * 100, 100) + '%')
                .height(8).borderRadius(4)
                .backgroundColor(Theme.DAWN_GOLD).margin({ left: 8 })
              Text(week.avg_duration + 'h').fontSize(10)
                .fontColor(Theme.TEXT_MUTED).margin({ left: 8 }).width(40)
            }
            .width('100%').alignItems(VerticalAlign.Center)
            .margin({ bottom: 4 })
          })
        }
      } else {
        Text('录入更多数据后显示分析结果').fontSize(12)
          .fontColor(Theme.TEXT_MUTED).padding(16)
      }
    }
    .width('100%').padding(16)
    .margin({ left: 16, right: 16, top: 16 })
    .borderRadius(12)
    .backgroundColor(Theme.TWILIGHT_CARD)
    .border({ width: 1, color: Theme.CARD_BORDER })
  }

  /** 优化建议 */
  @Builder buildSuggestionSection() {
    Column() {
      Text('优化建议').fontSize(14).fontWeight(FontWeight.Medium)
        .fontColor(Theme.MOON_WHITE).margin({ bottom: 10 })

      if (this.suggestions.length > 0) {
        ForEach(this.suggestions, (item: SuggestionItem) => {
          Row() {
            Column()
              .width(3).height('100%').borderRadius(2)
              .backgroundColor(this.getSuggestionColor(item.severity))
              .margin({ right: 10 })

            Column() {
              Text(item.suggestion).fontSize(12)
                .fontColor(Theme.TEXT_SECONDARY)
            }
            .layoutWeight(1)
          }
          .width('100%').padding(10)
          .margin({ bottom: 6 })
          .borderRadius(8)
          .backgroundColor(Theme.SURFACE_LIGHT)
        })
      } else {
        Text('暂无建议，录入更多数据后自动生成').fontSize(12)
          .fontColor(Theme.TEXT_MUTED).padding(16)
      }
    }
    .width('100%').padding(16)
    .margin({ left: 16, right: 16, top: 12, bottom: 16 })
    .borderRadius(12)
    .backgroundColor(Theme.TWILIGHT_CARD)
    .border({ width: 1, color: Theme.CARD_BORDER })
  }

  /** 录入弹窗覆盖层 */
  @Builder buildRecordDialogOverlay() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        Text('记录睡眠').fontSize(16).fontWeight(FontWeight.Bold)
          .fontColor(Theme.MOON_WHITE).margin({ bottom: 16 })

        // 入睡时间
        Row() {
          Text('🌙 入睡').fontSize(14).fontColor(Theme.DUSK_ROSE).width(60)
          Text(this.recordSleepTime).fontSize(16).fontWeight(FontWeight.Medium)
            .fontColor(Theme.MOON_WHITE).layoutWeight(1).textAlign(TextAlign.Center)
            .padding(10).borderRadius(8).backgroundColor(Theme.SURFACE_LIGHT)
            .onClick(() => {
              const selDate: Date = new Date();
              selDate.setHours(parseInt(this.recordSleepTime.split(':')[0]));
              selDate.setMinutes(parseInt(this.recordSleepTime.split(':')[1]));
              TimePickerDialog.show({
                selected: selDate,
                useMilitaryTime: true,
                onAccept: (value: TimePickerResult): void => {
                  this.recordSleepTime = String(value.hour).padStart(2, '0') + ':' +
                    String(value.minute).padStart(2, '0');
                }
              });
            })
        }
        .width('100%').margin({ bottom: 12 })

        // 起床时间
        Row() {
          Text('☀ 起床').fontSize(14).fontColor(Theme.MORNING_SKY).width(60)
          Text(this.recordWakeTime).fontSize(16).fontWeight(FontWeight.Medium)
            .fontColor(Theme.MOON_WHITE).layoutWeight(1).textAlign(TextAlign.Center)
            .padding(10).borderRadius(8).backgroundColor(Theme.SURFACE_LIGHT)
            .onClick(() => {
              const selDate: Date = new Date();
              selDate.setHours(parseInt(this.recordWakeTime.split(':')[0]));
              selDate.setMinutes(parseInt(this.recordWakeTime.split(':')[1]));
              TimePickerDialog.show({
                selected: selDate,
                useMilitaryTime: true,
                onAccept: (value: TimePickerResult): void => {
                  this.recordWakeTime = String(value.hour).padStart(2, '0') + ':' +
                    String(value.minute).padStart(2, '0');
                }
              });
            })
        }
        .width('100%').margin({ bottom: 16 })

        // 质量星级
        Text('睡眠质量').fontSize(13).fontColor(Theme.TEXT_SECONDARY)
          .margin({ bottom: 8 })
        Row() {
          ForEach([1, 2, 3, 4, 5], (star: number) => {
            Text(star <= this.recordQuality ? '★' : '☆')
              .fontSize(28)
              .fontColor(star <= this.recordQuality
                ? QUALITY_COLORS[this.recordQuality]
                : Theme.TEXT_LIGHT)
              .padding({ left: 4, right: 4 })
              .onClick(() => {
                this.recordQuality = star;
              })
          })
        }
        .width('100%').justifyContent(FlexAlign.Center).margin({ bottom: 4 })

        // 预设评语
        Text(QUALITY_STARS[this.recordQuality] + ' — ' +
          (this.recordQuality > 0
            ? (this.recordQuality === 1 ? '睡眠很差，建议今晚早点休息'
              : this.recordQuality === 2 ? '睡眠较差，注意调整作息节奏'
              : this.recordQuality === 3 ? '睡眠一般，还有提升空间'
              : this.recordQuality === 4 ? '睡眠良好，继续保持'
              : '睡眠优秀，精力充沛')
            : ''))
          .fontSize(11).fontColor(Theme.TEXT_MUTED)
          .margin({ bottom: 12 })

        // 备注
        TextInput({ text: this.recordNote, placeholder: '备注（选填）' })
          .fontSize(13).fontColor(Theme.MOON_WHITE)
          .backgroundColor(Theme.SURFACE_LIGHT).borderRadius(8)
          .padding(10).width('100%').margin({ bottom: 16 })
          .onChange((value: string) => { this.recordNote = value; })

        Row() {
          Text('取消').fontSize(14).fontColor(Theme.TEXT_MUTED)
            .layoutWeight(1).textAlign(TextAlign.Center)
            .padding({ top: 12, bottom: 12 })
            .onClick(() => { this.showRecordDialog = false; })
          Divider().vertical(true).height(20).color(Theme.CARD_BORDER)
          Text('保存').fontSize(14).fontWeight(FontWeight.Medium)
            .fontColor(Theme.DAWN_GOLD)
            .layoutWeight(1).textAlign(TextAlign.Center)
            .padding({ top: 12, bottom: 12 })
            .onClick(() => this.submitRecord())
        }
        .width('100%')
      }
      .width('85%').padding(20)
      .backgroundColor(Theme.TWILIGHT_CARD).borderRadius(14)
      .border({ width: 1, color: Theme.CARD_BORDER })
    }
    .width('100%').height('100%')
    .backgroundColor('#80000000')
    .onClick(() => { this.showRecordDialog = false; })
  }

  /** 作息计划弹窗覆盖层 */
  @Builder buildSchedulePanelOverlay() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        Text('作息计划').fontSize(16).fontWeight(FontWeight.Bold)
          .fontColor(Theme.MOON_WHITE).margin({ bottom: 12 })

        // 已有计划列表
        if (this.schedules.length > 0) {
          ForEach(this.schedules, (schedule: SleepSchedule) => {
            Row() {
              Column() {
                Row() {
                  Text(schedule.name).fontSize(14).fontWeight(FontWeight.Medium)
                    .fontColor(Theme.MOON_WHITE)
                  if (schedule.is_active === 1) {
                    Text(' 当前').fontSize(10).fontColor(Theme.DAWN_GOLD)
                      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      .borderRadius(8).backgroundColor(Theme.SURFACE_LIGHT)
                  }
                }
                Text(schedule.sleep_time + ' → ' + schedule.wake_time)
                  .fontSize(12).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
              }
              .layoutWeight(1).alignItems(HorizontalAlign.Start)

              // 激活按钮
              if (schedule.is_active === 0) {
                Text('激活').fontSize(11).fontColor(Theme.MORNING_SKY)
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .borderRadius(8).backgroundColor(Theme.SURFACE_LIGHT)
                  .margin({ right: 6 })
                  .onClick(() => this.activateSchedule(schedule.id))
              }

              // 编辑
              Text('✎').fontSize(14).fontColor(Theme.TEXT_MUTED).padding(4)
                .onClick(() => this.openScheduleEditor(schedule))

              // 删除
              Text('✕').fontSize(14).fontColor(Theme.DUSK_ROSE).padding(4)
                .margin({ left: 4 })
                .onClick(() => this.deleteSchedule(schedule.id))
            }
            .width('100%').padding(10)
            .margin({ bottom: 4 })
            .borderRadius(8)
            .backgroundColor(schedule.is_active === 1 ? Theme.SURFACE_LIGHT : Theme.TWILIGHT_DEEP)
            .border({ width: 1, color: Theme.CARD_BORDER })
          })
        } else {
          Text('暂无计划，点击下方创建').fontSize(12)
            .fontColor(Theme.TEXT_MUTED).padding(16)
        }

        Divider().color(Theme.CARD_BORDER).margin({ top: 12, bottom: 12 })

        // 新建/编辑表单
        Text(this.editingScheduleId > 0 ? '编辑计划' : '新建计划').fontSize(13)
          .fontColor(Theme.TEXT_SECONDARY).margin({ bottom: 8 })

        TextInput({ text: this.scheduleFormName, placeholder: '名称（如：工作日、周末）' })
          .fontSize(14).fontColor(Theme.MOON_WHITE)
          .backgroundColor(Theme.SURFACE_LIGHT).borderRadius(8)
          .padding(10).width('100%').margin({ bottom: 10 })
          .onChange((value: string) => { this.scheduleFormName = value; })

        Row() {
          Text('🌙 入睡').fontSize(13).fontColor(Theme.DUSK_ROSE).width(52)
          Text(this.scheduleFormSleep).fontSize(15).fontWeight(FontWeight.Medium)
            .fontColor(Theme.MOON_WHITE).layoutWeight(1).textAlign(TextAlign.Center)
            .padding(8).borderRadius(8).backgroundColor(Theme.SURFACE_LIGHT)
            .onClick(() => {
              const selDate: Date = new Date();
              selDate.setHours(parseInt(this.scheduleFormSleep.split(':')[0]));
              selDate.setMinutes(parseInt(this.scheduleFormSleep.split(':')[1]));
              TimePickerDialog.show({
                selected: selDate,
                useMilitaryTime: true,
                onAccept: (value: TimePickerResult): void => {
                  this.scheduleFormSleep = String(value.hour).padStart(2, '0') + ':' +
                    String(value.minute).padStart(2, '0');
                }
              });
            })
        }
        .width('100%').margin({ bottom: 8 })

        Row() {
          Text('☀ 起床').fontSize(13).fontColor(Theme.MORNING_SKY).width(52)
          Text(this.scheduleFormWake).fontSize(15).fontWeight(FontWeight.Medium)
            .fontColor(Theme.MOON_WHITE).layoutWeight(1).textAlign(TextAlign.Center)
            .padding(8).borderRadius(8).backgroundColor(Theme.SURFACE_LIGHT)
            .onClick(() => {
              const selDate: Date = new Date();
              selDate.setHours(parseInt(this.scheduleFormWake.split(':')[0]));
              selDate.setMinutes(parseInt(this.scheduleFormWake.split(':')[1]));
              TimePickerDialog.show({
                selected: selDate,
                useMilitaryTime: true,
                onAccept: (value: TimePickerResult): void => {
                  this.scheduleFormWake = String(value.hour).padStart(2, '0') + ':' +
                    String(value.minute).padStart(2, '0');
                }
              });
            })
        }
        .width('100%').margin({ bottom: 12 })

        Row() {
          Text('关闭').fontSize(14).fontColor(Theme.TEXT_MUTED)
            .layoutWeight(1).textAlign(TextAlign.Center)
            .padding({ top: 12, bottom: 12 })
            .onClick(() => { this.showSchedulePanel = false; })
          Divider().vertical(true).height(20).color(Theme.CARD_BORDER)
          Text('保存').fontSize(14).fontWeight(FontWeight.Medium)
            .fontColor(Theme.DAWN_GOLD)
            .layoutWeight(1).textAlign(TextAlign.Center)
            .padding({ top: 12, bottom: 12 })
            .onClick(() => this.saveSchedule())
        }
        .width('100%')
      }
      .width('90%').padding(20)
      .backgroundColor(Theme.TWILIGHT_CARD).borderRadius(14)
      .border({ width: 1, color: Theme.CARD_BORDER })
      .constraintsSize({ maxHeight: '80%' })
    }
    .width('100%').height('100%')
    .backgroundColor('#80000000')
    .onClick(() => { this.showSchedulePanel = false; })
  }
}
