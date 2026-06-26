/**
 * 我的页 - 个人信息管理
 * 功能：用户资料、生日/纪念日、设置菜单
 * 数据来源：GET /users/profile + GET /users/stats + PUT /users/profile
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { Auth } from '../common/Auth';
import { router } from '@kit.ArkUI';

@Entry
@Component
struct ProfilePage {
  @State username: string = '默认用户';
  @State birthday: string = '';
  @State anniversary: string = '';
  @State eventCount: number = 0;
  @State goalCount: number = 0;
  @State checkinDays: number = 0;
  @State isLoading: boolean = true;
  @State showEditDialog: boolean = false;
  @State editField: string = '';
  @State editValue: string = '';
  @StorageLink('isLoggedIn') isLoggedIn: boolean = false;
  @StorageLink('authUsername') authUsername: string = '';
  @State notificationCount: number = 0;

  aboutToAppear(): void {}

  onPageShow(): void {
    this.loadProfile();
    this.loadStats();
    this.loadNotifications();
  }

  /** 加载用户资料 */
  async loadProfile(): Promise<void> {
    try {
      const res = await HttpUtils.get('/users/profile');
      if (res['code' as keyof Object] === 200) {
        const data = res['data' as keyof Object] as Record<string, Object>;
        const serverName = (data['username'] as string) || '默认用户';
        if (this.isLoggedIn && this.authUsername.length > 0) {
          this.username = this.authUsername;
        } else {
          this.username = serverName;
        }
        this.birthday = this.formatDate(data['birthday'] as string);
        this.anniversary = this.formatDate(data['anniversary'] as string);
      }
    } catch (err) {
      console.error('[ProfilePage] 获取用户资料失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  /** 加载用户统计 */
  async loadStats(): Promise<void> {
    try {
      const res = await HttpUtils.get('/users/stats');
      if (res['code' as keyof Object] === 200) {
        const data = res['data' as keyof Object] as Record<string, Object>;
        this.eventCount = data['event_count'] as number || 0;
        this.goalCount = data['goal_count'] as number || 0;
        this.checkinDays = data['checkin_days'] as number || 0;
      }
    } catch (err) {
      console.error('[ProfilePage] 获取统计失败:', JSON.stringify(err));
    }
  }

  /** 加载未读通知数量 */
  async loadNotifications(): Promise<void> {
    try {
      const res = await HttpUtils.get('/notifications');
      if (res['code' as keyof Object] === 200) {
        const data = res['data' as keyof Object] as Record<string, Object>;
        this.notificationCount = (data['unread_count'] as number) || 0;
      }
    } catch (err) {
      console.error('[ProfilePage] 获取通知数量失败:', JSON.stringify(err));
    }
  }

  /** 格式化日期显示 YYYY-MM-DD → YYYY年MM月DD日 */
  private formatDate(dateStr: string): string {
    if (!dateStr) return '未设置';
    const parts = dateStr.substring(0, 10).split('-');
    if (parts.length === 3) {
      return parts[0] + '年' + parts[1] + '月' + parts[2] + '日';
    }
    return dateStr;
  }

  /** 打开编辑弹窗 */
  openEdit(field: string, currentValue: string): void {
    this.editField = field;
    this.editValue = currentValue === '未设置' ? '' : currentValue;
    this.showEditDialog = true;
  }

  /** 保存编辑（仅用户名） */
  async saveEdit(): Promise<void> {
    try {
      const data: Record<string, Object | null> = {};
      data['username'] = this.editValue;

      const res = await HttpUtils.put('/users/profile', data);
      if (res['code' as keyof Object] === 200) {
        this.showEditDialog = false;
        this.loadProfile();
      }
    } catch (err) {
      console.error('[ProfilePage] 保存失败:', JSON.stringify(err));
      AlertDialog.show({ message: '保存失败，请重试' });
    }
  }

  goTo(url: string): void {
    router.replaceUrl({ url: url });
  }

  /** 获取编辑弹窗标题 */
  private getEditTitle(): string {
    return '修改用户名';
  }

  build() {
    Column() {
      // ========== 可滚动内容区 ==========
      Scroll() {
        Column() {
      // ========== 用户资料卡片 ==========
      Row() {
        // 头像
        Column() {
          Text('👤')
            .fontSize(32)
        }
        .width(60)
        .height(60)
        .borderRadius(30)
        .backgroundColor(Theme.PRIMARY_LIGHT)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .onClick(() => {
          if (!this.isLoggedIn) {
            router.pushUrl({ url: 'pages/LoginPage' });
          }
        })

        // 用户名 + 状态提示
        Column() {
          if (this.isLoggedIn) {
            Text(this.authUsername.length > 0 ? this.authUsername : this.username)
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.TEXT_PRIMARY)
            Text('点击编辑名称 >')
              .fontSize(12)
              .fontColor(Theme.TEXT_SECONDARY)
              .margin({ top: 4 })
          } else {
            Text('登录')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.TEXT_PRIMARY)
            Text('点击头像注册/登录 >')
              .fontSize(12)
              .fontColor(Theme.PRIMARY)
              .margin({ top: 4 })
          }
        }
        .margin({ left: 14 })
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .onClick(() => {
          if (this.isLoggedIn) {
            const displayName = this.authUsername.length > 0 ? this.authUsername : this.username;
            this.openEdit('username', displayName);
          } else {
            router.pushUrl({ url: 'pages/LoginPage' });
          }
        })

        // 通知铃铛
        Stack() {
          Text('\uD83D\uDD14')
            .fontSize(24)

          if (this.notificationCount > 0) {
            Text(this.notificationCount > 99 ? '99+' : this.notificationCount.toString())
              .fontSize(10)
              .fontColor(Theme.MOON_WHITE)
              .backgroundColor(Theme.DANGER)
              .borderRadius(8)
              .padding({ left: 4, right: 4, top: 1, bottom: 1 })
              .position({ x: 16, y: -4 })
          }
        }
        .onClick(() => {
          router.pushUrl({ url: 'pages/NotificationPage' });
        })
      }
      .width('90%')
      .padding(16)
      .margin({ top: 28 })
      .borderRadius(14)
      .backgroundColor(Theme.CARD)
      .shadow({ radius: 6, color: Theme.SHADOW, offsetX: 0, offsetY: 2 })
      .alignItems(VerticalAlign.Center)

      // ========== 统计数据 ==========
      Row() {
        Column() {
          Text(this.eventCount.toString())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT_PRIMARY)
          Text('我的日程')
            .fontSize(11)
            .fontColor(Theme.TEXT_SECONDARY)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)

        Column() {
          Text(this.goalCount.toString())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT_PRIMARY)
          Text('坚持目标')
            .fontSize(11)
            .fontColor(Theme.TEXT_SECONDARY)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)

        Column() {
          Text(this.checkinDays.toString())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT_PRIMARY)
          Text('打卡天数')
            .fontSize(11)
            .fontColor(Theme.TEXT_SECONDARY)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
      }
      .width('90%')
      .padding({ top: 16, bottom: 16 })
      .margin({ top: 14 })
      .borderRadius(14)
      .backgroundColor(Theme.CARD)
      .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })

      // ========== 特殊日 ==========
      Row() {
        Column()
          .width(3)
          .height(16)
          .backgroundColor(Theme.PRIMARY)
          .borderRadius(2)
          .margin({ right: 8 })
        Text('特殊日')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT_PRIMARY)
      }
      .width('90%')
      .margin({ top: 20, bottom: 8 })

      Column() {
        // 生日 - 点击进入生日列表
        Row() {
          Text('🎂')
            .fontSize(18)
            .margin({ right: 12 })
          Text('生日')
            .fontSize(14)
            .fontColor(Theme.TEXT_PRIMARY)
            .layoutWeight(1)
          Text('›')
            .fontSize(18)
            .fontColor(Theme.TEXT_LIGHT)
            .margin({ left: 8 })
        }
        .width('100%')
        .padding({ top: 12, bottom: 12 })
        .onClick(() => router.pushUrl({ url: 'pages/BirthdayPage' }))

        Divider().color(Theme.DIVIDER).strokeWidth(0.5)

        // 纪念日 - 点击进入纪念日列表
        Row() {
          Text('💝')
            .fontSize(18)
            .margin({ right: 12 })
          Text('纪念日')
            .fontSize(14)
            .fontColor(Theme.TEXT_PRIMARY)
            .layoutWeight(1)
          Text('›')
            .fontSize(18)
            .fontColor(Theme.TEXT_LIGHT)
            .margin({ left: 8 })
        }
        .width('100%')
        .padding({ top: 12, bottom: 12 })
        .onClick(() => router.pushUrl({ url: 'pages/AnniversaryPage' }))
      }
      .width('90%')
      .padding(16)
      .borderRadius(14)
      .backgroundColor(Theme.CARD)
      .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })

      // ========== 关于 ==========
      Row() {
        Column()
          .width(3)
          .height(16)
          .backgroundColor(Theme.PRIMARY)
          .borderRadius(2)
          .margin({ right: 8 })
        Text('关于')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT_PRIMARY)
      }
      .width('90%')
      .margin({ top: 20, bottom: 8 })

      Column() {
        Row() {
          Text('版本')
            .fontSize(13)
            .fontColor(Theme.TEXT_SECONDARY)
            .layoutWeight(1)
          Text('v1.0.0')
            .fontSize(13)
            .fontColor(Theme.TEXT_SECONDARY)
        }
        .padding({ top: 8, bottom: 8 })

        Divider().color(Theme.DIVIDER).strokeWidth(0.5)

        Row() {
          Text('技术栈')
            .fontSize(13)
            .fontColor(Theme.TEXT_SECONDARY)
            .layoutWeight(1)
          Text('HarmonyOS + Node.js')
            .fontSize(13)
            .fontColor(Theme.TEXT_SECONDARY)
        }
        .padding({ top: 8, bottom: 8 })
      }
      .width('90%')
      .padding(16)
      .margin({ bottom: 24 })
      .borderRadius(14)
      .backgroundColor(Theme.CARD)
      .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })

      // ========== 退出登录 ==========
      if (this.isLoggedIn) {
        Row() {
          Text('退出登录')
            .fontSize(15)
            .fontColor(Theme.DANGER)
        }
        .width('90%')
        .padding({ top: 14, bottom: 14 })
        .margin({ bottom: 24 })
        .borderRadius(14)
        .backgroundColor(Theme.CARD)
        .justifyContent(FlexAlign.Center)
        .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })
        .onClick(() => {
          AlertDialog.show({
            title: '退出登录',
            message: '确定要退出登录吗？',
            primaryButton: { value: '取消', action: (): void => {} },
            secondaryButton: {
              value: '退出',
              fontColor: Theme.DANGER,
              action: async (): Promise<void> => {
                await Auth.logout();
                this.loadProfile();
              }
            }
          });
        })
      } else {
        Column().height(24)
      }
        } // 关闭 Column
      } // 关闭 Scroll
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      // ========== 编辑弹窗 ==========
      if (this.showEditDialog) {
        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Text(this.getEditTitle())
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.TEXT_PRIMARY)
              .margin({ bottom: 16 })

            TextInput({ text: this.editValue, placeholder: '请输入...' })
              .fontSize(14)
              .borderRadius(8)
              .backgroundColor(Theme.PRIMARY_BG)
              .padding(12)
              .width('100%')
              .onChange((value: string) => {
                this.editValue = value;
              })

            Row() {
              Text('取消')
                .fontSize(14)
                .fontColor(Theme.TEXT_SECONDARY)
                .layoutWeight(1)
                .textAlign(TextAlign.Center)
                .padding({ top: 12, bottom: 12 })
                .onClick(() => this.showEditDialog = false)

              Divider().vertical(true).height(20).color(Theme.DIVIDER)

              Text('确定')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.PRIMARY)
                .layoutWeight(1)
                .textAlign(TextAlign.Center)
                .padding({ top: 12, bottom: 12 })
                .onClick(() => this.saveEdit())
            }
            .width('100%')
            .margin({ top: 16 })
          }
          .width('80%')
          .padding(20)
          .backgroundColor(Theme.CARD)
          .borderRadius(14)
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#80000000')
        .onClick(() => this.showEditDialog = false)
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
          Text('👤').fontSize(20)
          Text('我的').fontSize(10).fontWeight(FontWeight.Medium).fontColor(Theme.PRIMARY).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 }).onClick(() => {})
      }
      .width('100%')
      .backgroundColor(Theme.CARD)
      .border({ width: { top: 0.5 }, color: Theme.DIVIDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.PRIMARY_BG)
  }
}
