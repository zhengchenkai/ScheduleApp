/**
 * 目标详情页 - 双模式
 * 创建模式：goalId=0 时显示创建表单（名字、图标、开始日、结束日、备注）
 * 查看模式：goalId>0 时显示打卡统计（加入天数/完成天数/连续天数、打卡日历、月完成度）
 * 数据来源：GET /goals/:id + GET /goal-checkins?goal_id=N
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { Goal } from '../model/Goal';
import { router } from '@kit.ArkUI';

interface CheckinCalendarDay {
  day: number;
  dateStr: string;
  isCurrentMonth: boolean;
  isChecked: boolean;
  isToday: boolean;
}

@Entry
@Component
struct GoalDetail {
  // 模式控制
  @State goalId: number = 0;
  @State isCreateMode: boolean = true;

  // === 创建/编辑表单 ===
  @State formName: string = '';
  @State formIcon: string = 'clock';
  @State formStartDate: string = '';
  @State formEndDate: string = '';
  @State formNote: string = '';
  @State showIconPicker: boolean = false;

  // === 查看模式 ===
  @State goal: Goal | null = null;
  @State checkinDates: Set<string> = new Set();
  @State isLoading: boolean = true;
  @State joinDays: number = 0;
  @State completedDays: number = 0;
  @State currentStreak: number = 0;
  @State maxStreak: number = 0;
  @State currentYear: number = 0;
  @State currentMonth: number = 0;
  @State calendarDays: Array<CheckinCalendarDay> = [];
  @State monthPlan: number = 0;
  @State monthCompleted: number = 0;

  private todayDate: string = '';

  private iconOptions: Array<string> = [
    'clock', 'alarm', 'moon', 'water', 'book',
    'run', 'dumbbell', 'abc', 'study', 'pill', 'scale'
  ];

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

  aboutToAppear(): void {
    this.todayDate = this.getTodayDate();
    this.formStartDate = this.todayDate;
    const now = new Date();
    this.currentYear = now.getFullYear();
    this.currentMonth = now.getMonth() + 1;

    const params: Record<string, Object> | null =
      router.getParams() as Record<string, Object> | null;
    if (params !== null && params !== undefined) {
      const id = params['goalId'];
      if (id !== null && id !== undefined) {
        this.goalId = id as number;
        this.isCreateMode = false;
      }
    }
  }

  onPageShow(): void {
    if (this.goalId > 0) {
      this.loadGoalDetail();
      this.loadCheckinDates();
    } else {
      this.isLoading = false;
    }
  }

  // ==================== 查看模式方法 ====================

  /** 加载目标详情 */
  async loadGoalDetail(): Promise<void> {
    try {
      const res = await HttpUtils.get('/goals/' + this.goalId);
      if (res['code' as keyof Object] === 200) {
        this.goal = res['data' as keyof Object] as Goal;
      }
    } catch (err) {
      console.error('[GoalDetail] 获取目标详情失败:', JSON.stringify(err));
    }
  }

  /** 加载打卡记录 */
  async loadCheckinDates(): Promise<void> {
    this.isLoading = true;
    try {
      const res = await HttpUtils.get('/goal-checkins?goal_id=' + this.goalId);
      if (res['code' as keyof Object] === 200) {
        const checkins = res['data' as keyof Object] as Array<Record<string, Object>>;
        const dates = new Set<string>();
        for (const c of checkins) {
          dates.add((c['check_date'] as string).substring(0, 10));
        }
        this.checkinDates = dates;
        this.completedDays = dates.size;

        if (checkins.length > 0) {
          const lastCheckin = checkins[checkins.length - 1];
          const firstDate = new Date((lastCheckin['check_date'] as string).substring(0, 10) + 'T00:00:00');
          firstDate.setHours(0, 0, 0, 0);
          const today = new Date();
          today.setHours(0, 0, 0, 0);
          this.joinDays = Math.round((today.getTime() - firstDate.getTime()) / (1000 * 60 * 60 * 24)) + 1;
        }

        this.calculateStreaks();
        this.buildCalendar();
      }
    } catch (err) {
      console.error('[GoalDetail] 获取打卡记录失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  /** 计算连续打卡天数 */
  private calculateStreaks(): void {
    const sortedDates = Array.from(this.checkinDates).sort().reverse();
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    // 当前连续天数：从今天往前数（若今天未打卡则从最近一次打卡往前数）
    this.currentStreak = 0;
    let expectedDiff: number = -1;
    for (const dateStr of sortedDates) {
      const d = new Date(dateStr + 'T00:00:00');
      d.setHours(0, 0, 0, 0);
      const diff = Math.round((today.getTime() - d.getTime()) / (1000 * 60 * 60 * 24));
      if (expectedDiff === -1) {
        expectedDiff = diff;
        this.currentStreak = 1;
      } else if (diff === expectedDiff + 1) {
        this.currentStreak++;
        expectedDiff = diff;
      } else {
        break;
      }
    }

    // 最高连续天数
    this.maxStreak = 0;
    let tempStreak = 0;
    let prevDate: Date | null = null;
    const ascendingDates = Array.from(this.checkinDates).sort();
    for (const dateStr of ascendingDates) {
      const d = new Date(dateStr + 'T00:00:00');
      d.setHours(0, 0, 0, 0);
      if (prevDate) {
        const diff = Math.round((d.getTime() - prevDate.getTime()) / (1000 * 60 * 60 * 24));
        if (diff === 1) {
          tempStreak++;
        } else {
          this.maxStreak = Math.max(this.maxStreak, tempStreak);
          tempStreak = 1;
        }
      } else {
        tempStreak = 1;
      }
      prevDate = d;
    }
    this.maxStreak = Math.max(this.maxStreak, tempStreak);
  }

  private getMonthStr(): string {
    return this.currentYear + '.' + String(this.currentMonth).padStart(2, '0');
  }

  /** 构建月历 */
  private buildCalendar(): void {
    const firstDay = new Date(this.currentYear, this.currentMonth - 1, 1);
    const lastDay = new Date(this.currentYear, this.currentMonth, 0);
    const firstDayWeek = firstDay.getDay();
    const daysInMonth = lastDay.getDate();

    const prevLastDay = new Date(this.currentYear, this.currentMonth - 1, 0);
    const prevDaysInMonth = prevLastDay.getDate();

    this.calendarDays = [];

    for (let i = firstDayWeek - 1; i >= 0; i--) {
      const day = prevDaysInMonth - i;
      const prevMonth = this.currentMonth === 1 ? 12 : this.currentMonth - 1;
      const prevYear = this.currentMonth === 1 ? this.currentYear - 1 : this.currentYear;
      const dateStr = prevYear + '-' + String(prevMonth).padStart(2, '0') + '-' + String(day).padStart(2, '0');
      this.calendarDays.push({
        day: day, dateStr: dateStr, isCurrentMonth: false,
        isChecked: this.checkinDates.has(dateStr),
        isToday: dateStr === this.todayDate
      });
    }

    let monthChecked = 0;
    for (let i = 1; i <= daysInMonth; i++) {
      const dateStr = this.currentYear + '-' + String(this.currentMonth).padStart(2, '0') + '-' + String(i).padStart(2, '0');
      const isChecked = this.checkinDates.has(dateStr);
      if (isChecked) monthChecked++;
      this.calendarDays.push({
        day: i, dateStr: dateStr, isCurrentMonth: true,
        isChecked: isChecked,
        isToday: dateStr === this.todayDate
      });
    }
    this.monthCompleted = monthChecked;
    this.monthPlan = daysInMonth;

    const remaining = 42 - this.calendarDays.length;
    for (let i = 1; i <= remaining; i++) {
      const nextMonth = this.currentMonth === 12 ? 1 : this.currentMonth + 1;
      const nextYear = this.currentMonth === 12 ? this.currentYear + 1 : this.currentYear;
      const dateStr = nextYear + '-' + String(nextMonth).padStart(2, '0') + '-' + String(i).padStart(2, '0');
      this.calendarDays.push({
        day: i, dateStr: dateStr, isCurrentMonth: false,
        isChecked: this.checkinDates.has(dateStr),
        isToday: dateStr === this.todayDate
      });
    }
  }

  prevMonth(): void {
    if (this.currentMonth === 1) {
      this.currentYear--;
      this.currentMonth = 12;
    } else {
      this.currentMonth--;
    }
    this.buildCalendar();
  }

  nextMonth(): void {
    if (this.currentMonth === 12) {
      this.currentYear++;
      this.currentMonth = 1;
    } else {
      this.currentMonth++;
    }
    this.buildCalendar();
  }

  private getCompletionRate(): number {
    if (this.monthPlan === 0) return 0;
    return Math.round(this.monthCompleted / this.monthPlan * 100);
  }

  // ==================== 创建模式方法 ====================

  /** 保存新建目标 */
  async saveGoal(): Promise<void> {
    if (!this.formName.trim()) {
      AlertDialog.show({ message: '请输入目标名称' });
      return;
    }
    if (!this.formEndDate) {
      AlertDialog.show({ message: '请选择结束日期' });
      return;
    }
    if (this.formStartDate && this.formEndDate < this.formStartDate) {
      AlertDialog.show({ message: '结束日期不能早于开始日期' });
      return;
    }
    try {
      const body: Record<string, Object | null> = {};
      body['name'] = this.formName.trim();
      body['icon'] = this.formIcon;
      body['start_date'] = this.formStartDate || null;
      body['end_date'] = this.formEndDate || null;
      body['note'] = this.formNote.trim() || null;
      const res = await HttpUtils.post('/goals', body);
      if (res['code' as keyof Object] === 201) {
        router.back();
      }
    } catch (err) {
      console.error('[GoalDetail] 创建目标失败:', JSON.stringify(err));
      AlertDialog.show({ message: '创建失败，请重试' });
    }
  }

  /** 删除目标 */
  deleteGoal(): void {
    AlertDialog.show({
      title: '确认删除',
      message: '删除后该目标及其打卡记录将无法恢复，确定删除吗？',
      primaryButton: {
        value: '取消',
        action: (): void => {}
      },
      secondaryButton: {
        value: '删除',
        fontColor: Theme.DANGER,
        action: async (): Promise<void> => {
          try {
            const res = await HttpUtils.del('/goals/' + this.goalId);
            if (res['code' as keyof Object] === 200) {
              router.back();
            }
          } catch (err) {
            console.error('[GoalDetail] 删除失败:', JSON.stringify(err));
            AlertDialog.show({ message: '删除失败，请重试' });
          }
        }
      }
    });
  }

  /** 打开日期选择器 */
  private openDatePicker(isStart: boolean): void {
    const dateStr = isStart ? this.formStartDate : this.formEndDate;
    let selDate: Date;
    if (dateStr) {
      selDate = new Date(dateStr + 'T00:00:00');
    } else {
      selDate = new Date();
    }

    DatePickerDialog.show({
      start: new Date('2020-01-01T00:00:00'),
      end: new Date('2030-12-31T00:00:00'),
      selected: selDate,
      lunar: false,
      onDateAccept: (value: Date): void => {
        const dateFormatted: string = value.getFullYear() + '-' +
          String(value.getMonth() + 1).padStart(2, '0') + '-' +
          String(value.getDate()).padStart(2, '0');
        if (isStart) {
          this.formStartDate = dateFormatted;
        } else {
          this.formEndDate = dateFormatted;
        }
      }
    });
  }

  // ==================== UI ====================

  build() {
    Column() {
      // ========== 顶部头部 ==========
      Column() {
        Row().width('100%').height(28)

        Row() {
          Text('<')
            .fontSize(24)
            .fontColor(Theme.TEXT_PRIMARY)
            .padding(8)
            .onClick(() => router.back())

          Blank().layoutWeight(1)

          Text(this.isCreateMode ? '新建目标' : (this.goal ? this.goal.name : '目标详情'))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT_PRIMARY)

          Blank().layoutWeight(1)

          if (!this.isCreateMode) {
            Text('🗑')
              .fontSize(20)
              .padding(8)
              .onClick(() => this.deleteGoal())
          } else {
            Text('').width(40)
          }
        }
        .width('100%')
        .padding({ left: 8, right: 8, bottom: 8 })
      }
      .width('100%')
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
      } else if (this.isCreateMode) {
        // ========== 创建模式：表单 ==========
        Scroll() {
          Column() {
            // ===== 目标名称 =====
            Column() {
              Text('目标名称')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT_PRIMARY)
                .margin({ bottom: 8 })
              TextInput({ placeholder: '请输入目标名称', text: this.formName })
                .fontSize(15)
                .height(44)
                .borderRadius(10)
                .backgroundColor(Theme.PRIMARY_BG)
                .onChange((value: string) => {
                  this.formName = value;
                })
            }
            .width('90%')
            .margin({ top: 16 })
            .alignItems(HorizontalAlign.Start)

            // ===== 选择图标 =====
            Column() {
              Text('选择图标')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT_PRIMARY)
                .margin({ bottom: 8 })

              Row() {
                Text(this.getIcon(this.formIcon))
                  .fontSize(28)
                Text('点击更换')
                  .fontSize(13)
                  .fontColor(Theme.TEXT_SECONDARY)
                  .margin({ left: 12 })
                Blank().layoutWeight(1)
                Text('>')
                  .fontSize(18)
                  .fontColor(Theme.TEXT_LIGHT)
              }
              .width('100%')
              .height(50)
              .padding({ left: 14, right: 14 })
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .onClick(() => {
                this.showIconPicker = !this.showIconPicker;
              })

              if (this.showIconPicker) {
                Grid() {
                  ForEach(this.iconOptions, (icon: string) => {
                    GridItem() {
                      Text(this.getIcon(icon))
                        .fontSize(26)
                        .width(48)
                        .height(48)
                        .borderRadius(24)
                        .backgroundColor(this.formIcon === icon ? Theme.PRIMARY_LIGHT : 'transparent')
                        .textAlign(TextAlign.Center)
                        .onClick(() => {
                          this.formIcon = icon;
                          this.showIconPicker = false;
                        })
                    }
                  })
                }
                .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr')
                .rowsGap(8)
                .columnsGap(4)
                .width('100%')
                .height(120)
                .margin({ top: 8 })
              }
            }
            .width('90%')
            .margin({ top: 16 })
            .alignItems(HorizontalAlign.Start)

            // ===== 打卡日期选择 =====
            Column() {
              Text('打卡日期')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT_PRIMARY)
                .margin({ bottom: 8 })
              Row() {
                Text('每天打卡')
                  .fontSize(15)
                  .fontColor(Theme.TEXT_PRIMARY)
                Blank().layoutWeight(1)
                Text('每日')
                  .fontSize(14)
                  .fontColor(Theme.TEXT_SECONDARY)
              }
              .width('100%')
              .height(44)
              .padding({ left: 14, right: 14 })
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
            }
            .width('90%')
            .margin({ top: 16 })
            .alignItems(HorizontalAlign.Start)

            // ===== 开始日期 =====
            Column() {
              Text('开始日期')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT_PRIMARY)
                .margin({ bottom: 8 })
              Row() {
                Text(this.formStartDate ? this.formStartDate : '请选择开始日期')
                  .fontSize(15)
                  .fontColor(this.formStartDate ? Theme.TEXT_PRIMARY : Theme.TEXT_LIGHT)
                Blank().layoutWeight(1)
                Text('>')
                  .fontSize(18)
                  .fontColor(Theme.TEXT_LIGHT)
              }
              .width('100%')
              .height(44)
              .padding({ left: 14, right: 14 })
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .onClick(() => this.openDatePicker(true))
            }
            .width('90%')
            .margin({ top: 16 })
            .alignItems(HorizontalAlign.Start)

            // ===== 结束日期 =====
            Column() {
              Text('结束日期')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT_PRIMARY)
                .margin({ bottom: 8 })
              Row() {
                Text(this.formEndDate ? this.formEndDate : '请选择结束日期（可选）')
                  .fontSize(15)
                  .fontColor(this.formEndDate ? Theme.TEXT_PRIMARY : Theme.TEXT_LIGHT)
                Blank().layoutWeight(1)
                Text('>')
                  .fontSize(18)
                  .fontColor(Theme.TEXT_LIGHT)
              }
              .width('100%')
              .height(44)
              .padding({ left: 14, right: 14 })
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .onClick(() => this.openDatePicker(false))
            }
            .width('90%')
            .margin({ top: 16 })
            .alignItems(HorizontalAlign.Start)

            // ===== 备注 =====
            Column() {
              Text('备注')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT_PRIMARY)
                .margin({ bottom: 8 })
              TextArea({ placeholder: '添加备注（可选）', text: this.formNote })
                .fontSize(15)
                .height(100)
                .borderRadius(10)
                .backgroundColor(Theme.PRIMARY_BG)
                .onChange((value: string) => {
                  this.formNote = value;
                })
            }
            .width('90%')
            .margin({ top: 16 })
            .alignItems(HorizontalAlign.Start)

            // ===== 保存按钮 =====
            Text('保存')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TWILIGHT_DEEP)
              .backgroundColor(Theme.DAWN_GOLD)
              .borderRadius(22)
              .width('90%')
              .padding({ top: 14, bottom: 14 })
              .textAlign(TextAlign.Center)
              .margin({ top: 30, bottom: 40 })
              .onClick(() => this.saveGoal())
          }
          .width('100%')
        }
        .layoutWeight(1)
        .width('100%')
        .backgroundColor(Theme.PRIMARY_BG)
      } else {
        // ========== 查看模式：统计 ==========
        Scroll() {
          Column() {
            // ===== 统计卡片 =====
            Row() {
              Column() {
                Text(this.joinDays.toString())
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_PRIMARY)
                Text('加入天数')
                  .fontSize(11)
                  .fontColor(Theme.TEXT_SECONDARY)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)

              Column() {
                Text(this.completedDays.toString())
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_PRIMARY)
                Text('完成天数')
                  .fontSize(11)
                  .fontColor(Theme.TEXT_SECONDARY)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)

              Column() {
                Text(this.currentStreak.toString())
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_PRIMARY)
                Text('已连续')
                  .fontSize(11)
                  .fontColor(Theme.TEXT_SECONDARY)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)

              Column() {
                Text(this.maxStreak.toString())
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_PRIMARY)
                Text('最高连续')
                  .fontSize(11)
                  .fontColor(Theme.TEXT_SECONDARY)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)
            }
            .width('90%')
            .padding(16)
            .margin({ top: 12 })
            .borderRadius(14)
            .backgroundColor(Theme.CARD)
            .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })

            // ===== 打卡日历 =====
            Row() {
              Column()
                .width(3)
                .height(16)
                .backgroundColor(Theme.PRIMARY)
                .borderRadius(2)
                .margin({ right: 8 })
              Text('打卡日历')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_PRIMARY)
            }
            .width('90%')
            .margin({ top: 16, bottom: 8 })

            Column() {
              Row() {
                Text('<')
                  .fontSize(20)
                  .fontColor(Theme.TEXT_SECONDARY)
                  .padding(8)
                  .onClick(() => this.prevMonth())

                Blank().layoutWeight(1)

                Text(this.getMonthStr())
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.TEXT_PRIMARY)

                Blank().layoutWeight(1)

                Text('>')
                  .fontSize(20)
                  .fontColor(Theme.TEXT_SECONDARY)
                  .padding(8)
                  .onClick(() => this.nextMonth())
              }
              .width('100%')
              .margin({ bottom: 8 })

              Row() {
                ForEach(['一', '二', '三', '四', '五', '六', '日'], (day: string) => {
                  Text(day)
                    .fontSize(10)
                    .fontColor(Theme.TEXT_SECONDARY)
                    .layoutWeight(1)
                    .textAlign(TextAlign.Center)
                })
              }
              .width('100%')
              .margin({ bottom: 4 })

              Grid() {
                ForEach(this.calendarDays, (item: CheckinCalendarDay, index: number) => {
                  GridItem() {
                    Column() {
                      Text(item.day.toString())
                        .fontSize(12)
                        .fontColor(
                          item.isChecked ? Theme.TWILIGHT_DEEP :
                          item.isToday ? Theme.PRIMARY :
                          item.isCurrentMonth ? Theme.TEXT_PRIMARY : Theme.TEXT_LIGHT
                        )
                        .width(24)
                        .height(24)
                        .borderRadius(12)
                        .backgroundColor(
                          item.isChecked ? Theme.SUCCESS :
                          item.isToday ? Theme.PRIMARY_LIGHT : 'transparent'
                        )
                        .textAlign(TextAlign.Center)
                    }
                    .width('100%')
                    .height(30)
                    .alignItems(HorizontalAlign.Center)
                    .justifyContent(FlexAlign.Center)
                  }
                })
              }
              .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
              .width('100%')
              .height(180)
            }
            .width('90%')
            .padding(16)
            .borderRadius(14)
            .backgroundColor(Theme.CARD)
            .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })

            // ===== 月完成度 =====
            Row() {
              Column()
                .width(3)
                .height(16)
                .backgroundColor(Theme.PRIMARY)
                .borderRadius(2)
                .margin({ right: 8 })
              Text('月完成度')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_PRIMARY)
            }
            .width('90%')
            .margin({ top: 16, bottom: 8 })

            Column() {
              Row() {
                Stack() {
                  Text(this.getCompletionRate() + '%')
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.PRIMARY)
                }
                .width(80)
                .height(80)
                .borderRadius(40)
                .backgroundColor(Theme.PRIMARY_LIGHT)
                .alignContent(Alignment.Center)

                Column() {
                  Row() {
                    Text(this.monthPlan.toString())
                      .fontSize(20)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Theme.TEXT_PRIMARY)
                    Text(' / 本月计划')
                      .fontSize(11)
                      .fontColor(Theme.TEXT_SECONDARY)
                  }
                  .margin({ bottom: 8 })

                  Row() {
                    Text(this.monthCompleted.toString())
                      .fontSize(20)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Theme.SUCCESS)
                    Text(' / 已经坚持')
                      .fontSize(11)
                      .fontColor(Theme.TEXT_SECONDARY)
                  }
                  .margin({ bottom: 8 })

                  Row() {
                    Text(this.currentStreak.toString())
                      .fontSize(20)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Theme.PRIMARY)
                    Text(' / 连续打卡')
                      .fontSize(11)
                      .fontColor(Theme.TEXT_SECONDARY)
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .margin({ left: 20 })
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
            }
            .width('90%')
            .padding(16)
            .margin({ bottom: 40 })
            .borderRadius(14)
            .backgroundColor(Theme.CARD)
            .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })
          }
          .width('100%')
        }
        .layoutWeight(1)
        .width('100%')
        .backgroundColor(Theme.PRIMARY_BG)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.PRIMARY_BG)
  }
}
