/**
 * 底部导航栏组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'
import { ThemeType } from '../utils/ThemeManager'

interface TabItem {
  emoji: string
  label: string
}

@Component
export struct BottomNavigation {
  @Link currentIndex: number
  isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'
  onTabChange: (index: number) => void = () => {}

  private tabs: TabItem[] = [
    { emoji: Constants.EMOJI.ITINERARY, label: '行程' },
    { emoji: Constants.EMOJI.BILL, label: '账单' },
    { emoji: Constants.EMOJI.LUGGAGE, label: '行李' },
    { emoji: Constants.EMOJI.ATTRACTION, label: '景点' },
    { emoji: Constants.EMOJI.ALBUM, label: '相册' }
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
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.XS)
            .fontColor(this.currentIndex === index ? Constants.COLORS.PRIMARY : Constants.COLORS.TEXT_SECONDARY)
            .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
            .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
        }
        .layoutWeight(1)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(this.currentIndex === index ? Constants.COLORS.PRIMARY_LIGHT : Color.Transparent)
        .borderRadius(Constants.RADIUS.LARGE)
        .onClick(() => {
          if (this.currentIndex !== index) {
            this.currentIndex = index
            this.onTabChange(index)
          }
        })
      })
    }
    .width('100%')
    .height(this.isSeniorMode ? 96 : 64)
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius({ topLeft: Constants.RADIUS.XLARGE, topRight: Constants.RADIUS.XLARGE })
    .shadow({
      radius: Constants.SHADOW.LARGE.radius,
      color: Constants.SHADOW.LARGE.color,
      offsetX: 0,
      offsetY: -4
    })
  }
}