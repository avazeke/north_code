import { McLineChart, Options } from '@mcui/mccharts';
import { PlayRecord, PlayState } from '../models/DataModels';
import { DataPersistenceManager } from '../utils/DataPersistenceManager';
import { MqttService, MqttConnectionStatus, MqttMessage } from '../services/MqttService';
import { MessageHandler, UnifiedMessage } from '../utils/MessageHandler';

// 定义指令接口
interface PetCommand {
  type: 'play_ctrl';
  action: 'start' | 'stop';
  deviceId?: string;
}

// 定义MQTT订阅消息接口
interface PetStatusUpload {
  startTime: string;
  endTime: string;
  duration: number;
  type: string;
}

// 定义触发源类型：手动点击或MQTT消息触发
type TriggerSource = 'manual' | 'mqtt';

// 为每个NavDestination声明对外的实例化方法
@Builder
export function PageOneBuilder(name: string, param: string) {
  PetStatus({ name: name, value: param });
}

@Component
export struct PetStatus {
  // 路由信息
  name: string = '';
  @State value: string = '';
  context = this.getUIContext().getHostContext();
  stack: NavPathStack = AppStorage.get<NavPathStack>('basicNavigationStack')!;

  // 数据管理器
  private dataManager: DataPersistenceManager = DataPersistenceManager.getInstance();
  private mqttService: MqttService = MqttService.getInstance();
  private messageHandler: MessageHandler = MessageHandler.getInstance();

  // 状态变量
  @State isPlayMode: boolean = false; // 是否正在逗宠（按钮状态）
  @State isMqttPlaying: boolean = false; // MQTT触发时是否正在逗宠（控制时间显示）
  @State currentDuration: number = 0; // 当前逗宠时长（秒）
  @State todayCount: number = 0; // 今日逗宠次数
  @State playRecordList: PlayRecord[] = []; // 所有记录
  @State filteredRecords: PlayRecord[] = []; // 筛选后的记录（按日期）
  @State chartOptions: Options = new Options({
    xAxis: { data: [] },
    yAxis: { min: 0, max: 70 },
    series: [{ data: [] }]
  });

  // 折线图数据
  @State weekDates: string[] = [];
  @State weekDurations: number[] = [];
  @State selectedDayIndex: number = 6; // 选中的日期索引（0-6，默认6为今天）
  @State selectedDateText: string = '今天'; // 选中的日期文本

  
  // 历史数据（前6天固定不变）
  private historicalCounts: number[] = [20, 13, 10, 22, 12, 11]; // 前6天的固定数据

  // 计时器（MQTT触发时启动）
  private timer: number = -1;
  private playStartTime: number = 0; // 逗宠开始时间戳

  aboutToAppear() {
    // 加载数据
    this.loadData();
    
    // 初始化图表
    this.updateChart();
    
    // 初始化MQTT服务
    this.initializeMQTT();
    
    // 初始化消息处理器
    this.initializeMessageHandler();
  }

  aboutToDisappear() {
    // 清理计时器
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    
    // 如果正在逗宠，自动结束并保存记录
    if (this.isPlayMode && this.currentDuration > 0) {
      this.endPlay();
    }
    
    // 断开MQTT连接
    this.mqttService.disconnect();
  }

  // 加载数据
  private loadData(): void {
    this.playRecordList = this.dataManager.getPlayRecords();
    // 计算今日逗宠次数
    this.todayCount = this.calculateTodayCount();
    
    // 加载近7天统计数据
    const stats = this.dataManager.getRecent7DaysStats();
    this.weekDates = stats.dates;
    
    // 如果没有历史数据，使用模拟数据
    if (this.playRecordList.length === 0) {
      this.generateMockData();
    } else {
      // 前6天使用固定数据，今天使用实时数据
      this.updateChartData();
    }
    
    // 默认显示今天的记录
    this.filterRecordsByDay(6);
  }
  
  // 更新图表数据（前6天固定，今天实时）
  private updateChartData(): void {
    // 前6天使用固定的历史数据
    // 今天的数据从记录中计算
    const todayCount = this.calculateTodayCount();
    this.weekDurations = [...this.historicalCounts, todayCount];
    this.updateChart();
  }
  
