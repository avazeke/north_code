# 统一消息处理器使用说明

## 概述

本项目实现了一个统一的消息处理机制，可以根据不同的消息类型（`type`）和动作（`action`）自动分发到不同的页面处理逻辑，确保逗宠页面和报警页面的功能不会混淆。

## 消息格式

### 统一消息数据结构

```typescript
interface UnifiedMessage {
  type: 'play_status' | 'alter';  // 消息类型：play_status=逗宠状态，alter=报警
  action: 'start' | 'end';         // 动作：start=开始，end=结束
  startTime: string;               // 开始时间
  endTime: string;                 // 结束时间
  duration: number;                // 持续时长（秒）
  deviceId: string;                // 设备ID
}
```

### JSON示例

#### 逗宠开始消息
```json
{
  "type": "play_status",
  "action": "start",
  "startTime": "7/4 21:04",
  "endTime": "7/4 21:04",
  "duration": 0,
  "deviceId": "PET_001"
}
```

#### 逗宠结束消息
```json
{
  "type": "play_status",
  "action": "end",
  "startTime": "7/4 21:04",
  "endTime": "7/4 21:05",
  "duration": 60,
  "deviceId": "PET_001"
}
```

#### 报警开始消息
```json
{
  "type": "alter",
  "action": "start",
  "startTime": "7/4 22:10",
  "endTime": "7/4 22:10",
  "duration": 0,
  "deviceId": "ALARM_001"
}
```

#### 报警结束消息
```json
{
  "type": "alter",
  "action": "end",
  "startTime": "7/4 22:10",
  "endTime": "7/4 22:12",
  "duration": 120,
  "deviceId": "ALARM_001"
}
```

## 处理逻辑流程图

```
收到MQTT消息
    ↓
解析JSON数据
    ↓
验证数据格式
    ↓
判断 type 字段
    ↓
    ├─ type = "play_status" (逗宠状态消息)
    │       ↓
    │       判断 action 字段
    │       ↓
    │       ├─ action = "start" → 触发 onPlayStart 回调 → 让按钮变成进行逗宠状态
    │       └─ action = "end"   → 触发 onPlayEnd 回调   → 让按钮变成结束逗宠状态
    │
    └─ type = "alter" (报警消息)
            ↓
            判断 action 字段
            ↓
            ├─ action = "start" → 触发 onAlarmStart 回调 → 执行报警开始逻辑
            └─ action = "end"   → 触发 onAlarmEnd 回调   → 执行报警结束逻辑
```

## 核心文件说明

### 1. MessageHandler.ets（消息处理器）

**位置：** `entry/src/main/ets/utils/MessageHandler.ets`

**功能：**
- 统一处理所有MQTT消息
- 根据消息类型和动作自动分发到对应的回调函数
- 提供回调函数设置接口
- 自动保存逗宠记录和报警记录到本地

**主要方法：**
- `setCallbacks(callbacks)`: 设置回调函数
- `handleMqttMessage(message)`: 处理MQTT消息
- `testHandleMessage(jsonString)`: 测试方法，用于调试

### 2. PetStatus.ets（逗宠页面）

**位置：** `entry/src/main/ets/pages/PetStatus.ets`

**集成方式：**
1. 导入 MessageHandler
2. 在 `aboutToAppear()` 中调用 `initializeMessageHandler()` 初始化消息处理器
3. 在 `handleMqttMessage()` 中调用 `messageHandler.handleMqttMessage(message)` 处理消息

**回调设置：**
```typescript
this.messageHandler.setCallbacks({
  onPlayStart: (message: UnifiedMessage) => {
    // 调用开始逗宠方法
    this.startPlay();
  },
  onPlayEnd: (message: UnifiedMessage) => {
    // 调用结束逗宠方法
    this.endPlay();
  }
});
```

### 3. AlarmPage.ets（报警页面）

**位置：** `entry/src/main/ets/pages/AlarmPage.ets`

**集成方式：**
1. 导入 MessageHandler
2. 在 `aboutToAppear()` 中调用 `initializeMessageHandler()` 初始化消息处理器
3. 在消息回调中调用 `messageHandler.handleMqttMessage(message)` 处理消息

**回调设置：**
```typescript
this.messageHandler.setCallbacks({
  onAlarmStart: (message: UnifiedMessage) => {
    // 调用开始闯入方法
    this.startIntruding();
  },
  onAlarmEnd: (message: UnifiedMessage) => {
    // 调用停止闯入方法
    this.stopIntruding();
  }
});
```

### 4. MessageHandlerExample.ets（使用示例）

**位置：** `entry/src/main/ets/utils/MessageHandlerExample.ets`

