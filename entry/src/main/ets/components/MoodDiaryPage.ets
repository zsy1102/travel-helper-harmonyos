/**
 * 心情日记页面 - 日期改为日历选择器 + 按钮显示修复 + 老年模式完整适配
 */
import { Constants } from '../common/index'
import { MoodDiary } from '../models/index'
import { DataStorage, DateUtil, ThemeType } from '../utils/index'
import { CuteButton, CuteDatePicker } from './index'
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

// 文件级常量：心情 → emoji 映射（避免每次 getMoodEmoji 调用都新建 Record）
const MOOD_EMOJI_MAP: Record<string, string> = {
  'happy': '😊',
  'excited': '🎉',
  'relaxed': '😌',
  'tired': '😴',
  'sad': '😢',
  'neutral': '😐'
}
const DEFAULT_MOOD_EMOJI: string = '😊'

@Component
export struct MoodDiaryPage {
  @Prop isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig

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
  @State calendarDays: CalendarDay[] = []
  @State refreshVersion: number = 0

  @Provide('isSeniorMode') provideIsSeniorMode: boolean = this.isSeniorMode

  private dataStorage: DataStorage = DataStorage.getInstance()

  private readonly moods: MoodOption[] = [
    { key: 'happy', emoji: '😊', name: '开心' },
    { key: 'excited', emoji: '🎉', name: '兴奋' },
    { key: 'relaxed', emoji: '😌', name: '放松' },
    { key: 'tired', emoji: '😴', name: '疲惫' },
    { key: 'sad', emoji: '😢', name: '难过' },
    { key: 'neutral', emoji: '😐', name: '平静' }
  ]

  private readonly weekdayLabels: string[] = ['日', '一', '二', '三', '四', '五', '六']
  private readonly rowCount: number[] = [0, 1, 2, 3, 4, 5]

  private get monthTitleStr(): string {
    return `${this.calendarYear}年${this.calendarMonth + 1}月`
  }

  aboutToAppear(): void {
    this.loadData()
  }

  aboutToReappear(): void {
    this.loadData()
  }

  private refreshCalendar(): void {
    this.calendarDays = [...this.buildCalendarDays()]
    this.refreshVersion++
  }

  private async loadData(): Promise<void> {
    const loaded: MoodDiary[] = await this.dataStorage.getDiaries()
    this.diaries = loaded.sort((a: MoodDiary, b: MoodDiary) => {
      const dateCompare: number = b.date.localeCompare(a.date)
      if (dateCompare !== 0) return dateCompare
      return b.updatedAt - a.updatedAt
    })
    this.refreshCalendar()
  }

  private async saveData(): Promise<void> {
    await this.dataStorage.saveDiaries(this.diaries)
  }

  private getMoodEmoji(mood: string): string {
    return MOOD_EMOJI_MAP[mood] || DEFAULT_MOOD_EMOJI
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
    const newDiary: MoodDiary = new MoodDiary(
      '',
      '',
      this.diaryDate || DateUtil.getCurrentDate(),
      this.selectedMood
    )
    newDiary.emoji = this.getMoodEmoji(this.selectedMood)
    newDiary.content = this.diaryContent
    newDiary.location = this.diaryLocation

    const newList: MoodDiary[] = [newDiary, ...this.diaries]
    this.diaries = newList.sort((a: MoodDiary, b: MoodDiary) => {
      const dateCompare: number = b.date.localeCompare(a.date)
      if (dateCompare !== 0) return dateCompare
      return b.updatedAt - a.updatedAt
    })

    this.refreshCalendar()
    this.closeDialogs()
    setTimeout(async () => {
      await this.saveData()
    }, 0)
  }

