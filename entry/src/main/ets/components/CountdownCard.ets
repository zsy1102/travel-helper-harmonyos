/**
 * 出发倒计时卡片组件
 */
import { Constants } from '../common/index'
import { TripInfo, CheckItem } from '../models/index'
import { DataStorage, ThemeType } from '../utils/index'
import { ColorConfig, RadiusConfig } from '../utils/ThemeManager'

@Component
export struct CountdownCard {
  @Prop isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @State tripInfo: TripInfo | null = null
  @State countdown: string = ''
  @State currentTime: string = ''
  @State isExpanded: boolean = false
  @State isReady: boolean = false
  @State showSettingsDialog: boolean = false
  @State newDestination: string = ''
  @State newDepartureDate: string = ''
  @State newDepartureTime: string = '08:00'
  @State isDeparted: boolean = false
  private updateTimer: number = 0

  aboutToAppear(): void {
    this.loadTripInfo()
    this.startCountdownTimer()
  }

  aboutToDisappear(): void {
    if (this.updateTimer) {
      clearInterval(this.updateTimer)
    }
  }

  private async loadTripInfo(): Promise<void> {
    try {
      const context = getContext(this)
      await DataStorage.init(context)
      const tripInfoJson = await DataStorage.getPreference('current_trip_info')
      if (tripInfoJson) {
        this.tripInfo = TripInfo.fromJSON(tripInfoJson)
        this.updateCountdown()
      } else {
        // 创建默认旅行信息
        this.tripInfo = new TripInfo('', '', '', '08:00', '')
        this.tripInfo.checkItems = TripInfo.getDefaultCheckItems()
      }
      this.isReady = true
    } catch (e) {
      console.error('加载旅行信息失败', e)
      this.tripInfo = new TripInfo('', '', '', '08:00', '')
      this.tripInfo.checkItems = TripInfo.getDefaultCheckItems()
      this.isReady = true
    }
  }

  private startCountdownTimer(): void {
    this.updateCurrentTime()
    this.updateCountdown()
    this.updateTimer = setInterval(() => {
      this.updateCurrentTime()
      this.updateCountdown()
    }, 1000)
  }

  private updateCurrentTime(): void {
    const now = new Date()
    const year = now.getFullYear()
    const month = String(now.getMonth() + 1).padStart(2, '0')
    const day = String(now.getDate()).padStart(2, '0')
    const hours = String(now.getHours()).padStart(2, '0')
    const minutes = String(now.getMinutes()).padStart(2, '0')
    const seconds = String(now.getSeconds()).padStart(2, '0')
    this.currentTime = `${year}-${month}-${day} ${hours}:${minutes}:${seconds}`
  }

  private updateCountdown(): void {
    if (!this.tripInfo || !this.tripInfo.departureDate) {
      this.countdown = '未设置出发日期'
      return
    }

    const formattedDate = this.formatDate(this.tripInfo.departureDate)
    const departureTime = formattedDate + ' ' + this.tripInfo.departureTime
    const departure = new Date(departureTime).getTime()
    const now = Date.now()
    const diff = departure - now

    if (diff <= 0) {
      this.isDeparted = true
      const absDiff = Math.abs(diff)
      const days = Math.floor(absDiff / (1000 * 60 * 60 * 24))
      const hours = Math.floor((absDiff % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60))
      const minutes = Math.floor((absDiff % (1000 * 60 * 60)) / (1000 * 60))
      
      if (days > 0) {
        this.countdown = this.isSeniorMode ? `${days}天${hours}时` : `${days}天${hours}时${minutes}分`
      } else if (hours > 0) {
        this.countdown = this.isSeniorMode ? `${hours}时${minutes}分` : `${hours}时${minutes}分`
      } else {
        this.countdown = `${minutes}分`
      }
      return
    }

    this.isDeparted = false

    const days = Math.floor(diff / (1000 * 60 * 60 * 24))
    const hours = Math.floor((diff % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60))
    const minutes = Math.floor((diff % (1000 * 60 * 60)) / (1000 * 60))
    const seconds = Math.floor((diff % (1000 * 60)) / 1000)

    if (days > 0) {
      // 老年模式紧凑显示：去掉分钟，避免长文本截断
      this.countdown = this.isSeniorMode ? `${days}天${hours}时` : `${days}天${hours}时${minutes}分`
    } else if (hours > 0) {
      this.countdown = this.isSeniorMode ? `${hours}时${minutes}分` : `${hours}时${minutes}分`
    } else if (minutes > 0) {
      this.countdown = this.isSeniorMode ? `${minutes}分` : `${minutes}分`
    } else {
      this.countdown = `${seconds}秒`
    }
  }

  private formatDate(dateStr: string): string {
    if (dateStr.includes('-')) {
      return dateStr
    }
    const parts = dateStr.split('.')
    if (parts.length === 3) {
      const year = parts[0]
      const month = String(parseInt(parts[1])).padStart(2, '0')
      const day = String(parseInt(parts[2])).padStart(2, '0')
      return `${year}-${month}-${day}`
    }
    return dateStr
  }

