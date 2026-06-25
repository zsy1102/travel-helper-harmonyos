import { Constants } from '../common/index'
import { CuteButton } from './Button'

// 日期选择器弹窗
@CustomDialog
struct DatePickerDialog {
  controller: CustomDialogController
  @State private currentDate: Date = new Date()
  private onDateSelected: (dateStr: string) => void = () => {}
  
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
        .fontSize(Constants.FONT_SIZE.LG)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.MD })
      
      DatePicker({
        start: new Date(2000, 0, 1),
        end: new Date(2100, 11, 31),
        selected: this.currentDate
      })
      .height(180)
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
            this.onDateSelected(this.formatDate(this.currentDate))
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
export struct CuteDatePicker {
  @Link selectedDate: string
  
  private dialogController: CustomDialogController | null = null
  
  aboutToAppear() {
    this.dialogController = new CustomDialogController({
      builder: DatePickerDialog({
        initDate: this.selectedDate,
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
        .fontSize(18)
        .margin({ right: Constants.SPACING.SM })
      
      Text(this.selectedDate || '选择日期')
        .fontSize(Constants.FONT_SIZE.MD)
        .fontColor(this.selectedDate ? Constants.COLORS.TEXT_PRIMARY : Constants.COLORS.TEXT_SECONDARY)
        .width('100%')
    }
    .width('100%')
    .height(40)
    .padding({ left: Constants.SPACING.MD, right: Constants.SPACING.MD })
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.MEDIUM)
    .border({
      width: 2,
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
