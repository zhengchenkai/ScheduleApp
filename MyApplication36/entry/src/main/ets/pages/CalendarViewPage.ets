/**
 * 视图页 - 月历视图
 * 功能：月历网格显示每日事件，点击日期查看详情
 * 数据来源：GET /events?month=YYYY-MM
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { Event } from '../model/Event';
import { router } from '@kit.ArkUI';

interface CalendarDay {
  day: number;
  dateStr: string;
  isCurrentMonth: boolean;
  isToday: boolean;
  isSelected: boolean;
  eventCount: number;
}

@Entry
@Component
struct CalendarViewPage {
  @State currentYear: number = 0;
  @State currentMonth: number = 0;
  @State calendarDays: Array<CalendarDay> = [];
  @State eventsByDate: Map<string, Array<Event>> = new Map();
  @State selectedDate: string = '';
  @State selectedDateEvents: Array<Event> = [];
  @State isLoading: boolean = true;

  private todayDate: string = '';

  private getTodayDate(): string {
    const d = new Date();
    return d.getFullYear() + '-' +
      String(d.getMonth() + 1).padStart(2, '0') + '-' +
      String(d.getDate()).padStart(2, '0');
  }

  aboutToAppear(): void {
    const now = new Date();
    this.currentYear = now.getFullYear();
    this.currentMonth = now.getMonth() + 1;
    this.todayDate = this.getTodayDate();
    this.selectedDate = this.todayDate;
  }

  onPageShow(): void {
    this.loadMonthEvents();
  }

  /** 格式化月份显示 YYYY.MM */
  private getMonthStr(): string {
    return this.currentYear + '.' + String(this.currentMonth).padStart(2, '0');
  }

  /** 格式化日期 YYYY-MM-DD */
  private formatDate(y: number, m: number, d: number): string {
    return y + '-' + String(m).padStart(2, '0') + '-' + String(d).padStart(2, '0');
  }

  /** 构建月历网格 */
  private buildCalendar(): void {
    const firstDay = new Date(this.currentYear, this.currentMonth - 1, 1);
    const lastDay = new Date(this.currentYear, this.currentMonth, 0);
    const firstDayWeek = firstDay.getDay();
    const daysInMonth = lastDay.getDate();

    // 上月尾部日期
    const prevLastDay = new Date(this.currentYear, this.currentMonth - 1, 0);
    const prevDaysInMonth = prevLastDay.getDate();

    this.calendarDays = [];

    // 上月填充
    for (let i = firstDayWeek - 1; i >= 0; i--) {
      const day = prevDaysInMonth - i;
      const prevMonth = this.currentMonth === 1 ? 12 : this.currentMonth - 1;
      const prevYear = this.currentMonth === 1 ? this.currentYear - 1 : this.currentYear;
      const dateStr = this.formatDate(prevYear, prevMonth, day);
      this.calendarDays.push({
        day: day,
        dateStr: dateStr,
        isCurrentMonth: false,
        isToday: dateStr === this.todayDate,
        isSelected: dateStr === this.selectedDate,
        eventCount: this.eventsByDate.get(dateStr)?.length || 0
      });
    }

    // 本月日期
    for (let i = 1; i <= daysInMonth; i++) {
      const dateStr = this.formatDate(this.currentYear, this.currentMonth, i);
      this.calendarDays.push({
        day: i,
        dateStr: dateStr,
        isCurrentMonth: true,
        isToday: dateStr === this.todayDate,
        isSelected: dateStr === this.selectedDate,
        eventCount: this.eventsByDate.get(dateStr)?.length || 0
      });
    }

    // 下月填充到42格(6行)
    const remaining = 42 - this.calendarDays.length;
    for (let i = 1; i <= remaining; i++) {
      const nextMonth = this.currentMonth === 12 ? 1 : this.currentMonth + 1;
      const nextYear = this.currentMonth === 12 ? this.currentYear + 1 : this.currentYear;
      const dateStr = this.formatDate(nextYear, nextMonth, i);
      this.calendarDays.push({
        day: i,
        dateStr: dateStr,
        isCurrentMonth: false,
        isToday: dateStr === this.todayDate,
        isSelected: dateStr === this.selectedDate,
        eventCount: this.eventsByDate.get(dateStr)?.length || 0
      });
    }
  }

  /** 加载月度事件 */
  async loadMonthEvents(): Promise<void> {
    this.isLoading = true;
    try {
      const monthStr = this.currentYear + '-' + String(this.currentMonth).padStart(2, '0');
      const res = await HttpUtils.get('/events?month=' + monthStr);
      if (res['code' as keyof Object] === 200) {
        const events = res['data' as keyof Object] as Array<Event>;
        this.eventsByDate = new Map();
        for (const event of events) {
          const date = event.event_date.substring(0, 10);
          if (!this.eventsByDate.has(date)) {
            this.eventsByDate.set(date, []);
          }
          this.eventsByDate.get(date)!.push(event);
        }
        this.buildCalendar();
        this.updateSelectedDateEvents();
      }
    } catch (err) {
      console.error('[CalendarViewPage] 获取事件失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  /** 更新选中日期的事件列表 */
  private updateSelectedDateEvents(): void {
    this.selectedDateEvents = this.eventsByDate.get(this.selectedDate) || [];
  }

  /** 上一个月 */
  prevMonth(): void {
    if (this.currentMonth === 1) {
      this.currentYear--;
      this.currentMonth = 12;
    } else {
      this.currentMonth--;
    }
    this.loadMonthEvents();
  }

  /** 下一个月 */
  nextMonth(): void {
    if (this.currentMonth === 12) {
      this.currentYear++;
      this.currentMonth = 1;
    } else {
      this.currentMonth++;
    }
    this.loadMonthEvents();
  }

  /** 选择日期 */
  selectDate(dateStr: string): void {
    this.selectedDate = dateStr;
    this.buildCalendar();
    this.updateSelectedDateEvents();
  }

  /** 回到今天 */
  goToToday(): void {
    const now = new Date();
    this.currentYear = now.getFullYear();
    this.currentMonth = now.getMonth() + 1;
    this.selectedDate = this.todayDate;
    this.loadMonthEvents();
  }

  goTo(url: string): void {
    router.replaceUrl({ url: url });
  }

  formatTime(time: string): string {
    if (!time) return '';
    return time.substring(0, 5);
  }

  build() {
    Column() {
      // ========== 顶部头部 ==========
      Column() {
        Row().width('100%').height(28)

        Row() {
          Text(this.getMonthStr())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT_PRIMARY)

          Text('▼')
            .fontSize(10)
            .fontColor(Theme.TEXT_SECONDARY)
            .margin({ left: 6 })

          Blank().layoutWeight(1)

          Text('今')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.PRIMARY)
            .backgroundColor(Theme.PRIMARY_LIGHT)
            .borderRadius(12)
            .padding({ left: 12, right: 12, top: 4, bottom: 4 })
            .onClick(() => this.goToToday())
        }
        .width('100%')
        .padding({ left: 20, right: 20, bottom: 8 })

        // 月份切换
        Row() {
          Text('‹')
            .fontSize(22)
            .fontColor(Theme.TEXT_SECONDARY)
            .padding(10)
            .onClick(() => this.prevMonth())

          Blank().layoutWeight(1)

          Text('›')
            .fontSize(22)
            .fontColor(Theme.TEXT_SECONDARY)
            .padding(10)
            .onClick(() => this.nextMonth())
        }
        .width('100%')
        .padding({ left: 8, right: 8, bottom: 8 })
      }
      .width('100%')
      .backgroundColor(Theme.CARD)

      // ========== 星期标题行 ==========
      Row() {
        ForEach(['日', '一', '二', '三', '四', '五', '六'], (day: string, index: number) => {
          Text(day)
            .fontSize(12)
            .fontColor(day === '日' || day === '六' ? Theme.PRIMARY : Theme.TEXT_SECONDARY)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
        })
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
      .backgroundColor(Theme.CARD)

      Divider().color(Theme.DIVIDER).strokeWidth(0.5)

      // ========== 月历网格 ==========
      Grid() {
        ForEach(this.calendarDays, (item: CalendarDay, index: number) => {
          GridItem() {
            Column() {
              Text(item.day.toString())
                .fontSize(14)
                .fontWeight(item.isToday ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(
                  item.isSelected ? Theme.TWILIGHT_DEEP :
                  item.isToday ? Theme.PRIMARY :
                  item.isCurrentMonth ? Theme.TEXT_PRIMARY : Theme.TEXT_LIGHT
                )
                .width(28)
                .height(28)
                .borderRadius(14)
                .backgroundColor(
                  item.isSelected ? Theme.PRIMARY :
                  item.isToday ? Theme.PRIMARY_LIGHT : 'transparent'
                )
                .textAlign(TextAlign.Center)

              // 事件标记点
              if (item.eventCount > 0) {
                Row() {
                  ForEach(new Array(Math.min(item.eventCount, 3)), (_: number, i: number) => {
                    Circle({ width: 4, height: 4 })
                      .fill(Theme.PRIMARY)
                      .margin({ left: 1, right: 1 })
                  })
                }
                .margin({ top: 2 })
              }
            }
            .width('100%')
            .height(50)
            .alignItems(HorizontalAlign.Center)
            .justifyContent(FlexAlign.Center)
            .onClick(() => this.selectDate(item.dateStr))
          }
        })
      }
      .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
      .rowsGap(0)
      .width('100%')
      .layoutWeight(1)
      .backgroundColor(Theme.CARD)

      Divider().color(Theme.DIVIDER).strokeWidth(0.5)

      // ========== 选中日期的事件列表 ==========
      if (this.selectedDateEvents.length > 0) {
        Scroll() {
          Column() {
            ForEach(this.selectedDateEvents, (item: Event, index: number) => {
              Row() {
                Column() {
                  Text(this.formatTime(item.start_time))
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.TEXT_PRIMARY)
                  if (item.end_time) {
                    Text(this.formatTime(item.end_time))
                      .fontSize(12)
                      .fontColor(Theme.TEXT_SECONDARY)
                      .margin({ top: 2 })
                  }
                }
                .width(62)
                .alignItems(HorizontalAlign.Center)

                Divider().vertical(true).height(44).color(Theme.DIVIDER).margin({ left: 12, right: 14 })

                Column() {
                  Row() {
                    Text(item.category)
                      .fontSize(11)
                      .fontColor(Theme.PRIMARY)
                      .backgroundColor(Theme.PRIMARY_LIGHT)
                      .borderRadius(8)
                      .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                    Text(item.title)
                      .fontSize(16)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(item.is_completed ? Theme.TEXT_SECONDARY : Theme.TEXT_PRIMARY)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .layoutWeight(1)
                      .margin({ left: 8 })
                      .decoration({
                        type: item.is_completed ? TextDecorationType.LineThrough : TextDecorationType.None
                      })
                  }
                  .width('100%')
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Column() {
                  Text(item.is_completed ? '✓' : '○')
                    .fontSize(22)
                    .fontColor(item.is_completed ? Theme.SUCCESS : Theme.TEXT_LIGHT)
                }
                .width(36)
                .height(36)
                .alignItems(HorizontalAlign.Center)
                .justifyContent(FlexAlign.Center)
              }
              .width('100%')
              .padding(16)
              .margin({ left: 16, right: 16, bottom: 8 })
              .borderRadius(12)
              .backgroundColor(Theme.CARD)
              .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })
            })
          }
          .width('100%')
          .padding({ top: 8, bottom: 80 })
        }
        .layoutWeight(1)
        .width('100%')
        .backgroundColor(Theme.PRIMARY_BG)
      } else {
        Column() {
          Text('📭')
            .fontSize(40)
            .opacity(0.4)
            .margin({ bottom: 8 })
          Text('这天没有任务~')
            .fontSize(14)
            .fontColor(Theme.TEXT_SECONDARY)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(Theme.PRIMARY_BG)
      }

      // ========== 底部导航 ==========
      Row() {
        Column() {
          Text('📋').fontSize(20).opacity(0.4)
          Text('日程').fontSize(10).fontColor(Theme.TEXT_SECONDARY).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/SchedulePage'))

        Column() {
          Text('🗓').fontSize(20)
          Text('视图').fontSize(10).fontWeight(FontWeight.Medium).fontColor(Theme.PRIMARY).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 }).onClick(() => {})

        Column() {
          Text('✅').fontSize(20).opacity(0.4)
          Text('打卡').fontSize(10).fontColor(Theme.TEXT_SECONDARY).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/CheckinPage'))

        Column() {
          Text('📊').fontSize(20).opacity(0.4)
          Text('统计').fontSize(10).fontColor(Theme.TEXT_SECONDARY).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/StatsPage'))

        Column() {
          Text('👤').fontSize(20).opacity(0.4)
          Text('我的').fontSize(10).fontColor(Theme.TEXT_SECONDARY).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/ProfilePage'))
      }
      .width('100%').backgroundColor(Theme.CARD).border({ width: { top: 0.5 }, color: Theme.DIVIDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.PRIMARY_BG)
  }
}
