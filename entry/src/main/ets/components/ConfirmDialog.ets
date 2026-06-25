/**
 * 确认弹窗组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'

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
  
  @State private scaleValue: number = 0.8
  
  build() {
    Column() {
      // 可爱的emoji图标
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
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.SM })
      
      Text(this.message)
        .fontSize(Constants.FONT_SIZE.MD)
        .fontColor(Constants.COLORS.TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .margin({ bottom: Constants.SPACING.LG })
        .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG })
      
      Row() {
        // 取消按钮
        Row() {
          Text(this.cancelText)
            .fontSize(Constants.FONT_SIZE.MD)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .fontWeight(FontWeight.Medium)
        }
        .layoutWeight(1)
        .height(44)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(Constants.COLORS.BACKGROUND)
        .borderRadius(Constants.RADIUS.MEDIUM)
        .border({
          width: 2,
          color: Constants.COLORS.TEXT_SECONDARY
        })
        .onClick(() => {
          this.onCancel()
          this.controller.close()
        })
        
        Blank().width(Constants.SPACING.MD)
        
        // 确认按钮
        Row() {
          Text('✓ ')
            .fontSize(Constants.FONT_SIZE.MD)
            .fontColor(Constants.COLORS.TEXT_LIGHT)
          Text(this.confirmText)
            .fontSize(Constants.FONT_SIZE.MD)
            .fontColor(Constants.COLORS.TEXT_LIGHT)
            .fontWeight(FontWeight.Medium)
        }
        .layoutWeight(1)
        .height(44)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(Constants.COLORS.PRIMARY)
        .borderRadius(Constants.RADIUS.MEDIUM)
        .shadow({
          radius: Constants.SHADOW.SMALL.radius,
          color: Constants.SHADOW.SMALL.color,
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
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.XLARGE)
    .shadow({
      radius: Constants.SHADOW.LARGE.radius,
      color: Constants.SHADOW.LARGE.color,
      offsetX: 0,
      offsetY: 8
    })
    .onAppear(() => {
      this.scaleValue = 1
    })
  }
}
