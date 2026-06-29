/**
 * 心情日记页面 - 含日历视图、心情emoji角标、按日筛选、完整CRUD
 * ArkTS 严格模式兼容（禁止解构参数、禁止Builder内const、禁止对象字面量无声明接口）
 */
import { Constants } from '../common/index'
import { MoodDiary } from '../models/index'
import { DataStorage, DateUtil, ThemeType } from '../utils/index'
import { CuteButton } from './index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

interface CalendarDay {
  date: string | null
  dayNum: number
  isCurrentMonth: boolean
  isToday: boolean
  isSelected: boolean
  moodEmoji: string
  diaryCount: number
}

interface DiaryDateGroup {
  date: string
  diaries: MoodDiary[]
}

interface MoodOption {
  key: 'happy' | 'excited' | 'relaxed' | 'tired' | 'sad' | 'neutral'
  emoji: string
  name: string
}

@Component
export struct MoodDiaryPage {
  @Prop isSeniorMode: boolean = false
  @Prop @Watch('onThemeChange') currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @State private themeRefreshKey: number = 0

  @State diaries: MoodDiary[] = []
  @State searchText: string = ''
  @State showAddDialog: boolean = false
  @State showEditDialog: boolean = false
  @State editingDiary: MoodDiary | null = null

  @State selectedMood: 'happy' | 'excited' | 'relaxed' | 'tired' | 'sad' | 'neutral' = 'happy'
  @State diaryContent: string = ''
  @State diaryLocation: string = ''
  @State diaryDate: string = DateUtil.getCurrentDate()

  @State calendarYear: number = new Date().getFullYear()
  @State calendarMonth: number = new Date().getMonth()
  @State selectedDate: string | null = null

  @Provide('isSeniorMode') provideIsSeniorMode: boolean = this.isSeniorMode

  private dataStorage = DataStorage.getInstance()

  private readonly moods: MoodOption[] = [
    { key: 'happy', emoji: '😊', name: '开心' },
    { key: 'excited', emoji: '🎉', name: '兴奋' },
    { key: 'relaxed', emoji: '😌', name: '放松' },
    { key: 'tired', emoji: '😴', name: '疲惫' },
    { key: 'sad', emoji: '😢', name: '难过' },
    { key: 'neutral', emoji: '😐', name: '平静' }
  ]

  private readonly weekdayLabels: string[] = ['日', '一', '二', '三', '四', '五', '六']
  private readonly rowIndexList: number[] = [0, 1, 2, 3, 4, 5]
  private readonly colIndexList: number[] = [0, 1, 2, 3, 4, 5, 6]

  private get monthTitleStr(): string {
    return `${this.calendarYear} 年 ${this.calendarMonth + 1} 月`
  }

  onThemeChange(): void {
    this.themeRefreshKey++
  }

  aboutToAppear(): void {
    this.loadData()
  }

  aboutToReappear(): void {
    this.loadData()
  }

  private async loadData(): Promise<void> {
    const loaded = await this.dataStorage.getDiaries()
    this.diaries = loaded.sort((a: MoodDiary, b: MoodDiary) => {
      const dateCompare = b.date.localeCompare(a.date)
      if (dateCompare !== 0) return dateCompare
      return b.updatedAt - a.updatedAt
    })
  }

  private async saveData(): Promise<void> {
    await this.dataStorage.saveDiaries(this.diaries)
  }

  private getMoodEmoji(mood: string): string {
    const emojiMap: Record<string, string> = {
      'happy': '😊',
      'excited': '🎉',
      'relaxed': '😌',
      'tired': '😴',
      'sad': '😢',
      'neutral': '😐'
    }
    return emojiMap[mood] || '😊'
  }

  private resetForm(): void {
    this.selectedMood = 'happy'
    this.diaryContent = ''
    this.diaryLocation = ''
    this.diaryDate = DateUtil.getCurrentDate()
  }

  private openAddDialog(): void {
    this.resetForm()
    this.showAddDialog = true
  }

