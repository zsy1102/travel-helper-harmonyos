/**
 * ID 生成器工具 - 统一生成各数据模型的唯一ID
 * 消除各模型中重复的 generateId() 方法
 */
export class IdGenerator {
  /**
   * 生成带前缀的唯一ID
   * @param prefix ID前缀，如 'itinerary'、'bill'、'luggage' 等
   * @returns 唯一ID字符串，格式：prefix_timestamp_随机串
   */
  static generate(prefix: string): string {
    return prefix + '_' + Date.now().toString() + '_' + Math.random().toString(36).substr(2, 9)
  }

  static readonly PREFIX_ITINERARY = 'itinerary'
  static readonly PREFIX_BILL = 'bill'
  static readonly PREFIX_LUGGAGE = 'luggage'
  static readonly PREFIX_ATTRACTION = 'attraction'
  static readonly PREFIX_PHOTO = 'photo'
  static readonly PREFIX_DIARY = 'diary'
  static readonly PREFIX_COMPANION = 'companion'
  static readonly PREFIX_STAMP = 'stamp'
  static readonly PREFIX_CITY = 'city'
}
