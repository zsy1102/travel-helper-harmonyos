/**
 * 卡片组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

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
  
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  
  @State private scaleValue: number = 1
  
  build() {
    Column() {
      this.content()
    }
    .width(this.cardWidth)
    .height(this.cardHeight)
    .padding(this.cardPadding)
    .backgroundColor(this.cardBgColor === Constants.COLORS.CARD_BG ? this.currentColors.CARD_BG : this.cardBgColor)
    .borderRadius(this.cardRadius === Constants.RADIUS.LARGE ? this.currentRadius.LARGE : this.cardRadius)
    .shadow(this.cardShadow ? {
      radius: this.currentShadow.MEDIUM.radius,
      color: this.currentShadow.MEDIUM.color,
      offsetX: this.currentShadow.MEDIUM.offsetX,
      offsetY: this.currentShadow.MEDIUM.offsetY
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