  private openEditDialog(diary: MoodDiary): void {
    this.editingDiary = diary
    this.selectedMood = diary.mood
    this.diaryContent = diary.content
    this.diaryLocation = diary.location
    this.diaryDate = diary.date
    this.showEditDialog = true
  }

  private closeDialogs(): void {
    this.showAddDialog = false
    this.showEditDialog = false
    this.editingDiary = null
    this.resetForm()
  }

  private async addDiary(): Promise<void> {
    if (this.diaryContent.trim() === '' && this.diaryLocation.trim() === '') return

    const newDiary = new MoodDiary(
      '',
      '',
      this.diaryDate || DateUtil.getCurrentDate(),
      this.selectedMood
    )
    newDiary.emoji = this.getMoodEmoji(this.selectedMood)
    newDiary.content = this.diaryContent
    newDiary.location = this.diaryLocation

    this.diaries = [newDiary, ...this.diaries].sort((a: MoodDiary, b: MoodDiary) => {
      const dateCompare = b.date.localeCompare(a.date)
      if (dateCompare !== 0) return dateCompare
      return b.updatedAt - a.updatedAt
    })
    await this.saveData()
    this.closeDialogs()
  }

  private async updateDiary(): Promise<void> {
    if (!this.editingDiary) return

    this.editingDiary.mood = this.selectedMood
    this.editingDiary.emoji = this.getMoodEmoji(this.selectedMood)
    this.editingDiary.content = this.diaryContent
    this.editingDiary.location = this.diaryLocation
    this.editingDiary.date = this.diaryDate
    this.editingDiary.updatedAt = Date.now()

    this.diaries = [...this.diaries].sort((a: MoodDiary, b: MoodDiary) => {
      const dateCompare = b.date.localeCompare(a.date)
      if (dateCompare !== 0) return dateCompare
      return b.updatedAt - a.updatedAt
    })
    await this.saveData()
    this.closeDialogs()
  }

  private async confirmDelete(id: string): Promise<void> {
    this.diaries = this.diaries.filter((d: MoodDiary) => d.id !== id)
    await this.saveData()
    this.closeDialogs()
  }

  private getFilteredDiaries(): MoodDiary[] {
    let result = this.diaries
    if (this.searchText.trim()) {
      const keyword = this.searchText.trim().toLowerCase()
      result = result.filter((d: MoodDiary) =>
        d.content.toLowerCase().includes(keyword) ||
        d.location.toLowerCase().includes(keyword) ||
        d.date.includes(keyword)
      )
    }
    if (this.selectedDate) {
      result = result.filter((d: MoodDiary) => d.date === this.selectedDate)
    }
    return result
  }

  private groupDiariesByDate(diaryList: MoodDiary[]): DiaryDateGroup[] {
    const map = new Map<string, MoodDiary[]>()
    diaryList.forEach((d: MoodDiary) => {
      if (!map.has(d.date)) map.set(d.date, [])
      map.get(d.date)!.push(d)
    })
    const result: DiaryDateGroup[] = []
    map.forEach((value: MoodDiary[], key: string) => {
      const group: DiaryDateGroup = { date: key, diaries: value }
      result.push(group)
    })
    return result.sort((a: DiaryDateGroup, b: DiaryDateGroup) => b.date.localeCompare(a.date))
  }

  private buildDiaryByDateMap(): Map<string, MoodDiary[]> {
    const map = new Map<string, MoodDiary[]>()
    this.diaries.forEach((d: MoodDiary) => {
      if (!d.date) return
      if (!map.has(d.date)) map.set(d.date, [])
      map.get(d.date)!.push(d)
    })
    return map
  }

  private pad2(n: number): string {
    return n < 10 ? '0' + n : '' + n
  }

  private makeDateStr(y: number, m: number, d: number): string {
    let yy = y
    let mm = m
    if (mm < 0) { yy -= 1; mm = 11 }
    else if (mm > 11) { yy += 1; mm = 0 }
    return `${yy}-${this.pad2(mm + 1)}-${this.pad2(d)}`
  }