  private async updateDiary(): Promise<void> {
    if (!this.editingDiary) return
    const targetIndex: number = this.diaries.findIndex((item: MoodDiary) => item.id === this.editingDiary!.id)
    if (targetIndex === -1) return

    const updatedDiary: MoodDiary = new MoodDiary(
      this.editingDiary.id,
      this.editingDiary.itineraryId,
      this.diaryDate,
      this.selectedMood
    )
    updatedDiary.emoji = this.getMoodEmoji(this.selectedMood)
    updatedDiary.content = this.diaryContent
    updatedDiary.location = this.diaryLocation
    updatedDiary.createdAt = this.editingDiary.createdAt
    updatedDiary.updatedAt = Date.now()

    const newList: MoodDiary[] = [...this.diaries]
    newList[targetIndex] = updatedDiary
    this.diaries = newList.sort((a: MoodDiary, b: MoodDiary) => {
      const dateCompare: number = b.date.localeCompare(a.date)
      if (dateCompare !== 0) return dateCompare
      return b.updatedAt - a.updatedAt
    })

    this.refreshCalendar()
    this.closeDialogs()
    setTimeout(async () => {
      await this.saveData()
    }, 0)
  }

  private async confirmDelete(id: string): Promise<void> {
    this.diaries = this.diaries.filter((item: MoodDiary) => item.id !== id)
    this.refreshCalendar()
    this.closeDialogs()
    setTimeout(async () => {
      await this.saveData()
    }, 0)
  }

