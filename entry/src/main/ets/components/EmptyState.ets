/**
 * 空状态组件 - 可爱提示风格
 */
import { Constants } from '../common/index'

@Component
export struct EmptyState {
  @Prop emoji: string = Constants.EMOJI.EMPTY
  @Prop title: string = '暂无数据'
  @Prop message: string = '点击下方按钮添加吧~'
  @Prop actionText: string = ''
  onAction: () => void = () => {}
  
  @State private floatY: number = 0
  
  build() {
    Column() {
      Text(this.emoji)
        .fontSize(64)
        .margin({ bottom: Constants.SPACING.LG })
        .offset({ y: this.floatY })
        .animation({
          duration: 1500,
          curve: Curve.EaseInOut,
          iterations: -1,
          playMode: PlayMode.Alternate
        })
      
      Text(this.title)
        .fontSize(Constants.FONT_SIZE.XL)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: Constants.SPACING.SM })
      
      Text(this.message)
        .fontSize(Constants.FONT_SIZE.MD)
        .fontColor(Constants.COLORS.TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .margin({ bottom: Constants.SPACING.LG })
      
      if (this.actionText) {
        Row() {
          Text('✨ ')
            .fontSize(Constants.FONT_SIZE.MD)
            .fontColor(Constants.COLORS.TEXT_LIGHT)
          Text(this.actionText)
            .fontSize(Constants.FONT_SIZE.MD)
            .fontColor(Constants.COLORS.TEXT_LIGHT)
            .fontWeight(FontWeight.Medium)
        }
        .height(48)
        .backgroundColor(Constants.COLORS.PRIMARY)
        .borderRadius(Constants.RADIUS.LARGE)
        .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG })
        .shadow({
          radius: Constants.SHADOW.MEDIUM.radius,
          color: Constants.SHADOW.MEDIUM.color,
          offsetX: 0,
          offsetY: 4
        })
        .onClick(() => {
          this.onAction()
        })
      }
    }
    .width('100%')
    .padding(Constants.SPACING.XL)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onAppear(() => {
      this.floatY = -10
    })
  }
}
