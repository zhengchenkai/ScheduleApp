/**
 * 新建生日页 - 添加生日记录表单
 * 字段：姓名、性别(男/女)、生日(DatePicker)、提醒、手机
 * 数据来源：POST /birthdays
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { router } from '@kit.ArkUI';

@Entry
@Component
struct AddBirthday {
  @State formName: string = '';
  @State formGender: string = '男';
  @State formBirthday: string = '';
  @State formReminder: string = '';
  @State formPhone: string = '';
  @State isSaving: boolean = false;

  aboutToAppear(): void {}

  /** 打开日期选择器 */
  private openDatePicker(): void {
    let selDate: Date;
    if (this.formBirthday) {
      selDate = new Date(this.formBirthday + 'T00:00:00');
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
        this.formBirthday = dateFormatted;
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

  /** 保存生日 */
  async saveBirthday(): Promise<void> {
    if (!this.formName.trim()) {
      AlertDialog.show({ message: '请输入姓名' });
      return;
    }
    if (!this.formBirthday) {
      AlertDialog.show({ message: '请选择生日日期' });
      return;
    }

    this.isSaving = true;
    try {
      const body: Record<string, Object | null> = {};
      body['name'] = this.formName.trim();
      body['gender'] = this.formGender;
      body['birthday'] = this.formBirthday;
      body['reminder'] = this.formReminder.trim() || null;
      body['phone'] = this.formPhone.trim() || null;

      const res = await HttpUtils.post('/birthdays', body);
      if (res['code' as keyof Object] === 201) {
        router.back();
      }
    } catch (err) {
      console.error('[AddBirthday] 保存失败:', JSON.stringify(err));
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

          Text('新建生日')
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
          // ===== 姓名 =====
          Column() {
            Text('姓名')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_PRIMARY)
              .margin({ bottom: 8 })
            TextInput({ placeholder: '请输入姓名', text: this.formName })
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

          // ===== 性别 =====
          Column() {
            Text('性别')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_PRIMARY)
              .margin({ bottom: 8 })
            Row() {
              Row() {
                Column() {
                  if (this.formGender === '男') {
                    Circle()
                      .width(8)
                      .height(8)
                      .fill('#FFFFFF')
                  }
                }
                .width(18)
                .height(18)
                .borderRadius(9)
                .border({ width: 2, color: this.formGender === '男' ? Theme.PRIMARY : Theme.TEXT_LIGHT })
                .backgroundColor(this.formGender === '男' ? Theme.PRIMARY : 'transparent')
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)

                Text('男')
                  .fontSize(14)
                  .fontColor(Theme.TEXT_PRIMARY)
                  .margin({ left: 6 })
              }
              .padding({ left: 12, right: 16, top: 8, bottom: 8 })
              .onClick(() => {
                this.formGender = '男';
              })

              Row() {
                Column() {
                  if (this.formGender === '女') {
                    Circle()
                      .width(8)
                      .height(8)
                      .fill('#FFFFFF')
                  }
                }
                .width(18)
                .height(18)
                .borderRadius(9)
                .border({ width: 2, color: this.formGender === '女' ? '#FF6B9D' : Theme.TEXT_LIGHT })
                .backgroundColor(this.formGender === '女' ? '#FF6B9D' : 'transparent')
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)

                Text('女')
                  .fontSize(14)
                  .fontColor(Theme.TEXT_PRIMARY)
                  .margin({ left: 6 })
              }
              .padding({ left: 12, right: 16, top: 8, bottom: 8 })
              .onClick(() => {
                this.formGender = '女';
              })

              Blank().layoutWeight(1)
            }
            .width('100%')
            .height(44)
            .padding({ left: 4, right: 14 })
            .borderRadius(10)
            .backgroundColor(Theme.PRIMARY_BG)
          }
          .width('90%')
          .margin({ top: 20 })
          .alignItems(HorizontalAlign.Start)

          // ===== 生日 =====
          Column() {
            Text('生日')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_PRIMARY)
              .margin({ bottom: 8 })
            Row() {
              Text(this.formBirthday ? this.formatDateDisplay(this.formBirthday) : '请选择日期')
                .fontSize(15)
                .fontColor(this.formBirthday ? Theme.TEXT_PRIMARY : Theme.TEXT_LIGHT)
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
            TextInput({ placeholder: '如：提前1天提醒（可选）', text: this.formReminder })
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

          // ===== 手机 =====
          Column() {
            Text('手机')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_PRIMARY)
              .margin({ bottom: 8 })
            TextInput({ placeholder: '请输入手机号（可选）', text: this.formPhone })
              .fontSize(15)
              .height(44)
              .borderRadius(10)
              .backgroundColor(Theme.PRIMARY_BG)
              .type(InputType.PhoneNumber)
              .onChange((value: string) => {
                this.formPhone = value;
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
                this.saveBirthday();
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
