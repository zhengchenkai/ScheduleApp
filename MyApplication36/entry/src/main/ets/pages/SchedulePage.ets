/**
 * 首页 — 暮光韵律
 * 功能：DayArc 日弧 + 周历条 + 今日作息列表 + 快速打卡
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { DayArc } from '../components/DayArc';
import { Event } from '../model/Event';
import { router } from '@kit.ArkUI';

interface WeekDate {
  weekDay: string;
  day: string;
  dateStr: string;
  isToday: boolean;
  isSelected: boolean;
}

@Entry
@Component
struct SchedulePage {
  @State eventList: Array<Event> = [];
  @State isLoading: boolean = true;
  @State selectedDate: string = '';
  @State weekDates: Array<WeekDate> = [];
  @State currentMonth: string = '';
  @State dateOffset: number = 0;
  @State wakeTime: string = '';
  @State sleepTime: string = '';

  private todayDate: string = '';

  private getTodayDate(): string {
    const d = new Date();
    return d.getFullYear() + '-' +
      String(d.getMonth() + 1).padStart(2, '0') + '-' +
      String(d.getDate()).padStart(2, '0');
  }

  private formatMonth(dateStr: string): string {
    const parts = dateStr.split('-');
    return parts[0] + '.' + parts[1];
  }

  private calculateWeekDates(): void {
    const baseDate = new Date(this.todayDate);
    baseDate.setDate(baseDate.getDate() + this.dateOffset);
    const dayOfWeek = baseDate.getDay();
    const sunday = new Date(baseDate);
    sunday.setDate(baseDate.getDate() - dayOfWeek);

    this.weekDates = [];
    const weekDayLabels = ['日', '一', '二', '三', '四', '五', '六'];
    for (let i = 0; i < 7; i++) {
      const d = new Date(sunday);
      d.setDate(sunday.getDate() + i);
      const dateStr = d.getFullYear() + '-' +
        String(d.getMonth() + 1).padStart(2, '0') + '-' +
        String(d.getDate()).padStart(2, '0');
      const isToday = dateStr === this.todayDate;
      this.weekDates.push({
        weekDay: weekDayLabels[i],
        day: String(d.getDate()),
        dateStr: dateStr,
        isToday: isToday,
        isSelected: dateStr === this.selectedDate
      });
    }
  }

  aboutToAppear(): void {
    this.todayDate = this.getTodayDate();
    this.selectedDate = this.todayDate;
    this.currentMonth = this.formatMonth(this.todayDate);
    this.calculateWeekDates();
    if (this.todayDate) this.loadEvents();
  }

  onPageShow(): void {
    if (this.todayDate) this.loadEvents();
  }

  async loadEvents(): Promise<void> {
    this.isLoading = true;
    try {
      const res = await HttpUtils.get('/events?date=' + this.selectedDate);
      if (res['code' as keyof Object] === 200) {
        this.eventList = res['data' as keyof Object] as Array<Event>;
        let wake = '';
        let nap = '';
        let sleep = '';
        for (const e of this.eventList) {
          if (e.category === '早起') wake = e.start_time;
          if (e.category === '午休') nap = e.start_time;
          if (e.category === '晚睡') sleep = e.start_time;
        }
        this.wakeTime = wake;
        this.sleepTime = sleep;
      }
    } catch (err) {
      console.error('[SchedulePage] 获取事件列表失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  selectDate(dateStr: string): void {
    this.selectedDate = dateStr;
    this.currentMonth = this.formatMonth(dateStr);
    const updated: Array<WeekDate> = [];
    for (const w of this.weekDates) {
      updated.push({
        weekDay: w.weekDay, day: w.day, dateStr: w.dateStr,
        isToday: w.isToday, isSelected: w.dateStr === dateStr
      });
    }
    this.weekDates = updated;
    this.loadEvents();
  }

  prevWeek(): void {
    this.dateOffset -= 7;
    this.calculateWeekDates();
    this.selectDate(this.weekDates[0].dateStr);
  }

  nextWeek(): void {
    this.dateOffset += 7;
    this.calculateWeekDates();
    this.selectDate(this.weekDates[0].dateStr);
  }

  goTo(url: string): void {
    router.replaceUrl({ url: url });
  }

  private getBarColor(category: string): string {
    switch (category) {
      case '早起': return Theme.MORNING_SKY;
      case '午休': return Theme.DAWN_GOLD;
      case '学习': return Theme.DAWN_GOLD;
      case '晚睡': return Theme.DUSK_ROSE;
      default: return Theme.TEXT_MUTED;
    }
  }

  private getCategoryEmoji(category: string): string {
    switch (category) {
      case '早起': return '☀';
      case '午休': return '☕';
      case '学习': return '📖';
      case '晚睡': return '☾';
      default: return '📋';
    }
  }

  async toggleComplete(event: Event): Promise<void> {
    try {
      const res = await HttpUtils.put(`/events/${event.id}/complete`, {});
      if (res['code' as keyof Object] === 200) this.loadEvents();
    } catch (err) {
      console.error('[SchedulePage] 状态切换失败:', JSON.stringify(err));
    }
  }

  async deleteEvent(id: number, title: string): Promise<void> {
    AlertDialog.show({
      title: '确认删除',
      message: `确定要删除「${title}」吗？`,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '删除',
        fontColor: Theme.DANGER,
        action: async () => {
          try {
            await HttpUtils.del(`/events/${id}`);
            this.loadEvents();
          } catch (err) {
            console.error('[SchedulePage] 删除失败:', JSON.stringify(err));
          }
        }
      }
    });
  }

  formatTime(time: string): string {
    if (!time) return '';
    return time.substring(0, 5);
  }

  isToday(): boolean { return this.selectedDate === this.todayDate; }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        // ====== 顶部：月份 + 日弧 ======
        Column() {
          Row().width('100%').height(28)
          Row() {
            Text(this.currentMonth)
              .fontSize(22).fontWeight(FontWeight.Bold)
              .fontColor(Theme.MOON_WHITE)
            Text('▼').fontSize(10)
              .fontColor(Theme.TEXT_MUTED).margin({ left: 6 })
            Blank().layoutWeight(1)
            Text('今').fontSize(14).fontWeight(FontWeight.Medium)
              .fontColor(Theme.DAWN_GOLD)
              .backgroundColor(Theme.SURFACE_LIGHT).borderRadius(12)
              .padding({ left: 12, right: 12, top: 4, bottom: 4 })
              .onClick(() => {
                this.dateOffset = 0;
                this.calculateWeekDates();
                this.selectDate(this.todayDate);
              })
          }
          .width('100%').padding({ left: 20, right: 20, bottom: 0 })

          DayArc({ wakeTime: this.wakeTime, sleepTime: this.sleepTime,
                   napStart: '', napEnd: '' })
            .margin({ top: 8, bottom: 8 })
        }
        .width('100%').backgroundColor(Theme.TWILIGHT_DEEP)

        // ====== 周历条 ======
        Row() {
          Text('<').fontSize(18).fontColor(Theme.TEXT_MUTED).padding(6)
            .onClick(() => this.prevWeek())
          Row() {
            ForEach(this.weekDates, (item: WeekDate) => {
              Column() {
                Text(item.weekDay).fontSize(11)
                  .fontColor(item.weekDay === '日' || item.weekDay === '六' ?
                    Theme.DAWN_GOLD : Theme.TEXT_MUTED)
                  .margin({ bottom: 6 })
                Column() {
                  Text(item.isToday ? '今' : item.day).fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(
                      item.isSelected ? Theme.TWILIGHT_DEEP :
                      item.isToday ? Theme.DAWN_GOLD : Theme.MOON_WHITE)
                }
                .width(28).height(28).borderRadius(14)
                .backgroundColor(item.isSelected ? Theme.DAWN_GOLD :
                  item.isToday ? Theme.SURFACE_LIGHT : 'transparent')
                .border(item.isToday && !item.isSelected ?
                  { width: 1.5, color: Theme.DAWN_GOLD } :
                  { width: 0, color: 'transparent' })
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)
              }
              .layoutWeight(1).alignItems(HorizontalAlign.Center)
              .onClick(() => this.selectDate(item.dateStr))
            })
          }
          .layoutWeight(1)
          Text('>').fontSize(18).fontColor(Theme.TEXT_MUTED).padding(6)
            .onClick(() => this.nextWeek())
        }
        .width('100%')
        .padding({ top: 12, bottom: 12, left: 4, right: 4 })
        .backgroundColor(Theme.TWILIGHT_CARD)

        Divider().color(Theme.CARD_BORDER).strokeWidth(0.5)

        // ====== 内容区域 ======
        if (this.isLoading) {
          Column() {
            LoadingProgress().width(40).height(40).color(Theme.DAWN_GOLD)
          }
          .layoutWeight(1).width('100%')
          .justifyContent(FlexAlign.Center)
        } else if (this.eventList.length === 0) {
          Column() {
            Text('☽').fontSize(60).fontColor(Theme.DAWN_GOLD)
              .opacity(0.35).margin({ bottom: 16 })
            Text(this.isToday() ? '今天还没有安排' : '这天没有安排')
              .fontSize(16).fontColor(Theme.TEXT_MUTED)
              .fontWeight(FontWeight.Medium)
            Text('点击右下角 + 添加作息')
              .fontSize(13).fontColor(Theme.TEXT_LIGHT).margin({ top: 8 })
          }
          .layoutWeight(1).width('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else {
          Scroll() {
            Column() {
              ForEach(this.eventList, (item: Event) => {
                Row() {
                  // 左侧色条
                  Column().width(4).height(52)
                    .backgroundColor(this.getBarColor(item.category))
                    .borderRadius(2)

                  // 时间
                  Column() {
                    Text(this.formatTime(item.start_time))
                      .fontSize(18).fontWeight(FontWeight.Bold)
                      .fontColor(Theme.MOON_WHITE)
                    if (item.end_time) {
                      Text(this.formatTime(item.end_time))
                        .fontSize(12).fontColor(Theme.TEXT_MUTED)
                        .margin({ top: 2 })
                    }
                  }
                  .alignItems(HorizontalAlign.Center).width(52)
                  .margin({ left: 12 })

                  // 内容
                  Column() {
                    Row() {
                      Text(this.getCategoryEmoji(item.category))
                        .fontSize(14).width(20)
                      Text(item.category).fontSize(11)
                        .fontColor(Theme.DAWN_GOLD)
                        .backgroundColor(Theme.SURFACE_LIGHT)
                        .borderRadius(8)
                        .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                      Text(item.title).fontSize(15)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(item.is_completed ? Theme.TEXT_MUTED : Theme.MOON_WHITE)
                        .maxLines(1).layoutWeight(1).margin({ left: 8 })
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .decoration({
                          type: item.is_completed ?
                            TextDecorationType.LineThrough : TextDecorationType.None
                        })
                    }.width('100%')
                    if (item.note) {
                      Text(item.note).fontSize(12).fontColor(Theme.TEXT_MUTED)
                        .margin({ top: 4 }).maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                    }
                  }
                  .alignItems(HorizontalAlign.Start).layoutWeight(1)

                  // 完成按钮
                  Column() {
                    Text(item.is_completed ? '✓' : '○').fontSize(22)
                      .fontColor(item.is_completed ? Theme.SUCCESS : Theme.TEXT_LIGHT)
                  }
                  .width(40).height(40)
                  .alignItems(HorizontalAlign.Center)
                  .justifyContent(FlexAlign.Center)
                  .onClick(() => this.toggleComplete(item))
                }
                .width('100%').padding(12)
                .margin({ left: 16, right: 16, bottom: 8 })
                .borderRadius(12)
                .backgroundColor(Theme.TWILIGHT_CARD)
                .border({ width: 1, color: Theme.CARD_BORDER })
                .onClick(() => {
                  router.pushUrl({ url: 'pages/EditEvent',
                    params: { eventId: item.id } });
                })
              })
            }
            .width('100%').padding({ top: 12, bottom: 144 })
          }
          .layoutWeight(1).width('100%')
          .backgroundColor(Theme.TWILIGHT_DEEP)
        }

        // ====== 底部导航 ======
        Row() {
          // 首页 (选中)
          Column() {
            Column().width('100%').height(6).alignItems(HorizontalAlign.Center)
            Circle({ width: 4, height: 4 }).fill(Theme.DAWN_GOLD)
            Text('首页').fontSize(11).fontWeight(FontWeight.Medium)
              .fontColor(Theme.DAWN_GOLD).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 }).onClick(() => {})

          // 分析
          Column() {
            Column().width('100%').height(6)
            Text('分析').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 })
          .onClick(() => this.goTo('pages/StatsPage'))

          // 打卡
          Column() {
            Column().width('100%').height(6)
            Text('打卡').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 })
          .onClick(() => this.goTo('pages/CheckinPage'))

          // 睡眠
          Column() {
            Column().width('100%').height(6)
            Text('睡眠').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
          }
          .layoutWeight(1).alignItems(HorizontalAlign.Center)
          .padding({ top: 8, bottom: 8 })
          .onClick(() => this.goTo('pages/SleepPage'))

          // 我的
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
        Text('+').fontSize(28).fontWeight(FontWeight.Bold)
          .fontColor(Theme.TWILIGHT_DEEP)
      }
      .width(56).height(56).borderRadius(28)
      .backgroundColor(Theme.DAWN_GOLD)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .margin({ right: 20, bottom: 80 })
      .shadow({ radius: 8, color: '#4DD4A24C', offsetX: 0, offsetY: 4 })
      .onClick(() => router.pushUrl({ url: 'pages/EditEvent' }))
    }
    .width('100%').height('100%')
  }
}
