/**
 * 日程编辑页 - 创建/编辑日程
 * 功能：表单输入标题、DatePickerDialog日期选择、TimePickerDialog时间选择、分类、备注
 * 数据来源：POST /events 或 PUT /events/:id
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { Event } from '../model/Event';
import { router } from '@kit.ArkUI';

@Entry
@Component
struct EditEvent {
  @State eventId: number = 0;
  @State title: string = '';
  @State eventDate: string = '';
  @State startTime: string = '';
  @State endTime: string = '';
  @State category: string = '通用';
  @State note: string = '';
  @State isEdit: boolean = false;
  @State isLoading: boolean = false;
  @State dateDisplay: string = '';
  @State startTimeDisplay: string = '点击选择';
  @State endTimeDisplay: string = '点击选择';

  private categories: Array<string> = ['通用', '工作', '学习', '生活'];

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, Object>;
    if (params && params['eventId']) {
      this.eventId = params['eventId'] as number;
      this.isEdit = true;
      this.loadEventDetail();
    } else {
      // 默认日期为今天，开始时间为当前时刻
      const d = new Date();
      this.eventDate = d.getFullYear() + '-' +
        String(d.getMonth() + 1).padStart(2, '0') + '-' +
        String(d.getDate()).padStart(2, '0');
      this.dateDisplay = this.eventDate;
      const h = d.getHours();
      const m = d.getMinutes();
      const roundedM = Math.ceil(m / 5) * 5;
      const finalH = roundedM >= 60 ? h + 1 : h;
      const finalM = roundedM >= 60 ? 0 : roundedM;
      this.startTime = String(finalH).padStart(2, '0') + ':' + String(finalM).padStart(2, '0');
      this.startTimeDisplay = this.startTime;
    }
  }

  /** 加载日程详情（编辑模式） */
  async loadEventDetail(): Promise<void> {
    this.isLoading = true;
    try {
      const res: Record<string, Object> = await HttpUtils.get('/events');
      const code: number = res['code'] as number;
      if (code === 200) {
        const events: Array<Event> = res['data'] as Array<Event>;
        const event: Event | undefined = events.find((e: Event) => e.id === this.eventId);
        if (event) {
          this.title = event.title;
          this.eventDate = event.event_date.substring(0, 10);
          this.dateDisplay = this.eventDate;
          this.startTime = event.start_time ? event.start_time.substring(0, 5) : '';
          this.startTimeDisplay = this.startTime || '点击选择';
          this.endTime = event.end_time ? event.end_time.substring(0, 5) : '';
          this.endTimeDisplay = this.endTime || '点击选择';
          this.category = event.category || '通用';
          this.note = event.note || '';
        }
      }
    } catch (err) {
      console.error('[EditEvent] 获取详情失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  /** 补全时间为 HH:MM:SS 格式 */
  private normalizeTime(time: string): string {
    if (!time) return '';
    const parts: Array<string> = time.split(':');
    if (parts.length === 2) return time + ':00';
    return time;
  }

  /** 构建保存数据 */
  private buildSaveData(): Record<string, Object | null> {
    const data: Record<string, Object | null> = {};
    data['title'] = this.title;
    data['event_date'] = this.eventDate;
    data['start_time'] = this.normalizeTime(this.startTime);
    data['end_time'] = this.normalizeTime(this.endTime);
    data['category'] = this.category;
    data['note'] = this.note;
    return data;
  }

  /** 保存日程 */
  async saveEvent(): Promise<void> {
    if (!this.title) {
      AlertDialog.show({ message: '请输入日程标题' });
      return;
    }
    if (!this.eventDate) {
      AlertDialog.show({ message: '请选择日期' });
      return;
    }
    if (!this.startTime) {
      AlertDialog.show({ message: '请选择开始时间' });
      return;
    }
    if (!this.endTime) {
      AlertDialog.show({ message: '请选择结束时间' });
      return;
    }
    if (this.endTime <= this.startTime) {
      AlertDialog.show({ message: '结束时间必须晚于开始时间' });
      return;
    }

    const data: Record<string, Object | null> = this.buildSaveData();

    try {
      let res: Record<string, Object> = {};
      if (this.isEdit) {
        res = await HttpUtils.put('/events/' + this.eventId, data);
      } else {
        res = await HttpUtils.post('/events', data);
      }

      const code: number = res['code'] as number;
      if (code === 200 || code === 201) {
        router.back();
      } else {
        const msg: string = (res['message'] as string) || '保存失败，请重试';
        AlertDialog.show({ message: msg });
      }
    } catch (err) {
      console.error('[EditEvent] 保存失败:', JSON.stringify(err));
      AlertDialog.show({ message: '网络错误，保存失败' });
    }
  }

  /** 删除日程 */
  async deleteEvent(): Promise<void> {
    if (!this.isEdit) return;

    AlertDialog.show({
      title: '确认删除',
      message: '确定要删除「' + this.title + '」吗？',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '删除',
        fontColor: Theme.DANGER,
        action: async () => {
          try {
            const res: Record<string, Object> = await HttpUtils.del('/events/' + this.eventId);
            const code: number = res['code'] as number;
            if (code === 200) {
              router.back();
            }
          } catch (err) {
            console.error('[EditEvent] 删除失败:', JSON.stringify(err));
          }
        }
      }
    });
  }

  /** 打开日期选择器 - 官方 DatePickerDialog.show() */
  private openDatePicker(): void {
    DatePickerDialog.show({
      start: new Date('2020-01-01'),
      end: new Date('2030-12-31'),
      selected: new Date(this.eventDate + 'T00:00:00'),
      lunar: false,
      onDateAccept: (value: Date): void => {
        this.eventDate = value.getFullYear() + '-' +
          String(value.getMonth() + 1).padStart(2, '0') + '-' +
          String(value.getDate()).padStart(2, '0');
        this.dateDisplay = this.eventDate;
      }
    });
  }

  /** 打开时间选择器 - 官方 TimePickerDialog.show() */
  private openTimePicker(isStart: boolean): void {
    const timeStr: string = isStart ? this.startTime : this.endTime;
    const selDate: Date = new Date();
    if (timeStr) {
      const parts: Array<string> = timeStr.split(':');
      selDate.setHours(parseInt(parts[0]));
      selDate.setMinutes(parseInt(parts[1]));
    }
    TimePickerDialog.show({
      selected: selDate,
      useMilitaryTime: true,
      onAccept: (value: TimePickerResult): void => {
        const time: string = String(value.hour).padStart(2, '0') + ':' +
          String(value.minute).padStart(2, '0');
        if (isStart) {
          this.startTime = time;
          this.startTimeDisplay = time;
        } else {
          this.endTime = time;
          this.endTimeDisplay = time;
        }
      }
    });
  }

  build() {
    Column() {
      // ========== 顶部头部 ==========
      Column() {
        Row().width('100%').height(28)

        Row() {
          Text('‹')
            .fontSize(24)
            .fontColor(Theme.TEXT_PRIMARY)
            .padding(8)
            .onClick(() => router.back())

          Blank().layoutWeight(1)

          Text(this.isEdit ? '编辑日程' : '新建日程')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT_PRIMARY)

          Blank().layoutWeight(1)

          if (this.isEdit) {
            Text('🗑')
              .fontSize(18)
              .padding(8)
              .onClick(() => this.deleteEvent())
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

      // ========== 表单区域 ==========
      Scroll() {
        Column() {
          // ---- 标题 ----
          Column() {
            Text('日程标题')
              .fontSize(13)
              .fontColor(Theme.TEXT_SECONDARY)
              .margin({ bottom: 8 })
              .alignSelf(ItemAlign.Start)

            TextInput({ text: this.title, placeholder: '请输入日程标题' })
              .fontSize(15)
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .padding(12)
              .width('100%')
              .onChange((value: string) => {
                this.title = value;
              })
          }
          .width('100%')
          .margin({ bottom: 16 })

          // ---- 日期选择 ----
          Column() {
            Text('日期')
              .fontSize(13)
              .fontColor(Theme.TEXT_SECONDARY)
              .margin({ bottom: 8 })
              .alignSelf(ItemAlign.Start)

            Row() {
              Text(this.dateDisplay || '请选择日期')
                .fontSize(15)
                .fontColor(this.dateDisplay ? Theme.TEXT_PRIMARY : Theme.TEXT_SECONDARY)
                .layoutWeight(1)
              Text('📅')
                .fontSize(18)
            }
            .width('100%')
            .padding(12)
            .borderRadius(10)
            .backgroundColor(Theme.PRIMARY_BG)
            .onClick(() => this.openDatePicker())
          }
          .width('100%')
          .margin({ bottom: 16 })

          // ---- 时间范围 ----
          Row() {
            Column() {
              Text('开始时间')
                .fontSize(13)
                .fontColor(Theme.TEXT_SECONDARY)
                .margin({ bottom: 8 })
                .alignSelf(ItemAlign.Start)

              Row() {
                Text(this.startTimeDisplay)
                  .fontSize(15)
                  .fontColor(this.startTime ? Theme.TEXT_PRIMARY : Theme.TEXT_SECONDARY)
                  .layoutWeight(1)
                Text('🕐')
                  .fontSize(16)
              }
              .width('100%')
              .padding(12)
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .onClick(() => this.openTimePicker(true))
            }
            .layoutWeight(1)

            Column().width(16)

            Column() {
              Text('结束时间')
                .fontSize(13)
                .fontColor(Theme.TEXT_SECONDARY)
                .margin({ bottom: 8 })
                .alignSelf(ItemAlign.Start)

              Row() {
                Text(this.endTimeDisplay)
                  .fontSize(15)
                  .fontColor(this.endTime ? Theme.TEXT_PRIMARY : Theme.TEXT_SECONDARY)
                  .layoutWeight(1)
                Text('🕐')
                  .fontSize(16)
              }
              .width('100%')
              .padding(12)
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .onClick(() => this.openTimePicker(false))
            }
            .layoutWeight(1)
          }
          .width('100%')
          .margin({ bottom: 16 })

          // ---- 分类 ----
          Column() {
            Text('分类')
              .fontSize(13)
              .fontColor(Theme.TEXT_SECONDARY)
              .margin({ bottom: 8 })
              .alignSelf(ItemAlign.Start)

            Row() {
              ForEach(this.categories, (cat: string) => {
                Text(cat)
                  .fontSize(13)
                  .fontColor(this.category === cat ? Theme.TWILIGHT_DEEP : Theme.TEXT_PRIMARY)
                  .backgroundColor(this.category === cat ? Theme.PRIMARY : Theme.PRIMARY_BG)
                  .borderRadius(16)
                  .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                  .margin({ right: 8 })
                  .onClick(() => {
                    this.category = cat;
                  })
              })
            }
            .width('100%')
          }
          .width('100%')
          .margin({ bottom: 16 })

          // ---- 备注 ----
          Column() {
            Text('备注')
              .fontSize(13)
              .fontColor(Theme.TEXT_SECONDARY)
              .margin({ bottom: 8 })
              .alignSelf(ItemAlign.Start)

            TextArea({ text: this.note, placeholder: '添加备注...' })
              .fontSize(14)
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .padding(12)
              .width('100%')
              .height(80)
              .onChange((value: string) => {
                this.note = value;
              })
          }
          .width('100%')
          .margin({ bottom: 24 })

          // ---- 保存按钮 ----
          Text('保存')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TWILIGHT_DEEP)
            .backgroundColor(Theme.DAWN_GOLD)
            .borderRadius(22)
            .width('100%')
            .padding({ top: 14, bottom: 14 })
            .textAlign(TextAlign.Center)
            .onClick(() => this.saveEvent())
        }
        .width('90%')
        .padding({ top: 20, bottom: 40 })
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor(Theme.PRIMARY_BG)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.PRIMARY_BG)
  }
}
