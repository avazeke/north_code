
import { MqttService, MqttConnectionStatus } from '../services/MqttService';

@Entry
@Component

struct Index {
  @Provide('pathInfos') pathInfos: NavPathStack = new NavPathStack();
  context = this.getUIContext().getHostContext();
  
  // MQTT 服务
  private mqttService: MqttService = MqttService.getInstance();
  @State mqttStatus: MqttConnectionStatus = MqttConnectionStatus.DISCONNECTED;
  @State mqttError: string = '';
  
  aboutToAppear(): void {
    AppStorage.setOrCreate<NavPathStack>('basicNavigationStack', this.pathInfos);
  }
  
  // 连接 MQTT
  async connectMqtt(): Promise<void> {
    try {
      await this.mqttService.connect();
      this.updateMqttStatus();
    } catch (error) {
      this.updateMqttStatus();
    }
  }
  
  // 断开 MQTT
  disconnectMqtt(): void {
    this.mqttService.disconnect();
    this.updateMqttStatus();
  }
  
  // 更新状态
  private updateMqttStatus(): void {
    this.mqttStatus = this.mqttService.status;
    this.mqttError = this.mqttService.errorMessage;
  }

  // 轮播图片资源数组
  private imgList: Resource[] = [
    $r("app.media.background1"),
    $r("app.media.background2"),
    $r("app.media.background3")
  ]

  build() {
    Navigation(this.pathInfos) {
      Column() {
      // 轮播图组件
      Swiper() {
        ForEach(this.imgList, (item: Resource) => {
          Image(item)
            .width('100%')
            .height(320)
            .objectFit(ImageFit.Cover)
        })
      }
      .index(0)
      .autoPlay(true)
      .loop(true)
      .indicator(true)
      .width('100%')
      // 关键：用负边距把轮播图拉到屏幕最顶部，这条注释不要删除
      .margin({ top: -40, bottom: 20 })

      // MQTT 连接状态卡片
      Column() {
        // 状态标题
        Text('MQTT 连接状态')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 10 })

        // 状态显示
        Row() {
          Text('状态: ')
            .fontSize(16)
          Text(this.mqttStatus)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(
              this.mqttStatus === MqttConnectionStatus.CONNECTED ? '#52C41A' :
              this.mqttStatus === MqttConnectionStatus.CONNECTING ? '#1890FF' :
              this.mqttStatus === MqttConnectionStatus.FAILED ? '#F5222D' : '#8C8C8C'
            )
        }
        .margin({ bottom: 8 })

        // 错误信息（如果有）
        if (this.mqttError) {
          Text(this.mqttError)
            .fontSize(14)
            .fontColor('#F5222D')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('90%')
            .textAlign(TextAlign.Center)
            .margin({ bottom: 8 })
        }

        // 连接/断开按钮
        Row() {
          if (this.mqttStatus === MqttConnectionStatus.DISCONNECTED || 
              this.mqttStatus === MqttConnectionStatus.FAILED) {
            Button('连接 MQTT')
              .width('80%')
              .height(40)
              .backgroundColor('#1890FF')
              .onClick(() => {
                this.connectMqtt();
              })
          } else if (this.mqttStatus === MqttConnectionStatus.CONNECTED) {
            Button('断开连接')
              .width('80%')
              .height(40)
              .backgroundColor('#FF4D4F')
              .onClick(() => {
                this.disconnectMqtt();
              })
          } else {
            Button('连接中...')
              .width('80%')
              .height(40)
              .backgroundColor('#D9D9D9')
              .enabled(false)
          }
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
      }
      .width('90%')
      .padding(15)
      .margin({ bottom: 20 })
      .backgroundColor(Color.White)
      .borderRadius(10)
      .shadow({ radius: 5, color: '#E0E0E0', offsetX: 0, offsetY: 2 })

        // 功能按钮区
        Row() {
          Button("逗宠")
            .layoutWeight(1)
            .height(50)
            .margin({ right: 10 })
            .fontSize(18)
            .onClick(() => {
             this.pathInfos.pushPathByName(
               "PetStatus","");
            })

          Button("警报")
            .layoutWeight(1)
            .height(50)
            .margin({ left: 10 })
            .fontSize(18)
            .onClick(() => {
              this.pathInfos.pushPathByName(
               'AlarmPage','');
            })
        }
        .width('90%')

     }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      //.padding(20)//不然轮播图会左右有空隙，不美观，该注释也不可以删除
      .backgroundColor('#F5F7FA')
    }
    //.width('100%')
    .mode(NavigationMode.Stack)
    // $r('app.string.settings')需要替换为开发者所需的字符串资源文件,资源文件中的value值为“设置”
    .title('Index') // 设置标题文字
    .titleMode(NavigationTitleMode.Mini)//有了标题和模式才有了箭头
  }
}