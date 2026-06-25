/**
 * 输入框组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'

@Component
export struct CuteInput {
  @Link value: string
  @Prop placeholder: string = ''
  @Prop emoji: string = ''
  @Prop type: InputType = InputType.Normal
  @Prop maxLength: number = 100
  @Prop inputWidth: string | number = '100%'
  @Prop inputHeight: number = 48
  @Prop editable: boolean = true
  
  @State private isFocused: boolean = false
  
  build() {
    Row() {
      if (this.emoji) {
        Text(this.emoji)
          .fontSize(20)
          .margin({ right: Constants.SPACING.SM })
      }
      TextInput({ placeholder: this.placeholder, text: this.value })
        .width('100%')
        .height('100%')
        .type(this.type)
        .maxLength(this.maxLength)
        .enabled(this.editable)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontSize(Constants.FONT_SIZE.MD)
        .placeholderColor(Constants.COLORS.TEXT_SECONDARY)
        .placeholderFont({ size: Constants.FONT_SIZE.MD })
        .backgroundColor(Color.Transparent)
        .onChange((value: string) => {
          this.value = value
        })
    }
    .width(this.inputWidth)
    .height(this.inputHeight)
    .padding({ left: Constants.SPACING.MD, right: Constants.SPACING.MD })
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.MEDIUM)
    .border({
      width: this.isFocused ? 3 : 2,
      color: this.isFocused ? Constants.COLORS.PRIMARY : Constants.COLORS.PRIMARY_LIGHT
    })
    .shadow({
      radius: this.isFocused ? Constants.SHADOW.MEDIUM.radius : Constants.SHADOW.SMALL.radius,
      color: Constants.SHADOW.SMALL.color,
      offsetX: 0,
      offsetY: this.isFocused ? 4 : 2
    })
    .animation({
      duration: 200,
      curve: Curve.EaseOut
    })
  }
}
