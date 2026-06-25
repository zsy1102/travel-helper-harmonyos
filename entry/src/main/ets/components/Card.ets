/**
 * 卡片组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'

@Component
export struct Card {
  @Prop cardWidth: string | number = '100%'
  @Prop cardHeight: string | number = 'auto'
  @Prop cardPadding: number = Constants.SPACING.MD
  @Prop cardRadius: number = Constants.RADIUS.LARGE
  @Prop cardBgColor: string = Constants.COLORS.CARD_BG
  @Prop cardShadow: boolean = true
  @Prop enableAnimation: boolean = false
  @BuilderParam content: () => void
  
  @State private scaleValue: number = 1
  
  build() {
    Column() {
      this.content()
    }
    .width(this.cardWidth)
    .height(this.cardHeight)
    .padding(this.cardPadding)
    .backgroundColor(this.cardBgColor)
    .borderRadius(this.cardRadius)
    .shadow(this.cardShadow ? {
      radius: Constants.SHADOW.MEDIUM.radius,
      color: Constants.SHADOW.MEDIUM.color,
      offsetX: Constants.SHADOW.MEDIUM.offsetX,
      offsetY: Constants.SHADOW.MEDIUM.offsetY
    } : undefined)
    .scale({ x: this.scaleValue, y: this.scaleValue })
    .animation(this.enableAnimation ? {
      duration: 150,
      curve: Curve.EaseOut
    } : undefined)
    .onTouch((event: TouchEvent) => {
      if (this.enableAnimation) {
        if (event.type === TouchType.Down) {
          this.scaleValue = 0.97
        } else if (event.type === TouchType.Up) {
          this.scaleValue = 1
        }
      }
    })
  }
}
