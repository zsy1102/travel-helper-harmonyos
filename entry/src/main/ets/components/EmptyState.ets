/**
 * 空状态组件 - 可爱提示风格
 */
import { Constants } from '../common/index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

@Component
export struct EmptyState {
  @Prop emoji: string = Constants.EMOJI.EMPTY
  @Prop title: string = '暂无数据'
  @Prop message: string = '点击下方按钮添加吧~'
  @Prop actionText: string = ''
  @Prop isSeniorMode: boolean = false
  onAction: () => void = () => {}

  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig

  @State private floatY: number = 0
  
  build() {
    Column() {
      Text(this.emoji)
        .fontSize(this.isSeniorMode ? 100 : 64)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.LG })
        .offset({ y: this.floatY })
        .animation({
          duration: 1500,
          curve: Curve.EaseInOut,
          iterations: -1,
          playMode: PlayMode.Alternate
        })
      
      Text(this.title)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XXXL : Constants.FONT_SIZE.XL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      
      Text(this.message)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.MD)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.LG })
      
      if (this.actionText) {
        Row() {
          Text('✨ ')
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.MD)
            .fontColor(this.currentColors.TEXT_LIGHT)
          Text(this.actionText)
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.MD)
            .fontColor(this.currentColors.TEXT_LIGHT)
            .fontWeight(FontWeight.Medium)
        }
        .height(this.isSeniorMode ? 80 : 48)
        .backgroundColor(this.currentColors.PRIMARY)
        .borderRadius(this.currentRadius.LARGE)
        .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.LG, right: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.LG })
        .shadow({
          radius: this.currentShadow.MEDIUM.radius,
          color: this.currentShadow.MEDIUM.color,
          offsetX: this.currentShadow.MEDIUM.offsetX,
          offsetY: this.currentShadow.MEDIUM.offsetY
        })
        .onClick(() => {
          this.onAction()
        })
      }
    }
    .width('100%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.XL)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onAppear(() => {
      this.floatY = -10
    })
  }
}
