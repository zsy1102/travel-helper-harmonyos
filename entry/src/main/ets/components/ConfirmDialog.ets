/**
 * 确认弹窗组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

@CustomDialog
export struct ConfirmDialog {
  @Prop title: string = '提示'
  @Prop message: string = ''
  @Prop emoji: string = '🤔'
  @Prop confirmText: string = '确定'
  @Prop cancelText: string = '取消'
  onConfirm: () => void = () => {}
  onCancel: () => void = () => {}
  controller: CustomDialogController = new CustomDialogController({ builder: this })

  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig

  @State private scaleValue: number = 0.8

  build() {
    Column() {
      Text(this.emoji)
        .fontSize(56)
        .margin({ top: Constants.SPACING.LG, bottom: Constants.SPACING.MD })
        .scale({ x: this.scaleValue, y: this.scaleValue })
        .animation({
          duration: 300,
          curve: Curve.EaseOut
        })

      Text(this.title)
        .fontSize(Constants.FONT_SIZE.LG)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.SM })

      Text(this.message)
        .fontSize(Constants.FONT_SIZE.MD)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .margin({ bottom: Constants.SPACING.LG })
        .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG })

      Row() {
        Row() {
          Text(this.cancelText)
            .fontSize(Constants.FONT_SIZE.MD)
            .fontColor(this.currentColors.TEXT_SECONDARY)
            .fontWeight(FontWeight.Medium)
        }
        .layoutWeight(1)
        .height(44)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.currentColors.BACKGROUND)
        .borderRadius(this.currentRadius.MEDIUM)
        .border({
          width: 2,
          color: this.currentColors.TEXT_SECONDARY
        })
        .onClick(() => {
          this.onCancel()
          this.controller.close()
        })

        Blank().width(Constants.SPACING.MD)

        Row() {
          Text('✓ ')
            .fontSize(Constants.FONT_SIZE.MD)
            .fontColor(this.currentColors.TEXT_LIGHT)
          Text(this.confirmText)
            .fontSize(Constants.FONT_SIZE.MD)
            .fontColor(this.currentColors.TEXT_LIGHT)
            .fontWeight(FontWeight.Medium)
        }
        .layoutWeight(1)
        .height(44)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.currentColors.PRIMARY)
        .borderRadius(this.currentRadius.MEDIUM)
        .shadow({
          radius: this.currentShadow.SMALL.radius,
          color: this.currentShadow.SMALL.color,
          offsetX: 0,
          offsetY: 2
        })
        .onClick(() => {
          this.onConfirm()
          this.controller.close()
        })
      }
      .width('100%')
      .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG, bottom: Constants.SPACING.LG })
    }
    .width('80%')
    .padding(Constants.SPACING.LG)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.XLARGE)
    .shadow({
      radius: this.currentShadow.LARGE.radius,
      color: this.currentShadow.LARGE.color,
      offsetX: 0,
      offsetY: 8
    })
    .onAppear(() => {
      this.scaleValue = 1
    })
  }
}
