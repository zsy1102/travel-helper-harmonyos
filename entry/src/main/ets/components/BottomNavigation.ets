/**
 * 底部导航栏组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'
import { ThemeType, ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

interface TabItem {
  emoji: string
  label: string
}

@Component
export struct BottomNavigation {
  @Link currentIndex: number
  isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  onTabChange: (index: number) => void = () => {}

  // 5 个底部 Tab：行程、账单、行李、AI 助手、我的（景点从「我的」页面入口访问）
  private tabs: TabItem[] = [
    { emoji: Constants.EMOJI.ITINERARY, label: '行程' },
    { emoji: Constants.EMOJI.BILL, label: '账单' },
    { emoji: Constants.EMOJI.LUGGAGE, label: '行李' },
    { emoji: '💬', label: 'AI 助手' },
    { emoji: '👤', label: '我的' }
  ]

  build() {
    Row() {
      ForEach(this.tabs, (tab: TabItem, index: number) => {
        Column() {
          Text(tab.emoji)
            .fontSize(this.isSeniorMode ? (this.currentIndex === index ? 40 : 36) : (this.currentIndex === index ? 28 : 24))
            .animation({
              duration: 200,
              curve: Curve.EaseOut
            })

          Text(tab.label)
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
            .fontColor(this.currentIndex === index ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY)
            .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
            .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
        }
        .layoutWeight(1)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(this.currentIndex === index ? this.currentColors.PRIMARY_LIGHT : Color.Transparent)
        .borderRadius(this.currentRadius.LARGE)
        .onClick(() => {
          if (this.currentIndex !== index) {
            this.currentIndex = index
            this.onTabChange(index)
          }
        })
      })
    }
    .width('100%')
    .height(this.isSeniorMode ? 80 : 64)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius({ topLeft: this.currentRadius.XLARGE, topRight: this.currentRadius.XLARGE })
    .shadow({
      radius: this.currentShadow.LARGE.radius,
      color: this.currentShadow.LARGE.color,
      offsetX: 0,
      offsetY: -4
    })
  }
}