  // 计算今日逗宠次数
  private calculateTodayCount(): number {
    const today = new Date();
    // 使用与 formatTime 相同的格式：M/D
    const month = today.getMonth() + 1;
    const day = today.getDate();
    const todayPrefix = `${month}/${day}`;
    
    return this.playRecordList.filter(record => {
      return record.startTime.startsWith(todayPrefix);
    }).length;
  }

  // 格式化日期为 M/D HH:mm
  private formatDate(date: Date): string {
    const month = date.getMonth() + 1;
    const day = date.getDate();
    const hours = String(date.getHours()).padStart(2, '0');
    const minutes = String(date.getMinutes()).padStart(2, '0');
    return `${month}/${day} ${hours}:${minutes}`;
  }
  
  // 根据天数索引筛选记录（0=6天前，6=今天）
  private filterRecordsByDay(dayIndex: number): void {
    this.selectedDayIndex = dayIndex;
    
    const targetDate = new Date();
    targetDate.setDate(targetDate.getDate() - (6 - dayIndex));
    
    // 使用与 formatTime 相同的格式：M/D
    const month = targetDate.getMonth() + 1;
    const day = targetDate.getDate();
    const targetDatePrefix = `${month}/${day}`;
    
    // 更新选中日期文本
    if (dayIndex === 6) {
      this.selectedDateText = '今天';
    } else if (dayIndex === 5) {
      this.selectedDateText = '昨天';
    } else {
      this.selectedDateText = `${6 - dayIndex}天前`;
    }
    
    // 筛选记录（匹配 "M/D HH:MM" 格式）
    this.filteredRecords = this.playRecordList.filter(record => {
      return record.startTime.startsWith(targetDatePrefix);
    });
    
    console.log(`[PetStatus] 筛选日期: ${targetDatePrefix}, 找到 ${this.filteredRecords.length} 条记录`);
  }
  
  // 生成模拟历史数据
  private generateMockData(): void {
    // 前6天的逗宠次数：20，13，10，22，12，11
    const dailyCounts = [20, 13, 10, 22, 12, 11];
    const now = new Date();
    
    // 从6天前开始生成数据
    for (let dayIndex = 0; dayIndex < 6; dayIndex++) {
      const dayDate = new Date(now);
      dayDate.setDate(dayDate.getDate() - (6 - dayIndex)); // 6天前，5天前，...，1天前
      
      const count = dailyCounts[dayIndex];
      
      // 为当天生成count条记录
      for (let i = 0; i < count; i++) {
        // 随机时长：10秒到180秒（3分钟）
        const duration = Math.floor(Math.random() * 171) + 10;
        
        // 随机时间点：8:00到20:00之间
        const hour = 8 + Math.floor(Math.random() * 12);
        const minute = Math.floor(Math.random() * 60);
        const second = Math.floor(Math.random() * 60);
        
        const startTime = new Date(dayDate);
        startTime.setHours(hour, minute, second);
        
        const endTime = new Date(startTime);
        endTime.setSeconds(endTime.getSeconds() + duration);
        
        const record: PlayRecord = {
          id: this.dataManager.generateId(),
          startTime: this.dataManager.formatTime(startTime),
          endTime: this.dataManager.formatTime(endTime),
          duration: duration,
          durationText: this.dataManager.formatPlayDuration(duration)
        };
        
        this.dataManager.addPlayRecord(record);
      }
    }
    
    // 重新加载数据
    this.playRecordList = this.dataManager.getPlayRecords();
    
    // 更新今日次数
    this.todayCount = this.calculateTodayCount();
    
    // 更新图表数据（前6天固定，今天实时）
    const stats = this.dataManager.getRecent7DaysStats();
    this.weekDates = stats.dates;
    this.weekDurations = [...this.historicalCounts, this.todayCount];
    
    // 默认显示今天的记录
    this.filterRecordsByDay(6);
  }

