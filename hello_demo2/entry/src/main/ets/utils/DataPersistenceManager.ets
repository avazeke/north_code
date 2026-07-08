import { AlarmRecord, PlayRecord, DailyPlayStats, AlarmState, PlayState } from '../models/DataModels';

// AppStorage键名接口
interface StorageKeys {
  ALARM_RECORDS: string;
  PLAY_RECORDS: string;
  DAILY_STATS: string;
  ALARM_STATE: string;
  PLAY_STATE: string;
  TOTAL_PLAY_COUNT: string;
}

// 近7天统计数据接口
interface Recent7DaysStats {
  dates: string[];
  durations: number[];
}

/**
 * 数据持久化管理类
 * 使用AppStorage进行本地缓存
 */
export class DataPersistenceManager {
  private static instance: DataPersistenceManager;
  
  // AppStorage键名常量
  private readonly KEYS: StorageKeys = {
    ALARM_RECORDS: 'alarm_records',
    PLAY_RECORDS: 'play_records',
    DAILY_STATS: 'daily_play_stats',
    ALARM_STATE: 'alarm_state',
    PLAY_STATE: 'play_state',
    TOTAL_PLAY_COUNT: 'total_play_count'
  };

  private constructor() {
    this.initializeStorage();
  }

  static getInstance(): DataPersistenceManager {
    if (!DataPersistenceManager.instance) {
      DataPersistenceManager.instance = new DataPersistenceManager();
    }
    return DataPersistenceManager.instance;
  }

  // 初始化存储
  private initializeStorage(): void {
    // 初始化闯入记录列表
    if (!AppStorage.has(this.KEYS.ALARM_RECORDS)) {
      AppStorage.setOrCreate<AlarmRecord[]>(this.KEYS.ALARM_RECORDS, []);
    }
    
    // 初始化逗宠记录列表
    if (!AppStorage.has(this.KEYS.PLAY_RECORDS)) {
      AppStorage.setOrCreate<PlayRecord[]>(this.KEYS.PLAY_RECORDS, []);
    }
    
    // 初始化每日统计
    if (!AppStorage.has(this.KEYS.DAILY_STATS)) {
      AppStorage.setOrCreate<DailyPlayStats[]>(this.KEYS.DAILY_STATS, []);
    }
    
    // 初始化闯入状态
    if (!AppStorage.has(this.KEYS.ALARM_STATE)) {
      const initialState: AlarmState = {
        isIntruding: false,
        startTime: 0,
        currentDuration: 0
      };
      AppStorage.setOrCreate<AlarmState>(this.KEYS.ALARM_STATE, initialState);
    }
    
    // 初始化逗宠状态
    if (!AppStorage.has(this.KEYS.PLAY_STATE)) {
      const initialState: PlayState = {
        isPlaying: false,
        startTime: 0,
        currentDuration: 0,
        totalCount: 0
      };
      AppStorage.setOrCreate<PlayState>(this.KEYS.PLAY_STATE, initialState);
    }
    
    // 初始化总逗宠次数
    if (!AppStorage.has(this.KEYS.TOTAL_PLAY_COUNT)) {
      AppStorage.setOrCreate<number>(this.KEYS.TOTAL_PLAY_COUNT, 0);
    }
  }

  // ========== 红外闯入相关 ==========
  
  // 获取所有闯入记录
  getAlarmRecords(): AlarmRecord[] {
    return AppStorage.get<AlarmRecord[]>(this.KEYS.ALARM_RECORDS) || [];
  }

  // 添加闯入记录
  addAlarmRecord(record: AlarmRecord): void {
    const records = this.getAlarmRecords();
    records.unshift(record); // 新记录添加到开头
    AppStorage.setOrCreate<AlarmRecord[]>(this.KEYS.ALARM_RECORDS, records);
  }

  // 清空闯入记录
  clearAlarmRecords(): void {
    AppStorage.setOrCreate<AlarmRecord[]>(this.KEYS.ALARM_RECORDS, []);
  }

  // 获取闯入状态
  getAlarmState(): AlarmState {
    return AppStorage.get<AlarmState>(this.KEYS.ALARM_STATE) || {
      isIntruding: false,
      startTime: 0,
      currentDuration: 0
    };
  }

  // 更新闯入状态
  updateAlarmState(state: AlarmState): void {
    AppStorage.setOrCreate<AlarmState>(this.KEYS.ALARM_STATE, state);
  }

  // ========== 逗宠相关 ==========
  
  // 获取所有逗宠记录
  getPlayRecords(): PlayRecord[] {
    return AppStorage.get<PlayRecord[]>(this.KEYS.PLAY_RECORDS) || [];
  }

  // 添加逗宠记录
  addPlayRecord(record: PlayRecord): void {
    const records = this.getPlayRecords();
    records.unshift(record); // 新记录添加到开头
    AppStorage.setOrCreate<PlayRecord[]>(this.KEYS.PLAY_RECORDS, records);
    
    // 更新每日统计
    this.updateDailyStats(record);
    
    // 增加总次数
    const totalCount = this.getTotalPlayCount();
    AppStorage.setOrCreate<number>(this.KEYS.TOTAL_PLAY_COUNT, totalCount + 1);
  }

  // 清空逗宠记录
  clearPlayRecords(): void {
    AppStorage.setOrCreate<PlayRecord[]>(this.KEYS.PLAY_RECORDS, []);
    AppStorage.setOrCreate<DailyPlayStats[]>(this.KEYS.DAILY_STATS, []);
    AppStorage.setOrCreate<number>(this.KEYS.TOTAL_PLAY_COUNT, 0);
  }
  
