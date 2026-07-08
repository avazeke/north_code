import { MessageHandler, UnifiedMessage } from './MessageHandler';
import { MqttService, MqttMessage } from '../services/MqttService';

/**
 * 消息处理器使用示例
 * 
 * 本文件展示如何使用统一消息处理器来处理不同类型的消息
 */

// ==================== 示例1：逗宠页面使用 ====================

export class PetStatusExample {
  private messageHandler: MessageHandler = MessageHandler.getInstance();
  private mqttService: MqttService = MqttService.getInstance();
  
  // 初始化消息处理器
  initializeMessageHandler(): void {
    console.log('[PetStatusExample] 初始化消息处理器...');
    
    // 设置消息处理器的回调函数
    this.messageHandler.setCallbacks({
      // 逗宠开始回调
      onPlayStart: (message: UnifiedMessage) => {
        console.log('[PetStatusExample] 收到开始逗宠消息:', message);
        console.log('[PetStatusExample] 设备ID:', message.deviceId);
        console.log('[PetStatusExample] 开始时间:', message.startTime);
        
        // 在这里调用开始逗宠的逻辑
        this.startPlay();
      },
      
      // 逗宠结束回调
      onPlayEnd: (message: UnifiedMessage) => {
        console.log('[PetStatusExample] 收到结束逗宠消息:', message);
        console.log('[PetStatusExample] 持续时长:', message.duration, '秒');
        
        // 在这里调用结束逗宠的逻辑
        this.endPlay();
      }
    });
    
    console.log('[PetStatusExample] 消息处理器初始化完成');
  }
  
  // 开始逗宠
  private startPlay(): void {
    console.log('[PetStatusExample] 执行开始逗宠逻辑');
    // 设置按钮状态为"进行逗宠"
    // 更新UI显示
  }
  
  // 结束逗宠
  private endPlay(): void {
    console.log('[PetStatusExample] 执行结束逗宠逻辑');
    // 设置按钮状态为"结束逗宠"
    // 更新UI显示
  }
  
  // 初始化MQTT并设置消息回调
  async initializeMQTT(): Promise<void> {
    // 设置MQTT消息回调
    this.mqttService.setMessageCallback((message: MqttMessage) => {
      console.log('[PetStatusExample] 收到MQTT消息:', message);
      
      // 使用消息处理器处理消息
      this.messageHandler.handleMqttMessage(message);
    });
    
    // 连接MQTT服务器
    await this.mqttService.connect();
  }
}

// ==================== 示例2：报警页面使用 ====================

export class AlarmPageExample {
  private messageHandler: MessageHandler = MessageHandler.getInstance();
  private mqttService: MqttService = MqttService.getInstance();
  
  // 初始化消息处理器
  initializeMessageHandler(): void {
    console.log('[AlarmPageExample] 初始化消息处理器...');
    
    // 设置消息处理器的回调函数
    this.messageHandler.setCallbacks({
      // 报警开始回调
      onAlarmStart: (message: UnifiedMessage) => {
        console.log('[AlarmPageExample] 收到开始报警消息:', message);
        console.log('[AlarmPageExample] 设备ID:', message.deviceId);
        console.log('[AlarmPageExample] 开始时间:', message.startTime);
        
        // 在这里调用开始闯入的逻辑
        this.startIntruding();
      },
      
      // 报警结束回调
      onAlarmEnd: (message: UnifiedMessage) => {
        console.log('[AlarmPageExample] 收到结束报警消息:', message);
        console.log('[AlarmPageExample] 持续时长:', message.duration, '秒');
        
        // 在这里调用停止闯入的逻辑
        this.stopIntruding();
      }
    });
    
    console.log('[AlarmPageExample] 消息处理器初始化完成');
  }
  
  // 开始闯入
  private startIntruding(): void {
    console.log('[AlarmPageExample] 执行开始闯入逻辑');
    // 更新UI显示闯入状态
    // 启动计时器
  }
  
  // 停止闯入
  private stopIntruding(): void {
    console.log('[AlarmPageExample] 执行停止闯入逻辑');
    // 更新UI显示正常状态
    // 停止计时器
    // 保存报警记录
  }
  