  private buildCalendarDays(): CalendarDay[] {
    const firstDay = new Date(this.calendarYear, this.calendarMonth, 1)
    const startWeekday = firstDay.getDay()
    const daysInMonth = new Date(this.calendarYear, this.calendarMonth + 1, 0).getDate()
    const prevMonthDays = new Date(this.calendarYear, this.calendarMonth, 0).getDate()

    const todayStr = DateUtil.getCurrentDate()
    const diaryMap = this.buildDiaryByDateMap()
    const sel = this.selectedDate

    const days: CalendarDay[] = []

    for (let i = startWeekday - 1; i >= 0; i--) {
      const dayNum = prevMonthDays - i
      const d: CalendarDay = {
        date: this.makeDateStr(this.calendarYear, this.calendarMonth - 1, dayNum),
        dayNum: dayNum,
        isCurrentMonth: false,
        isToday: false,
        isSelected: false,
        moodEmoji: '',
        diaryCount: 0
      }
      days.push(d)
    }

    for (let d = 1; d <= daysInMonth; d++) {
      const dateStr = `${this.calendarYear}-${this.pad2(this.calendarMonth + 1)}-${this.pad2(d)}`
      const list = diaryMap.get(dateStr) || []
      let latestEmoji = ''
      if (list.length > 0) {
        const sorted = list.slice().sort((a: MoodDiary, b: MoodDiary) => b.updatedAt - a.updatedAt)
        latestEmoji = sorted[0].emoji
      }
      const day: CalendarDay = {
        date: dateStr,
        dayNum: d,
        isCurrentMonth: true,
        isToday: dateStr === todayStr,
        isSelected: sel === dateStr,
        moodEmoji: latestEmoji,
        diaryCount: list.length
      }
      days.push(day)
    }

    let nextIdx = 1
    while (days.length < 42) {
      const d: CalendarDay = {
        date: this.makeDateStr(this.calendarYear, this.calendarMonth + 1, nextIdx),
        dayNum: nextIdx,
        isCurrentMonth: false,
        isToday: false,
        isSelected: false,
        moodEmoji: '',
        diaryCount: 0
      }
      days.push(d)
      nextIdx++
    }

    return days
  }

  private prevMonth(): void {
    if (this.calendarMonth === 0) {
      this.calendarMonth = 11
      this.calendarYear -= 1
    } else {
      this.calendarMonth -= 1
    }
  }

  private nextMonth(): void {
    if (this.calendarMonth === 11) {
      this.calendarMonth = 0
      this.calendarYear += 1
    } else {
      this.calendarMonth += 1
    }
  }

  private goToday(): void {
    const today = new Date()
    this.calendarYear = today.getFullYear()
    this.calendarMonth = today.getMonth()
    this.selectedDate = DateUtil.getCurrentDate()
  }

  private onSelectDay(day: CalendarDay): void {
    if (!day.date) return
    if (!day.isCurrentMonth) {
      const d = new Date(day.date)
      this.calendarYear = d.getFullYear()
      this.calendarMonth = d.getMonth()
    }
    if (this.selectedDate === day.date) {
      this.selectedDate = null
    } else {
      this.selectedDate = day.date
    }
  }

  private jumpToDateMonth(dateStr: string): void {
    const parts = dateStr.split('-')
    if (parts.length < 3) return
    const y = parseInt(parts[0], 10)
    const m = parseInt(parts[1], 10) - 1
    if (!isNaN(y) && !isNaN(m)) {
      this.calendarYear = y
      this.calendarMonth = m
      this.selectedDate = dateStr
    }
  }

  private getCalendarDayAt(rowIdx: number, colIdx: number): CalendarDay {
    const days: CalendarDay[] = this.buildCalendarDays()
    return days[rowIdx * 7 + colIdx]
  }

