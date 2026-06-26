/**
 * 注册页 — 暮光韵律暗色主题
 * 功能：创建新账户，注册后自动登录
 */

import { HttpUtils } from '../common/HttpUtils';
import { Auth } from '../common/Auth';
import { Theme } from '../common/Theme';
import { router } from '@kit.ArkUI';

@Entry
@Component
struct RegisterPage {
  @State username: string = '';
  @State password: string = '';
  @State confirmPassword: string = '';
  @State isLoading: boolean = false;
  @State errorMsg: string = '';

  async doRegister(): Promise<void> {
    if (this.username.length === 0) { this.errorMsg = '请输入账号'; return; }
    if (this.username.length < 2) { this.errorMsg = '账号至少2个字符'; return; }
    if (this.password.length < 6) { this.errorMsg = '密码至少6位'; return; }
    if (this.password !== this.confirmPassword) { this.errorMsg = '两次密码不一致'; return; }

    this.isLoading = true;
    this.errorMsg = '';
    try {
      const body: Record<string, Object | null> = {};
      body['username'] = this.username;
      body['password'] = this.password;
      const res = await HttpUtils.post('/auth/register', body);
      if (res['code' as keyof Object] === 201) {
        const data = res['data' as keyof Object] as Record<string, Object>;
        Auth.login(data['token'] as string, (data['user'] as Record<string, Object>)['username'] as string);
        router.replaceUrl({ url: 'pages/SchedulePage' });
      } else {
        this.errorMsg = (res['message' as keyof Object] as string) || '注册失败';
      }
    } catch (err) {
      this.errorMsg = '网络连接失败';
      console.error('[RegisterPage] 注册失败:', JSON.stringify(err));
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column() {
      // 顶部导航
      Row() {
        Text('返回').fontSize(17).fontWeight(FontWeight.Medium)
          .fontColor(Theme.DAWN_GOLD)
          .onClick(() => { router.replaceUrl({ url: 'pages/LoginPage' }); })
        Blank().layoutWeight(1)
        Text('×').fontSize(32).fontColor(Theme.TEXT_MUTED)
          .onClick(() => { router.replaceUrl({ url: 'pages/SchedulePage' }); })
      }
      .width('100%').padding({ left: 20, right: 20, top: 50 })

      // 标题
      Text('创建账号')
        .fontSize(32).fontWeight(FontWeight.Bold)
        .fontColor(Theme.MOON_WHITE)
        .margin({ top: 24, bottom: 40 })

      // 账号输入
      TextInput({ text: this.username, placeholder: '账号 (2-20个字符)' })
        .fontSize(16).height(56).borderRadius(14)
        .backgroundColor(Theme.SURFACE_LIGHT)
        .fontColor(Theme.MOON_WHITE)
        .padding({ left: 18, right: 18 }).width('85%')
        .onChange((value: string) => { this.username = value; this.errorMsg = ''; })

      // 密码输入
      TextInput({ text: this.password, placeholder: '密码 (至少6位)' })
        .fontSize(16).type(InputType.Password)
        .height(56).borderRadius(14)
        .backgroundColor(Theme.SURFACE_LIGHT)
        .fontColor(Theme.MOON_WHITE)
        .padding({ left: 18, right: 18 }).width('85%')
        .margin({ top: 16 })
        .onChange((value: string) => { this.password = value; this.errorMsg = ''; })

      // 确认密码
      TextInput({ text: this.confirmPassword, placeholder: '确认密码' })
        .fontSize(16).type(InputType.Password)
        .height(56).borderRadius(14)
        .backgroundColor(Theme.SURFACE_LIGHT)
        .fontColor(Theme.MOON_WHITE)
        .padding({ left: 18, right: 18 }).width('85%')
        .margin({ top: 16 })
        .onChange((value: string) => { this.confirmPassword = value; this.errorMsg = ''; })

      // 错误提示
      if (this.errorMsg.length > 0) {
        Text(this.errorMsg).fontSize(13).fontColor(Theme.DANGER).margin({ top: 12 })
      }

      // 注册按钮
      Button(this.isLoading ? '注册中...' : '注册')
        .width('85%').height(56).fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TWILIGHT_DEEP)
        .borderRadius(14)
        .backgroundColor(Theme.DAWN_GOLD)
        .margin({ top: 36 })
        .enabled(!this.isLoading)
        .opacity(this.isLoading ? 0.7 : 1)
        .onClick(() => this.doRegister())

      // 已有账号链接
      Row() {
        Text('已有账号？').fontSize(14).fontColor(Theme.TEXT_MUTED)
        Text('去登录').fontSize(14).fontColor(Theme.DAWN_GOLD)
          .fontWeight(FontWeight.Medium)
          .onClick(() => { router.replaceUrl({ url: 'pages/LoginPage' }); })
      }
      .margin({ top: 20 })

      Blank().layoutWeight(1)

      // 底部协议
      Row() {
        Text('注册即代表同意 ').fontSize(13).fontColor(Theme.TEXT_MUTED)
        Text('伴时').fontSize(13).fontColor(Theme.DAWN_GOLD)
        Text(' 用户协议、隐私政策').fontSize(13).fontColor(Theme.TEXT_MUTED)
      }
      .margin({ bottom: 44 })
    }
    .width('100%').height('100%')
    .backgroundColor(Theme.TWILIGHT_DEEP)
  }
}
