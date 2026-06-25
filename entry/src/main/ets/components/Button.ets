/**
 * 按钮组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'

export interface ButtonStyle {
  bgColor: string
  textColor: string
  borderColor: string
}

export interface SizeStyle {
  height: number
  fontSize: number
  padding: number
}

@Component
export struct CuteButton {
  @Prop text: string = ''
  @Prop emoji: string = ''
  @Prop type: 'primary' | 'secondary' | 'outline' = 'primary'
  @Prop btnSize: 'small' | 'medium' | 'large' = 'medium'
  @Prop disabled: boolean = false
  @Prop btnWidth: string | number = 'auto'
  onBtnClick: () => void = () => {}
  
  @State private isPressed: boolean = false
  
  private getButtonStyle(): ButtonStyle {
    if (this.type === 'primary') {
      return {
        bgColor: Constants.COLORS.PRIMARY,
        textColor: Constants.COLORS.TEXT_LIGHT,
        borderColor: Constants.COLORS.PRIMARY_DARK
      }
    } else if (this.type === 'secondary') {
      return {
        bgColor: Constants.COLORS.SECONDARY,
        textColor: Constants.COLORS.TEXT_LIGHT,
        borderColor: Constants.COLORS.SECONDARY_DARK
      }
    } else {
      return {
        bgColor: 'transparent',
        textColor: Constants.COLORS.PRIMARY,
        borderColor: Constants.COLORS.PRIMARY
      }
    }
  }
  
  private getSizeStyle(): SizeStyle {
    if (this.btnSize === 'small') {
      return { height: 32, fontSize: Constants.FONT_SIZE.SM, padding: Constants.SPACING.SM }
    } else if (this.btnSize === 'medium') {
      return { height: 44, fontSize: Constants.FONT_SIZE.MD, padding: Constants.SPACING.MD }
    } else {
      return { height: 56, fontSize: Constants.FONT_SIZE.LG, padding: Constants.SPACING.LG }
    }
  }
  
  build() {
    Row() {
      if (this.emoji) {
        Text(this.emoji)
          .fontSize(this.getSizeStyle().fontSize + 4)
          .margin({ right: 4 })
      }
      Text(this.text)
        .fontSize(this.getSizeStyle().fontSize)
        .fontColor(this.getButtonStyle().textColor)
        .fontWeight(FontWeight.Medium)
    }
    .width(this.btnWidth)
    .height(this.getSizeStyle().height)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.disabled ? Constants.COLORS.TEXT_SECONDARY : this.getButtonStyle().bgColor)
    .borderRadius(Constants.RADIUS.LARGE)
    .border({
      width: this.type === 'outline' ? 2 : 0,
      color: this.getButtonStyle().borderColor
    })
    .padding({ left: this.getSizeStyle().padding, right: this.getSizeStyle().padding })
    .shadow({
      radius: this.isPressed ? 2 : Constants.SHADOW.SMALL.radius,
      color: Constants.SHADOW.SMALL.color,
      offsetX: 0,
      offsetY: this.isPressed ? 1 : 2
    })
    .opacity(this.disabled ? 0.6 : 1)
    .scale({ x: this.isPressed ? 0.95 : 1, y: this.isPressed ? 0.95 : 1 })
    .animation({
      duration: 200,
      curve: Curve.EaseOut
    })
    .onClick(() => {
      if (!this.disabled) {
        this.onBtnClick()
      }
    })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.isPressed = true
      } else if (event.type === TouchType.Up) {
        this.isPressed = false
      }
    })
  }
}
