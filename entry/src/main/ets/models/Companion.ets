/**
 * 同行人模型 - 用于AA分账
 */
@Observed
export class Companion {
  id: string = ''
  name: string = ''
  avatar: string = ''
  emoji: string = '👤'
  createdAt: number = Date.now()

  constructor(
    id: string = '',
    name: string = '',
    avatar: string = '',
    emoji: string = '👤'
  ) {
    this.id = id || this.generateId()
    this.name = name
    this.avatar = avatar
    this.emoji = emoji
  }

  private generateId(): string {
    return 'companion_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }

  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      name: this.name,
      avatar: this.avatar,
      emoji: this.emoji,
      createdAt: this.createdAt
    })
  }

  static fromJSON(json: string): Companion {
    const obj: Record<string, Object> = JSON.parse(json)
    const companion = new Companion()
    companion.id = obj['id'] as string
    companion.name = obj['name'] as string
    companion.avatar = obj['avatar'] as string
    companion.emoji = obj['emoji'] as string
    companion.createdAt = obj['createdAt'] as number
    return companion
  }
}

/**
 * 分账记录模型
 */
@Observed
export class SplitRecord {
  billId: string = ''
  payerId: string = ''
  payerName: string = ''
  totalAmount: number = 0
  currency: string = 'CNY'
  participants: Participant[] = []
  createdAt: number = Date.now()

  constructor(
    billId: string = '',
    payerId: string = '',
    payerName: string = '',
    totalAmount: number = 0,
    currency: string = 'CNY'
  ) {
    this.billId = billId
    this.payerId = payerId
    this.payerName = payerName
    this.totalAmount = totalAmount
    this.currency = currency
  }

  toJSON(): string {
    return JSON.stringify({
      billId: this.billId,
      payerId: this.payerId,
      payerName: this.payerName,
      totalAmount: this.totalAmount,
      currency: this.currency,
      participants: this.participants.map((p: Participant): Record<string, Object> => JSON.parse(p.toJSON())),
      createdAt: this.createdAt
    })
  }

  static fromJSON(json: string): SplitRecord {
    const obj: Record<string, Object> = JSON.parse(json)
    const record = new SplitRecord()
    record.billId = obj['billId'] as string
    record.payerId = obj['payerId'] as string
    record.payerName = obj['payerName'] as string
    record.totalAmount = obj['totalAmount'] as number
    record.currency = obj['currency'] as string
    record.createdAt = obj['createdAt'] as number
    record.participants = (obj['participants'] as Record<string, Object>[]).map(pObj => {
      return Participant.fromJSON(JSON.stringify(pObj))
    })
    return record
  }
}

/**
 * 参与人模型
 */
@Observed
export class Participant {
  companionId: string = ''
  companionName: string = ''
  amount: number = 0

  constructor(
    companionId: string = '',
    companionName: string = '',
    amount: number = 0
  ) {
    this.companionId = companionId
    this.companionName = companionName
    this.amount = amount
  }

  toJSON(): string {
    return JSON.stringify({
      companionId: this.companionId,
      companionName: this.companionName,
      amount: this.amount
    })
  }

  static fromJSON(json: string): Participant {
    const obj: Record<string, Object> = JSON.parse(json)
    return new Participant(
      obj['companionId'] as string,
      obj['companionName'] as string,
      obj['amount'] as number
    )
  }
}

/**
 * 分账结算结果
 */
export class SettlementResult {
  companionId: string = ''
  companionName: string = ''
  totalPaid: number = 0
  totalShouldPay: number = 0
  balance: number = 0 // 正数表示应收，负数表示应付

  constructor(
    companionId: string = '',
    companionName: string = '',
    totalPaid: number = 0,
    totalShouldPay: number = 0
  ) {
    this.companionId = companionId
    this.companionName = companionName
    this.totalPaid = totalPaid
    this.totalShouldPay = totalShouldPay
    this.balance = totalPaid - totalShouldPay
  }
}