**功能：**
- 提供完整的使用示例代码
- 包含逗宠页面和报警页面的集成示例
- 提供测试函数 `testMessageHandler()` 用于验证消息处理逻辑

## 使用步骤

### 步骤1：在页面中导入MessageHandler

```typescript
import { MessageHandler, UnifiedMessage } from '../utils/MessageHandler';
```

### 步骤2：声明消息处理器实例

```typescript
private messageHandler: MessageHandler = MessageHandler.getInstance();
```

### 步骤3：在页面初始化时设置回调函数

```typescript
private initializeMessageHandler(): void {
  this.messageHandler.setCallbacks({
    // 根据页面类型设置对应的回调
    onPlayStart: (message: UnifiedMessage) => {
      this.startPlay();
    },
    onPlayEnd: (message: UnifiedMessage) => {
      this.endPlay();
    }
  });
}
```

### 步骤4：在MQTT消息回调中处理消息

```typescript
this.mqttService.setMessageCallback((message: MqttMessage) => {
  // 使用消息处理器处理消息
  this.messageHandler.handleMqttMessage(message);
});
```

## 测试方法

### 方法1：使用测试函数

```typescript
import { testMessageHandler } from '../utils/MessageHandlerExample';

// 在需要测试的地方调用
testMessageHandler();
```

### 方法2：手动测试

```typescript
const messageHandler = MessageHandler.getInstance();

// 测试逗宠开始消息
const playStartMessage = JSON.stringify({
  type: 'play_status',
  action: 'start',
  startTime: '7/4 21:04',
  endTime: '7/4 21:04',
  duration: 0,
  deviceId: 'PET_001'
});

messageHandler.testHandleMessage(playStartMessage);
```

## 注意事项

### 1. 消息类型区分

- **逗宠消息：** `type = "play_status"`
- **报警消息：** `type = "alter"`

**重要：** 两个页面的消息类型不同，消息处理器会根据 `type` 字段自动分发，不会混淆。

### 2. 回调函数设置

- 每个页面只需要设置自己关心的回调函数
- 逗宠页面设置 `onPlayStart` 和 `onPlayEnd`
- 报警页面设置 `onAlarmStart` 和 `onAlarmEnd`

### 3. 按钮状态控制

**逗宠页面：**
- `action = "start"` → 让按钮变成"进行逗宠"状态（禁用或显示正在逗宠）
- `action = "end"` → 让按钮变成"结束逗宠"状态（启用或显示开始逗宠）

**报警页面：**
- `action = "start"` → 显示闯入警告，启动计时器
- `action = "end"` → 隐藏警告，停止计时器，保存记录

### 4. 数据持久化

消息处理器会自动保存记录到本地：
- 逗宠记录：保存到 `PlayRecord`
- 报警记录：保存到 `AlarmRecord`

### 5. 兼容性

消息处理器支持两种消息格式：
- **新格式：** 包含 `type` 和 `action` 字段
- **旧格式：** `pet/status/upload` 主题的消息

系统会自动识别消息格式并使用对应的处理逻辑。

## 日志输出示例

### 逗宠开始消息处理日志

```
[MessageHandler] 收到消息: {"topic":"...","payload":"..."}
[MessageHandler] 解析后的数据: {"type":"play_status","action":"start",...}
[MessageHandler] 分发消息 - type: play_status, action: start
[MessageHandler] 处理逗宠消息 - action: start
[MessageHandler] 触发开始逗宠
[PetStatus] 收到开始逗宠消息: {...}
[PetStatus] 执行开始逗宠逻辑
```

### 报警结束消息处理日志

```
[MessageHandler] 收到消息: {"topic":"...","payload":"..."}
[MessageHandler] 解析后的数据: {"type":"alter","action":"end",...}
[MessageHandler] 分发消息 - type: alter, action: end
[MessageHandler] 处理报警消息 - action: end
[MessageHandler] 触发结束报警
[MessageHandler] 保存报警记录: {...}
[AlarmPage] 收到结束报警消息: {...}
[AlarmPage] 执行停止闯入逻辑
```

## 总结

通过统一消息处理器，我们实现了：

1. ✅ 根据 `type` 字段区分逗宠消息和报警消息
2. ✅ 根据 `action` 字段执行开始或结束操作
3. ✅ 逗宠页面和报警页面的功能完全分离，不会混淆
4. ✅ 自动保存记录到本地
5. ✅ 支持新旧两种消息格式
6. ✅ 提供完整的日志输出，便于调试

**关键点：** 消息处理器会根据 `type` 字段自动判断是逗宠消息还是报警消息，然后根据 `action` 字段调用对应的回调函数，确保两个页面的功能不会混淆。
