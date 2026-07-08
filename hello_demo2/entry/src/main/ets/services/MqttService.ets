import { MqttAsync, MqttClient, MqttConnectOptions, MqttResponse, MqttPublishOptions, MqttSubscribeOptions, MqttQos, MqttMessage } from '@ohos/mqtt';

// 重新导出MqttMessage，方便其他模块使用
export { MqttMessage } from '@ohos/mqtt';

// ===================== 【配置 - 已填写你的账号密码】 =====================
const CONFIG_BROKER: string = "tcp://120.46.200.47:1883";
const CONFIG_USERNAME: string = "pet_device";
const CONFIG_PASSWORD: string = "12345678";

// ===================== 【连接状态枚举】 =====================
export enum MqttConnectionStatus {
  DISCONNECTED = "未连接",
  CONNECTING = "连接中...",
  CONNECTED = "已连接",
  FAILED = "连接失败"
}

// ===================== 【消息回调类型定义】 =====================
export type MqttMessageCallback = (message: MqttMessage) => void;

// ===================== 【核心连接代码】 =====================
export class MqttService {
  private static instance: MqttService | null = null;
  private mqttClient: MqttClient | null = null;  // ✅ 使用 MqttClient 类型
  private _status: MqttConnectionStatus = MqttConnectionStatus.DISCONNECTED;
  private _errorMessage: string = '';
  private messageCallback: MqttMessageCallback | null = null; // 消息回调函数

  // 单例模式
  public static getInstance(): MqttService {
    if (!MqttService.instance) {
      MqttService.instance = new MqttService();
    }
    return MqttService.instance;
  }

  // 获取当前状态
  public get status(): MqttConnectionStatus {
    return this._status;
  }

  // 获取错误信息
  public get errorMessage(): string {
    return this._errorMessage;
  }

  // 连接
  public async connect(): Promise<boolean> {
    // 如果已经连接，直接返回成功
    if (this._status === MqttConnectionStatus.CONNECTED) {
      console.log('✅ MQTT已连接，跳过重复连接');
      return true;
    }
    
    // 如果正在连接中，等待连接完成
    if (this._status === MqttConnectionStatus.CONNECTING) {
      console.log('⏳ MQTT正在连接中，请稍候...');
      return false;
    }
    
    try {
      this._status = MqttConnectionStatus.CONNECTING;
      this._errorMessage = '';
      console.log('🔄 开始连接 MQTT...');

      // ==================== 关键检查 1：MqttAsync 是否可用 ====================
      console.log('📦 检查 MqttAsync 是否可用...');
      if (MqttAsync === undefined || MqttAsync === null) {
        const errorMsg = 'MqttAsync 未定义，可能原因：\n1. 模拟器不支持 @ohos/mqtt 库\n2. 请在真机上测试\n3. 或检查库是否正确安装';
        this._status = MqttConnectionStatus.FAILED;
        this._errorMessage = errorMsg;
        console.error('❌', errorMsg);
        throw new Error(errorMsg);
      }
      console.log('✅ MqttAsync 可用');

      // ==================== 关键检查 2：createMqtt 方法是否存在 ====================
      console.log('📦 检查 createMqtt 方法...');
      if (typeof MqttAsync.createMqtt !== 'function') {
        const errorMsg = 'MqttAsync.createMqtt 方法不存在';
        this._status = MqttConnectionStatus.FAILED;
        this._errorMessage = errorMsg;
        console.error('❌', errorMsg);
        throw new Error(errorMsg);
      }
      console.log('✅ createMqtt 方法存在');

      // ==================== 创建客户端 ====================
      const clientId = `app_${Date.now()}`;
      console.log('📦 创建 MQTT 客户端...');
      console.log('   - Broker:', CONFIG_BROKER);
      console.log('   - ClientId:', clientId);
      
      // ✅ 正确：createMqtt 返回 MqttClient 类型
      this.mqttClient = MqttAsync.createMqtt({
        url: CONFIG_BROKER,
        clientId: clientId,
        persistenceType: 1  // 1 = 内存持久化
      });

      // ==================== 关键检查 3：客户端是否创建成功 ====================
      if (!this.mqttClient) {
        const errorMsg = '创建 MQTT 客户端失败：MqttAsync.createMqtt 返回 null\n可能原因：模拟器不支持该库，请在真机上测试';
        this._status = MqttConnectionStatus.FAILED;
        this._errorMessage = errorMsg;
        console.error('❌', errorMsg);
        return false;
      }
      console.log('✅ MQTT 客户端创建成功');

      // ==================== 设置消息监听器（在connect之前） ====================
      console.log('📡 设置消息监听器...');
      this.setupMessageListener();

      // ==================== 连接服务器 ====================
      console.log('🔗 开始连接服务器...');
      
      await new Promise<void>((resolve, reject) => {
        const connectOptions: MqttConnectOptions = {
          userName: CONFIG_USERNAME,
          password: CONFIG_PASSWORD,
          keepAliveInterval: 60,
          connectTimeout: 30,
          cleanSession: true
        };
        
        console.log('   - 用户名:', CONFIG_USERNAME);
        console.log('   - 密码:', CONFIG_PASSWORD);
        console.log('   - 超时时间: 30秒');
        console.log('   - 心跳间隔: 60秒');
        
        // ✅ 正确：使用 MqttClient 的 connect 方法
        this.mqttClient!.connect(connectOptions, (err: Error | null, data: MqttResponse) => {
          if (err) {
            const errMsg = err.message || '连接失败';
            this._status = MqttConnectionStatus.FAILED;
            this._errorMessage = `连接失败: ${errMsg}`;
            console.error("❌ 连接失败:", err);
            reject(new Error(errMsg));
          } else {
            this._status = MqttConnectionStatus.CONNECTED;
            console.log("✅ 连接 EMQX 成功！");
            console.log("   - 服务器响应:", JSON.stringify(data));
            resolve();
          }
        });
      });

      return true;

    } catch (error) {
      this._status = MqttConnectionStatus.FAILED;
      const errorMsg = error instanceof Error ? error.message : String(error);
      if (!this._errorMessage) {
        this._errorMessage = `连接异常: ${errorMsg}`;
      }
      console.error("❌ 连接异常:", error);
      return false;
    }
  }

