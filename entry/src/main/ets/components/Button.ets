/**
 * 按钮组件 - 治愈卡通手绘风格
 */
import { Constants } from '../common/index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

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
  @Prop type: 'primary' | 'secondary' | 'outline' | 'danger' = 'primary'
  @Prop btnSize: 'small' | 'medium' | 'large' = 'medium'
  @Prop disabled: boolean = false
  @Prop btnWidth: string | number = 'auto'
  @Prop isSeniorMode: boolean = false
  onBtnClick: () => void = () => {}
  
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  
  @State private isPressed: boolean = false
  
  private getButtonStyle(): ButtonStyle {
    if (this.type === 'primary') {
      return {
        bgColor: this.currentColors.PRIMARY,
        textColor: this.currentColors.TEXT_LIGHT,
        borderColor: this.currentColors.PRIMARY_DARK
      }
    } else if (this.type === 'secondary') {
      return {
        bgColor: this.currentColors.SECONDARY,
        textColor: this.currentColors.TEXT_LIGHT,
        borderColor: this.currentColors.SECONDARY_DARK
      }
    } else if (this.type === 'danger') {
      return {
        bgColor: this.currentColors.ERROR,
        textColor: this.currentColors.TEXT_LIGHT,
        borderColor: this.currentColors.ERROR
      }
    } else {
      return {
        bgColor: 'transparent',
        textColor: this.currentColors.PRIMARY,
        borderColor: this.currentColors.PRIMARY
      }
    }
  }
  
  private getSizeStyle(): SizeStyle {
    if (this.isSeniorMode) {
      if (this.btnSize === 'small') {
        return { height: 56, fontSize: Constants.SENIOR_FONT_SIZE.MD, padding: Constants.SENIOR_SPACING.MD }
      } else if (this.btnSize === 'medium') {
        return { height: 72, fontSize: Constants.SENIOR_FONT_SIZE.LG, padding: Constants.SENIOR_SPACING.LG }
      } else {
        return { height: 88, fontSize: Constants.SENIOR_FONT_SIZE.XL, padding: Constants.SENIOR_SPACING.LG }
      }
    }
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
          .fontSize(this.getSizeStyle().fontSize)
          .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : 4 })
      }
      Text(this.text)
        .fontSize(this.getSizeStyle().fontSize)
        .fontColor(this.getButtonStyle().textColor)
        .fontWeight(FontWeight.Medium)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width(this.btnWidth === 'auto' ? 'auto' : this.btnWidth)
    .height(this.getSizeStyle().height)
    .constraintSize({
      minWidth: this.isSeniorMode ? 120 : 64,
      maxWidth: this.btnWidth === 'auto' ? (this.isSeniorMode ? 220 : 200) : this.btnWidth
    })
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.disabled ? this.currentColors.TEXT_SECONDARY : this.getButtonStyle().bgColor)
    .borderRadius(this.currentRadius.LARGE)
    .border({
      width: this.type === 'outline' ? 2 : 0,
      color: this.getButtonStyle().borderColor
    })
    .padding({
      left: this.getSizeStyle().padding,
      right: this.getSizeStyle().padding
    })
    .shadow({
      radius: this.isPressed ? 2 : this.currentShadow.SMALL.radius,
      color: this.currentShadow.SMALL.color,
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
