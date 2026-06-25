/**
 * 行李项数据模型
 */
@Observed
export class LuggageItem {
  id: string = ''
  itineraryId: string = ''
  name: string = ''
  category: string = 'other'
  isPacked: boolean = false
  quantity: number = 1
  note: string = ''
  createdAt: number = Date.now()
  
  constructor(
    id: string = '',
    itineraryId: string = '',
    name: string = '',
    category: string = 'other',
    isPacked: boolean = false,
    quantity: number = 1,
    note: string = ''
  ) {
    this.id = id || this.generateId()
    this.itineraryId = itineraryId
    this.name = name
    this.category = category
    this.isPacked = isPacked
    this.quantity = quantity
    this.note = note
  }
  
  private generateId(): string {
    return 'luggage_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }
  
  getCategoryEmoji(): string {
    const emojiMap: Record<string, string> = {
      'clothing': '👕',
      'electronics': '📱',
      'toiletries': '🧴',
      'documents': '📄',
      'other': '📦'
    }
    return emojiMap[this.category] || '📦'
  }
  
  getCategoryName(): string {
    const nameMap: Record<string, string> = {
      'clothing': '衣物',
      'electronics': '电子产品',
      'toiletries': '洗漱用品',
      'documents': '证件文件',
      'other': '其他'
    }
    return nameMap[this.category] || '其他'
  }
  
  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      itineraryId: this.itineraryId,
      name: this.name,
      category: this.category,
      isPacked: this.isPacked,
      quantity: this.quantity,
      note: this.note,
      createdAt: this.createdAt
    })
  }
  
  static fromJSON(json: string): LuggageItem {
    const obj: Record<string, Object> = JSON.parse(json)
    const item = new LuggageItem()
    item.id = obj['id'] as string
    item.itineraryId = obj['itineraryId'] as string
    item.name = obj['name'] as string
    item.category = obj['category'] as string
    item.isPacked = obj['isPacked'] as boolean
    item.quantity = obj['quantity'] as number
    item.note = obj['note'] as string
    item.createdAt = obj['createdAt'] as number
    return item
  }
}