  // 清空指定日期的逗宠记录
  clearPlayRecordsByDate(datePrefix: string): void {
    const records = this.getPlayRecords();
    // 只保留不匹配该日期的记录
    const filteredRecords = records.filter(record => !record.startTime.startsWith(datePrefix));
    AppStorage.setOrCreate<PlayRecord[]>(this.KEYS.PLAY_RECORDS, filteredRecords);
    
    // 更新总次数
    AppStorage.setOrCreate<number>(this.KEYS.TOTAL_PLAY_COUNT, filteredRecords.length);
  }

  // 获取逗宠状态
  getPlayState(): PlayState {
    return AppStorage.get<PlayState>(this.KEYS.PLAY_STATE) || {
      isPlaying: false,
      startTime: 0,
      currentDuration: 0,
      totalCount: 0
    };
  }

  // 更新逗宠状态
  updatePlayState(state: PlayState): void {
    AppStorage.setOrCreate<PlayState>(this.KEYS.PLAY_STATE, state);
  }

  // 获取总逗宠次数
  getTotalPlayCount(): number {
    return AppStorage.get<number>(this.KEYS.TOTAL_PLAY_COUNT) || 0;
  }

  // 更新总逗宠次数
  updateTotalPlayCount(count: number): void {
    AppStorage.setOrCreate<number>(this.KEYS.TOTAL_PLAY_COUNT, count);
  }

  // ========== 每日统计相关 ==========
  
  // 获取每日统计（近7天）
  getDailyStats(): DailyPlayStats[] {
    return AppStorage.get<DailyPlayStats[]>(this.KEYS.DAILY_STATS) || [];
  }

  // 更新每日统计
  private updateDailyStats(record: PlayRecord): void {
    const stats = this.getDailyStats();
    const dateStr = this.extractDateFromTime(record.startTime);
    
    // 查找当天的统计记录
    let dailyStat = stats.find(s => s.date === dateStr);
    
    if (dailyStat) {
      // 更新当天统计
      dailyStat.totalDuration += record.duration;
      dailyStat.playCount += 1;
    } else {
      // 创建新的统计记录
      dailyStat = {
        date: dateStr,
        totalDuration: record.duration,
        playCount: 1
      };
      stats.unshift(dailyStat);
    }
    
    // 只保留近30天的数据
    const recentStats = stats.slice(0, 30);
    AppStorage.setOrCreate<DailyPlayStats[]>(this.KEYS.DAILY_STATS, recentStats);
  }

  // 获取近7天的统计数据（用于折线图）
  getRecent7DaysStats(): Recent7DaysStats {
    const stats = this.getDailyStats();
    const result: Recent7DaysStats = {
      dates: [],
      durations: []
    };
    
    // 获取近7天的日期
    const now = new Date();
    for (let i = 6; i >= 0; i--) {
      const date = new Date(now);
      date.setDate(date.getDate() - i);
      const dateStr = this.formatDate(date);
      
      // 查找当天的统计
      const dayStat = stats.find(s => s.date === dateStr);
      
      result.dates.push(this.formatDateLabel(date));
      // 将秒数转换为分钟数（用于折线图显示）
      result.durations.push(dayStat ? Math.ceil(dayStat.totalDuration / 60) : 0);
    }
    
    return result;
  }

  // ========== 工具方法 ==========
  
  // 从时间字符串提取日期 (YYYY-MM-DD)
  private extractDateFromTime(timeStr: string): string {
    // 假设时间格式为 "M/D HH:mm" 或 "YYYY-MM-DD HH:mm:ss"
    const parts = timeStr.split(' ');
    if (parts[0].includes('-')) {
      return parts[0]; // 已经是 YYYY-MM-DD 格式
    }
    
    // 处理 M/D 格式，转换为完整日期
    const now = new Date();
    const monthDay = parts[0].split('/');
    const month = parseInt(monthDay[0]) - 1;
    const day = parseInt(monthDay[1]);
    
    return `${now.getFullYear()}-${String(month + 1).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
  }

  // 格式化日期为 YYYY-MM-DD
  private formatDate(date: Date): string {
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    return `${year}-${month}-${day}`;
  }

  // 格式化日期为显示标签（如 "周一"）
  private formatDateLabel(date: Date): string {
    const weekDays = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
    return weekDays[date.getDay()];
  }

  // 生成唯一ID
  generateId(): string {
    return `${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
  }

  // 格式化时间显示
  formatTime(date: Date): string {
    const month = date.getMonth() + 1;
    const day = date.getDate();
    const hour = String(date.getHours()).padStart(2, '0');
    const minute = String(date.getMinutes()).padStart(2, '0');
    return `${month}/${day} ${hour}:${minute}`;
  }

  // 格式化时长显示（秒转分钟）
  formatDuration(seconds: number): string {
    if (seconds < 60) {
      return `${seconds}秒`;
    }
    const minutes = Math.floor(seconds / 60);
    const remainingSeconds = seconds % 60;
    if (remainingSeconds === 0) {
      return `${minutes}分钟`;
    }
    return `${minutes}分${remainingSeconds}秒`;
  }

  // 格式化时长显示（秒转分钟，用于逗宠）
  formatPlayDuration(seconds: number): string {
    if (seconds < 60) {
      return `${seconds}秒`;
    }
    const minutes = Math.floor(seconds / 60);
    const remainingSeconds = seconds % 60;
    if (remainingSeconds === 0) {
      return `${minutes}分钟`;
    }
    return `${minutes}分${remainingSeconds}秒`;
  }
}
