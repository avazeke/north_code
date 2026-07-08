import { McGaugeChart, Options } from '@mcui/mccharts'
import { AlarmRecord, AlarmState } from '../models/DataModels'
import { DataPersistenceManager } from '../utils/DataPersistenceManager'
import { MqttService, MqttConnectionStatus, MqttMessage } from '../services/MqttService';
import { MessageHandler, UnifiedMessage } from '../utils/MessageHandler'

// 定义报警指令接口
interface AlarmCommand {
  type: 'alert_ctrl';
  action: 'force' | 'cancel';
  deviceId?: string;
}

// 为每个NavDestination声明对外的实例化方法
@Builder
export function PageOneBuilder(name: string, param: string) {
  AlarmPage({ name: name, value: param });
}

@Component
struct AlarmPage {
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
  @State continueTime: number = 0; // 当前闯入时长（秒）
  @State isIntruding: boolean = false; // 是否正在闯入（实际报警状态）
  @State isAlarmButtonActive: boolean = false; // 报警按钮状态（UI状态，与实际报警状态分离）
  @State alarmOptions: Options | null = null;
  @State alarmRecordList: AlarmRecord[] = [];

  // 计时器
  private timer: number = -1;
  private intrudingStartTime: number = 0; // 闯入开始时间戳

  aboutToAppear() {
    // 加载历史记录
    this.loadRecords();
    
    // 初始化图表
    this.updateChart();
    
    // 初始化MQTT服务
    this.initializeMQTT();
    
    // 初始化消息处理器（通过 MessageHandler 接收 MQTT 消息）
    this.initializeMessageHandler();
    
    // 启动计时器（每秒更新一次）
    this.startTimer();
  }

  aboutToDisappear() {
    // 清理计时器
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    
    // 如果正在闯入，保存记录
    if (this.isIntruding && this.continueTime > 0) {
      this.saveAlarmRecord();
    }
  }

  // 加载历史记录
  private loadRecords(): void {
    this.alarmRecordList = this.dataManager.getAlarmRecords();
  }

  // 初始化MQTT服务
  private async initializeMQTT(): Promise<void> {
    console.log('[AlarmPage] 开始初始化MQTT服务...');
    
    // 设置消息回调函数（处理接收到的数据）
    this.mqttService.setMessageCallback((message: MqttMessage) => {
      console.log('[AlarmPage] 收到MQTT消息:', message);
      console.log('[AlarmPage] 消息主题:', message.topic);
      console.log('[AlarmPage] 消息内容:', message.payload);
      
      // 处理订阅消息
      this.handleMqttMessage(message);
    });
    
    // 连接MQTT服务器
    const connected = await this.mqttService.connect();
    if (connected) {
      console.log('[AlarmPage] MQTT连接成功');
      
      // 订阅主题
      const subscribed = await this.mqttService.subscribe('pet/status/upload');
      if (subscribed) {
        console.log('[AlarmPage] 订阅主题成功: pet/status/upload');
      } else {
        console.error('[AlarmPage] 订阅主题失败');
      }
    } else {
      console.error('[AlarmPage] MQTT连接失败:', this.mqttService.errorMessage);
    }
  }
  
  // 处理MQTT消息
  private handleMqttMessage(message: MqttMessage): void {
    try {
      // 尝试解析为新格式（UnifiedMessage）
      const data: UnifiedMessage = JSON.parse(message.payload) as UnifiedMessage;
      
      // 检查是否是新格式消息
      if (data.type && data.action) {
        console.log('[AlarmPage] 收到新格式消息:', data);
        
        // 通过 MessageHandler 分发消息
        this.messageHandler.handleMqttMessage(message);
      } else {
        console.log('[AlarmPage] 收到旧格式消息，忽略');
      }
    } catch (e) {
      console.error('[AlarmPage] 解析MQTT消息失败:', e);
    }
  }

