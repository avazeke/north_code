/**
 * 消息处理器测试脚本
 * 
 * 使用方法：
 * 1. 在需要测试的地方导入此文件
 * 2. 调用 testPlayStatusMessages() 测试逗宠消息
 * 3. 调用 testAlarmMessages() 测试报警消息
 * 4. 调用 testAllMessages() 测试所有消息
 */

import { MessageHandler, UnifiedMessage } from './MessageHandler';

/**
 * 测试逗宠状态消息
 */
export function testPlayStatusMessages(): void {
  console.log('\n========== 测试逗宠状态消息 ==========\n');
  
  const messageHandler = MessageHandler.getInstance();
  
  // 设置回调函数
  messageHandler.setCallbacks({
    onPlayStart: (message: UnifiedMessage) => {
      console.log('✅ [测试] 逗宠开始 - 设备ID:', message.deviceId, '开始时间:', message.startTime);
    },
    onPlayEnd: (message: UnifiedMessage) => {
      console.log('✅ [测试] 逗宠结束 - 设备ID:', message.deviceId, '持续时长:', message.duration, '秒');
    }
  });
  
  // 测试用例1：逗宠开始消息
  console.log('\n----- 测试用例1：逗宠开始消息 -----');
  const playStartData: UnifiedMessage = {
    type: 'play_status',
    action: 'start',
    startTime: '7/4 21:04',
    endTime: '7/4 21:04',
    duration: 0,
    deviceId: 'PET_001'
  };
  messageHandler.testHandleMessage(JSON.stringify(playStartData));
  
  // 测试用例2：逗宠结束消息
  console.log('\n----- 测试用例2：逗宠结束消息 -----');
  const playEndData: UnifiedMessage = {
    type: 'play_status',
    action: 'end',
    startTime: '7/4 21:04',
    endTime: '7/4 21:05',
    duration: 60,
    deviceId: 'PET_001'
  };
  messageHandler.testHandleMessage(JSON.stringify(playEndData));
  
  console.log('\n========== 逗宠状态消息测试完成 ==========\n');
}

/**
 * 测试报警消息
 */
export function testAlarmMessages(): void {
  console.log('\n========== 测试报警消息 ==========\n');
  
  const messageHandler = MessageHandler.getInstance();
  
  // 设置回调函数
  messageHandler.setCallbacks({
    onAlarmStart: (message: UnifiedMessage) => {
      console.log('✅ [测试] 报警开始 - 设备ID:', message.deviceId, '开始时间:', message.startTime);
    },
    onAlarmEnd: (message: UnifiedMessage) => {
      console.log('✅ [测试] 报警结束 - 设备ID:', message.deviceId, '持续时长:', message.duration, '秒');
    }
  });
  
  // 测试用例3：报警开始消息
  console.log('\n----- 测试用例3：报警开始消息 -----');
  const alarmStartData: UnifiedMessage = {
    type: 'alter',
    action: 'start',
    startTime: '7/4 22:10',
    endTime: '7/4 22:10',
    duration: 0,
    deviceId: 'ALARM_001'
  };
  messageHandler.testHandleMessage(JSON.stringify(alarmStartData));
  
  // 测试用例4：报警结束消息
  console.log('\n----- 测试用例4：报警结束消息 -----');
  const alarmEndData: UnifiedMessage = {
    type: 'alter',
    action: 'end',
    startTime: '7/4 22:10',
    endTime: '7/4 22:12',
    duration: 120,
    deviceId: 'ALARM_001'
  };
  messageHandler.testHandleMessage(JSON.stringify(alarmEndData));
  
  console.log('\n========== 报警消息测试完成 ==========\n');
}

/**
 * 测试所有消息
 */