  private async toggleCheckItem(item: CheckItem): Promise<void> {
    if (!this.tripInfo) return
    
    item.isChecked = !item.isChecked
    const updatedCheckItems = [...this.tripInfo.checkItems]
    this.tripInfo.checkItems = updatedCheckItems
    this.tripInfo!.updatedAt = Date.now()
    
    try {
      await DataStorage.setPreference('current_trip_info', this.tripInfo!.toJSON())
    } catch (e) {
      console.error('保存检查项失败', e)
    }
  }

  private openSettings(): void {
    if (!this.tripInfo) return
    this.newDestination = this.tripInfo.destination
    this.newDepartureDate = this.tripInfo.departureDate
    this.newDepartureTime = this.tripInfo.departureTime
    this.showSettingsDialog = true
  }

  private async saveSettings(): Promise<void> {
    if (!this.tripInfo) return
    
    this.tripInfo.destination = this.newDestination
    this.tripInfo.departureDate = this.newDepartureDate
    this.tripInfo.departureTime = this.newDepartureTime
    this.tripInfo.updatedAt = Date.now()
    
    try {
      await DataStorage.setPreference('current_trip_info', this.tripInfo.toJSON())
      this.updateCountdown()
    } catch (e) {
      console.error('保存旅行信息失败', e)
    }
    
    this.showSettingsDialog = false
  }

