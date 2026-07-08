import router from '@ohos.router'
import { McGaugeChart, Options } from '@mcui/mccharts'

@Entry
@Component
struct DashboardExample {
  @State continueTime: number = 3;
  @State alarmOptions: Options | null = null;

  getArcColor() {
    if (this.continueTime <= 3) return '#36D399';
    if (this.continueTime <= 6) return '#FFAA00';
    return '#F43F5E';
  }

  aboutToAppear() {
    this.updateChart();
  }

  updateChart() {
    let color = this.getArcColor();
    this.alarmOptions = new Options({
      grid: { left:10, right:10, top:10, bottom:10 },
      animation: false,
      series: [{
        type: 'gauge',
        min:0, max:9,
        radius: '70%',
        center: ['50%','50%'],
        startAngle: -Math.PI,
        endAngle: 0,
        splitNum:3,
        backgroundArc: {
          show:true,
          color:'#EAEAEA',
          lineWidth:22
        },
        data: [{
          value: this.continueTime,
          gradient: [color, color]
        }],
        arcLineWidth:22,
        dataItemStyle: { lineCap:'round' }
      }]
    });
  }

  getAlarmLevelText() {
    let t = this.continueTime;
    if (t == 0) return "安全状态";
    if (t <=3) return "轻微闯入";
    if (t <=6) return "中度警告";
    return "高度危险！";
  }

  getAlarmColor() {
    let t = this.continueTime;
    if (t <=3) return "#36D399";
    if (t <=6) return "#FFAA00";
    return "#F43F5E";
  }

  build() {
    Navigation() {
      Column() {
        Text("红外闯入报警监测")
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 20 });

        if (this.alarmOptions) {
          McGaugeChart({ options: this.alarmOptions })
            .width(300)
            .height(300);
        }

        Text(this.getAlarmLevelText())
          .fontSize(26)
          .fontColor(this.getAlarmColor())
          .fontWeight(FontWeight.Bold)
          .margin({ top: 10 });

        Text(`闯入时长：${this.continueTime} 秒`)
          .fontSize(18)
          .margin({ top: 10 });

        Button("数值 +1")
          .onClick(() => {
            if (this.continueTime <9) {
              this.continueTime++;
              this.updateChart();
            }
          }).margin(30)
      }
      .width('100%')
      .padding(10)
      .backgroundColor('#f5f5f5')
      .height('100%')
      .justifyContent(FlexAlign.Start)
    }
    .title("报警监测页面")
  }
}