  // 初始化消息处理器
  private initializeMessageHandler(): void {
    console.log('[AlarmPage] 初始化消息处理器...');
    
    // 添加消息处理器的回调函数（使用 addCallbacks 而不是 setCallbacks）
    this.messageHandler.addCallbacks({
      // 报警开始回调（MQTT触发，不影响按钮状态）
      onAlarmStart: (message: UnifiedMessage) => {
        console.log('[AlarmPage] 收到开始报警消息:', message);
        // 只触发实际报警逻辑，不改变按钮状态
        this.startIntruding();
      },
      
      // 报警结束回调（MQTT触发，不影响按钮状态）
      onAlarmEnd: (message: UnifiedMessage) => {
        console.log('[AlarmPage] 收到结束报警消息:', message);
        // 只触发实际报警逻辑，不改变按钮状态
        this.stopIntruding();
      }
    });
    
    console.log('[AlarmPage] 消息处理器初始化完成');
  }

  // 开始闯入
  private startIntruding(): void {
    this.isIntruding = true;
    this.intrudingStartTime = Date.now();
    this.continueTime = 0;
    this.updateChart(); // 立即更新仪表盘显示为0
    console.log('[AlarmPage] 开始闯入');
  }

  // 停止闯入
  private stopIntruding(): void {
    if (this.continueTime > 0) {
      // 保存闯入记录
      this.saveAlarmRecord();
    }
    
    this.isIntruding = false;
    this.continueTime = 0;
    this.intrudingStartTime = 0;
    this.updateChart(); // 立即更新仪表盘，复原为0
    console.log('[AlarmPage] 脱离闯入');
  }

  // 手动报警按钮点击处理
  private async handleAlarmButtonClick(): Promise<void> {
    // 构造报警指令
    const command: AlarmCommand = {
      type: 'alert_ctrl',
      action: this.isAlarmButtonActive ? 'cancel' : 'force'
    };
    
    const message = JSON.stringify(command);
    
    // 下发指令到MQTT主题
    const success = await this.mqttService.publish('pet/cmd/control', message);
    
    if (success) {
      // 只改变按钮UI状态，不触发实际报警逻辑
      this.isAlarmButtonActive = !this.isAlarmButtonActive;
      console.log('[AlarmPage] 报警指令下发成功，当前按钮状态:', this.isAlarmButtonActive ? '解除报警' : '报警');
    } else {
      console.error('[AlarmPage] 报警指令下发失败');
    }
  }

  // 保存闯入记录
  private saveAlarmRecord(): void {
    const now = new Date();
    const startTime = new Date(this.intrudingStartTime);
    
    const record: AlarmRecord = {
      id: this.dataManager.generateId(),
      startTime: this.dataManager.formatTime(startTime),
      endTime: this.dataManager.formatTime(now),
      duration: this.continueTime,
      durationText: this.dataManager.formatDuration(this.continueTime)
    };
    
    // 保存到本地
    this.dataManager.addAlarmRecord(record);
    
    // 更新UI列表
    this.alarmRecordList = this.dataManager.getAlarmRecords();
    
    console.log('[AlarmPage] 保存闯入记录:', record);
  }

  // 启动计时器
  private startTimer(): void {
    this.timer = setInterval(() => {
      if (this.isIntruding) {
        // 闯入中，累加时长
        this.continueTime++;
        this.updateChart();
      }
    }, 1000);
  }

  // 获取圆环颜色
  private getArcColor(): string {
    const t = Math.min(this.continueTime, 60);
    if (t <= 20) return '#36D399';
    if (t <= 40) return '#FFAA00';
    return '#F43F5E';
  }

