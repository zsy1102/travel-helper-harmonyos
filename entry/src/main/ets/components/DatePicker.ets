import { Constants } from '../common/index'
import { CuteButton } from './Button'

// 日期选择器弹窗
@CustomDialog
struct DatePickerDialog {
  controller: CustomDialogController
  @State private currentDate: Date = new Date()
  private onDateSelected: (dateStr: string) => void = () => {}
  private isSeniorMode: boolean = false
  
  private initDate: string = ''
  
  aboutToAppear() {
    if (this.initDate) {
      const parts = this.initDate.split('-')
      if (parts.length === 3) {
        this.currentDate = new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]))
      }
    }
  }
  
  private formatDate(date: Date): string {
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, '0')
    const day = String(date.getDate()).padStart(2, '0')
    return `${year}-${month}-${day}`
  }
  
  build() {
    Column() {
      Text('选择日期')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XXL : Constants.FONT_SIZE.LG)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
      
      DatePicker({
        start: new Date(2000, 0, 1),
        end: new Date(2100, 11, 31),
        selected: this.currentDate
      })
      .height(this.isSeniorMode ? 250 : 180)
      .onChange((value: DatePickerResult) => {
        const year = value.year || this.currentDate.getFullYear()
        const month = value.month || this.currentDate.getMonth()
        const day = value.day || this.currentDate.getDate()
        this.currentDate = new Date(year, month, day)
      })
      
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
            this.onDateSelected(this.formatDate(this.currentDate))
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
export struct CuteDatePicker {
  @Link selectedDate: string
  @Prop isSeniorMode: boolean = false
  
  private dialogController: CustomDialogController | null = null
  
  aboutToAppear() {
    this.dialogController = new CustomDialogController({
      builder: DatePickerDialog({
        initDate: this.selectedDate,
        isSeniorMode: this.isSeniorMode,
        onDateSelected: (dateStr: string) => {
          this.selectedDate = dateStr
        }
      }),
      alignment: DialogAlignment.Center,
      autoCancel: true
    })
  }
  
  build() {
    Row() {
      Text(Constants.EMOJI.CALENDAR)
        .fontSize(this.isSeniorMode ? 28 : 18)
        .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      
      Text(this.selectedDate || '选择日期')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.MD)
        .fontColor(this.selectedDate ? Constants.COLORS.TEXT_PRIMARY : Constants.COLORS.TEXT_SECONDARY)
        .width('100%')
    }
    .width('100%')
    .height(this.isSeniorMode ? 70 : 40)
    .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD, right: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(this.isSeniorMode ? Constants.RADIUS.LARGE : Constants.RADIUS.MEDIUM)
    .border({
      width: this.isSeniorMode ? 3 : 2,
      color: Constants.COLORS.PRIMARY_LIGHT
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