  // 初始化MQTT服务
  private async initializeMQTT(): Promise<void> {
    console.log('[PetStatus] 开始初始化MQTT服务...');
    
    // 设置消息回调函数（处理接收到的数据）
    this.mqttService.setMessageCallback((message: MqttMessage) => {
      console.log('[PetStatus] 收到MQTT消息:', message);
      console.log('[PetStatus] 消息主题:', message.topic);
      console.log('[PetStatus] 消息内容:', message.payload);
      console.log('[PetStatus] 消息时间:', new Date().toLocaleString());
      
      // 处理订阅消息
      this.handleMqttMessage(message);
    });
    
    // 连接MQTT服务器
    const connected = await this.mqttService.connect();
    
    if (connected) {
      console.log('[PetStatus] MQTT连接成功');
      
      // 订阅主题
      const subscribed = await this.mqttService.subscribe('pet/status/upload');
      if (subscribed) {
        console.log('[PetStatus] 订阅主题成功: pet/status/upload');
      } else {
        console.error('[PetStatus] 订阅主题失败');
      }
    } else {
      console.error('[PetStatus] MQTT连接失败:', this.mqttService.errorMessage);
    }
  }
  
  // 初始化消息处理器
  private initializeMessageHandler(): void {
    console.log('[PetStatus] 初始化消息处理器...');
    
    // 添加消息处理器的回调函数（使用 addCallbacks 而不是 setCallbacks）
    this.messageHandler.addCallbacks({
      // 逗宠开始回调（MQTT触发）
      onPlayStart: (message: UnifiedMessage) => {
        console.log('[PetStatus] 收到开始逗宠消息:', message);
        // 调用MQTT触发方法（不发送MQTT指令）
        this.handleMqttPlayStart(message);
      },
      
      // 逗宠结束回调（MQTT触发）
      onPlayEnd: (message: UnifiedMessage) => {
        console.log('[PetStatus] 收到结束逗宠消息:', message);
        // 调用MQTT触发方法（不发送MQTT指令）
        this.handleMqttPlayEnd(message);
      }
    });
    
    console.log('[PetStatus] 消息处理器初始化完成');
  }
  