  // 初始化MQTT并设置消息回调
  async initializeMQTT(): Promise<void> {
    // 设置MQTT消息回调
    this.mqttService.setMessageCallback((message: MqttMessage) => {
      console.log('[AlarmPageExample] 收到MQTT消息:', message);
      
      // 使用消息处理器处理消息
      this.messageHandler.handleMqttMessage(message);
    });
    
    // 连接MQTT服务器
    await this.mqttService.connect();
  }
}

// ==================== 示例3：测试消息处理 ====================

export function testMessageHandler(): void {
  const messageHandler = MessageHandler.getInstance();
  
  // 设置回调函数
  messageHandler.setCallbacks({
    onPlayStart: (message: UnifiedMessage) => {
      console.log('[Test] 逗宠开始:', message);
    },
    onPlayEnd: (message: UnifiedMessage) => {
      console.log('[Test] 逗宠结束:', message);
    },
    onAlarmStart: (message: UnifiedMessage) => {
      console.log('[Test] 报警开始:', message);
    },
    onAlarmEnd: (message: UnifiedMessage) => {
      console.log('[Test] 报警结束:', message);
    }
  });
  
  // 测试用例1：逗宠开始消息
  const playStartMessage = JSON.stringify({
    type: 'play_status',
    action: 'start',
    startTime: '7/4 21:04',
    endTime: '7/4 21:04',
    duration: 0,
    deviceId: 'PET_001'
  });
  
  console.log('\n===== 测试用例1：逗宠开始消息 =====');
  messageHandler.testHandleMessage(playStartMessage);
  
  // 测试用例2：逗宠结束消息
  const playEndMessage = JSON.stringify({
    type: 'play_status',
    action: 'end',
    startTime: '7/4 21:04',
    endTime: '7/4 21:05',
    duration: 60,
    deviceId: 'PET_001'
  });
  
  console.log('\n===== 测试用例2：逗宠结束消息 =====');
  messageHandler.testHandleMessage(playEndMessage);
  
  // 测试用例3：报警开始消息
  const alarmStartMessage = JSON.stringify({
    type: 'alter',
    action: 'start',
    startTime: '7/4 22:10',
    endTime: '7/4 22:10',
    duration: 0,
    deviceId: 'ALARM_001'
  });
  
  console.log('\n===== 测试用例3：报警开始消息 =====');
  messageHandler.testHandleMessage(alarmStartMessage);
  
  // 测试用例4：报警结束消息
  const alarmEndMessage = JSON.stringify({
    type: 'alter',
    action: 'end',
    startTime: '7/4 22:10',
    endTime: '7/4 22:12',
    duration: 120,
    deviceId: 'ALARM_001'
  });
  
  console.log('\n===== 测试用例4：报警结束消息 =====');
  messageHandler.testHandleMessage(alarmEndMessage);
}

/**
 * 使用说明：
 * 
 * 1. 在页面初始化时（aboutToAppear），调用 initializeMessageHandler() 设置回调函数
 * 2. 在MQTT消息回调中，调用 messageHandler.handleMqttMessage(message) 处理消息
 * 3. 消息处理器会根据消息的 type 和 action 自动分发到对应的回调函数
 * 
 * 消息格式：
 * {
 *   "type": "play_status" | "alter",  // 消息类型
 *   "action": "start" | "end",         // 动作
 *   "startTime": "7/4 21:04",          // 开始时间
 *   "endTime": "7/4 21:05",            // 结束时间
 *   "duration": 60,                    // 持续时长（秒）
 *   "deviceId": "PET_001"              // 设备ID
 * }
 * 
 * 处理逻辑：
 * - type = "play_status" 且 action = "start" → 触发 onPlayStart 回调 → 让按钮变成进行逗宠状态
 * - type = "play_status" 且 action = "end" → 触发 onPlayEnd 回调 → 让按钮变成结束逗宠状态
 * - type = "alter" 且 action = "start" → 触发 onAlarmStart 回调 → 执行报警开始逻辑
 * - type = "alter" 且 action = "end" → 触发 onAlarmEnd 回调 → 执行报警结束逻辑
 */
