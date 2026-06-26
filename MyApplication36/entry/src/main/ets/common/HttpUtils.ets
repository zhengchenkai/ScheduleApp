/**
 * HTTP 网络请求工具类
 * 封装 @kit.NetworkKit 的 GET/POST/PUT/DELETE 请求
 * 支持 Authorization token 自动附加
 */

import { http } from '@kit.NetworkKit';
import { ApiConfig } from './ApiConfig';

export class HttpUtils {

  /** 获取请求头，自动附加 token */
  private static getHeaders(): Record<string, string> {
    const headers: Record<string, string> = { 'Content-Type': 'application/json' };
    const token: string = AppStorage.get<string>('authToken') || '';
    if (token.length > 0) {
      headers['Authorization'] = 'Bearer ' + token;
    }
    return headers;
  }

  /** GET 请求 */
  static async get(path: string): Promise<Record<string, Object>> {
    const request = http.createHttp();
    try {
      const response = await request.request(
        ApiConfig.BASE_URL + path,
        {
          method: http.RequestMethod.GET,
          header: HttpUtils.getHeaders(),
          expectDataType: http.HttpDataType.STRING
        }
      );
      return JSON.parse(response.result as string) as Record<string, Object>;
    } finally {
      request.destroy();
    }
  }

  /** POST 请求 */
  static async post(path: string, data: Record<string, Object | null>): Promise<Record<string, Object>> {
    const request = http.createHttp();
    try {
      const response = await request.request(
        ApiConfig.BASE_URL + path,
        {
          method: http.RequestMethod.POST,
          header: HttpUtils.getHeaders(),
          extraData: JSON.stringify(data),
          expectDataType: http.HttpDataType.STRING
        }
      );
      return JSON.parse(response.result as string) as Record<string, Object>;
    } finally {
      request.destroy();
    }
  }

  /** PUT 请求 */
  static async put(path: string, data: Record<string, Object | null>): Promise<Record<string, Object>> {
    const request = http.createHttp();
    try {
      const response = await request.request(
        ApiConfig.BASE_URL + path,
        {
          method: http.RequestMethod.PUT,
          header: HttpUtils.getHeaders(),
          extraData: JSON.stringify(data),
          expectDataType: http.HttpDataType.STRING
        }
      );
      return JSON.parse(response.result as string) as Record<string, Object>;
    } finally {
      request.destroy();
    }
  }

  /** DELETE 请求 */
  static async del(path: string): Promise<Record<string, Object>> {
    const request = http.createHttp();
    try {
      const response = await request.request(
        ApiConfig.BASE_URL + path,
        {
          method: http.RequestMethod.DELETE,
          header: HttpUtils.getHeaders(),
          expectDataType: http.HttpDataType.STRING
        }
      );
      return JSON.parse(response.result as string) as Record<string, Object>;
    } finally {
      request.destroy();
    }
  }
}