  // 处理MQTT订阅消息
  private handleMqttMessage(message: MqttMessage): void {
    console.log('[PetStatus] ========== 收到MQTT消息 ==========');
    console.log('[PetStatus] 消息主题:', message.topic);
    console.log('[PetStatus] 消息内容:', message.payload);
    console.log('[PetStatus] 消息时间:', new Date().toLocaleString());
    
    // 方式1：使用统一消息处理器处理新格式的消息
    try {
      const payload: UnifiedMessage = JSON.parse(message.payload) as UnifiedMessage;
      console.log('[PetStatus] 尝试解析为新格式消息:', JSON.stringify(payload));
      
      // 如果是新格式的消息（包含type和action字段）
      if (payload.type && payload.action) {
        console.log('[PetStatus] ✅ 检测到新格式消息');
        console.log('[PetStatus] 消息类型:', payload.type);
        console.log('[PetStatus] 消息动作:', payload.action);
        this.messageHandler.handleMqttMessage(message);
        console.log('[PetStatus] ========== 新格式消息处理完成 ==========');
        return;
      } else {
        console.log('[PetStatus] ❌ 不是新格式消息（缺少type或action字段）');
      }
    } catch (error) {
      console.log('[PetStatus] ❌ 新格式消息解析失败:', error);
    }
    
    // 方式2：处理旧格式的消息（pet/status/upload主题）
    console.log('[PetStatus] 尝试旧格式消息处理...');
    
    // 只处理pet/status/upload主题的消息
    if (message.topic !== 'pet/status/upload') {
      console.log('[PetStatus] ❌ 不是pet/status/upload主题，忽略消息');
      console.log('[PetStatus] ========== 消息处理结束 ==========');
      return;
    }
    
    console.log('[PetStatus] ✅ 检测到pet/status/upload主题消息');
    
    try {
      // 解析JSON数据
      const payload: PetStatusUpload = JSON.parse(message.payload) as PetStatusUpload;
      console.log('[PetStatus] 解析后的数据:', JSON.stringify(payload));
      
      // 验证数据格式
      if (!payload.startTime || !payload.endTime || !payload.duration || !payload.type) {
        console.error('[PetStatus] ❌ 数据格式不完整:', payload);
        console.log('[PetStatus] ========== 消息处理结束 ==========');
        return;
      }
      
      console.log('[PetStatus] ✅ 数据格式验证通过');
      console.log('[PetStatus] 开始时间:', payload.startTime);
      console.log('[PetStatus] 结束时间:', payload.endTime);
      console.log('[PetStatus] 持续时长:', payload.duration, '秒');
      console.log('[PetStatus] 消息类型:', payload.type);
      
      // 只处理type为"逗宠"的消息
      if (payload.type !== '逗宠') {
        console.log('[PetStatus] ❌ 忽略非逗宠类型消息:', payload.type);
        console.log('[PetStatus] ========== 消息处理结束 ==========');
        return;
      }
      
      console.log('[PetStatus] ✅ 检测到逗宠类型消息，开始处理...');
      
      // 创建逗宠记录
      const record: PlayRecord = {
        id: this.dataManager.generateId(),
        startTime: payload.startTime,
        endTime: payload.endTime,
        duration: payload.duration,
        durationText: this.dataManager.formatPlayDuration(payload.duration)
      };
      
      console.log('[PetStatus] 创建记录:', JSON.stringify(record));
      
      // 保存到本地
      this.dataManager.addPlayRecord(record);
      console.log('[PetStatus] ✅ 记录已保存到本地');
      
      // 更新UI列表
      this.playRecordList = this.dataManager.getPlayRecords();
      console.log('[PetStatus] ✅ UI列表已更新，记录数:', this.playRecordList.length);
      
      // 重新计算今日逗宠次数（避免手动递增导致的计数错误）
      this.todayCount = this.calculateTodayCount();
      console.log('[PetStatus] ✅ 今日逗宠次数:', this.todayCount);
      
      // 更新图表数据（只更新今天的数据）
      this.updateChartData();
      console.log('[PetStatus] ✅ 图表数据已更新');
      
      // 如果当前显示的是今天，更新筛选的记录
      if (this.selectedDayIndex === 6) {
        this.filterRecordsByDay(6);
        console.log('[PetStatus] ✅ 历史记录已更新');
      }
      
      console.log('[PetStatus] ========== 旧格式消息处理完成 ==========');
      
    } catch (error) {
      console.error('[PetStatus] ❌ 解析消息失败:', error);
      console.error('[PetStatus] 原始消息内容:', message.payload);
      console.log('[PetStatus] ========== 消息处理失败 ==========');
    }
  }

  // 开始逗宠
  private async startPlay(triggerSource: TriggerSource = 'manual'): Promise<void> {
    // 只有手动触发才发送MQTT指令
    if (triggerSource === 'manual') {
      // 构造指令消息
      const command: PetCommand = {
        type: 'play_ctrl',
        action: 'start'
      };
      
      const message = JSON.stringify(command);
      
      // 下发开始逗宠指令到MQTT主题
      const success = await this.mqttService.publish('pet/cmd/control', message);
      
      if (success) {
        // 只改变UI状态，不触发其他逻辑
        this.isPlayMode = true;
        console.log('[PetStatus] 开始逗宠指令下发成功');
      } else {
        console.error('[PetStatus] 开始逗宠指令下发失败');
      }
      return; // 手动触发到此结束，不执行后续逻辑
    }
    
    // MQTT触发：更新UI状态
    this.isPlayMode = true;
    this.playStartTime = Date.now();
    this.currentDuration = 0;
  }