  @Builder
  MoodEmojiSelector() {
    Row() {
      ForEach(this.moods, (mood: MoodOption) => {
        Column() {
          Text(mood.emoji)
            .fontSize(this.isSeniorMode ? 32 : 28)

          Text(mood.name)
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
            .fontColor(this.selectedMood === mood.key ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY)
            .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
        }
        .width(this.isSeniorMode ? 64 : 50)
        .height(this.isSeniorMode ? 90 : 72)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .borderRadius(this.currentRadius.MEDIUM)
        .backgroundColor(this.selectedMood === mood.key ? this.currentColors.PRIMARY_LIGHT : this.currentColors.CARD_BG)
        .border({
          width: this.selectedMood === mood.key ? 2 : 0,
          color: this.currentColors.PRIMARY
        })
        .onClick(() => {
          this.selectedMood = mood.key
        })
      }, (mood: MoodOption) => mood.key)
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
  }

  @Builder
  DialogDateField() {
    Row() {
      Text('📅')
        .fontSize(this.isSeniorMode ? 24 : 18)
        .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })

      TextInput({ placeholder: '日期 (YYYY-MM-DD)', text: this.diaryDate })
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
        .placeholderColor(this.currentColors.TEXT_SECONDARY)
        .onChange((value: string) => {
          this.diaryDate = value
        })
        .layoutWeight(1)
        .height(this.isSeniorMode ? 60 : 40)
        .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
        .backgroundColor(Color.Transparent)
    }
    .width('100%')
    .height(this.isSeniorMode ? 60 : 40)
    .borderRadius(this.currentRadius.MEDIUM)
    .backgroundColor(this.currentColors.CARD_BG)
    .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
  }

  @Builder
  DialogLocationField() {
    TextInput({ placeholder: '地点', text: this.diaryLocation })
      .placeholderColor(this.currentColors.TEXT_SECONDARY)
      .width('100%')
      .height(this.isSeniorMode ? 60 : 44)
      .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD, right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
      .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius(this.currentRadius.MEDIUM)
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
      .onChange((value: string) => {
        this.diaryLocation = value
      })
  }

  @Builder
  DialogContentField() {
    TextArea({ placeholder: '今天的心情...', text: this.diaryContent })
      .placeholderColor(this.currentColors.TEXT_SECONDARY)
      .width('100%')
      .height(this.isSeniorMode ? 200 : 150)
      .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
      .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius(this.currentRadius.MEDIUM)
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG })
      .onChange((value: string) => {
        this.diaryContent = value
      })
  }

  @Builder
  AddDialog() {
    Column() {
      Text('记录心情')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })

      this.MoodEmojiSelector()
      this.DialogDateField()
      this.DialogLocationField()
      this.DialogContentField()

      Row() {
        CuteButton({
          text: '取消',
          emoji: '✕',
          type: 'outline',
          btnSize: this.isSeniorMode ? 'large' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.closeDialogs()
          }
        })
        .layoutWeight(1)

        CuteButton({
          text: '保存',
          emoji: '💾',
          type: 'primary',
          btnSize: this.isSeniorMode ? 'large' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.addDiary()
          }
        })
        .layoutWeight(1)
        .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
      }
      .width('100%')
    }
    .width(this.isSeniorMode ? '92%' : '88%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.XL)
    .backgroundColor(this.currentColors.BACKGROUND)
    .borderRadius(this.currentRadius.XLARGE)
    .constraintSize({
      maxHeight: this.isSeniorMode ? '85%' : '80%'
    })
  }

  @Builder
  EditDialog() {
    Column() {
      Text('编辑心情')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })

      this.MoodEmojiSelector()
      this.DialogDateField()
      this.DialogLocationField()
      this.DialogContentField()

      Row() {
        CuteButton({
          text: '取消',
          emoji: '✕',
          type: 'outline',
          btnSize: this.isSeniorMode ? 'large' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.closeDialogs()
          }
        })
        .layoutWeight(1)

        CuteButton({
          text: '删除',
          emoji: Constants.EMOJI.DELETE,
          type: 'danger',
          btnSize: this.isSeniorMode ? 'large' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            if (this.editingDiary) {
              this.confirmDelete(this.editingDiary.id)
            }
          }
        })
        .layoutWeight(1)
        .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.XS, right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.XS })

        CuteButton({
          text: '保存',
          emoji: '💾',
          type: 'primary',
          btnSize: this.isSeniorMode ? 'large' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.updateDiary()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .width(this.isSeniorMode ? '92%' : '88%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.XL)
    .backgroundColor(this.currentColors.BACKGROUND)
    .borderRadius(this.currentRadius.XLARGE)
    .constraintSize({
      maxHeight: this.isSeniorMode ? '90%' : '85%'
    })
  }

  @Builder
  DiaryCard(diary: MoodDiary) {
    Column() {
      Row() {
        Column() {
          Text(diary.emoji)
            .fontSize(this.isSeniorMode ? 56 : 44)
        }
        .width(this.isSeniorMode ? 80 : 64)
        .height(this.isSeniorMode ? 80 : 64)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(this.currentColors.PRIMARY_LIGHT)
        .borderRadius(this.currentRadius.MEDIUM)

        Column() {
          Row() {
            Text(diary.getMoodName())
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Bold)

            Blank()

            if (diary.location) {
              Row() {
                Text(Constants.EMOJI.LOCATION)
                  .fontSize(this.isSeniorMode ? 16 : 12)
                Text(diary.location)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .margin({ left: 2 })
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
            }
          }
          .width('100%')
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })

          if (diary.content) {
            Text(diary.content)
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .maxLines(3)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
          }

          Row() {
            Text(diary.date)
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
              .fontColor(this.currentColors.TEXT_SECONDARY)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
        .alignItems(HorizontalAlign.Start)

        if (this.isSeniorMode) {
          Text('✏️')
            .fontSize(20)
            .margin({ left: Constants.SENIOR_SPACING.SM })
        } else {
          CuteButton({
            text: '',
            emoji: Constants.EMOJI.EDIT,
            type: 'outline',
            btnSize: 'small',
            onBtnClick: () => {
              this.openEditDialog(diary)
            }
          })
          .margin({ left: Constants.SPACING.MD })
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.LARGE)
    .onClick(() => {
      if (this.isSeniorMode) {
        this.openEditDialog(diary)
      }
    })
  }

  @Builder
  CalendarDayCell(day: CalendarDay, weekdayIndex: number) {
    Column() {
      if (day.moodEmoji) {
        Stack({ alignContent: Alignment.BottomEnd }) {
          Text(day.moodEmoji)
            .fontSize(this.isSeniorMode ? 30 : 26)
            .width('100%')
            .textAlign(TextAlign.Center)

          if (day.diaryCount > 1) {
            Text(`x${day.diaryCount}`)
              .fontSize(this.isSeniorMode ? 10 : 9)
              .fontColor('#FFFFFF')
              .fontWeight(FontWeight.Bold)
              .padding({ left: 3, right: 3, top: 0, bottom: 0 })
              .backgroundColor(this.currentColors.PRIMARY)
              .borderRadius(8)
          }
        }
        .width('100%')
        .height(this.isSeniorMode ? 44 : 36)
      } else {
        Text(`${day.dayNum}`)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
          .fontColor(
            !day.isCurrentMonth ? this.currentColors.TEXT_LIGHT :
              (weekdayIndex === 0 || weekdayIndex === 6 ? this.currentColors.ERROR : this.currentColors.TEXT_PRIMARY)
          )
          .width('100%')
          .height(this.isSeniorMode ? 44 : 36)
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .padding({ top: 2, bottom: 2 })
    .borderRadius(this.currentRadius.SMALL)
    .backgroundColor(
      day.isSelected ? this.currentColors.PRIMARY_LIGHT :
      day.isToday ? this.currentColors.BG : Color.Transparent
    )
    .border({
      width: day.isToday && !day.isSelected ? 1.5 : 0,
      color: this.currentColors.PRIMARY,
      radius: this.currentRadius.SMALL
    })
    .opacity(day.isCurrentMonth ? 1 : 0.38)
    .onClick(() => { this.onSelectDay(day) })
  }

  @Builder
  CalendarCard() {
    Column() {
      Row() {
        Button() {
          Text('◀')
            .fontSize(this.isSeniorMode ? 16 : 14)
            .fontColor(this.currentColors.TEXT_PRIMARY)
        }
        .width(this.isSeniorMode ? 40 : 32)
        .height(this.isSeniorMode ? 40 : 32)
        .backgroundColor(this.currentColors.CARD_BG)
        .borderRadius(this.currentRadius.SMALL)
        .onClick(() => { this.prevMonth() })

        Blank()

        Text(this.monthTitleStr)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
          .fontColor(this.currentColors.TEXT_PRIMARY)
          .fontWeight(FontWeight.Bold)

        Blank()

        Row() {
          Button() {
            Text('今')
              .fontSize(this.isSeniorMode ? 13 : 11)
              .fontColor(this.currentColors.PRIMARY)
          }
          .width(this.isSeniorMode ? 40 : 36)
          .height(this.isSeniorMode ? 32 : 26)
          .backgroundColor(this.currentColors.PRIMARY_LIGHT)
          .borderRadius(this.currentRadius.SMALL)
          .margin({ right: 6 })
          .onClick(() => { this.goToday() })

          Button() {
            Text('▶')
              .fontSize(this.isSeniorMode ? 16 : 14)
              .fontColor(this.currentColors.TEXT_PRIMARY)
          }
          .width(this.isSeniorMode ? 40 : 32)
          .height(this.isSeniorMode ? 40 : 32)
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(this.currentRadius.SMALL)
          .onClick(() => { this.nextMonth() })
        }
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })

      Row() {
        ForEach(this.weekdayLabels, (w: string, idx: number) => {
          Text(w)
            .fontSize(this.isSeniorMode ? 14 : 12)
            .fontColor(idx === 0 || idx === 6 ? this.currentColors.ERROR : this.currentColors.TEXT_SECONDARY)
            .fontWeight(FontWeight.Medium)
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
        }, (w: string, idx: number) => `weekday_${idx}`)
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })

      ForEach(this.rowIndexList, (rowIdx: number) => {
        Row() {
          ForEach(this.colIndexList, (colIdx: number) => {
            this.CalendarDayCell(this.getCalendarDayAt(rowIdx, colIdx), colIdx)
          }, (colIdx: number) => `cal_col_${rowIdx}_${colIdx}`)
        }
        .width('100%')
      }, (rowIdx: number) => `cal_row_${rowIdx}`)
    }
    .width('100%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.LARGE)
    .shadow({
      radius: 4,
      color: 'rgba(0,0,0,0.04)',
      offsetX: 0,
      offsetY: 2
    })
  }

  @Builder
  SelectedDateBar() {
    Row() {
      Text(`📅 ${this.selectedDate}`)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
        .fontColor(this.currentColors.PRIMARY)
        .fontWeight(FontWeight.Medium)

      Blank()

      Button() {
        Text('查看全部日记')
          .fontSize(this.isSeniorMode ? 12 : 11)
          .fontColor(this.currentColors.TEXT_SECONDARY)
      }
      .height(this.isSeniorMode ? 30 : 24)
      .backgroundColor(this.currentColors.CARD_BG)
      .border({ width: 1, color: this.currentColors.TEXT_LIGHT, radius: this.currentRadius.MEDIUM })
      .borderRadius(this.currentRadius.MEDIUM)
      .padding({ left: 8, right: 8 })
      .onClick(() => { this.selectedDate = null })
    }
    .width('100%')
    .padding({ left: Constants.SPACING.MD, right: Constants.SPACING.MD, top: 8, bottom: 8 })
    .backgroundColor(this.currentColors.PRIMARY_LIGHT)
    .borderRadius(this.currentRadius.MEDIUM)
    .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
  }

  @Builder
  SearchBar() {
    Row() {
      Text('🔍')
        .fontSize(18)
        .fontColor(this.currentColors.TEXT_SECONDARY)

      TextInput({ placeholder: '搜索日记内容、地点、日期', text: this.searchText })
        .placeholderColor(this.currentColors.TEXT_SECONDARY)
        .layoutWeight(1)
        .margin({ left: 8, right: 8 })
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
        .backgroundColor(Color.Transparent)
        .onChange((value: string) => {
          this.searchText = value
        })

      if (this.searchText.trim() !== '') {
        Button() {
          Text('✕')
            .fontSize(12)
            .fontColor(this.currentColors.TEXT_SECONDARY)
        }
        .width(20)
        .height(20)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.searchText = ''
        })
      }
    }
    .width('100%')
    .height(this.isSeniorMode ? 56 : 42)
    .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD, right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.LARGE)
    .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
  }

  @Builder
  EmptySelectedDateView() {
    Column() {
      Text('📭')
        .fontSize(this.isSeniorMode ? 96 : 80)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })

      Text(`${this.selectedDate} 还没有心情日记`)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.SM })

      Text('点击右上角 + 号来补写这天的日记吧')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.XL })

      CuteButton({
        text: `补写 ${this.selectedDate ? this.selectedDate.slice(5) : ''} 的心情`,
        emoji: '✍️',
        type: 'primary',
        btnSize: this.isSeniorMode ? 'large' : 'medium',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          if (this.selectedDate) {
            this.resetForm()
            this.diaryDate = this.selectedDate
            this.jumpToDateMonth(this.diaryDate)
            this.showAddDialog = true
          }
        }
      })
      .width('70%')
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XXL : 40 })
  }

  @Builder
  EmptyAllView() {
    Column() {
      Text(Constants.EMOJI.MOOD)
        .fontSize(this.isSeniorMode ? 96 : 80)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })

      Text('还没有心情日记')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })

      Text('记录你的每一次旅行心情')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.XL })

      CuteButton({
        text: '记录第一条心情',
        emoji: '✍️',
        type: 'primary',
        btnSize: this.isSeniorMode ? 'large' : 'medium',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          this.openAddDialog()
        }
      })
      .width('70%')
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XXL : 40 })
  }

  @Builder
  DiaryGroupListView() {
    Column() {
      ForEach(this.groupDiariesByDate(this.getFilteredDiaries()), (group: DiaryDateGroup) => {
        Column() {
          Row() {
            Text(group.date)
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .fontWeight(FontWeight.Medium)

            Blank()

            Text(`${group.diaries.length} 篇`)
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
              .fontColor(this.currentColors.TEXT_LIGHT)
          }
          .width('100%')
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })

          ForEach(group.diaries, (diary: MoodDiary) => {
            Column() {
              this.DiaryCard(diary)
            }
            .width('100%')
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
          }, (d: MoodDiary) => d.id)
        }
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.XS })
      }, (g: DiaryDateGroup) => g.date)
    }
    .width('100%')
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Text('心情日记')
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XXXL : Constants.FONT_SIZE.XXL)
            .fontColor(this.currentColors.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)

          Blank()

          Button() {
            Text('+')
              .fontSize(24)
              .fontColor('#FFFFFF')
          }
          .width(this.isSeniorMode ? 56 : 44)
          .height(this.isSeniorMode ? 56 : 44)
          .backgroundColor(this.currentColors.PRIMARY)
          .borderRadius(22)
          .onClick(() => {
            this.openAddDialog()
          })
        }
        .width('100%')
        .margin({
          left: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG,
          right: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG,
          top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
          bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD
        })

        Scroll() {
          Column() {
            Column() {
              this.CalendarCard()
            }
            .width('100%')
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })

            if (this.selectedDate) {
              this.SelectedDateBar()
            }

            this.SearchBar()

            if (this.getFilteredDiaries().length === 0) {
              if (this.selectedDate && this.diaries.length > 0) {
                this.EmptySelectedDateView()
              } else {
                this.EmptyAllView()
              }
            } else {
              this.DiaryGroupListView()
            }
          }
          .width('100%')
          .padding({
            left: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG,
            right: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG,
            bottom: (this.isSeniorMode ? Constants.SENIOR_SPACING.XXL : Constants.SPACING.XXL) + 64
          })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.currentColors.BACKGROUND)

      if (this.showAddDialog || this.showEditDialog) {
        Column() {
          Blank()
            .width('100%')
            .height('100%')
            .backgroundColor('rgba(0,0,0,0.45)')
        }
        .width('100%')
        .height('100%')
        .onClick(() => {
          this.closeDialogs()
        })

        Column() {
          if (this.showAddDialog) {
            this.AddDialog()
          } else if (this.showEditDialog) {
            this.EditDialog()
          }
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}
