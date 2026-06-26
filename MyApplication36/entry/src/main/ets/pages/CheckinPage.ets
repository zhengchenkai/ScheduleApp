/**
 * 打卡页 - 习惯打卡
 * 功能：目标列表、每日打卡、推荐目标弹窗
 * 数据来源：GET /goals + GET /goal-checkins?month=YYYY-MM
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { Goal } from '../model/Goal';
import { router } from '@kit.ArkUI';

interface WeekDate {
  weekDay: string;
  day: string;
  dateStr: string;
  isToday: boolean;
}

@Entry
@Component
struct CheckinPage {
  @State goalList: Array<Goal> = [];
  @State checkedGoalIds: Set<number> = new Set();
  @State isLoading: boolean = true;
  @State weekDates: Array<WeekDate> = [];
  @State currentMonth: string = '';
  @State selectedDate: string = '';
  @State dateOffset: number = 0;
  @State hasCheckinDates: Set<string> = new Set();

  private todayDate: string = '';

  /** 图标映射 */
  private iconMap: Record<string, string> = {
    'alarm': '⏰', 'moon': '🌙', 'water': '💧', 'book': '📖',
    'run': '🏃', 'dumbbell': '💪', 'abc': '🔤', 'study': '🎓',
    'clock': '⏰', 'pill': '💊', 'scale': '⚖️'
  };

  private getIcon(icon: string): string {
    return this.iconMap[icon] || '⏰';
  }

  private getTodayDate(): string {
    const d = new Date();
    return d.getFullYear() + '-' +
      String(d.getMonth() + 1).padStart(2, '0') + '-' +
      String(d.getDate()).padStart(2, '0');
  }

  /** 计算当前显示周的日期数组（dateOffset=0为本周，-7为上周，+7为下周） */
  private calculateWeekDates(): void {
    const baseDate = new Date(this.todayDate);
    baseDate.setDate(baseDate.getDate() + this.dateOffset);

    const dayOfWeek = baseDate.getDay();
    const monday = new Date(baseDate);
    monday.setDate(baseDate.getDate() - dayOfWeek + 1);
    if (dayOfWeek === 0) {
      monday.setDate(baseDate.getDate() - 6);
    }

    this.weekDates = [];
    const weekDayLabels = ['一', '二', '三', '四', '五', '六', '日'];
    for (let i = 0; i < 7; i++) {
      const d = new Date(monday);
      d.setDate(monday.getDate() + i);
      const dateStr = d.getFullYear() + '-' +
        String(d.getMonth() + 1).padStart(2, '0') + '-' +
        String(d.getDate()).padStart(2, '0');
      const isToday = dateStr === this.todayDate;
      this.weekDates.push({
        weekDay: weekDayLabels[i],
        day: String(d.getDate()),
        dateStr: dateStr,
        isToday: isToday
      });
    }
  }

  /** 切换到上一周 */
  prevWeek(): void {
    this.dateOffset -= 7;
    this.calculateWeekDates();
    const mondayDate = this.weekDates[0].dateStr;
    this.selectDate(mondayDate);
  }

  /** 切换到下一周 */
  nextWeek(): void {
    this.dateOffset += 7;
    this.calculateWeekDates();
    const mondayDate = this.weekDates[0].dateStr;
    this.selectDate(mondayDate);
  }

  /** 选中某个日期并加载该日打卡记录 */
  selectDate(dateStr: string): void {
    this.selectedDate = dateStr;
    const parts = dateStr.split('-');
    this.currentMonth = parts[0] + '-' + parts[1];
    this.loadCheckinsForDate();
  }

  /** 回到今天 */
  goToToday(): void {
    this.dateOffset = 0;
    this.selectedDate = this.todayDate;
    const now = new Date();
    this.currentMonth = now.getFullYear() + '-' + String(now.getMonth() + 1).padStart(2, '0');
    this.calculateWeekDates();
    this.loadCheckinsForDate();
  }

  /** 获取选中日期的显示文字 */
  getSelectedDateLabel(): string {
    if (!this.selectedDate) return '';
    if (this.selectedDate === this.todayDate) return '今天';
    const parts = this.selectedDate.split('-');
    return parseInt(parts[1]) + '月' + parseInt(parts[2]) + '日';
  }

  aboutToAppear(): void {
    this.todayDate = this.getTodayDate();
    this.selectedDate = this.todayDate;
    const now = new Date();
    this.currentMonth = now.getFullYear() + '-' + String(now.getMonth() + 1).padStart(2, '0');
    this.calculateWeekDates();
  }

  onPageShow(): void {
    this.loadGoals();
    this.loadCheckinsForDate();
  }

  /** 加载所有活跃目标 */
  async loadGoals(): Promise<void> {
    this.isLoading = true;
    try {
      const res = await HttpUtils.get('/goals');
      if (res['code' as keyof Object] === 200) {
        this.goalList = res['data' as keyof Object] as Array<Goal>;
      }
    } catch (err) {
      console.error('[CheckinPage] 获取目标失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  /** 加载选中日期的打卡记录 */
  async loadCheckinsForDate(): Promise<void> {
    try {
      const res = await HttpUtils.get('/goal-checkins?month=' + this.currentMonth);
      if (res['code' as keyof Object] === 200) {
        const checkins = res['data' as keyof Object] as Array<Record<string, Object>>;
        const selectedCheckins = new Set<number>();
        const checkinDatesSet = new Set<string>();
        for (const c of checkins) {
          const dateStr = (c['check_date'] as string).substring(0, 10);
          checkinDatesSet.add(dateStr);
          if (dateStr === this.selectedDate) {
            selectedCheckins.add(c['goal_id'] as number);
          }
        }
        this.checkedGoalIds = selectedCheckins;
        this.hasCheckinDates = checkinDatesSet;
      }
    } catch (err) {
      console.error('[CheckinPage] 获取打卡记录失败:', JSON.stringify(err));
    }
  }

  /** 打卡 */
  async doCheckin(goalId: number): Promise<void> {
    // 检查是否在目标开始日期之前
    for (const g of this.goalList) {
      if (g.id === goalId && g.start_date) {
        const startDate = g.start_date.substring(0, 10);
        if (this.selectedDate < startDate) {
          AlertDialog.show({ message: '打卡日期不能早于目标开始日期（' + startDate + '）' });
          return;
        }
        break;
      }
    }
    try {
      const body: Record<string, Object | null> = {};
      body['goal_id'] = goalId;
      body['check_date'] = this.selectedDate;
      const res = await HttpUtils.post('/goal-checkins', body);
      if (res['code' as keyof Object] === 201 || res['code' as keyof Object] === 200) {
        const newSet = new Set(this.checkedGoalIds);
        newSet.add(goalId);
        this.checkedGoalIds = newSet;
        const newDates = new Set(this.hasCheckinDates);
        newDates.add(this.selectedDate);
        this.hasCheckinDates = newDates;
      }
    } catch (err) {
      console.error('[CheckinPage] 打卡失败:', JSON.stringify(err));
      AlertDialog.show({ message: '打卡失败，请重试' });
    }
  }

  /** 取消打卡 */
  async uncheckGoal(goalId: number): Promise<void> {
    try {
      const res = await HttpUtils.del('/goal-checkins?goal_id=' + goalId + '&date=' + this.selectedDate);
      if (res['code' as keyof Object] === 200) {
        const newSet = new Set(this.checkedGoalIds);
        newSet.delete(goalId);
        this.checkedGoalIds = newSet;
      }
    } catch (err) {
      console.error('[CheckinPage] 取消打卡失败:', JSON.stringify(err));
    }
  }

  /** 格式化时间 HH:MM */
  formatTime(time: string): string {
    if (!time) return '';
    return time.substring(0, 5);
  }

  goTo(url: string): void {
    router.replaceUrl({ url: url });
  }

  /** 跳转到目标详情 */
  goToGoalDetail(goalId: number): void {
    router.pushUrl({
      url: 'pages/GoalDetail',
      params: { goalId: goalId }
    });
  }

  /** 根据选中日期过滤目标列表：只在开始日到结束日之间显示 */
  private getFilteredGoals(): Array<Goal> {
    const result: Array<Goal> = [];
    for (const g of this.goalList) {
      const startStr = g.start_date ? g.start_date.substring(0, 10) : '';
      const endStr = g.end_date ? g.end_date.substring(0, 10) : '';
      if (startStr !== '' && this.selectedDate < startStr) {
        continue;
      }
      if (endStr !== '' && this.selectedDate > endStr) {
        continue;
      }
      result.push(g);
    }
    return result;
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
      // ========== 顶部头部 ==========
      Column() {
        Row().width('100%').height(28)

        Row() {
          Text('')
            .width(28)

          Blank().layoutWeight(1)

          Text('打卡')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT_PRIMARY)

          Blank().layoutWeight(1)

          Text('📊')
            .fontSize(20)
            .fontColor(Theme.TEXT_SECONDARY)
            .padding(4)
            .onClick(() => this.goTo('pages/StatsPage'))
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 8 })
      }
      .width('100%')
      .backgroundColor(Theme.CARD)

      // ========== 周历条（带左右导航） ==========
      Row() {
        // 左箭头
        Text('<')
          .fontSize(18)
          .fontColor(Theme.TEXT_SECONDARY)
          .padding(6)
          .onClick(() => this.prevWeek())

        // 7天日期
        Row() {
          ForEach(this.weekDates, (item: WeekDate, index: number) => {
            Column() {
              Text(item.weekDay)
                .fontSize(10)
                .fontColor(item.weekDay === '六' || item.weekDay === '日' ?
                  Theme.PRIMARY : Theme.TEXT_SECONDARY)
                .margin({ bottom: 4 })

              Column() {
                Text(item.isToday ? '今' : item.day)
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(
                    item.dateStr === this.selectedDate ? Theme.TWILIGHT_DEEP :
                    item.isToday ? Theme.PRIMARY : Theme.TEXT_PRIMARY
                  )
              }
              .width(28)
              .height(28)
              .borderRadius(14)
              .backgroundColor(
                item.dateStr === this.selectedDate ? Theme.PRIMARY :
                item.isToday ? Theme.PRIMARY_LIGHT : 'transparent'
              )
              .border(item.isToday && item.dateStr !== this.selectedDate ?
                { width: 1.5, color: Theme.PRIMARY } : { width: 0, color: 'transparent' })
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .onClick(() => this.selectDate(item.dateStr))

              // 打卡记录小圆点
              Column()
                .width(4)
                .height(4)
                .borderRadius(2)
                .backgroundColor(this.hasCheckinDates.has(item.dateStr) ? Theme.SUCCESS : 'transparent')
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Center)
          })
        }
        .layoutWeight(1)

        // 右箭头
        Text('>')
          .fontSize(18)
          .fontColor(Theme.TEXT_SECONDARY)
          .padding(6)
          .onClick(() => this.nextWeek())
      }
      .width('100%')
      .padding({ top: 8, bottom: 6, left: 4, right: 4 })
      .backgroundColor(Theme.CARD)

      // ========== 选中日期提示栏 ==========
      Row() {
        Text(this.getSelectedDateLabel())
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.selectedDate === this.todayDate ? Theme.PRIMARY : Theme.TEXT_PRIMARY)

        if (this.selectedDate !== this.todayDate) {
          Text('  ·  回到今天')
            .fontSize(12)
            .fontColor(Theme.PRIMARY)
            .margin({ left: 4 })
            .onClick(() => this.goToToday())
        }
      }
      .width('100%')
      .padding({ top: 6, bottom: 8, left: 20 })
      .backgroundColor(Theme.CARD)

      Divider().color(Theme.DIVIDER).strokeWidth(0.5)

      // ========== 内容区域 ==========
      if (this.isLoading) {
        Column() {
          LoadingProgress().width(40).height(40).color(Theme.PRIMARY)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.getFilteredGoals().length === 0) {
        // 空状态
        Column() {
          Text('🎯')
            .fontSize(60)
            .opacity(0.4)
            .margin({ bottom: 16 })

          Text('当前无目标')
            .fontSize(16)
            .fontColor(Theme.TEXT_SECONDARY)
            .fontWeight(FontWeight.Medium)

          Text('点击"+"创建目标')
            .fontSize(13)
            .fontColor(Theme.TEXT_LIGHT)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // 目标列表
        Scroll() {
          Column() {
            ForEach(this.getFilteredGoals(), (item: Goal, index: number) => {
              Row() {
                // 图标
                Column() {
                  Text(this.getIcon(item.icon))
                    .fontSize(24)
                }
                .width(48)
                .height(48)
                .borderRadius(24)
                .backgroundColor(item.color + '20')
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)

                // 目标信息
                Column() {
                  Text(item.name)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT_PRIMARY)
                  Row() {
                    if (item.start_date) {
                      Text(item.start_date.substring(0, 10) + ' ~ ' + (item.end_date ? item.end_date.substring(0, 10) : ''))
                        .fontSize(11)
                        .fontColor(Theme.TEXT_SECONDARY)
                    }
                    if (item.target_time) {
                      Text(this.formatTime(item.target_time))
                        .fontSize(11)
                        .fontColor(Theme.TEXT_SECONDARY)
                        .margin({ left: 8 })
                    }
                  }
                  .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .margin({ left: 12 })

                // 打卡按钮
                Column() {
                  Text(this.checkedGoalIds.has(item.id) ? '✓' : '')
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.selectedDate === this.todayDate ? Theme.TWILIGHT_DEEP : Theme.TEXT_LIGHT)
                }
                .width(36)
                .height(36)
                .borderRadius(18)
                .backgroundColor(
                  this.selectedDate !== this.todayDate ? Theme.DIVIDER :
                  this.checkedGoalIds.has(item.id) ? Theme.SUCCESS : Theme.PRIMARY_LIGHT
                )
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)
                .onClick(() => {
                  if (this.selectedDate === this.todayDate) {
                    if (this.checkedGoalIds.has(item.id)) {
                      this.uncheckGoal(item.id);
                    } else {
                      this.doCheckin(item.id);
                    }
                  }
                })
              }
              .width('100%')
              .padding(14)
              .margin({ left: 16, right: 16, bottom: 8 })
              .borderRadius(12)
              .backgroundColor(Theme.CARD)
              .shadow({ radius: 3, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })
              .onClick(() => this.goToGoalDetail(item.id))
            })
          }
          .width('100%')
          .padding({ top: 12, bottom: 144 })
        }
        .layoutWeight(1)
        .width('100%')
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
          Text('🗓').fontSize(20).opacity(0.4)
          Text('视图').fontSize(10).fontColor(Theme.TEXT_SECONDARY).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/CalendarViewPage'))

        Column() {
          Text('✅').fontSize(20)
          Text('打卡').fontSize(10).fontWeight(FontWeight.Medium).fontColor(Theme.PRIMARY).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 }).onClick(() => {})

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

      // ========== FAB 浮动按钮 ==========
      Column() {
        Text('+')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TWILIGHT_DEEP)
      }
      .width(56)
      .height(56)
      .borderRadius(28)
      .backgroundColor(Theme.PRIMARY)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .margin({ right: 20, bottom: 80 })
      .shadow({ radius: 8, color: '#4D7B68EE', offsetX: 0, offsetY: 4 })
      .onClick(() => {
        router.pushUrl({ url: 'pages/GoalDetail' });
      })
    }
    .width('100%')
    .height('100%')
  }
}
