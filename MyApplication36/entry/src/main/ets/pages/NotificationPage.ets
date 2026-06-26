/**
 * 通知页 - 查看系统通知和日程到期提醒
 * 数据来源：GET /notifications
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { router } from '@kit.ArkUI';

/** 通知数据接口 */
interface NotificationItem {
  id: number;
  title: string;
  content: string;
  type: string;
  is_read: number;
  created_at: string;
}

@Entry
@Component
struct NotificationPage {
  @State notifications: NotificationItem[] = [];
  @State unreadCount: number = 0;
  @State isLoading: boolean = true;

  onPageShow(): void {
    this.loadNotifications();
  }

  /** 加载通知列表 */
  async loadNotifications(): Promise<void> {
    try {
      const res = await HttpUtils.get('/notifications');
      const code = res['code' as keyof Object] as number;
      if (code === 200) {
        const data = res['data' as keyof Object] as Record<string, Object>;
        this.notifications = (data['notifications'] as NotificationItem[]) || [];
        this.unreadCount = (data['unread_count'] as number) || 0;
      }
    } catch (err) {
      console.error('[NotificationPage] 加载失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  /** 全部标记已读 */
  async markAllRead(): Promise<void> {
    try {
      await HttpUtils.put('/notifications/read-all', {});
      this.loadNotifications();
    } catch (err) {
      console.error('[NotificationPage] 标记已读失败:', JSON.stringify(err));
    }
  }

  /** 格式化时间戳为简洁格式 */
  private formatTime(dateStr: string): string {
    if (!dateStr || dateStr.length < 10) return '';
    const datePart = dateStr.substring(0, 10);
    const timePart = dateStr.length > 16 ? dateStr.substring(11, 16) : '';
    return datePart + ' ' + timePart;
  }

  /** 获取通知图标 */
  private getTypeIcon(type: string): string {
    if (type === 'schedule') {
      return '\uD83D\uDCC5';
    }
    return '\uD83D\uDD14';
  }

  build() {
    Column() {
      // ========== 顶部导航栏 ==========
      Row() {
        Text('\u2190')
          .fontSize(22)
          .fontColor(Theme.TEXT_PRIMARY)
          .onClick(() => router.back())
          .padding({ right: 12 })

        Text('\u901A\u77E5')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT_PRIMARY)
          .layoutWeight(1)

        if (this.unreadCount > 0) {
          Text('\u5168\u90E8\u5DF2\u8BFB')
            .fontSize(14)
            .fontColor(Theme.PRIMARY)
            .onClick(() => this.markAllRead())
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 50, bottom: 12 })

      // ========== 通知列表 ==========
      if (this.isLoading) {
        Column() {
          Text('\u52A0\u8F7D\u4E2D...')
            .fontSize(14)
            .fontColor(Theme.TEXT_SECONDARY)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .width('100%')
      } else if (this.notifications.length === 0) {
        Column() {
          Text('\uD83D\uDD14')
            .fontSize(48)
            .margin({ bottom: 12 })
          Text('\u6682\u65E0\u901A\u77E5')
            .fontSize(15)
            .fontColor(Theme.TEXT_SECONDARY)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .width('100%')
      } else {
        Scroll() {
          Column() {
            ForEach(this.notifications, (item: NotificationItem) => {
              Row() {
                // 类型图标
                Text(this.getTypeIcon(item.type))
                  .fontSize(24)
                  .margin({ right: 12 })

                // 通知内容
                Column() {
                  Row() {
                    Text(item.title)
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Theme.TEXT_PRIMARY)
                      .layoutWeight(1)

                    if (item.is_read === 0) {
                      Column()
                        .width(8)
                        .height(8)
                        .borderRadius(4)
                        .backgroundColor(Theme.DANGER)
                        .margin({ left: 6 })
                    }
                  }
                  .width('100%')
                  .alignItems(VerticalAlign.Center)

                  Text(item.content)
                    .fontSize(13)
                    .fontColor(Theme.TEXT_SECONDARY)
                    .margin({ top: 4 })
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })

                  Text(this.formatTime(item.created_at))
                    .fontSize(11)
                    .fontColor(Theme.TEXT_LIGHT)
                    .margin({ top: 6 })
                }
                .layoutWeight(1)
              }
              .width('100%')
              .padding(16)
              .alignItems(VerticalAlign.Top)

              Divider().color(Theme.DIVIDER).strokeWidth(0.5).margin({ left: 52 })
            })
          }
          .width('90%')
          .borderRadius(14)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 4, color: Theme.SHADOW_LIGHT, offsetX: 0, offsetY: 1 })
          .margin({ top: 4, bottom: 24 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.PRIMARY_BG)
  }
}