  private getFilteredDiaries(): MoodDiary[] {
    let result: MoodDiary[] = this.diaries
    if (this.searchText.trim()) {
      const keyword: string = this.searchText.toLowerCase().trim()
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
    const map: Map<string, MoodDiary[]> = new Map<string, MoodDiary[]>()
    diaryList.forEach((d: MoodDiary) => {
      if (!map.has(d.date)) map.set(d.date, [])
      map.get(d.date)!.push(d)
    })
    const result: DiaryDateGroup[] = []
    map.forEach((value: MoodDiary[], key: string) => {
      result.push({ date: key, diaries: value })
    })
    return result.sort((a: DiaryDateGroup, b: DiaryDateGroup) => b.date.localeCompare(a.date))
  }

  private buildDiaryByDateMap(): Map<string, MoodDiary[]> {
    const map: Map<string, MoodDiary[]> = new Map<string, MoodDiary[]>()
    this.diaries.forEach((d: MoodDiary) => {
      if (!d.date) return
      if (!map.has(d.date)) map.set(d.date, [])
      map.get(d.date)!.push(d)
    })
    return map
  }

  private pad2(n: number): string {
    return n < 10 ? '0' + n : n.toString()
  }

  private makeDateStr(y: number, m: number, d: number): string {
    let yy: number = y
    let mm: number = m
    if (mm < 0) {
      yy -= 1
      mm = 11
    } else if (mm > 11) {
      yy += 1
      mm = 0
    }
    return `${yy}-${this.pad2(mm + 1)}-${this.pad2(d)}`
  }

  private buildCalendarDays(): CalendarDay[] {
    const firstDay: Date = new Date(this.calendarYear, this.calendarMonth, 1)
    const startWeekday: number = firstDay.getDay()
    const daysInMonth: number = new Date(this.calendarYear, this.calendarMonth + 1, 0).getDate()
    const prevMonthDays: number = new Date(this.calendarYear, this.calendarMonth, 0).getDate()
    const todayStr: string = DateUtil.getCurrentDate()
    const diaryMap: Map<string, MoodDiary[]> = this.buildDiaryByDateMap()
    const selDate: string | null = this.selectedDate
    const days: CalendarDay[] = []

    for (let i: number = startWeekday - 1; i >= 0; i--) {
      const dayNum: number = prevMonthDays - i
      const dateStr: string = this.makeDateStr(this.calendarYear, this.calendarMonth - 1, dayNum)
      days.push({
        date: dateStr,
        dayNum: dayNum,
        isCurrentMonth: false,
        isToday: dateStr === todayStr,
        isSelected: selDate === dateStr,
        moodEmoji: '',
        diaryCount: 0
      })
    }

    for (let d: number = 1; d <= daysInMonth; d++) {
      const dateStr: string = `${this.calendarYear}-${this.pad2(this.calendarMonth + 1)}-${this.pad2(d)}`
      const list: MoodDiary[] = diaryMap.get(dateStr) || []
      let latestEmoji: string = ''
      if (list.length > 0) {
        const sorted: MoodDiary[] = list.slice().sort((a: MoodDiary, b: MoodDiary) => b.updatedAt - a.updatedAt)
        latestEmoji = sorted[0].emoji || this.getMoodEmoji(sorted[0].mood)
      }
      days.push({
        date: dateStr,
        dayNum: d,
        isCurrentMonth: true,
        isToday: dateStr === todayStr,
        isSelected: selDate === dateStr,
        moodEmoji: latestEmoji,
        diaryCount: list.length
      })
    }

    let nextIdx: number = 1
    while (days.length < 42) {
      const dateStr: string = this.makeDateStr(this.calendarYear, this.calendarMonth + 1, nextIdx)
      days.push({
        date: dateStr,
        dayNum: nextIdx,
        isCurrentMonth: false,
        isToday: dateStr === todayStr,
        isSelected: selDate === dateStr,
        moodEmoji: '',
        diaryCount: 0
      })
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
    this.refreshCalendar()
  }

  private nextMonth(): void {
    if (this.calendarMonth === 11) {
      this.calendarMonth = 0
      this.calendarYear += 1
    } else {
      this.calendarMonth += 1
    }
    this.refreshCalendar()
  }

  private goToday(): void {
    const today: Date = new Date()
    this.calendarYear = today.getFullYear()
    this.calendarMonth = today.getMonth()
    this.selectedDate = DateUtil.getCurrentDate()
    this.refreshCalendar()
  }

  private onSelectDay(day: CalendarDay): void {
    if (!day.date) return
    if (!day.isCurrentMonth) {
      const targetDate: Date = new Date(day.date)
      this.calendarYear = targetDate.getFullYear()
      this.calendarMonth = targetDate.getMonth()
    }
    this.selectedDate = this.selectedDate === day.date ? null : day.date
    this.refreshCalendar()
  }

  private jumpToDateMonth(dateStr: string): void {
    const parts: string[] = dateStr.split('-')
    if (parts.length < 3) return
    const y: number = parseInt(parts[0], 10)
    const m: number = parseInt(parts[1], 10) - 1
    if (!isNaN(y) && !isNaN(m)) {
      this.calendarYear = y
      this.calendarMonth = m
      this.selectedDate = dateStr
      this.refreshCalendar()
    }
  }

  @Builder
  MoodEmojiSelector() {
    Row() {
      ForEach(this.moods, (mood: MoodOption) => {
        Column() {
          Text(mood.emoji)
            .fontSize(this.isSeniorMode ? 36 : 28)
          Text(mood.name)
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
            .fontColor(this.selectedMood === mood.key ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY)
            .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
        }
        .layoutWeight(1)
        .height(this.isSeniorMode ? 100 : 72)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .borderRadius(this.currentRadius.MEDIUM)
        .backgroundColor(this.selectedMood === mood.key ? this.currentColors.PRIMARY_LIGHT : this.currentColors.CARD_BG)
        .border({
          width: this.selectedMood === mood.key ? 2 : 0,
          color: this.currentColors.PRIMARY
        })
        .margin({ left: 2, right: 2 })
        .onClick(() => {
          this.selectedMood = mood.key
        })
      }, (mood: MoodOption) => mood.key)
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
  }

  // 修改：日期改为日历选择器，和行程页组件统一
  @Builder
  DialogDateField() {
    Column() {
      Text('日记日期')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })

      CuteDatePicker({
        selectedDate: $diaryDate,
        isSeniorMode: this.isSeniorMode
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
  }

  @Builder
  DialogLocationField() {
    TextInput({ placeholder: '地点', text: this.diaryLocation })
      .placeholderColor(this.currentColors.TEXT_SECONDARY)
      .width('100%')
      .height(this.isSeniorMode ? 68 : 44)
      .padding({
        left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
        right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD
      })
      .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius(this.currentRadius.MEDIUM)
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      .onChange((value: string) => {
        this.diaryLocation = value
      })
  }

  @Builder
  DialogContentField() {
    TextArea({ placeholder: '今天的心情...', text: this.diaryContent })
      .placeholderColor(this.currentColors.TEXT_SECONDARY)
      .width('100%')
      .height(this.isSeniorMode ? 220 : 150)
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

      Scroll() {
        Column() {
          this.MoodEmojiSelector()
          this.DialogDateField()
          this.DialogLocationField()
          this.DialogContentField()
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      Row() {
        CuteButton({
          text: '取消',
          emoji: '✕',
          type: 'outline',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.closeDialogs()
          }
        })
          .layoutWeight(1)

        Blank().width(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)

        CuteButton({
          text: '保存',
          emoji: '💾',
          type: 'primary',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.addDiary()
          }
        })
          .layoutWeight(1)
      }
      .width('100%')
    }
    .width(this.isSeniorMode ? '94%' : '88%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.XL)
    .backgroundColor(this.currentColors.BACKGROUND)
    .borderRadius(this.currentRadius.XLARGE)
    .constraintSize({
      maxHeight: this.isSeniorMode ? '88%' : '80%'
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

      Scroll() {
        Column() {
          this.MoodEmojiSelector()
          this.DialogDateField()
          this.DialogLocationField()
          this.DialogContentField()
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      Row() {
        CuteButton({
          text: '取消',
          emoji: '✕',
          type: 'outline',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.closeDialogs()
          }
        })
          .layoutWeight(1)

        Blank().width(Constants.SPACING.SM)

        CuteButton({
          text: '删除',
          emoji: Constants.EMOJI.DELETE,
          type: 'danger',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            if (this.editingDiary) {
              this.confirmDelete(this.editingDiary.id)
            }
          }
        })
          .layoutWeight(1)

        Blank().width(Constants.SPACING.SM)

        CuteButton({
          text: '保存',
          emoji: '💾',
          type: 'primary',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.updateDiary()
          }
        })
          .layoutWeight(1)
      }
      .width('100%')
    }
    .width(this.isSeniorMode ? '94%' : '88%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.XL)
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
    Column({ space: 2 }) {
      Text(`${day.dayNum}`)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
        .fontColor(
          day.isSelected ? this.currentColors.TEXT_PRIMARY :
            !day.isCurrentMonth ? this.currentColors.TEXT_LIGHT :
              (weekdayIndex === 0 || weekdayIndex === 6 ? this.currentColors.ERROR : this.currentColors.TEXT_PRIMARY)
        )

      Text(day.moodEmoji)
        .fontSize(this.isSeniorMode ? 16 : 14)
        .opacity(day.moodEmoji ? 1 : 0)
    }
    .layoutWeight(1)
    .width('100%')
    .height(this.isSeniorMode ? 68 : 56)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .borderRadius(this.currentRadius.MEDIUM)
    .backgroundColor(
      day.isSelected ? this.currentColors.PRIMARY_LIGHT :
        day.isToday ? this.currentColors.PRIMARY_LIGHT : Color.Transparent
    )
    .border({
      width: day.isToday && !day.isSelected ? 1.5 : 0,
      color: this.currentColors.PRIMARY
    })
    .opacity(day.isSelected ? 1 : (day.isCurrentMonth ? 1 : 0.4))
    .onClick(() => {
      this.onSelectDay(day)
    })
  }

  @Builder
  CalendarCard() {
    Column({ space: 8 }) {
      Row() {
        Button() {
          Text('◀')
            .fontSize(this.isSeniorMode ? 18 : 16)
            .fontColor(this.currentColors.TEXT_PRIMARY)
        }
        .width(36)
        .height(36)
        .backgroundColor(this.currentColors.CARD_BG)
        .borderRadius(this.currentRadius.SMALL)
        .onClick(() => {
          this.prevMonth()
        })

        Text(`${this.calendarYear}年${this.calendarMonth + 1}月`)
          .layoutWeight(1)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
          .fontColor('#333333')
          .fontWeight(FontWeight.Bold)
          .textAlign(TextAlign.Center)
          .maxLines(1)

        Row({ space: 6 }) {
          Button() {
            Text('今')
              .fontSize(this.isSeniorMode ? 14 : 12)
              .fontColor(this.currentColors.PRIMARY)
          }
          .width(40)
          .height(28)
          .backgroundColor(this.currentColors.PRIMARY_LIGHT)
          .borderRadius(this.currentRadius.SMALL)
          .onClick(() => {
            this.goToday()
          })

          Button() {
            Text('▶')
              .fontSize(this.isSeniorMode ? 18 : 16)
              .fontColor(this.currentColors.TEXT_PRIMARY)
          }
          .width(36)
          .height(36)
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(this.currentRadius.SMALL)
          .onClick(() => {
            this.nextMonth()
          })
        }
      }
      .width('100%')

      Row() {
        ForEach(this.weekdayLabels, (label: string, idx: number) => {
          Text(label)
            .fontSize(this.isSeniorMode ? 14 : 12)
            .fontColor(idx === 0 || idx === 6 ? this.currentColors.ERROR : this.currentColors.TEXT_SECONDARY)
            .fontWeight(FontWeight.Medium)
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
        }, (idx: number) => `week_${idx}_${this.refreshVersion}`)
      }
      .width('100%')

      ForEach(this.rowCount, (rowIdx: number) => {
        Row({ space: 0 }) {
          ForEach(this.calendarDays.slice(rowIdx * 7, rowIdx * 7 + 7), (day: CalendarDay, colIdx: number) => {
            this.CalendarDayCell(day, colIdx)
          }, (day: CalendarDay) => `day_${day.date}_${rowIdx}_${this.refreshVersion}`)
        }
        .width('100%')
      }, (rowIdx: number) => `row_${rowIdx}_${this.refreshVersion}`)
    }
    .width('100%')
    .padding(Constants.SPACING.MD)
    .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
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
      Text(`📅 ${this.selectedDate || ''}`)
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
      .border({ width: 1, color: this.currentColors.TEXT_LIGHT })
      .borderRadius(this.currentRadius.MEDIUM)
      .padding({ left: 8, right: 8 })
      .onClick(() => {
        this.selectedDate = null
        this.refreshCalendar()
      })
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
    .padding({
      left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
      right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD
    })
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

      Text(`${this.selectedDate || ''} 还没有心情日记`)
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
          }, (d: MoodDiary) => `${d.id}_${this.refreshVersion}`)
        }
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.XS })
      }, (g: DiaryDateGroup) => `${g.date}_${this.refreshVersion}`)
    }
    .width('100%')
  }

  build() {
    Stack() {
      Column() {
        // 统一卡片式头部
        Row() {
          Row() {
            Text(Constants.EMOJI.MOOD)
              .fontSize(this.isSeniorMode ? 40 : 32)
            Text('心情日记')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XXL : Constants.FONT_SIZE.XXL)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .margin({ left: Constants.SPACING.SM })
          }
          Blank()
          CuteButton({
            text: '添加',
            emoji: '+',
            type: 'primary',
            btnSize: this.isSeniorMode ? 'medium' : 'small',
            onBtnClick: () => {
              this.openAddDialog()
            }
          })
        }
        .width('100%')
        .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
        .backgroundColor(this.currentColors.CARD_BG)
        .borderRadius(this.currentRadius.LARGE)
        .margin({ bottom: Constants.SPACING.MD })

        Scroll() {
          Column() {
            this.CalendarCard()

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
            bottom: (this.isSeniorMode ? Constants.SENIOR_SPACING.XXL : Constants.SPACING.XXL) + 64
          })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')
      .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD)
      .backgroundColor(this.currentColors.BACKGROUND)

      // 弹窗遮罩 + 内容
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