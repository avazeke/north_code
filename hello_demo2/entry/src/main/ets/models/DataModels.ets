// 红外闯入记录结构
export interface AlarmRecord {
  id: string;              // 记录唯一ID
  startTime: string;       // 闯入开始时间
  endTime: string;         // 闯入结束时间
  duration: number;        // 总时长（秒）
  durationText: string;    // 时长文本显示
}

// 逗宠记录结构
export interface PlayRecord {
  id: string;              // 记录唯一ID
  startTime: string;       // 逗宠开始时间
  endTime: string;         // 逗宠结束时间
  duration: number;        // 总时长（秒）
  durationText: string;    // 时长文本显示
}

// 每日逗宠统计
export interface DailyPlayStats {
  date: string;            // 日期 (YYYY-MM-DD)
  totalDuration: number;   // 当日总时长（分钟）
  playCount: number;       // 当日逗宠次数
}

// 红外闯入状态
export interface AlarmState {
  isIntruding: boolean;    // 是否正在闯入
  startTime: number;       // 闯入开始时间戳（毫秒）
  currentDuration: number; // 当前持续时长（秒）
}

// 逗宠状态接口
export interface PlayState {
  isPlaying: boolean;      // 是否正在逗宠
  startTime: number;       // 逗宠开始时间戳（毫秒）
  currentDuration: number; // 当前持续时长（秒）
  totalCount: number;      // 总逗宠次数
}

// 设备上报属性结构体
export interface DevicePropertyReport {
  deviceId: string;    // 设备ID
  switch: number;      // 硬件开关状态 0关/1开
  petPlay: boolean;    // 是否正在逗宠
  infrared: boolean;   // 红外闯入状态（true=有人闯入，false=无人）
}

// 下发指令结构体
export interface DeviceCommand {
  deviceId: string;    // 设备ID
  productId: string;   // 产品ID
  switch?: number;     // 开关指令（可选）
  petPlay?: boolean;   // 逗宠指令（可选）
}
