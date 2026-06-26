/**
 * 登录页 — 暮光韵律暗色主题
 * 功能：账号密码登录、跳转注册、跳过登录
 */

import { HttpUtils } from '../common/HttpUtils';
import { Auth } from '../common/Auth';
import { Theme } from '../common/Theme';
import { router } from '@kit.ArkUI';

@Entry
@Component
struct LoginPage {
  @State username: string = '';
  @State password: string = '';
  @State isLoading: boolean = false;
  @State errorMsg: string = '';

  async doLogin(): Promise<void> {
    if (this.username.length === 0 || this.password.length === 0) {
      this.errorMsg = '请输入账号和密码';
      return;
    }
    this.isLoading = true;
    this.errorMsg = '';
    try {
      const body: Record<string, Object | null> = {};
      body['username'] = this.username;
      body['password'] = this.password;
      const res = await HttpUtils.post('/auth/login', body);
      if (res['code' as keyof Object] === 200) {
        const data = res['data' as keyof Object] as Record<string, Object>;
        Auth.login(data['token'] as string, (data['user'] as Record<string, Object>)['username'] as string);
        router.replaceUrl({ url: 'pages/SchedulePage' });
      } else {
        this.errorMsg = (res['message' as keyof Object] as string) || '登录失败';
      }
    } catch (err) {
      this.errorMsg = '网络连接失败';
      console.error('[LoginPage] 登录失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  skipLogin(): void {
    router.replaceUrl({ url: 'pages/SchedulePage' });
  }

  build() {
    Column() {
      // 顶部导航
      Row() {
        Text('注册')
          .fontSize(17).fontWeight(FontWeight.Medium)
          .fontColor(Theme.DAWN_GOLD)
          .onClick(() => { router.replaceUrl({ url: 'pages/RegisterPage' }); })
        Blank().layoutWeight(1)
        Text('×').fontSize(32).fontColor(Theme.TEXT_MUTED)
          .onClick(() => this.skipLogin())
      }
      .width('100%').padding({ left: 20, right: 20, top: 50 })

      // Logo
      Image($r('app.media.logo'))
        .width(260).height(260)
        .objectFit(ImageFit.Contain)
        .margin({ top: 10, bottom: 36 })

      // 账号输入
      TextInput({ text: this.username, placeholder: '账号' })
        .fontSize(16).height(56).borderRadius(14)
        .backgroundColor(Theme.SURFACE_LIGHT)
        .fontColor(Theme.MOON_WHITE)
        .padding({ left: 18, right: 18 }).width('85%')
        .onChange((value: string) => { this.username = value; this.errorMsg = ''; })

      // 密码输入
      TextInput({ text: this.password, placeholder: '密码' })
        .fontSize(16).type(InputType.Password)
        .height(56).borderRadius(14)
        .backgroundColor(Theme.SURFACE_LIGHT)
        .fontColor(Theme.MOON_WHITE)
        .padding({ left: 18, right: 18 }).width('85%')
        .margin({ top: 16 })
        .onChange((value: string) => { this.password = value; this.errorMsg = ''; })

      // 错误提示
      if (this.errorMsg.length > 0) {
        Text(this.errorMsg).fontSize(13).fontColor(Theme.DANGER).margin({ top: 12 })
      }

      // 登录按钮
      Button(this.isLoading ? '登录中...' : '登录')
        .width('85%').height(56).fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TWILIGHT_DEEP)
        .borderRadius(14)
        .backgroundColor(Theme.DAWN_GOLD)
        .margin({ top: 36 })
        .enabled(!this.isLoading)
        .opacity(this.isLoading ? 0.7 : 1)
        .onClick(() => this.doLogin())

      Blank().layoutWeight(1)

      // 底部协议
      Row() {
        Text('登录即代表同意 ').fontSize(13).fontColor(Theme.TEXT_MUTED)
        Text('伴时').fontSize(13).fontColor(Theme.DAWN_GOLD)
        Text(' 用户协议、隐私政策').fontSize(13).fontColor(Theme.TEXT_MUTED)
      }
      .margin({ bottom: 44 })
    }
    .width('100%').height('100%')
    .backgroundColor(Theme.TWILIGHT_DEEP)
  }
}
