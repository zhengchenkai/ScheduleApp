/**
 * 新建纪念日页 - 添加纪念日记录表单
 * 字段：名称、日期(DatePicker)、提醒、备注
 * 数据来源：POST /anniversaries
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { router } from '@kit.ArkUI';

@Entry
@Component
struct AddAnniversary {
  @State formName: string = '';
  @State formDate: string = '';
  @State formReminder: string = '';
  @State formNote: string = '';
  @State isSaving: boolean = false;

  aboutToAppear(): void {}

  /** 打开日期选择器 */
  private openDatePicker(): void {
    let selDate: Date;
    if (this.formDate) {
      selDate = new Date(this.formDate + 'T00:00:00');
    } else {
      selDate = new Date();
    }

    DatePickerDialog.show({
      start: new Date('1950-01-01T00:00:00'),
      end: new Date('2030-12-31T00:00:00'),
      selected: selDate,
      lunar: false,
      onDateAccept: (value: Date): void => {
        const dateFormatted: string = value.getFullYear() + '-' +
          String(value.getMonth() + 1).padStart(2, '0') + '-' +
          String(value.getDate()).padStart(2, '0');
        this.formDate = dateFormatted;
      }
    });
  }

  /** 格式化日期显示 */
  private formatDateDisplay(dateStr: string): string {
    if (!dateStr) return '';
    const parts = dateStr.substring(0, 10).split('-');
    if (parts.length === 3) {
      return parts[0] + '年' + parseInt(parts[1]) + '月' + parseInt(parts[2]) + '日';
    }
    return dateStr;
  }

  /** 保存纪念日 */
  async saveAnniversary(): Promise<void> {
    if (!this.formName.trim()) {
      AlertDialog.show({ message: '请输入纪念日名称' });
      return;
    }
    if (!this.formDate) {
      AlertDialog.show({ message: '请选择纪念日日期' });
      return;
    }

    this.isSaving = true;
    try {
      const body: Record<string, Object | null> = {};
      body['name'] = this.formName.trim();
      body['anniversary_date'] = this.formDate;
      body['reminder'] = this.formReminder.trim() || null;
      body['note'] = this.formNote.trim() || null;

      const res = await HttpUtils.post('/anniversaries', body);
      if (res['code' as keyof Object] === 201) {
        router.back();
      }
    } catch (err) {
      console.error('[AddAnniversary] 保存失败:', JSON.stringify(err));
      AlertDialog.show({ message: '保存失败，请重试' });
    } finally {
      this.isSaving = false;
    }
  }

  build() {
    Column() {
      // ========== 顶部头部 ==========
      Column() {
        Row().width('100%').height(28)

        Row() {
          Text('<')
            .fontSize(24)
            .fontColor('#FFFFFF')
            .padding(8)
            .onClick(() => router.back())

          Text('新建纪念日')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          Text('')
            .width(40)
        }
        .width('100%')
        .padding({ left: 8, right: 8, bottom: 12 })
      }
      .width('100%')
      .backgroundColor(Theme.PRIMARY)

      // ========== 表单区域 ==========
      Scroll() {
        Column() {
          // ===== 名称 =====
          Column() {
            Text('名称')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_PRIMARY)
              .margin({ bottom: 8 })
            TextInput({ placeholder: '如：结婚纪念日、恋爱纪念日', text: this.formName })
              .fontSize(15)
              .height(44)
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .onChange((value: string) => {
                this.formName = value;
              })
          }
          .width('90%')
          .margin({ top: 20 })
          .alignItems(HorizontalAlign.Start)

          // ===== 日期 =====
          Column() {
            Text('日期')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_PRIMARY)
              .margin({ bottom: 8 })
            Row() {
              Text(this.formDate ? this.formatDateDisplay(this.formDate) : '请选择日期')
                .fontSize(15)
                .fontColor(this.formDate ? Theme.TEXT_PRIMARY : Theme.TEXT_LIGHT)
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
            .onClick(() => this.openDatePicker())
          }
          .width('90%')
          .margin({ top: 20 })
          .alignItems(HorizontalAlign.Start)

          // ===== 提醒 =====
          Column() {
            Text('提醒')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_PRIMARY)
              .margin({ bottom: 8 })
            TextInput({ placeholder: '如：提前3天提醒（可选）', text: this.formReminder })
              .fontSize(15)
              .height(44)
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .onChange((value: string) => {
                this.formReminder = value;
              })
          }
          .width('90%')
          .margin({ top: 20 })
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
          .margin({ top: 20 })
          .alignItems(HorizontalAlign.Start)

          // ===== 保存按钮 =====
          Text(this.isSaving ? '保存中...' : '保存')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor(this.isSaving ? Theme.TEXT_SECONDARY : Theme.PRIMARY)
            .borderRadius(22)
            .width('90%')
            .padding({ top: 14, bottom: 14 })
            .textAlign(TextAlign.Center)
            .margin({ top: 36, bottom: 40 })
            .onClick(() => {
              if (!this.isSaving) {
                this.saveAnniversary();
              }
            })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor(Theme.PRIMARY_BG)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.PRIMARY_BG)
  }
}
