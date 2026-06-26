import { Constants } from '../common/index'
import { CuteButton } from './Button'

@CustomDialog
struct LocationPickerDialog {
  controller: CustomDialogController
  @State currentLocation: string = '获取中...'
  @State isLocating: boolean = false
  @State manualInput: string = ''
  @State selectedHotSpot: string = ''
  private onLocationSelected: (location: string) => void = () => {}
  private isSeniorMode: boolean = false
  
  private initLocation: string = ''
  
  private hotSpots: string[] = [
    '北京故宫',
    '上海外滩',
    '广州塔',
    '深圳欢乐谷',
    '杭州西湖',
    '苏州园林',
    '成都宽窄巷子',
    '重庆洪崖洞'
  ]
  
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
        this.controller.close()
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
      }, 1500)
    })
  }
  
  selectHotSpot(spot: string) {
    this.selectedHotSpot = spot
    this.onLocationSelected(spot)
    this.controller.close()
  }
  
  build() {
    Column() {
      Text('选择位置')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XXL : Constants.FONT_SIZE.LG)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
      
      Column() {
        Text('🗺️ 地图视图')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
        
        Stack() {
          Column() {
            Row() {
              ForEach([1, 2, 3, 4, 5], (i: number) => {
                Text('')
                  .width('20%')
                  .height(this.isSeniorMode ? 2 : 1)
                  .backgroundColor('rgba(152, 216, 200, 0.3)')
              })
            }
            .width('100%')
            .margin({ bottom: this.isSeniorMode ? 30 : 20 })
            
            Row() {
              ForEach([1, 2, 3, 4, 5], (i: number) => {
                Text('')
                  .width('20%')
                  .height(this.isSeniorMode ? 2 : 1)
                  .backgroundColor('rgba(152, 216, 200, 0.3)')
              })
            }
            .width('100%')
            .margin({ bottom: this.isSeniorMode ? 30 : 20 })
            
            Row() {
              ForEach([1, 2, 3, 4, 5], (i: number) => {
                Text('')
                  .width('20%')
                  .height(this.isSeniorMode ? 2 : 1)
                  .backgroundColor('rgba(152, 216, 200, 0.3)')
              })
            }
            .width('100%')
          }
          .width('100%')
          .height(this.isSeniorMode ? 160 : 120)
          
          Column() {
            Text('📍')
              .fontSize(this.isSeniorMode ? 60 : 40)
              .opacity(this.isLocating ? 0.5 : 1)
            
            if (!this.isLocating && this.currentLocation !== '获取中...') {
              Text(this.currentLocation)
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.SM)
                .fontColor(Constants.COLORS.TEXT_PRIMARY)
                .fontWeight(FontWeight.Bold)
                .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
          }
          .width('100%')
          .height(this.isSeniorMode ? 160 : 120)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .height(this.isSeniorMode ? 160 : 120)
        .backgroundColor('#E8F5F2')
        .borderRadius(this.isSeniorMode ? Constants.RADIUS.LARGE : Constants.RADIUS.MEDIUM)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
        
        CuteButton({
          text: this.isLocating ? '📍 定位中...' : '📍 获取当前位置',
          emoji: '',
          type: 'primary',
          btnSize: this.isSeniorMode ? 'large' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.getCurrentLocation()
          }
        })
        .width('100%')
      }
      
      Column() {
        Text('🔥 热门景点')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
        
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.hotSpots, (spot: string) => {
            Text(spot)
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.SM)
              .fontColor(Constants.COLORS.TEXT_PRIMARY)
              .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD, right: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD, top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM, bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
              .backgroundColor(Constants.COLORS.BACKGROUND)
              .borderRadius(this.isSeniorMode ? Constants.RADIUS.LARGE : Constants.RADIUS.MEDIUM)
              .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM, bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
              .onClick(() => {
                this.selectHotSpot(spot)
              })
          })
        }
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
      }
      
      Column() {
        Text('📍 手动输入位置')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.SM)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.XS })
        
        TextInput({
          placeholder: '输入地点名称',
          text: this.manualInput
        })
        .width('100%')
        .height(this.isSeniorMode ? 70 : 44)
        .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
        .backgroundColor(Constants.COLORS.BACKGROUND)
        .borderRadius(this.isSeniorMode ? Constants.RADIUS.LARGE : Constants.RADIUS.MEDIUM)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.MD)
        .onChange((value: string) => {
          this.manualInput = value
        })
      }
      
      Row() {
        CuteButton({
          text: '取消',
          emoji: Constants.EMOJI.CANCEL,
          type: 'outline',
          btnSize: this.isSeniorMode ? 'large' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.controller.close()
          }
        })
        .layoutWeight(1)
        
        Blank().width(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD)
        
        CuteButton({
          text: '确认',
          emoji: Constants.EMOJI.CONFIRM,
          type: 'primary',
          btnSize: this.isSeniorMode ? 'large' : 'medium',
          isSeniorMode: this.isSeniorMode,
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
      .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
    }
    .width(this.isSeniorMode ? '95%' : '85%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.MD)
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
  @Prop isSeniorMode: boolean = false
  
  private dialogController: CustomDialogController | null = null
  
  aboutToAppear() {
    this.dialogController = new CustomDialogController({
      builder: LocationPickerDialog({
        initLocation: this.selectedLocation,
        isSeniorMode: this.isSeniorMode,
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
        .fontSize(this.isSeniorMode ? 28 : 18)
        .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      
      Text(this.selectedLocation || '选择位置')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.MD)
        .fontColor(this.selectedLocation ? Constants.COLORS.TEXT_PRIMARY : Constants.COLORS.TEXT_SECONDARY)
        .width('100%')
    }
    .width('100%')
    .height(this.isSeniorMode ? 70 : 44)
    .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD, right: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(this.isSeniorMode ? Constants.RADIUS.LARGE : Constants.RADIUS.MEDIUM)
    .border({
      width: this.isSeniorMode ? 3 : 2,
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