  // 结束逗宠
  private async endPlay(triggerSource: TriggerSource = 'manual'): Promise<void> {
    // 只有手动触发才发送MQTT指令
    if (triggerSource === 'manual') {
      // 构造指令消息
      const command: PetCommand = {
        type: 'play_ctrl',
        action: 'stop'
      };
      
      const message = JSON.stringify(command);
      
      // 下发结束逗宠指令到MQTT主题
      const success = await this.mqttService.publish('pet/cmd/control', message);
      
      if (success) {
        // 只改变UI状态，不触发其他逻辑
        this.isPlayMode = false;
        console.log('[PetStatus] 结束逗宠指令下发成功');
      } else {
        console.error('[PetStatus] 结束逗宠指令下发失败');
      }
    }
  }

  // MQTT消息触发的开始逗宠处理
  private handleMqttPlayStart(message: UnifiedMessage): void {
    console.log('[PetStatus] MQTT触发开始逗宠');
    
    // 设置开始时间
    this.playStartTime = Date.now();
    this.currentDuration = 0;
    
    // 设置MQTT播放状态（显示时间）
    this.isMqttPlaying = true;
    
    // 启动计时器
    this.startTimer();
    
    console.log('[PetStatus] 计时器已启动');
  }
  
  // MQTT消息触发的结束逗宠处理
  private handleMqttPlayEnd(message: UnifiedMessage): void {
    console.log('[PetStatus] MQTT触发结束逗宠');
    
    // 停止计时器
    this.stopTimer();
    
    // 设置MQTT播放状态（隐藏时间）
    this.isMqttPlaying = false;
    
    // 计算持续时间
    let duration = 0;
    if (message.duration !== undefined && message.duration > 0) {
      // 如果消息中包含持续时间，使用消息中的数据
      duration = message.duration;
      console.log('[PetStatus] 使用消息中的duration:', duration);
    } else if (this.currentDuration > 0) {
      // 如果消息中没有duration，使用计时器计算的duration
      duration = this.currentDuration;
      console.log('[PetStatus] 使用计时器计算的duration:', duration);
    } else {
      // 如果都没有，使用默认值1秒（确保记录有效）
      duration = 1;
      console.log('[PetStatus] 使用默认duration:', duration);
    }
    
    // 获取最新的记录列表
    const records = this.dataManager.getPlayRecords();
    
    if (records.length > 0) {
      // 更新第一条记录（MessageHandler刚保存的，使用unshift添加到开头）
      const newRecord = records[0];
      newRecord.duration = duration;
      newRecord.durationText = this.dataManager.formatPlayDuration(duration);
      
      // 如果有开始时间，更新开始时间
      if (this.playStartTime > 0) {
        const startTime = new Date(this.playStartTime);
        newRecord.startTime = this.dataManager.formatTime(startTime);
      }
      
      // 如果有结束时间，更新结束时间
      const now = new Date();
      newRecord.endTime = this.dataManager.formatTime(now);
      
      // 使用AppStorage直接更新记录列表
      AppStorage.setOrCreate<PlayRecord[]>('play_records', records);
      console.log('[PetStatus] ✅ 更新记录成功');
      console.log('[PetStatus] 记录详情: id=' + newRecord.id + ', duration=' + duration + '秒');
      console.log('[PetStatus] 开始时间: ' + newRecord.startTime);
      console.log('[PetStatus] 结束时间: ' + newRecord.endTime);
    } else {
      console.log('[PetStatus] ⚠️ 没有找到记录，创建新记录');
      // 如果没有记录，创建一条新记录
      const now = new Date();
      const startTime = this.playStartTime > 0 ? new Date(this.playStartTime) : now;
      const record: PlayRecord = {
        id: this.dataManager.generateId(),
        startTime: this.dataManager.formatTime(startTime),
        endTime: this.dataManager.formatTime(now),
        duration: duration,
        durationText: this.dataManager.formatPlayDuration(duration)
      };
      this.dataManager.addPlayRecord(record);
      console.log('[PetStatus] ✅ 创建新记录成功');
      console.log('[PetStatus] 记录详情: id=' + record.id + ', duration=' + duration + '秒');
    }
    
    // 重新加载记录列表（从持久化数据中获取最新数据）
    this.playRecordList = this.dataManager.getPlayRecords();
    console.log('[PetStatus] ✅ UI列表已更新，记录数:', this.playRecordList.length);
    
    // 重新计算今日逗宠次数
    this.todayCount = this.calculateTodayCount();
    console.log('[PetStatus] ✅ 今日逗宠次数:', this.todayCount);
    
    // 重置计时数据
    this.currentDuration = 0;
    this.playStartTime = 0;
    
    // 更新图表数据（只更新今天的数据）
    this.updateChartData();
    console.log('[PetStatus] ✅ 图表数据已更新');
    
    // 如果当前显示的是今天，更新筛选的记录
    if (this.selectedDayIndex === 6) {
      this.filterRecordsByDay(6);
      console.log('[PetStatus] ✅ 历史记录已更新');
    }
    
    console.log('[PetStatus] MQTT结束逗宠成功，今日次数:', this.todayCount);
  }