  // 设置消息回调函数
  public setMessageCallback(callback: MqttMessageCallback): void {
    this.messageCallback = callback;
    console.log('[MqttService] 消息回调函数已设置');
  }

  // 设置消息监听器
  private setupMessageListener(): void {
    if (!this.mqttClient) {
      console.error('[MqttService] mqttClient为空，无法设置消息监听器');
      return;
    }

    try {
      // 使用messageArrived方法监听消息
      this.mqttClient.messageArrived((err: Error | null, data: MqttMessage) => {
        if (err) {
          console.error('[MqttService] 接收消息错误:', err);
          return;
        }
        
        console.log('[MqttService] 收到消息:', JSON.stringify(data));
        
        if (this.messageCallback && data) {
          this.messageCallback(data);
        }
      });
      
      console.log('[MqttService] 消息监听器设置成功');
    } catch (error) {
      console.error('[MqttService] 设置消息监听器失败:', error);
    }
  }

  // 断开
  public disconnect(): void {
    if (this.mqttClient) {
      try {
        console.log('🔌 断开 MQTT 连接...');
        // ✅ 正确：使用 MqttClient 的 disconnect 方法
        this.mqttClient.disconnect();
        console.log('✅ 已断开 MQTT 连接');
      } catch (error) {
        console.error('❌ 断开连接失败:', error);
      } finally {
        this.mqttClient = null;
        this._status = MqttConnectionStatus.DISCONNECTED;
        this._errorMessage = '';
      }
    }
  }

  // 检查是否已连接
  public isConnected(): boolean {
    return this._status === MqttConnectionStatus.CONNECTED;
  }

  // 发布消息到指定主题
  public async publish(topic: string, message: string, qos: MqttQos = 1): Promise<boolean> {
    if (!this.mqttClient || this._status !== MqttConnectionStatus.CONNECTED) {
      console.error('[MqttService] 未连接，无法发布消息');
      return false;
    }

    try {
      console.log('[MqttService] 发布消息到主题:', topic);
      console.log('[MqttService] 消息内容:', message);
      
      await new Promise<void>((resolve, reject) => {
        const publishOptions: MqttPublishOptions = {
          topic: topic,
          qos: qos,
          payload: message
        };
        this.mqttClient!.publish(publishOptions, (err: Error | null, data: MqttResponse) => {
          if (err) {
            console.error('[MqttService] 发布消息失败:', err);
            reject(err);
          } else {
            console.log('[MqttService] 消息发布成功');
            resolve();
          }
        });
      });
      
      return true;
    } catch (error) {
      console.error('[MqttService] 发布消息异常:', error);
      return false;
    }
  }

  // 订阅主题
  public async subscribe(topic: string, qos: MqttQos = 1): Promise<boolean> {
    if (!this.mqttClient || this._status !== MqttConnectionStatus.CONNECTED) {
      console.error('[MqttService] 未连接，无法订阅主题');
      return false;
    }

    try {
      console.log('[MqttService] 订阅主题:', topic);
      
      await new Promise<void>((resolve, reject) => {
        const subscribeOptions: MqttSubscribeOptions = {
          topic: topic,
          qos: qos
        };
        this.mqttClient!.subscribe(subscribeOptions, (err: Error | null, data: MqttResponse) => {
          if (err) {
            console.error('[MqttService] 订阅失败:', err);
            reject(err);
          } else {
            console.log('[MqttService] 订阅成功');
            resolve();
          }
        });
      });
      
      return true;
    } catch (error) {
      console.error('[MqttService] 订阅异常:', error);
      return false;
    }
  }
}
