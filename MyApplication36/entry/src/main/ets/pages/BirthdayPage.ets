/**
 * 生日列表页 - 展示今日寿星和即将过生日的人
 * 功能：列表展示、倒计时、FAB跳转添加页
 * 数据来源：GET /birthdays
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { router } from '@kit.ArkUI';

interface BirthdayItem {
  id: number;
  name: string;
  gender: string;
  birthday: string;
  reminder: string;
  phone: string;
  days_until: number;
}

@Entry
@Component
struct BirthdayPage {
  @State todayList: Array<BirthdayItem> = [];
  @State upcomingList: Array<BirthdayItem> = [];
  @State isLoading: boolean = true;

  aboutToAppear(): void {}

  onPageShow(): void {
    this.loadData();
  }

  async loadData(): Promise<void> {
    this.isLoading = true;
    try {
      const res = await HttpUtils.get('/birthdays');
      if (res['code' as keyof Object] === 200) {
        const data = res['data' as keyof Object] as Record<string, Object>;
        const todayArr = data['today'] as Array<Record<string, Object>>;
        const upArr = data['upcoming'] as Array<Record<string, Object>>;

        const today: Array<BirthdayItem> = [];
        if (todayArr) {
          for (const item of todayArr) {
            today.push(this.parseItem(item));
          }
        }

        const upcoming: Array<BirthdayItem> = [];
        if (upArr) {
          for (const item of upArr) {
            upcoming.push(this.parseItem(item));
          }
        }

        this.todayList = today;
        this.upcomingList = upcoming;
      }
    } catch (err) {
      console.error('[BirthdayPage] 加载失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  private parseItem(item: Record<string, Object>): BirthdayItem {
    return {
      id: item['id'] as number,
      name: item['name'] as string,
      gender: (item['gender'] as string) || '未知',
      birthday: (item['birthday'] as string) || '',
      reminder: (item['reminder'] as string) || '',
      phone: (item['phone'] as string) || '',
      days_until: item['days_until'] as number
    };
  }

  /** 格式化生日日期显示 */
  private formatBirthday(dateStr: string): string {
    if (!dateStr) return '';
    const parts = dateStr.substring(0, 10).split('-');
    if (parts.length === 3) {
      return parts[0] + '年' + parseInt(parts[1]) + '月' + parseInt(parts[2]) + '日';
    }
    return dateStr;
  }

  /** 获取倒计时文案 */
  private getCountdownText(days: number): string {
    if (days === 0) return '🎂 今天过生日!';
    if (days === 1) return '明天过生日';
    if (days <= 7) return days + '天后过生日';
    if (days <= 30) return Math.floor(days / 7) + '周后过生日';
    return Math.floor(days / 30) + '个月后过生日';
  }

  /** 获取首字母/首字作为头像 */
  private getAvatarChar(name: string): string {
    if (!name || name.length === 0) return '?';
    return name.charAt(0);
  }

  /** 删除生日记录 */
  deleteBirthday(id: number): void {
    AlertDialog.show({
      title: '确认删除',
      message: '确定要删除这条生日记录吗？',
      primaryButton: { value: '取消', action: (): void => {} },
      secondaryButton: {
        value: '删除',
        fontColor: Theme.DANGER,
        action: async (): Promise<void> => {
          try {
            const res = await HttpUtils.del('/birthdays/' + id);
            if (res['code' as keyof Object] === 200) {
              this.loadData();
            }
          } catch (err) {
            AlertDialog.show({ message: '删除失败' });
          }
        }
      }
    });
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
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

            Text('生日')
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

        // ========== 内容区 ==========
        if (this.isLoading) {
          Column() {
            LoadingProgress().width(40).height(40).color(Theme.PRIMARY)
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        } else {
          Scroll() {
            Column() {
              // ===== 空状态 =====
              if (this.todayList.length === 0 && this.upcomingList.length === 0) {
                Column() {
                  Text('🎂')
                    .fontSize(48)
                    .margin({ bottom: 12 })
                  Text('还没有生日记录')
                    .fontSize(15)
                    .fontColor(Theme.TEXT_SECONDARY)
                  Text('点击下方 + 添加第一个生日吧')
                    .fontSize(13)
                    .fontColor(Theme.TEXT_LIGHT)
                    .margin({ top: 4 })
                }
                .layoutWeight(1)
                .width('100%')
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)
                .margin({ top: 80 })
              }

              // ===== 今日寿星 =====
              if (this.todayList.length > 0) {
                Column() {
                  Row() {
                    Column()
                      .width(3)
                      .height(16)
                      .backgroundColor('#FF6B9D')
                      .borderRadius(2)
                      .margin({ right: 8 })
                    Text('今日寿星')
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Theme.TEXT_PRIMARY)
                    Blank().layoutWeight(1)
                    Text(this.todayList.length.toString())
                      .fontSize(13)
                      .fontColor('#FF6B9D')
                  }
                  .width('100%')
                  .margin({ bottom: 12 })

                  ForEach(this.todayList, (item: BirthdayItem) => {
                    Row() {
                      // 粉色头像
                      Column() {
                        Text(this.getAvatarChar(item.name))
                          .fontSize(16)
                          .fontWeight(FontWeight.Medium)
                          .fontColor('#FFFFFF')
                      }
                      .width(44)
                      .height(44)
                      .borderRadius(22)
                      .backgroundColor('#FF6B9D')
                      .justifyContent(FlexAlign.Center)
                      .alignItems(HorizontalAlign.Center)

                      // 信息
                      Column() {
                        Text(item.name)
                          .fontSize(15)
                          .fontWeight(FontWeight.Medium)
                          .fontColor(Theme.TEXT_PRIMARY)
                        Text('🎂 今天过生日!')
                          .fontSize(12)
                          .fontColor('#FF6B9D')
                          .margin({ top: 3 })
                      }
                      .margin({ left: 12 })
                      .layoutWeight(1)
                      .alignItems(HorizontalAlign.Start)

                      // 删除
                      Text('×')
                        .fontSize(20)
                        .fontColor(Theme.TEXT_LIGHT)
                        .padding(8)
                        .onClick(() => this.deleteBirthday(item.id))
                    }
                    .width('100%')
                    .padding({ top: 10, bottom: 10 })
                    .alignItems(VerticalAlign.Center)

                    if (item !== this.todayList[this.todayList.length - 1]) {
                      Divider().color(Theme.DIVIDER).strokeWidth(0.5)
                    }
                  })
                }
                .width('90%')
                .padding(16)
                .margin({ top: 16 })
                .borderRadius(14)
                .backgroundColor(Theme.CARD)
                .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })
              }

              // ===== 不久后过生日 =====
              if (this.upcomingList.length > 0) {
                Column() {
                  Row() {
                    Column()
                      .width(3)
                      .height(16)
                      .backgroundColor(Theme.PRIMARY)
                      .borderRadius(2)
                      .margin({ right: 8 })
                    Text('不久后过生日')
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Theme.TEXT_PRIMARY)
                  }
                  .width('100%')
                  .margin({ bottom: 12 })

                  ForEach(this.upcomingList, (item: BirthdayItem) => {
                    Row() {
                      // 头像
                      Column() {
                        Text(this.getAvatarChar(item.name))
                          .fontSize(16)
                          .fontWeight(FontWeight.Medium)
                          .fontColor('#FFFFFF')
                      }
                      .width(44)
                      .height(44)
                      .borderRadius(22)
                      .backgroundColor(
                        item.gender === '女' ? '#FF6B9D' :
                        item.gender === '男' ? '#5B8DEF' : '#A0A0CC'
                      )
                      .justifyContent(FlexAlign.Center)
                      .alignItems(HorizontalAlign.Center)

                      // 信息
                      Column() {
                        Text(item.name)
                          .fontSize(15)
                          .fontWeight(FontWeight.Medium)
                          .fontColor(Theme.TEXT_PRIMARY)
                        Row() {
                          Text(this.formatBirthday(item.birthday))
                            .fontSize(12)
                            .fontColor(Theme.TEXT_SECONDARY)
                          Text('  ·  ')
                            .fontSize(12)
                            .fontColor(Theme.TEXT_LIGHT)
                          Text(this.getCountdownText(item.days_until))
                            .fontSize(12)
                            .fontColor(Theme.PRIMARY)
                        }
                        .margin({ top: 3 })
                      }
                      .margin({ left: 12 })
                      .layoutWeight(1)
                      .alignItems(HorizontalAlign.Start)

                      // 删除
                      Text('×')
                        .fontSize(20)
                        .fontColor(Theme.TEXT_LIGHT)
                        .padding(8)
                        .onClick(() => this.deleteBirthday(item.id))
                    }
                    .width('100%')
                    .padding({ top: 10, bottom: 10 })
                    .alignItems(VerticalAlign.Center)

                    if (item !== this.upcomingList[this.upcomingList.length - 1]) {
                      Divider().color(Theme.DIVIDER).strokeWidth(0.5)
                    }
                  })
                }
                .width('90%')
                .padding(16)
                .margin({ top: 16, bottom: 80 })
                .borderRadius(14)
                .backgroundColor(Theme.CARD)
                .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })
              }
            }
            .width('100%')
          }
          .layoutWeight(1)
          .width('100%')
          .backgroundColor(Theme.PRIMARY_BG)
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Theme.PRIMARY_BG)

      // ========== FAB ==========
      Column() {
        Text('+')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
      }
      .width(56)
      .height(56)
      .borderRadius(28)
      .backgroundColor(Theme.PRIMARY)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .margin({ right: 20, bottom: 24 })
      .shadow({ radius: 8, color: '#4D7B68EE', offsetX: 0, offsetY: 4 })
      .onClick(() => {
        router.pushUrl({ url: 'pages/AddBirthday' });
      })
    }
    .width('100%')
    .height('100%')
  }
}
