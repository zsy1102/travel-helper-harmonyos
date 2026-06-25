import { Constants } from '../common/index'
import { CuteButton } from './Button'

@CustomDialog
struct LocationPickerDialog {
  controller: CustomDialogController
  @State currentLocation: string = '获取中...'
  @State isLocating: boolean = false
  @State manualInput: string = ''
  private onLocationSelected: (location: string) => void = () => {}
  
  private initLocation: string = ''
  
  aboutToAppear() {
    this.manualInput = this.initLocation
  }
  
  async getCurrentLocation() {
    this.isLocating = true
    try {
      const location = await this.fetchLocation()
      this.currentLocation = location || '无法获取位置'
      if (location) {
        this.onLocationSelected(location)
      }
    } catch {
      this.currentLocation = '定位失败'
    }
    this.isLocating = false
  }
  
  private async fetchLocation(): Promise<string> {
    return new Promise((resolve) => {
      setTimeout(() => {
        resolve('北京市朝阳区')
      }, 1000)
    })
  }
  
  build() {
    Column() {
      Text('选择位置')
        .fontSize(Constants.FONT_SIZE.LG)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.MD })
      
      Row() {
        Text(Constants.EMOJI.LOCATION)
          .fontSize(24)
        Text(this.isLocating ? '📍 定位中...' : this.currentLocation)
          .fontSize(Constants.FONT_SIZE.MD)
          .fontColor(Constants.COLORS.TEXT_PRIMARY)
      }
      .width('100%')
      .padding(Constants.SPACING.MD)
      .backgroundColor(Constants.COLORS.BACKGROUND)
      .borderRadius(Constants.RADIUS.MEDIUM)
      .margin({ bottom: Constants.SPACING.MD })
      
      CuteButton({
        text: '📍 获取当前位置',
        emoji: '',
        type: 'primary',
        onBtnClick: () => {
          this.getCurrentLocation()
        }
      })
      .width('100%')
      .margin({ bottom: Constants.SPACING.SM })
      
      Row() {
        Text('📍 手动输入位置')
          .fontSize(Constants.FONT_SIZE.SM)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
      }
      
      TextInput({
        placeholder: '输入地点名称',
        text: this.manualInput
      })
      .width('100%')
      .height(40)
      .padding({ left: Constants.SPACING.MD })
      .backgroundColor(Constants.COLORS.BACKGROUND)
      .borderRadius(Constants.RADIUS.MEDIUM)
      .onChange((value: string) => {
        this.manualInput = value
      })
      
      Row() {
        CuteButton({
          text: '取消',
          emoji: Constants.EMOJI.CANCEL,
          type: 'outline',
          onBtnClick: () => {
            this.controller.close()
          }
        })
        .layoutWeight(1)
        
        Blank().width(Constants.SPACING.MD)
        
        CuteButton({
          text: '确认',
          emoji: Constants.EMOJI.CONFIRM,
          type: 'primary',
          onBtnClick: () => {
            if (this.manualInput) {
              this.onLocationSelected(this.manualInput)
            }
            this.controller.close()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ top: Constants.SPACING.MD })
    }
    .width('85%')
    .padding(Constants.SPACING.MD)
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.LARGE)
    .shadow({
      radius: Constants.SHADOW.LARGE.radius,
      color: Constants.SHADOW.LARGE.color,
      offsetX: 0,
      offsetY: 8
    })
  }
}

@Component
export struct CuteLocationPicker {
  @Link selectedLocation: string
  
  private dialogController: CustomDialogController | null = null
  
  aboutToAppear() {
    this.dialogController = new CustomDialogController({
      builder: LocationPickerDialog({
        initLocation: this.selectedLocation,
        onLocationSelected: (location: string) => {
          this.selectedLocation = location
        }
      }),
      alignment: DialogAlignment.Center,
      autoCancel: true
    })
  }
  
  build() {
    Row() {
      Text(Constants.EMOJI.LOCATION)
        .fontSize(18)
        .margin({ right: Constants.SPACING.SM })
      
      Text(this.selectedLocation || '选择位置')
        .fontSize(Constants.FONT_SIZE.MD)
        .fontColor(this.selectedLocation ? Constants.COLORS.TEXT_PRIMARY : Constants.COLORS.TEXT_SECONDARY)
        .width('100%')
    }
    .width('100%')
    .height(40)
    .padding({ left: Constants.SPACING.MD, right: Constants.SPACING.MD })
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.MEDIUM)
    .border({
      width: 2,
      color: Constants.COLORS.SECONDARY_LIGHT
    })
    .shadow({
      radius: Constants.SHADOW.SMALL.radius,
      color: Constants.SHADOW.SMALL.color,
      offsetX: 0,
      offsetY: 2
    })
    .onClick(() => {
      if (this.dialogController) {
        this.dialogController.open()
      }
    })
  }
}
