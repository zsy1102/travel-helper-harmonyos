/**
 * 分账结算组件
 */
import { Constants } from '../common/index'
import { Companion, SplitRecord, SettlementResult, Bill } from '../models/index'
import { DataStorage } from '../utils/index'

@Component
export struct SplitSettlement {
  @Prop isSeniorMode: boolean = false
  @Link bills: Bill[]
  @Link companions: Companion[]
  @State splitRecords: SplitRecord[] = []
  @State settlementResults: SettlementResult[] = []
  @State isReady: boolean = false

  aboutToAppear(): void {
    this.loadData()
    this.calculateSettlement()
  }

  private async loadData(): Promise<void> {
    try {
      const context = getContext(this)
      await DataStorage.init(context)
      const recordsJson = await DataStorage.getPreference('split_records')
      if (recordsJson) {
        const recordsArray = JSON.parse(recordsJson) as Record<string, Object>[]
        this.splitRecords = recordsArray.map(obj => SplitRecord.fromJSON(JSON.stringify(obj)))
      }
      this.isReady = true
    } catch (e) {
      console.error('加载分账记录失败', e)
      this.isReady = true
    }
  }

  private async saveData(): Promise<void> {
    try {
      const recordsArray: Record<string, Object>[] = this.splitRecords.map((r: SplitRecord): Record<string, Object> => {
        return JSON.parse(r.toJSON()) as Record<string, Object>
      })
      await DataStorage.setPreference('split_records', JSON.stringify(recordsArray))
    } catch (e) {
      console.error('保存分账记录失败', e)
    }
  }

  private calculateSettlement(): void {
    this.settlementResults = []
    
    // 计算每个人的应收应付
    this.companions.forEach(companion => {
      let totalPaid = 0
      let totalShouldPay = 0
      
      this.splitRecords.forEach(record => {
        if (record.payerId === companion.id) {
          totalPaid += record.totalAmount
        }
        
        const participant = record.participants.find(p => p.companionId === companion.id)
        if (participant) {
          totalShouldPay += participant.amount
        }
      })
      
      this.settlementResults.push(new SettlementResult(
        companion.id,
        companion.name,
        totalPaid,
        totalShouldPay
      ))
    })
    
    this.settlementResults = [...this.settlementResults]
  }

  private formatBalance(balance: number): string {
    if (balance > 0) {
      return '应收 ¥' + balance.toFixed(2)
    } else if (balance < 0) {
      return '应付 ¥' + Math.abs(balance).toFixed(2)
    }
    return '已平衡'
  }

  private getBalanceColor(balance: number): string {
    if (balance > 0) {
      return '#4CAF50' // 绿色 - 应收
    } else if (balance < 0) {
      return '#F44336' // 红色 - 应付
    }
    return Constants.COLORS.TEXT_SECONDARY // 灰色 - 平衡
  }

  build() {
    if (!this.isReady) {
      Column() {
        Text('加载中...')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
      }
    } else if (this.companions.length === 0) {
      Column() {
        Text('👥')
          .fontSize(this.isSeniorMode ? 48 : 32)
          .opacity(0.3)
        
        Text('请先添加同行人')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
    } else {
      Column() {
        // 标题
        Row() {
          Text('分账结算')
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
            .fontColor(Constants.COLORS.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
          
          Blank()
          
          Text('📊')
            .fontSize(this.isSeniorMode ? 28 : 20)
            .opacity(0.6)
        }
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
        
        // 结算结果列表
        ForEach(this.settlementResults, (result: SettlementResult) => {
          Row() {
            // 查找对应的同行人emoji
            Text(this.companions.find(c => c.id === result.companionId)?.emoji || '👤')
              .fontSize(this.isSeniorMode ? 28 : 20)
            
            Column() {
              Text(result.companionName)
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                .fontColor(Constants.COLORS.TEXT_PRIMARY)
                .fontWeight(FontWeight.Medium)
              
              Text('已付: ¥' + result.totalPaid.toFixed(2))
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                .fontColor(Constants.COLORS.TEXT_SECONDARY)
                .margin({ top: 2 })
              
              Text('应付: ¥' + result.totalShouldPay.toFixed(2))
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                .fontColor(Constants.COLORS.TEXT_SECONDARY)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            .layoutWeight(1)
            
            Text(this.formatBalance(result.balance))
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
              .fontColor(this.getBalanceColor(result.balance))
              .fontWeight(FontWeight.Bold)
          }
          .width('100%')
          .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
          .backgroundColor(Constants.COLORS.CARD_BG)
          .borderRadius(Constants.RADIUS.MEDIUM)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
        })
      }
      .width('100%')
    }
  }
}