export function testAllMessages(): void {
  console.log('\n========== 开始测试所有消息 ==========\n');
  
  const messageHandler = MessageHandler.getInstance();
  
  // 设置所有回调函数
  messageHandler.setCallbacks({
    onPlayStart: (message: UnifiedMessage) => {
      console.log('✅ [逗宠] 开始 - 设备:', message.deviceId, '时间:', message.startTime);
    },
    onPlayEnd: (message: UnifiedMessage) => {
      console.log('✅ [逗宠] 结束 - 设备:', message.deviceId, '时长:', message.duration, '秒');
    },
    onAlarmStart: (message: UnifiedMessage) => {
      console.log('✅ [报警] 开始 - 设备:', message.deviceId, '时间:', message.startTime);
    },
    onAlarmEnd: (message: UnifiedMessage) => {
      console.log('✅ [报警] 结束 - 设备:', message.deviceId, '时长:', message.duration, '秒');
    }
  });
  
  // 测试逗宠开始消息
  console.log('\n----- 测试用例1：逗宠开始 -----');
  const playStart: UnifiedMessage = {
    type: 'play_status',
    action: 'start',
    startTime: '7/4 21:04',
    endTime: '7/4 21:04',
    duration: 0,
    deviceId: 'PET_001'
  };
  messageHandler.testHandleMessage(JSON.stringify(playStart));
  
  // 测试逗宠结束消息
  console.log('\n----- 测试用例2：逗宠结束 -----');
  const playEnd: UnifiedMessage = {
    type: 'play_status',
    action: 'end',
    startTime: '7/4 21:04',
    endTime: '7/4 21:05',
    duration: 60,
    deviceId: 'PET_001'
  };
  messageHandler.testHandleMessage(JSON.stringify(playEnd));
  
  // 测试报警开始消息
  console.log('\n----- 测试用例3：报警开始 -----');
  const alarmStart: UnifiedMessage = {
    type: 'alter',
    action: 'start',
    startTime: '7/4 22:10',
    endTime: '7/4 22:10',
    duration: 0,
    deviceId: 'ALARM_001'
  };
  messageHandler.testHandleMessage(JSON.stringify(alarmStart));
  
  // 测试报警结束消息
  console.log('\n----- 测试用例4：报警结束 -----');
  const alarmEnd: UnifiedMessage = {
    type: 'alter',
    action: 'end',
    startTime: '7/4 22:10',
    endTime: '7/4 22:12',
    duration: 120,
    deviceId: 'ALARM_001'
  };
  messageHandler.testHandleMessage(JSON.stringify(alarmEnd));
  
  console.log('\n========== 所有消息测试完成 ==========\n');
}

/**
 * 测试错误消息格式
 */
export function testInvalidMessages(): void {
  console.log('\n========== 测试错误消息格式 ==========\n');
  
  const messageHandler = MessageHandler.getInstance();
  
  // 设置回调函数
  messageHandler.setCallbacks({
    onPlayStart: (message: UnifiedMessage) => {
      console.log('✅ [测试] 逗宠开始');
    },
    onPlayEnd: (message: UnifiedMessage) => {
      console.log('✅ [测试] 逗宠结束');
    },
    onAlarmStart: (message: UnifiedMessage) => {
      console.log('✅ [测试] 报警开始');
    },
    onAlarmEnd: (message: UnifiedMessage) => {
      console.log('✅ [测试] 报警结束');
    }
  });
  
  // 测试错误消息1：缺少type字段
  console.log('\n----- 测试用例1：缺少type字段 -----');
  const invalidMessage1 = JSON.stringify({
    action: 'start',
    startTime: '7/4 21:04',
    endTime: '7/4 21:05',
    duration: 60,
    deviceId: 'PET_001'
  });
  messageHandler.testHandleMessage(invalidMessage1);
  
  // 测试错误消息2：缺少action字段
  console.log('\n----- 测试用例2：缺少action字段 -----');
  const invalidMessage2 = JSON.stringify({
    type: 'play_status',
    startTime: '7/4 21:04',
    endTime: '7/4 21:05',
    duration: 60,
    deviceId: 'PET_001'
  });
  messageHandler.testHandleMessage(invalidMessage2);
  
  // 测试错误消息3：无效的JSON
  console.log('\n----- 测试用例3：无效的JSON -----');
  messageHandler.testHandleMessage('invalid json string');
  
  // 测试错误消息4：未知的type类型
  console.log('\n----- 测试用例4：未知的type类型 -----');
  const invalidMessage4 = JSON.stringify({
    type: 'unknown_type',
    action: 'start',
    startTime: '7/4 21:04',
    endTime: '7/4 21:05',
    duration: 60,
    deviceId: 'PET_001'
  });
  messageHandler.testHandleMessage(invalidMessage4);
  
  console.log('\n========== 错误消息格式测试完成 ==========\n');
}