  build() {
    if (!this.isReady || !this.tripInfo) {
      Blank()
    } else {
      Stack({ alignContent: Alignment.Center }) {
        Column() {
          // 倒计时主卡片
          Column() {
            Row() {
              Column() {
                Text('✈️')
                  .fontSize(this.isSeniorMode ? 26 : 20)
                
                Text('当前时间')
                  .fontSize(this.isSeniorMode ? 12 : Constants.FONT_SIZE.XS)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .margin({ top: 2 })
                
                Text(this.currentTime)
                  .fontSize(this.isSeniorMode ? 12 : Constants.FONT_SIZE.XS)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .maxLines(1)
              }
              .alignItems(HorizontalAlign.Center)
              .layoutWeight(this.isSeniorMode ? 2.1 : 1.8)
              
              Column() {
                if (this.tripInfo.destination) {
                  Text(this.tripInfo.destination)
                    .fontSize(this.isSeniorMode ? 18 : Constants.FONT_SIZE.MD)
                    .fontColor(this.currentColors.TEXT_PRIMARY)
                    .fontWeight(FontWeight.Bold)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                
                Text(this.tripInfo.departureDate || '设置出发日期')
                  .fontSize(this.isSeniorMode ? 12 : Constants.FONT_SIZE.XS)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .margin({ top: 2 })
                  .maxLines(1)
              }
              .alignItems(HorizontalAlign.Center)
              .layoutWeight(2.2)
              .margin({ left: this.isSeniorMode ? 3 : 8, right: this.isSeniorMode ? 3 : 8 })
              
              Column() {
                Text(this.isDeparted ? '已出发' : '距离出发')
                  .fontSize(this.isSeniorMode ? 12 : Constants.FONT_SIZE.XS)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                
                Text(this.countdown)
                  .fontSize(this.isSeniorMode ? 18 : 15)
                  .fontColor(this.isDeparted ? this.currentColors.SUCCESS : this.currentColors.PRIMARY)
                  .fontWeight(FontWeight.Bold)
                  .margin({ top: 2 })
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Center)
              .layoutWeight(this.isSeniorMode ? 2.7 : 3.2)
              
              Text('⚙️')
                .fontSize(this.isSeniorMode ? 22 : 18)
                .margin({ left: 2 })
                .onClick(() => {
                  this.openSettings()
                })
            }
            .width('100%')
            .padding({
              left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
              right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
              top: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM,
              bottom: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM
            })
            
            // 展开/收起临行检查项
            if (this.tripInfo.departureDate) {
              Row() {
                Text('临行检查项')
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                
                Blank()
                
                Text(this.isExpanded ? '收起' : '展开')
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.PRIMARY)
                
                Text(this.isExpanded ? '▼' : '▶')
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.PRIMARY)
                  .margin({ left: 4 })
              }
              .width('100%')
              .padding({
                left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
                right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
                bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
              })
              .onClick(() => {
                this.isExpanded = !this.isExpanded
              })
              
              // 检查项列表
              if (this.isExpanded) {
                Column() {
                  ForEach(this.tripInfo.checkItems, (item: CheckItem) => {
                    Row() {
                      Text(item.isChecked ? '✅' : '⬜')
                        .fontSize(this.isSeniorMode ? 28 : 20)
                        .onClick(() => {
                          this.toggleCheckItem(item)
                        })
                      
                      Text(item.emoji)
                        .fontSize(this.isSeniorMode ? 28 : 20)
                        .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                      
                      Text(item.content)
                        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                        .fontColor(item.isChecked ? this.currentColors.TEXT_SECONDARY : this.currentColors.TEXT_PRIMARY)
                        .fontWeight(item.isChecked ? FontWeight.Normal : FontWeight.Medium)
                        .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                        .layoutWeight(1)
                    }
                    .width('100%')
                    .padding({
                      left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
                      right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
                      top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
                      bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
                    })
                  })
                }
                .width('100%')
              }
            }
          }
          .width('100%')
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(this.currentRadius.LARGE)
          .shadow({
            radius: Constants.SHADOW.MEDIUM.radius,
            color: Constants.SHADOW.MEDIUM.color,
            offsetX: 0,
            offsetY: 4
          })
        }
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
        
        // 设置对话框：全屏居中浮层覆盖
        if (this.showSettingsDialog) {
          Column() {
            // 半透明遮罩
            Blank()
              .width('100%')
              .height('100%')
              .backgroundColor('rgba(0,0,0,0.45)')
          }
          .width('100%')
          .height('100%')
          .onClick(() => {
            this.showSettingsDialog = false
          })
          
          Column() {
            Column() {
              Text('设置出发信息')
                .fontSize(this.isSeniorMode ? 22 : Constants.FONT_SIZE.XXL)
                .fontColor(this.currentColors.TEXT_PRIMARY)
                .fontWeight(FontWeight.Bold)
                .margin({ bottom: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.MD })
              
              Scroll() {
                Column() {
                  TextInput({ placeholder: '目的地', text: this.newDestination })
                    .fontSize(this.isSeniorMode ? 18 : Constants.FONT_SIZE.MD)
                    .placeholderColor(this.currentColors.TEXT_SECONDARY)
                    .onChange((value: string) => {
                      this.newDestination = value
                    })
                    .width('100%')
                    .height(this.isSeniorMode ? 50 : 40)
                    .borderRadius(this.currentRadius.MEDIUM)
                    .backgroundColor(this.currentColors.CARD_BG)
                    .margin({ bottom: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
                  
                  TextInput({ placeholder: '出发日期 (YYYY-MM-DD)', text: this.newDepartureDate })
                    .fontSize(this.isSeniorMode ? 18 : Constants.FONT_SIZE.MD)
                    .placeholderColor(this.currentColors.TEXT_SECONDARY)
                    .onChange((value: string) => {
                      this.newDepartureDate = value
                    })
                    .width('100%')
                    .height(this.isSeniorMode ? 50 : 40)
                    .borderRadius(this.currentRadius.MEDIUM)
                    .backgroundColor(this.currentColors.CARD_BG)
                    .margin({ bottom: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
                  
                  TextInput({ placeholder: '出发时间 (HH:MM)', text: this.newDepartureTime })
                    .fontSize(this.isSeniorMode ? 18 : Constants.FONT_SIZE.MD)
                    .placeholderColor(this.currentColors.TEXT_SECONDARY)
                    .onChange((value: string) => {
                      this.newDepartureTime = value
                    })
                    .width('100%')
                    .height(this.isSeniorMode ? 50 : 40)
                    .borderRadius(this.currentRadius.MEDIUM)
                    .backgroundColor(this.currentColors.CARD_BG)
                    .margin({ bottom: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.LG })
                }
              }
              .layoutWeight(1)
              .scrollBar(BarState.Off)
              .width('100%')
              
              Row() {
                Button('取消')
                  .fontSize(this.isSeniorMode ? 18 : Constants.FONT_SIZE.MD)
                  .backgroundColor(this.currentColors.CARD_BG)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .borderRadius(this.currentRadius.MEDIUM)
                  .width('45%')
                  .height(this.isSeniorMode ? 48 : 38)
                  .onClick(() => {
                    this.showSettingsDialog = false
                  })
                
                Button('保存')
                  .fontSize(this.isSeniorMode ? 18 : Constants.FONT_SIZE.MD)
                  .backgroundColor(this.currentColors.PRIMARY)
                  .fontColor('#FFFFFF')
                  .borderRadius(this.currentRadius.MEDIUM)
                  .width('45%')
                  .height(this.isSeniorMode ? 48 : 38)
                  .onClick(() => {
                    this.saveSettings()
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceAround)
            }
            .width('100%')
            .padding(this.isSeniorMode ? Constants.SPACING.LG : Constants.SPACING.LG)
          }
          .width('88%')
          .constraintSize({
            maxHeight: this.isSeniorMode ? '70%' : '80%',
            minHeight: this.isSeniorMode ? 320 : 360
          })
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(this.currentRadius.XLARGE)
          .shadow({
            radius: Constants.SHADOW.LARGE.radius,
            color: Constants.SHADOW.LARGE.color,
            offsetX: 0,
            offsetY: 8
          })
        }
      }
      .width('100%')
      .alignContent(Alignment.TopStart)
    }
  }
}