  // 保存逗宠记录
  private savePlayRecord(): void {
    const now = new Date();
    const startTime = new Date(this.playStartTime);
    
    const record: PlayRecord = {
      id: this.dataManager.generateId(),
      startTime: this.dataManager.formatTime(startTime),
      endTime: this.dataManager.formatTime(now),
      duration: this.currentDuration, // 直接存储秒数
      durationText: this.dataManager.formatPlayDuration(this.currentDuration)
    };
    
    // 保存到本地
    this.dataManager.addPlayRecord(record);
    
    // 更新UI列表
    this.playRecordList = this.dataManager.getPlayRecords();
    
    console.log('[PetStatus] 保存逗宠记录:', record);
  }

  // 启动计时器（MQTT触发时调用）
  private startTimer(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
    }
    this.timer = setInterval(() => {
      this.currentDuration++;
    }, 1000);
  }

  // 停止计时器
  private stopTimer(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  // 更新图表
  private updateChart(): void {
    this.chartOptions = new Options({
      xAxis: { data: this.weekDates },
      yAxis: { min: 0, max: 25 },
      series: [{
        data: this.weekDurations,
        smooth: true,
        lineStyle: {
          color: '#0099FF',
          width: 2
        },
        areaStyle: { color: 'rgba(0,153,255,0.15)' }
      }]
    });
  }

  // 切换逗宠状态
  private async togglePlayMode(): Promise<void> {
    if (this.isPlayMode) {
      // 结束逗宠
      await this.endPlay();
    } else {
      // 开始逗宠
      await this.startPlay();
    }
  }

  build() {
    NavDestination() {
      Column() {
        // 1. 状态按钮：两个独立按钮控制逗宠
        Column() {
          if (this.isPlayMode) {
            // 逗宠中状态：显示结束逗宠按钮
            Text('结束逗宠')
              .padding({
                left: 40,
                right: 40,
                top: 12,
                bottom: 12
              })
              .borderRadius(50)
              .fontColor(Color.White)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .backgroundColor($r('app.color.playing_text_blue'))
              .onClick(async () => {
                await this.endPlay();
              });
          } else {
            // 未逗宠状态：显示进行逗宠按钮
            Text('进行逗宠')
              .padding({
                left: 40,
                right: 40,
                top: 12,
                bottom: 12
              })
              .borderRadius(50)
              .fontColor(Color.White)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .backgroundColor($r('app.color.not_playing_text_gray'))
              .onClick(async () => {
                await this.startPlay();
              });
          }
        }
        .margin({ bottom: 20 });

        // 显示当前逗宠时长和今日逗宠次数（同一行）
        Row() {
          // 已逗宠时长（MQTT触发时显示）
          if (this.isMqttPlaying) {
            Text(`已逗宠 ${Math.floor(this.currentDuration / 60)} 分 ${this.currentDuration % 60} 秒`)
              .fontSize(14)
              .fontColor($r('app.color.playing_text_blue'))
              .fontWeight(FontWeight.Bold);
          }

          Blank().layoutWeight(1);

          // 今日逗宠次数
          Text(`今日逗宠次数：${this.todayCount} 次`)
            .fontSize(14)
            .fontColor('#666666');
        }
        .width('100%')
        .height(30)
        .padding({ left: 16, right: 16 })
        .margin({ bottom: 12 });

        // 3. 逗宠次数统计（折线图容器）
        Column() {
          Text('近7天逗宠次数统计')
            .fontSize(16)
            .width('100%')
            .textAlign(TextAlign.Start)
            .margin({ bottom: 15 });

          // 添加折线图组件
          McLineChart({ options: this.chartOptions })
            .width('100%')
            .height(220);

          // 日期选择按钮
          Row() {
            ForEach(this.weekDates, (date: string, index: number) => {
              Column() {
                Text(date)
                  .fontSize(12)
                  .fontColor(this.selectedDayIndex === index ? $r('app.color.playing_text_blue') : '#666666')
                  .fontWeight(this.selectedDayIndex === index ? FontWeight.Bold : FontWeight.Normal);
                
                Text(`${this.weekDurations[index]}次`)
                  .fontSize(10)
                  .fontColor(this.selectedDayIndex === index ? $r('app.color.playing_text_blue') : '#999999')
                  .margin({ top: 4 });
              }
              .layoutWeight(1)
              .padding(8)
              .borderRadius(8)
              .backgroundColor(this.selectedDayIndex === index ? '#E3F2FD' : Color.Transparent)
              .onClick(() => {
                this.filterRecordsByDay(index);
              });
            }, (date: string) => date);
          }
          .width('100%')
          .margin({ top: 15 });
        }
        .width('100%')
        .padding(20)
        .backgroundColor(Color.White)
        .borderRadius(12)
        .margin({ bottom: 30 });

        // 4. 历史记录标题（显示选中日期）
        Row() {
          Text('历史记录')
            .fontSize(16);
          
          Text(`（${this.selectedDateText}）`)
            .fontSize(14)
            .fontColor('#666666');
        }
        .width('100%')
        .margin({ bottom: 15 });

        // 5. 操作按钮
        Row() {
          Text('刷新')
            .fontSize(18)
            .fontColor($r('app.color.playing_text_blue'))
            .onClick(() => {
              this.loadData();
              this.updateChart();
            });

          Text('清空')
            .fontSize(18)
            .fontColor($r('app.color.playing_text_blue'))
            .onClick(() => {
              // 只清除当天的记录
              const today = new Date();
              const month = today.getMonth() + 1;
              const day = today.getDate();
              const todayPrefix = `${month}/${day}`;
              
              this.dataManager.clearPlayRecordsByDate(todayPrefix);
              
              // 重新加载数据
              this.playRecordList = this.dataManager.getPlayRecords();
              this.todayCount = 0;
              
              // 如果当前显示的是今天，更新筛选的记录
              if (this.selectedDayIndex === 6) {
                this.filteredRecords = [];
              }
              
              // 前6天数据保持不变，今天清零
              this.weekDurations = [...this.historicalCounts, 0];
              this.updateChart();
            });
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ bottom: 25 });

        // 6. 历史记录列表
        List() {
          ForEach(this.filteredRecords, (item: PlayRecord) => {
            ListItem() {
              Column() {
                Row() {
                  Text('逗宠开始')
                    .fontSize(20)
                    .layoutWeight(1);
                  Text(item.startTime)
                    .fontSize(20);
                }
                .width('100%')
                .margin({ bottom: 12 });

                Row() {
                  Text('逗宠结束')
                    .fontSize(20)
                    .layoutWeight(1);
                  Text(item.endTime)
                    .fontSize(20);
                }
                .width('100%')
                .margin({ bottom: 12 });

                Row() {
                  Text('本次逗宠时长')
                    .fontSize(20)
                    .layoutWeight(1);
                  Text(item.durationText)
                    .fontSize(20);
                }
                .width('100%')
                .justifyContent(FlexAlign.SpaceBetween);
              }
              .width('100%')
              .padding(15)
              .backgroundColor('#fff')
              .borderRadius(12)
              .margin({ bottom: 10 });
            }
          });
        }
        .layoutWeight(1)
        .width('100%');
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_white'))
      .padding(20);
    }
    .title('PetStatus');
  }
}
