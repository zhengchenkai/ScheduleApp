/**
 * 分析页 — 作息统计 + 优化建议
 * 数据来源：GET /api/stats/rhythm + GET /api/suggestions + GET /api/goal-checkins/stats
 */

import { HttpUtils } from '../common/HttpUtils';
import { Theme } from '../common/Theme';
import { router } from '@kit.ArkUI';

interface Suggestion {
  category: string;
  suggestion: string;
  severity: string;
}

@Entry
@Component
struct StatsPage {
  @State isLoading: boolean = true;
  @State rhythmData: Record<string, Object> = {};
  @State suggestions: Array<Suggestion> = [];
  @State currentMonth: string = '';
  @State goalStats: Array<Record<string, Object>> = [];
  @State summary: Record<string, Object> = {};
  @State daysInMonth: number = 30;
  @State totalEvents: number = 0;
  @State completedEvents: number = 0;

  aboutToAppear(): void {
    const now = new Date();
    this.currentMonth = now.getFullYear() + '-' +
      String(now.getMonth() + 1).padStart(2, '0');
  }

  onPageShow(): void {
    this.loadAll();
  }

  async loadAll(): Promise<void> {
    this.isLoading = true;
    try {
      const allResults = await Promise.all([
        HttpUtils.get('/stats/rhythm?month=' + this.currentMonth),
        HttpUtils.get('/suggestions'),
        HttpUtils.get('/goal-checkins/stats?month=' + this.currentMonth),
        HttpUtils.get('/events?month=' + this.currentMonth)
      ]);
      const rhythmRes = allResults[0];
      const sugRes = allResults[1];
      const statsRes = allResults[2];
      const eventsRes = allResults[3];

      if (rhythmRes['code' as keyof Object] === 200) {
        this.rhythmData = rhythmRes['data' as keyof Object] as Record<string, Object>;
      }
      if (sugRes['code' as keyof Object] === 200) {
        const data = sugRes['data' as keyof Object] as Record<string, Object>;
        this.suggestions = (data['suggestions'] as Array<Suggestion>) || [];
      }
      if (statsRes['code' as keyof Object] === 200) {
        const d = statsRes['data' as keyof Object] as Record<string, Object>;
        this.goalStats = (d['goals'] as Array<Record<string, Object>>) || [];
        this.summary = (d['summary'] as Record<string, Object>) || {};
        this.daysInMonth = (d['days_in_month'] as number) || 30;
      }
      if (eventsRes['code' as keyof Object] === 200) {
        const events = eventsRes['data' as keyof Object] as Array<Record<string, Object>>;
        this.totalEvents = events.length;
        this.completedEvents = events.filter(e => e['is_completed'] === 1).length;
      }
    } catch (err) {
      console.error('[StatsPage] 加载失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  goTo(url: string): void {
    router.replaceUrl({ url: url });
  }

  getCompletionRate(): number {
    if (this.totalEvents === 0) return 0;
    return Math.round(this.completedEvents / this.totalEvents * 100);
  }

  getCheckinRate(): number {
    const today = this.summary['today_checkins'] as number || 0;
    const total = this.summary['total_active_goals'] as number || 0;
    if (total === 0) return 0;
    return Math.round(today / total * 100);
  }

  getSeverityColor(severity: string): string {
    switch (severity) {
      case 'good': return Theme.SUCCESS;
      case 'warning': return Theme.DANGER;
      default: return Theme.DAWN_GOLD;
    }
  }

  getCategoryLabel(category: string): string {
    switch (category) {
      case 'sleep': return '💤 睡眠';
      case 'wake': return '☀ 起床';
      case 'nap': return '☕ 午休';
      case 'study': return '📖 学习';
      case 'rhythm': return '🔄 节律';
      default: return '📋 建议';
    }
  }

  build() {
    Column() {
      // ====== 顶部 ======
      Column() {
        Row().width('100%').height(28)
        Row() {
          Text('‹').fontSize(24).fontColor(Theme.TEXT_MUTED).padding(8)
            .onClick(() => {
              const parts = this.currentMonth.split('-');
              let y = parseInt(parts[0]); let m = parseInt(parts[1]) - 1;
              if (m === 0) { y--; m = 12; }
              this.currentMonth = y + '-' + String(m).padStart(2, '0');
              this.loadAll();
            })
          Blank().layoutWeight(1)
          Text(this.currentMonth).fontSize(18).fontWeight(FontWeight.Bold)
            .fontColor(Theme.MOON_WHITE)
          Blank().layoutWeight(1)
          Text('›').fontSize(24).fontColor(Theme.TEXT_MUTED).padding(8)
            .onClick(() => {
              const parts = this.currentMonth.split('-');
              let y = parseInt(parts[0]); let m = parseInt(parts[1]) + 1;
              if (m > 12) { y++; m = 1; }
              this.currentMonth = y + '-' + String(m).padStart(2, '0');
              this.loadAll();
            })
        }
        .width('100%').padding({ left: 8, right: 8, bottom: 8 })
      }
      .width('100%').backgroundColor(Theme.TWILIGHT_CARD)

      Divider().color(Theme.CARD_BORDER).strokeWidth(0.5)

      if (this.isLoading) {
        Column() {
          LoadingProgress().width(40).height(40).color(Theme.DAWN_GOLD)
        }
        .layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            // ====== 评分总览 ======
            Row() {
              Column().width(3).height(16)
                .backgroundColor(Theme.DAWN_GOLD).borderRadius(2)
                .margin({ right: 8 })
              Text('作息总览').fontSize(15).fontWeight(FontWeight.Bold)
                .fontColor(Theme.MOON_WHITE)
            }
            .width('90%').margin({ top: 16, bottom: 8 })

            Column() {
              Row() {
                // 规律性评分
                Column() {
                  Text((this.rhythmData['rhythm_score'] as string) || '--')
                    .fontSize(32).fontWeight(FontWeight.Bold)
                    .fontColor(Theme.DAWN_GOLD)
                  Text('规律性评分').fontSize(11)
                    .fontColor(Theme.TEXT_MUTED).margin({ top: 4 })
                }
                .layoutWeight(1).alignItems(HorizontalAlign.Center)

                Divider().vertical(true).height(40).color(Theme.CARD_BORDER)

                // 平均睡眠
                Column() {
                  Text(((this.rhythmData['avg_duration_hours'] as number) || 0) + 'h')
                    .fontSize(32).fontWeight(FontWeight.Bold)
                    .fontColor(Theme.MOON_WHITE)
                  Text('平均睡眠').fontSize(11)
                    .fontColor(Theme.TEXT_MUTED).margin({ top: 4 })
                }
                .layoutWeight(1).alignItems(HorizontalAlign.Center)

                Divider().vertical(true).height(40).color(Theme.CARD_BORDER)

                // 打卡天数
                Column() {
                  Text((this.summary['checkin_days'] || 0).toString())
                    .fontSize(32).fontWeight(FontWeight.Bold)
                    .fontColor(Theme.MORNING_SKY)
                  Text('打卡天数').fontSize(11)
                    .fontColor(Theme.TEXT_MUTED).margin({ top: 4 })
                }
                .layoutWeight(1).alignItems(HorizontalAlign.Center)
              }
              .width('100%').padding({ top: 16, bottom: 16 })
            }
            .width('90%').borderRadius(14)
            .backgroundColor(Theme.TWILIGHT_CARD)
            .border({ width: 1, color: Theme.CARD_BORDER })

            // ====== 平均入睡/起床 ======
            if (this.rhythmData['avg_sleep_time']) {
              Row() {
                Column().width(3).height(16)
                  .backgroundColor(Theme.DUSK_ROSE).borderRadius(2)
                  .margin({ right: 8 })
                Text('睡眠节律').fontSize(15).fontWeight(FontWeight.Bold)
                  .fontColor(Theme.MOON_WHITE)
              }
              .width('90%').margin({ top: 16, bottom: 8 })

              Column() {
                Row() {
                  Column() {
                    Text('🌙 平均入睡').fontSize(12).fontColor(Theme.TEXT_MUTED)
                    Text(this.rhythmData['avg_sleep_time'] as string)
                      .fontSize(22).fontWeight(FontWeight.Bold)
                      .fontColor(Theme.DUSK_ROSE).margin({ top: 4 })
                  }
                  .layoutWeight(1).alignItems(HorizontalAlign.Center)

                  Column() {
                    Text('☀ 平均起床').fontSize(12).fontColor(Theme.TEXT_MUTED)
                    Text(this.rhythmData['avg_wake_time'] as string)
                      .fontSize(22).fontWeight(FontWeight.Bold)
                      .fontColor(Theme.MORNING_SKY).margin({ top: 4 })
                  }
                  .layoutWeight(1).alignItems(HorizontalAlign.Center)
                }
                .width('100%')
                // 睡眠时长条形指示
                Row() {
                  Text('睡眠')
                    .fontSize(12).fontColor(Theme.TEXT_MUTED).width(36)
                  Row()
                    .width(Math.min(100, ((this.rhythmData['avg_duration_min'] as number) || 0) / 480 * 100) + '%')
                    .height(8).borderRadius(4)
                    .backgroundColor(Theme.DUSK_ROSE)
                }
                .width('100%').margin({ top: 12 })
                .alignItems(VerticalAlign.Center)
              }
              .width('90%').padding(16).borderRadius(14)
              .backgroundColor(Theme.TWILIGHT_CARD)
              .border({ width: 1, color: Theme.CARD_BORDER })
            }

            // ====== 优化建议 ======
            if (this.suggestions.length > 0) {
              Row() {
                Column().width(3).height(16)
                  .backgroundColor(Theme.MORNING_SKY).borderRadius(2)
                  .margin({ right: 8 })
                Text('优化建议').fontSize(15).fontWeight(FontWeight.Bold)
                  .fontColor(Theme.MOON_WHITE)
              }
              .width('90%').margin({ top: 16, bottom: 8 })

              Column() {
                ForEach(this.suggestions, (s: Suggestion) => {
                  Row() {
                    Column().width(3).height('100%')
                      .backgroundColor(this.getSeverityColor(s.severity))
                      .borderRadius(2).margin({ right: 10 })

                    Column() {
                      Text(this.getCategoryLabel(s.category))
                        .fontSize(11).fontColor(Theme.DAWN_GOLD)
                        .margin({ bottom: 4 })
                      Text(s.suggestion)
                        .fontSize(13).fontColor(Theme.MOON_WHITE)
                        .lineHeight(20)
                    }
                    .layoutWeight(1).alignItems(HorizontalAlign.Start)
                  }
                  .width('100%').padding({ top: 12, bottom: 12 })
                  .alignItems(VerticalAlign.Top)
                })
              }
              .width('90%').padding(16).borderRadius(14)
              .backgroundColor(Theme.TWILIGHT_CARD)
              .border({ width: 1, color: Theme.CARD_BORDER })
            }

            // ====== 打卡详情 ======
            if (this.goalStats.length > 0) {
              Row() {
                Column().width(3).height(16)
                  .backgroundColor(Theme.DAWN_GOLD).borderRadius(2)
                  .margin({ right: 8 })
                Text('打卡详情').fontSize(15).fontWeight(FontWeight.Bold)
                  .fontColor(Theme.MOON_WHITE)
              }
              .width('90%').margin({ top: 16, bottom: 8 })

              Column() {
                ForEach(this.goalStats, (item: Record<string, Object>) => {
                  Row() {
                    Text(item['goal_icon'] as string || '⏰').fontSize(18).width(32)
                    Column() {
                      Text(item['goal_name'] as string).fontSize(14)
                        .fontColor(Theme.MOON_WHITE)
                      Row()
                        .width(((item['completion_rate'] as number) || 0) + '%')
                        .height(6).borderRadius(3)
                        .backgroundColor(item['goal_color'] as string)
                    }
                    .layoutWeight(1).margin({ left: 10 })
                    .alignItems(HorizontalAlign.Start)
                    Text(((item['completion_rate'] as number) || 0) + '%')
                      .fontSize(13).fontWeight(FontWeight.Medium)
                      .fontColor(Theme.DAWN_GOLD).width(40)
                      .textAlign(TextAlign.End)
                  }
                  .width('100%').padding({ top: 8, bottom: 8 })
                  .alignItems(VerticalAlign.Center)
                })
              }
              .width('90%').padding(12).margin({ bottom: 80 })
              .borderRadius(14)
              .backgroundColor(Theme.TWILIGHT_CARD)
              .border({ width: 1, color: Theme.CARD_BORDER })
            }
          }
          .width('100%')
        }
        .layoutWeight(1).width('100%')
        .backgroundColor(Theme.TWILIGHT_DEEP)
        .scrollBar(BarState.Off)
      }

      // ====== 底部导航 ======
      Row() {
        Column() {
          Column().width('100%').height(6)
          Text('首页').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/SchedulePage'))

        Column() {
          Column().width('100%').height(6).alignItems(HorizontalAlign.Center)
          Circle({ width: 4, height: 4 }).fill(Theme.DAWN_GOLD)
          Text('分析').fontSize(11).fontWeight(FontWeight.Medium)
            .fontColor(Theme.DAWN_GOLD).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => {})

        Column() {
          Column().width('100%').height(6)
          Text('打卡').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/CheckinPage'))

        Column() {
          Column().width('100%').height(6)
          Text('睡眠').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/SleepPage'))

        Column() {
          Column().width('100%').height(6)
          Text('我的').fontSize(11).fontColor(Theme.TEXT_MUTED).margin({ top: 2 })
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center).padding({ top: 8, bottom: 8 })
        .onClick(() => this.goTo('pages/ProfilePage'))
      }
      .width('100%').backgroundColor(Theme.TWILIGHT_CARD)
      .border({ width: { top: 0.5 }, color: Theme.CARD_BORDER })
    }
    .width('100%').height('100%')
    .backgroundColor(Theme.TWILIGHT_DEEP)
  }
}
