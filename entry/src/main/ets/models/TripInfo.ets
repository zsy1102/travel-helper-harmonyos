/**
 * 旅行信息模型 - 用于倒计时和临行提醒
 */
@Observed
export class CheckItem {
  id: string = ''
  content: string = ''
  isChecked: boolean = false
  emoji: string = '✅'
  createdAt: number = Date.now()

  constructor(
    id: string = '',
    content: string = '',
    isChecked: boolean = false,
    emoji: string = '✅'
  ) {
    this.id = id || this.generateId()
    this.content = content
    this.isChecked = isChecked
    this.emoji = emoji
  }

  private generateId(): string {
    return 'check_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }

  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      content: this.content,
      isChecked: this.isChecked,
      emoji: this.emoji,
      createdAt: this.createdAt
    })
  }

  static fromJSON(json: string): CheckItem {
    const obj: Record<string, Object> = JSON.parse(json)
    const item = new CheckItem()
    item.id = obj['id'] as string
    item.content = obj['content'] as string
    item.isChecked = obj['isChecked'] as boolean
    item.emoji = obj['emoji'] as string
    item.createdAt = obj['createdAt'] as number
    return item
  }
}

@Observed
export class TripInfo {
  id: string = ''
  itineraryId: string = ''
  departureDate: string = ''
  departureTime: string = '08:00'
  destination: string = ''
  checkItems: CheckItem[] = []
  createdAt: number = Date.now()
  updatedAt: number = Date.now()

  constructor(
    id: string = '',
    itineraryId: string = '',
    departureDate: string = '',
    departureTime: string = '08:00',
    destination: string = ''
  ) {
    this.id = id || this.generateId()
    this.itineraryId = itineraryId
    this.departureDate = departureDate
    this.departureTime = departureTime
    this.destination = destination
  }

  private generateId(): string {
    return 'tripinfo_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }

  // 默认临行检查项
  static getDefaultCheckItems(): CheckItem[] {
    return [
      new CheckItem('', '身份证/护照', false, '🪪'),
      new CheckItem('', '充电宝', false, '🔋'),
      new CheckItem('', '钥匙', false, '🔑'),
      new CheckItem('', '钱包/银行卡', false, '💳'),
      new CheckItem('', '手机', false, '📱'),
      new CheckItem('', '药品', false, '💊')
    ]
  }

  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      itineraryId: this.itineraryId,
      departureDate: this.departureDate,
      departureTime: this.departureTime,
      destination: this.destination,
      checkItems: this.checkItems.map((item: CheckItem): Record<string, Object> => JSON.parse(item.toJSON())),
      createdAt: this.createdAt,
      updatedAt: this.updatedAt
    })
  }

  static fromJSON(json: string): TripInfo {
    const obj: Record<string, Object> = JSON.parse(json)
    const tripInfo = new TripInfo()
    tripInfo.id = obj['id'] as string
    tripInfo.itineraryId = obj['itineraryId'] as string
    tripInfo.departureDate = obj['departureDate'] as string
    tripInfo.departureTime = obj['departureTime'] as string
    tripInfo.destination = obj['destination'] as string
    tripInfo.createdAt = obj['createdAt'] as number
    tripInfo.updatedAt = obj['updatedAt'] as number
    tripInfo.checkItems = (obj['checkItems'] as Record<string, Object>[]).map(itemObj => {
      return CheckItem.fromJSON(JSON.stringify(itemObj))
    })
    return tripInfo
  }
}