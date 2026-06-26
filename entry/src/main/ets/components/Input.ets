/**
 * 输入框组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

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
  @Prop isSeniorMode: boolean = false
  
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  
  @State private isFocused: boolean = false
  
  build() {
    Row() {
      if (this.emoji) {
        Text(this.emoji)
          .fontSize(this.isSeniorMode ? 24 : 20)
          .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
      }
      TextInput({ placeholder: this.placeholder, text: this.value })
        .width('100%')
        .height('100%')
        .type(this.type)
        .maxLength(this.maxLength)
        .enabled(this.editable)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
        .placeholderColor(this.currentColors.TEXT_SECONDARY)
        .placeholderFont({ size: this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD })
        .backgroundColor(Color.Transparent)
        .onChange((value: string) => {
          this.value = value
        })
    }
    .width(this.inputWidth)
    .height(this.isSeniorMode ? 68 : this.inputHeight)
    .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD, right: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
    .border({
      width: this.isFocused ? (this.isSeniorMode ? 4 : 3) : (this.isSeniorMode ? 3 : 2),
      color: this.isFocused ? this.currentColors.PRIMARY : this.currentColors.PRIMARY_LIGHT
    })
    .shadow({
      radius: this.isFocused ? this.currentShadow.MEDIUM.radius : this.currentShadow.SMALL.radius,
      color: this.currentShadow.SMALL.color,
      offsetX: 0,
      offsetY: this.isFocused ? 4 : 2
    })
    .animation({
      duration: 200,
      curve: Curve.EaseOut
    })
  }
}
