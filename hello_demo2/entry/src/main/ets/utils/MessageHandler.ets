import { PlayRecord, AlarmRecord } from '../models/DataModels';
import { DataPersistenceManager } from './DataPersistenceManager';
import { MqttService, MqttMessage } from '../services/MqttService';

/**
 * 统一消息数据结构
 * 用于处理逗宠状态和报警状态的消息
 */
export interface UnifiedMessage {
  type: 'play_ctrl' | 'alter' | 'alert_ctrl';  // 消息类型：play_ctrl=逗宠状态，alter/alert_ctrl=报警
  action: 'start' | 'stop' | 'force' | 'cancel';  // 动作：start/force=开始，stop/cancel=结束
  startTime?: string;               // 开始时间（可选）
  endTime?: string;                 // 结束时间（可选）
  duration?: number;                // 持续时长（秒）（可选）
  deviceId?: string;                // 设备ID（可选）
}

/**
 * 消息处理回调接口
 */
export interface MessageHandlerCallbacks {
  // 逗宠页面回调
  onPlayStart?: (message: UnifiedMessage) => void;
  onPlayEnd?: (message: UnifiedMessage) => void;
  
  // 报警页面回调
  onAlarmStart?: (message: UnifiedMessage) => void;
  onAlarmEnd?: (message: UnifiedMessage) => void;
}

/**
 * 统一消息处理器
 * 根据消息类型和动作分发到不同的页面处理逻辑
 * 支持多个监听器（观察者模式）
 */
export class MessageHandler {
  private static instance: MessageHandler;
  private dataManager: DataPersistenceManager = DataPersistenceManager.getInstance();
  
  // 支持多个监听器
  private callbacksList: MessageHandlerCallbacks[] = [];
  
  private constructor() {}
  
  static getInstance(): MessageHandler {
    if (!MessageHandler.instance) {
      MessageHandler.instance = new MessageHandler();
    }
    return MessageHandler.instance;
  }
  
  /**
   * 添加回调监听器
   * @param callbacks 回调函数集合
   */
  addCallbacks(callbacks: MessageHandlerCallbacks): void {
    this.callbacksList.push(callbacks);
    console.log(`[MessageHandler] 添加回调监听器，当前监听器数量: ${this.callbacksList.length}`);
  }
  
  /**
   * 移除回调监听器
   * @param callbacks 要移除的回调函数集合
   */
  removeCallbacks(callbacks: MessageHandlerCallbacks): void {
    const index = this.callbacksList.indexOf(callbacks);
    if (index > -1) {
      this.callbacksList.splice(index, 1);
      console.log(`[MessageHandler] 移除回调监听器，当前监听器数量: ${this.callbacksList.length}`);
    }
  }
  
  /**
   * 设置回调函数（兼容旧代码，会清空之前的监听器）
   * @deprecated 建议使用 addCallbacks
   */
  setCallbacks(callbacks: MessageHandlerCallbacks): void {
    this.callbacksList = [callbacks];
    console.log(`[MessageHandler] 设置回调监听器（已清空之前的监听器）`);
  }
  
  /**
   * 处理MQTT消息
   * @param message MQTT消息对象
   */
  handleMqttMessage(message: MqttMessage): void {
    try {
      console.log('[MessageHandler] 收到消息:', message);
      
      // 解析JSON数据
      const payload: UnifiedMessage = JSON.parse(message.payload) as UnifiedMessage;
      console.log('[MessageHandler] 解析后的数据:', payload);
      
      // 验证数据格式
      if (!this.validateMessage(payload)) {
        console.error('[MessageHandler] 数据格式不完整:', payload);
        return;
      }
      
      // 根据type和action分发处理
      this.dispatchMessage(payload);
      
    } catch (error) {
      console.error('[MessageHandler] 解析消息失败:', error);
      console.error('[MessageHandler] 原始消息内容:', message.payload);
    }
  }
  
  /**
   * 验证消息格式是否完整
   */
  private validateMessage(message: UnifiedMessage): boolean {
    // 必须有 type 和 action
    return !!(
      message.type &&
      message.action
    );
  }
  
  /**
   * 分发消息到对应的处理逻辑
   */
  private dispatchMessage(message: UnifiedMessage): void {
    console.log(`[MessageHandler] 分发消息 - type: ${message.type}, action: ${message.action}`);
    
    switch (message.type) {
      case 'play_ctrl':
        // 逗宠状态消息
        this.handlePlayStatusMessage(message);
        break;
        
      case 'alter':
      case 'alert_ctrl':  // 支持 alert_ctrl 类型
        // 报警消息
        this.handleAlarmMessage(message);
        break;
        
      default:
        console.warn('[MessageHandler] 未知的消息类型:', message.type);
    }
  }
  
