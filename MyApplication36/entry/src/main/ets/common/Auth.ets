/**
 * 认证工具类
 * 管理登录状态：token 存取、登录/登出
 */

import { HttpUtils } from './HttpUtils';

export class Auth {

  /** 登录成功后存储 token 和用户名 */
  static login(token: string, username: string): void {
    AppStorage.setOrCreate<string>('authToken', token);
    AppStorage.setOrCreate<string>('authUsername', username);
    AppStorage.setOrCreate<boolean>('isLoggedIn', true);
  }

  /** 登出，清除 token 和用户信息 */
  static async logout(): Promise<void> {
    try {
      await HttpUtils.post('/auth/logout', {});
    } catch (err) {
      console.error('[Auth] 登出请求失败:', JSON.stringify(err));
    }
    AppStorage.setOrCreate<string>('authToken', '');
    AppStorage.setOrCreate<string>('authUsername', '');
    AppStorage.setOrCreate<boolean>('isLoggedIn', false);
  }

  /** 是否已登录 */
  static isLoggedIn(): boolean {
    return AppStorage.get<boolean>('isLoggedIn') || false;
  }

  /** 获取用户名 */
  static getUsername(): string {
    return AppStorage.get<string>('authUsername') || '';
  }

  /** 获取 token */
  static getToken(): string {
    return AppStorage.get<string>('authToken') || '';
  }
}
