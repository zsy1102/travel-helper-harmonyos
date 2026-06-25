/**
 * 账单数据模型
 */
@Observed
export class Bill {
  id: string = ''
  itineraryId: string = ''
  title: string = ''
  amount: number = 0
  category: string = 'other'
  date: string = ''
  note: string = ''
  createdAt: number = Date.now()
  
  constructor(
    id: string = '',
    itineraryId: string = '',
    title: string = '',
    amount: number = 0,
    category: string = 'other',
    date: string = '',
    note: string = ''
  ) {
    this.id = id || this.generateId()
    this.itineraryId = itineraryId
    this.title = title
    this.amount = amount
    this.category = category
    this.date = date
    this.note = note
  }
  
  private generateId(): string {
    return 'bill_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }
  
  getCategoryEmoji(): string {
    const emojiMap: Record<string, string> = {
      'food': '🍜',
      'transport': '🚗',
      'accommodation': '🏨',
      'ticket': '🎫',
      'shopping': '🛍️',
      'other': '💰'
    }
    return emojiMap[this.category] || '💰'
  }
  
  getCategoryName(): string {
    const nameMap: Record<string, string> = {
      'food': '餐饮',
      'transport': '交通',
      'accommodation': '住宿',
      'ticket': '门票',
      'shopping': '购物',
      'other': '其他'
    }
    return nameMap[this.category] || '其他'
  }
  
  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      itineraryId: this.itineraryId,
      title: this.title,
      amount: this.amount,
      category: this.category,
      date: this.date,
      note: this.note,
      createdAt: this.createdAt
    })
  }
  
  static fromJSON(json: string): Bill {
    const obj: Record<string, Object> = JSON.parse(json)
    const bill = new Bill()
    bill.id = obj['id'] as string
    bill.itineraryId = obj['itineraryId'] as string
    bill.title = obj['title'] as string
    bill.amount = obj['amount'] as number
    bill.category = obj['category'] as string
    bill.date = obj['date'] as string
    bill.note = obj['note'] as string
    bill.createdAt = obj['createdAt'] as number
    return bill
  }
}