  // 更新图表
  private updateChart(): void {
    const color = this.getArcColor();
    const displayValue = Math.min(this.continueTime, 60);

    this.alarmOptions = new Options({
      grid: { left: 10, right: 10, top: 10, bottom: 10 },
      animation: false,
      series: [{
        type: 'gauge',
        min: 0, max: 60,
        radius: '70%',
        center: ['50%', '50%'],
        startAngle: -Math.PI,
        endAngle: 0,
        splitNum: 6,
        backgroundArc: {
          show: true,
          color: '#EAEAEA',
          lineWidth: 22
        },
        data: [{
          value: displayValue,
          gradient: [color, color]
        }],
        arcLineWidth: 22,
        dataItemStyle: { lineCap: 'round' }
      }]
    });
  }

  // 获取报警等级文本
  private getAlarmLevelText(): string {
    const t = this.continueTime;
    if (t === 0) return '安全状态';
    if (t <= 20) return '轻微闯入';
    if (t <= 40) return '中度警告';
    return '高度危险！';
  }

  // 获取报警颜色
  private getAlarmColor(): string {
    const t = this.continueTime;
    if (t <= 20) return '#36D399';
    if (t <= 40) return '#FFAA00';
    return '#F43F5E';
  }

  build() {
    NavDestination() {
      Column() {
        // 1. 标题
        Text('红外闯入报警监测')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 30, bottom: 10 });

        // 2. 仪表盘
        if (this.alarmOptions) {
          McGaugeChart({ options: this.alarmOptions })
            .width(300)
            .height(300);
        }

        // 3. 危险等级文字
        Text(this.getAlarmLevelText())
          .fontSize(26)
          .fontColor(this.getAlarmColor())
          .fontWeight(FontWeight.Bold)
          .margin({ top: -90, bottom: 10 });

        // 4. 闯入时长文字
        Text(`闯入时长：${this.continueTime} 秒`)
          .fontSize(18)
          .margin({ bottom: 20 });

        // 5. 状态指示
        Text(this.isIntruding ? '🔴 闯入中...' : '🟢 安全')
          .fontSize(16)
          .fontColor(this.isIntruding ? '#F43F5E' : '#36D399')
          .margin({ bottom: 20 });

        // 6. 报警控制按钮（手动下发指令）
        Button(this.isAlarmButtonActive ? '解除报警' : '报警')
          .onClick(() => {
            this.handleAlarmButtonClick();
          })
          .width(150)
          .height(50)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .backgroundColor(this.isAlarmButtonActive ? '#36D399' : '#F43F5E')
          .fontColor(Color.White)
          .borderRadius(25)
          .margin({ bottom: 30 });

        // 7. 历史记录标题
        Text('历史记录')
          .fontSize(16)
          .width('100%')
          .textAlign(TextAlign.Start)
          .margin({ bottom: 15 });

        // 8. 操作按钮
        Row() {
          Text('刷新')
            .fontSize(18)
            .fontColor($r('app.color.playing_text_blue'))
            .onClick(() => {
              this.loadRecords();
            });

          Text('清空')
            .fontSize(18)
            .fontColor($r('app.color.playing_text_blue'))
            .onClick(() => {
              this.dataManager.clearAlarmRecords();
              this.alarmRecordList = [];
            });
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ bottom: 25 });

        // 9. 历史记录列表
        List() {
          ForEach(this.alarmRecordList, (item: AlarmRecord) => {
            ListItem() {
              Column() {
                Row() {
                  Text('闯入开始')
                    .fontSize(20)
                    .layoutWeight(1);
                  Text(item.startTime)
                    .fontSize(20);
                }
                .width('100%')
                .margin({ bottom: 12 });

                Row() {
                  Text('闯入结束')
                    .fontSize(20)
                    .layoutWeight(1);
                  Text(item.endTime)
                    .fontSize(20);
                }
                .width('100%')
                .margin({ bottom: 12 });

                Row() {
                  Text('本次闯入时长')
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
      .padding(10)
      .backgroundColor('#f5f5f5')
      .height('100%')
      .justifyContent(FlexAlign.Start);
    }
    .title('AlarmPage');
  }
}