  /**
   * 触发所有监听器的指定回调
   * @param callbackName 回调名称
   * @param message 消息对象
   */
  private triggerCallbacks(callbackName: 'onPlayStart' | 'onPlayEnd' | 'onAlarmStart' | 'onAlarmEnd', message: UnifiedMessage): void {
    let hasCallback = false;
    
    for (const callbacks of this.callbacksList) {
      let callback: ((message: UnifiedMessage) => void) | undefined;
      
      // 使用 switch-case 来获取对应的回调函数
      switch (callbackName) {
        case 'onPlayStart':
          callback = callbacks.onPlayStart;
          break;
        case 'onPlayEnd':
          callback = callbacks.onPlayEnd;
          break;
        case 'onAlarmStart':
          callback = callbacks.onAlarmStart;
          break;
        case 'onAlarmEnd':
          callback = callbacks.onAlarmEnd;
          break;
      }
      
      if (callback) {
        callback(message);
        hasCallback = true;
      }
    }
    
    if (!hasCallback) {
      console.warn(`[MessageHandler] 没有监听器设置 ${callbackName} 回调`);
    }
  }
  
  /**
   * 处理逗宠状态消息（type = play_status）
   */
  private handlePlayStatusMessage(message: UnifiedMessage): void {
    console.log(`[MessageHandler] 处理逗宠消息 - action: ${message.action}`);
    
    switch (message.action) {
      case 'start':
        // 开始逗宠
        console.log('[MessageHandler] 触发开始逗宠');
        this.triggerCallbacks('onPlayStart', message);
        break;
        
      case 'stop':
        // 结束逗宠
        console.log('[MessageHandler] 触发结束逗宠');
        
        // 保存逗宠记录到本地
        this.savePlayRecord(message);
        
        // 触发回调
        this.triggerCallbacks('onPlayEnd', message);
        break;
        
      default:
        console.warn('[MessageHandler] 未知的逗宠动作:', message.action);
    }
  }
  
  /**
   * 处理报警消息（type = alter/alert）
   */
  private handleAlarmMessage(message: UnifiedMessage): void {
    console.log(`[MessageHandler] 处理报警消息 - action: ${message.action}`);
    
    switch (message.action) {
      case 'force':  // 支持 force action
        // 开始报警（闯入开始）
        console.log('[MessageHandler] 触发开始报警');
        this.triggerCallbacks('onAlarmStart', message);
        break;
        
      case 'cancel':  // 支持 cancel action - 新格式，AlarmPage 会自己保存记录
        // 结束报警（闯入结束）
        console.log('[MessageHandler] 触发结束报警（cancel）');
        
        // 直接触发回调，让 AlarmPage 保存记录
        this.triggerCallbacks('onAlarmEnd', message);
        break;
        
      default:
        console.warn('[MessageHandler] 未知的报警动作:', message.action);
    }
  }
  
  /**
   * 保存逗宠记录到本地
   */
  private savePlayRecord(message: UnifiedMessage): void {
    const now = new Date().toISOString();
    const record: PlayRecord = {
      id: this.dataManager.generateId(),
      startTime: message.startTime || now,
      endTime: message.endTime || now,
      duration: message.duration || 0,
      durationText: this.dataManager.formatPlayDuration(message.duration || 0)
    };
    
    this.dataManager.addPlayRecord(record);
    console.log('[MessageHandler] 保存逗宠记录:', record);
  }
  
  /**
   * 保存报警记录到本地
   */
  private saveAlarmRecord(message: UnifiedMessage): void {
    const now = new Date().toISOString();
    const record: AlarmRecord = {
      id: this.dataManager.generateId(),
      startTime: message.startTime || now,
      endTime: message.endTime || now,
      duration: message.duration || 0,
      durationText: this.dataManager.formatDuration(message.duration || 0)
    };
    
    this.dataManager.addAlarmRecord(record);
    console.log('[MessageHandler] 保存报警记录:', record);
  }
  
  /**
   * 测试方法：模拟处理消息
   */
  testHandleMessage(jsonString: string): void {
    const mockMessage: MqttMessage = {
      topic: 'test/topic',
      payload: jsonString,
      payloadBinary: new Uint8Array(0),
      qos: 0,
      retained: 0,
      dup: 0,
      msgid: 0,
      properties: {}
    };
    this.handleMqttMessage(mockMessage);
  }
}
