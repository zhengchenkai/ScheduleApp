/**
 * API 配置常量
 * BASE_URL：后端服务基础地址
 * 模拟器用 10.0.2.2 映射宿主机 localhost
 * 真机调试请替换为电脑局域网 IP（如 192.168.1.xxx）
 */
export class ApiConfig {
  static readonly BASE_URL: string = 'http://10.0.2.2:3000/api';
}
