/**
 * 心情日记页面 - 记录旅行心情
 */
import { Constants } from '../common/index'
import { MoodDiary } from '../models/index'
import { DataStorage, DateUtil, ThemeType } from '../utils/index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

interface MoodOption {
  mood: string
  emoji: string
  name: string
}

@Component
export struct MoodDiaryPage {
  @Prop isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @State diaries: MoodDiary[] = []
  @State showAddDialog: boolean = false
  @State showEditDialog: boolean = false
  @State editingDiary: MoodDiary | null = null
  @State selectedMood: 'happy' | 'excited' | 'relaxed' | 'tired' | 'sad' | 'neutral' = 'happy'
  @State diaryContent: string = ''
  @State diaryLocation: string = ''
  @State diaryDate: string = ''
  @State isReady: boolean = false

  private moodOptions: MoodOption[] = [
    { mood: 'happy', emoji: '😊', name: '开心' },
    { mood: 'excited', emoji: '🎉', name: '兴奋' },
    { mood: 'relaxed', emoji: '😌', name: '放松' },
    { mood: 'tired', emoji: '😴', name: '疲惫' },
    { mood: 'sad', emoji: '😢', name: '难过' },
    { mood: 'neutral', emoji: '😐', name: '平静' }
  ]

  aboutToAppear(): void {
    this.loadData()
  }

  private async loadData(): Promise<void> {
    try {
      const context = getContext(this)
      await DataStorage.init(context)
      const diariesJson = await DataStorage.getPreference('mood_diaries')
      if (diariesJson) {
        const diariesArray = JSON.parse(diariesJson) as Record<string, Object>[]
        this.diaries = diariesArray.map(obj => MoodDiary.fromJSON(JSON.stringify(obj)))
      } else {
        this.initDefaultDiaries()
      }
      this.isReady = true
      this.resetForm()
    } catch (e) {
      console.error('加载日记失败', e)
      this.initDefaultDiaries()
      this.isReady = true
      this.resetForm()
    }
  }

  private initDefaultDiaries(): void {
    const defaultDiaries: MoodDiary[] = [
      new MoodDiary('', '今天天气真好！出发去旅行啦～', DateUtil.formatDate(Date.now()), 'happy'),
      new MoodDiary('', '看到了美丽的风景，心情特别舒畅', DateUtil.formatDate(Date.now() - 86400000), 'relaxed')
    ]
    this.diaries = defaultDiaries
    this.saveData()
  }

  private async saveData(): Promise<void> {
    try {
      const diariesArray = this.diaries.map((diary: MoodDiary): Record<string, Object> => JSON.parse(diary.toJSON()))
      await DataStorage.setPreference('mood_diaries', JSON.stringify(diariesArray))
    } catch (e) {
      console.error('保存心情日记失败', e)
    }
  }

  private async addDiary(): Promise<void> {
    const newDiary = new MoodDiary('', '', this.diaryDate, this.selectedMood)
    newDiary.content = this.diaryContent
    newDiary.location = this.diaryLocation
    newDiary.emoji = this.getMoodEmoji(this.selectedMood)
    this.diaries = [newDiary, ...this.diaries]
    await this.saveData()
    this.showAddDialog = false
    this.resetForm()
  }

  private async updateDiary(): Promise<void> {
    if (!this.editingDiary) return
    
    this.editingDiary.mood = this.selectedMood
    this.editingDiary.emoji = this.getMoodEmoji(this.selectedMood)
    this.editingDiary.content = this.diaryContent
    this.editingDiary.location = this.diaryLocation
    this.editingDiary.date = this.diaryDate
    this.editingDiary.updatedAt = Date.now()
    
    this.diaries = [...this.diaries]
    await this.saveData()
    this.showEditDialog = false
    this.editingDiary = null
    this.resetForm()
  }

  private async deleteDiary(diary: MoodDiary): Promise<void> {
    this.diaries = this.diaries.filter(d => d.id !== diary.id)
    await this.saveData()
  }

  private editDiary(diary: MoodDiary): void {
    this.editingDiary = diary
    this.selectedMood = diary.mood
    this.diaryContent = diary.content
    this.diaryLocation = diary.location
    this.diaryDate = diary.date
    this.showEditDialog = true
  }

  private resetForm(): void {
    this.selectedMood = 'happy'
    this.diaryContent = ''
    this.diaryLocation = ''
    this.diaryDate = DateUtil.formatDate(Date.now())
  }

  private getMoodEmoji(mood: string): string {
    const option = this.moodOptions.find(o => o.mood === mood)
    return option ? option.emoji : '😊'
  }

  @Builder
  AddDialog() {
    Column() {
      Text('记录心情')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
      
      Scroll() {
        Column() {
          Row() {
            ForEach(this.moodOptions, (option: MoodOption) => {
              Column() {
                Text(option.emoji)
                  .fontSize(this.isSeniorMode ? 26 : 20)
                  .opacity(this.selectedMood === option.mood ? 1 : 0.5)
                
                Text(option.name)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XS : Constants.FONT_SIZE.XS)
                  .fontColor(this.selectedMood === option.mood ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY)
                  .margin({ top: 4 })
                  .maxLines(1)
              }
              .layoutWeight(1)
              .height(this.isSeniorMode ? 70 : 56)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .backgroundColor(this.selectedMood === option.mood ? this.currentColors.PRIMARY_LIGHT : this.currentColors.CARD_BG)
              .borderRadius(this.currentRadius.MEDIUM)
              .border({
                width: this.selectedMood === option.mood ? 2 : 1,
                color: this.selectedMood === option.mood ? this.currentColors.PRIMARY : this.currentColors.BORDER
              })
              .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
              .onClick(() => {
                this.selectedMood = option.mood as 'happy' | 'excited' | 'relaxed' | 'tired' | 'sad' | 'neutral'
              })
            })
          }
          .width('100%')
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
          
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
          
          TextInput({ placeholder: '地点', text: this.diaryLocation })
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
            .placeholderColor(this.currentColors.TEXT_SECONDARY)
            .onChange((value: string) => {
              this.diaryLocation = value
            })
            .width('100%')
            .height(this.isSeniorMode ? 60 : 40)
            .borderRadius(this.currentRadius.MEDIUM)
            .backgroundColor(this.currentColors.CARD_BG)
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
          
          TextArea({ placeholder: '今天的心情...', text: this.diaryContent })
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
            .placeholderColor(this.currentColors.TEXT_SECONDARY)
            .onChange((value: string) => {
              this.diaryContent = value
            })
            .width('100%')
            .height(this.isSeniorMode ? 100 : 80)
            .borderRadius(this.currentRadius.MEDIUM)
            .backgroundColor(this.currentColors.CARD_BG)
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG })
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      
      Row() {
        Button('取消')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(this.currentColors.CARD_BG)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .borderRadius(this.currentRadius.MEDIUM)
          .width(this.isSeniorMode ? '40%' : '45%')
          .onClick(() => {
            this.showAddDialog = false
            this.resetForm()
          })
        
        Button('保存')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(this.currentColors.PRIMARY)
          .fontColor('#FFFFFF')
          .borderRadius(this.currentRadius.MEDIUM)
          .width(this.isSeniorMode ? '40%' : '45%')
          .onClick(() => {
            this.addDiary()
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
    }
    .width(this.isSeniorMode ? '90%' : '90%')
    .constraintSize({ maxHeight: this.isSeniorMode ? '75%' : '65%' })
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.XLARGE)
    .shadow({
      radius: Constants.SHADOW.LARGE.radius,
      color: Constants.SHADOW.LARGE.color,
      offsetX: 0,
      offsetY: 8
    })
  }

  @Builder
  EditDialog() {
    Column() {
      Text('编辑心情')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
      
      Scroll() {
        Column() {
          Row() {
            ForEach(this.moodOptions, (option: MoodOption) => {
              Column() {
                Text(option.emoji)
                  .fontSize(this.isSeniorMode ? 26 : 20)
                  .opacity(this.selectedMood === option.mood ? 1 : 0.5)
                
                Text(option.name)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XS : Constants.FONT_SIZE.XS)
                  .fontColor(this.selectedMood === option.mood ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY)
                  .margin({ top: 4 })
                  .maxLines(1)
              }
              .layoutWeight(1)
              .height(this.isSeniorMode ? 70 : 56)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .backgroundColor(this.selectedMood === option.mood ? this.currentColors.PRIMARY_LIGHT : this.currentColors.CARD_BG)
              .borderRadius(this.currentRadius.MEDIUM)
              .border({
                width: this.selectedMood === option.mood ? 2 : 1,
                color: this.selectedMood === option.mood ? this.currentColors.PRIMARY : this.currentColors.BORDER
              })
              .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
              .onClick(() => {
                this.selectedMood = option.mood as 'happy' | 'excited' | 'relaxed' | 'tired' | 'sad' | 'neutral'
              })
            })
          }
          .width('100%')
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
          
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
          
          TextInput({ placeholder: '地点', text: this.diaryLocation })
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
            .placeholderColor(this.currentColors.TEXT_SECONDARY)
            .onChange((value: string) => {
              this.diaryLocation = value
            })
            .width('100%')
            .height(this.isSeniorMode ? 60 : 40)
            .borderRadius(this.currentRadius.MEDIUM)
            .backgroundColor(this.currentColors.CARD_BG)
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
          
          TextArea({ placeholder: '今天的心情...', text: this.diaryContent })
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
            .placeholderColor(this.currentColors.TEXT_SECONDARY)
            .onChange((value: string) => {
              this.diaryContent = value
            })
            .width('100%')
            .height(this.isSeniorMode ? 100 : 80)
            .borderRadius(this.currentRadius.MEDIUM)
            .backgroundColor(this.currentColors.CARD_BG)
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG })
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      
      Row() {
        Button('删除')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(this.currentColors.CARD_BG)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .borderRadius(this.currentRadius.MEDIUM)
          .width(this.isSeniorMode ? '25%' : '30%')
          .onClick(() => {
            if (this.editingDiary) {
              this.deleteDiary(this.editingDiary)
              this.showEditDialog = false
              this.editingDiary = null
              this.resetForm()
            }
          })
        
        Button('取消')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(this.currentColors.CARD_BG)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .borderRadius(this.currentRadius.MEDIUM)
          .width(this.isSeniorMode ? '25%' : '30%')
          .onClick(() => {
            this.showEditDialog = false
            this.editingDiary = null
            this.resetForm()
          })
        
        Button('保存')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(this.currentColors.PRIMARY)
          .fontColor('#FFFFFF')
          .borderRadius(this.currentRadius.MEDIUM)
          .width(this.isSeniorMode ? '25%' : '30%')
          .onClick(() => {
            this.updateDiary()
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
    }
    .width(this.isSeniorMode ? '90%' : '90%')
    .constraintSize({ maxHeight: this.isSeniorMode ? '75%' : '65%' })
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.XLARGE)
    .shadow({
      radius: Constants.SHADOW.LARGE.radius,
      color: Constants.SHADOW.LARGE.color,
      offsetX: 0,
      offsetY: 8
    })
  }

  build() {
    if (!this.isReady) {
      Column() {
        Text('加载中...')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
          .fontColor(this.currentColors.TEXT_SECONDARY)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    } else {
      Stack() {
        Column() {
          Row() {
            Text('心情日记')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Bold)
            
            Blank()
            
            Button() {
              Text('+')
                .fontSize(this.isSeniorMode ? 32 : 24)
                .fontColor('#FFFFFF')
            }
            .backgroundColor(this.currentColors.PRIMARY)
            .width(this.isSeniorMode ? 56 : 44)
            .height(this.isSeniorMode ? 56 : 44)
            .borderRadius(this.isSeniorMode ? 28 : 22)
            .onClick(() => {
              this.showAddDialog = true
            })
          }
          .width('100%')
          .padding({
            left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
            right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
            top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
            bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
          })
          
          if (this.diaries.length === 0) {
            Column() {
              Text('📝')
                .fontSize(this.isSeniorMode ? 64 : 48)
                .opacity(0.3)
              
              Text('还没有记录心情')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
              
              Text('点击右上角按钮开始记录')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
          } else {
            Scroll() {
              Column() {
                ForEach(this.diaries, (diary: MoodDiary) => {
                  Row() {
                    Text(diary.emoji)
                      .fontSize(this.isSeniorMode ? 32 : 24)
                    
                    Column() {
                      Row() {
                        Text(diary.date)
                          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                          .fontColor(this.currentColors.TEXT_SECONDARY)
                        
                        if (diary.location) {
                          Text('📍' + diary.location)
                            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                            .fontColor(this.currentColors.TEXT_SECONDARY)
                            .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                        }
                      }
                      .width('100%')
                      
                      if (diary.content) {
                        Text(diary.content)
                          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                          .fontColor(this.currentColors.TEXT_PRIMARY)
                          .maxLines(3)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                          .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                      }
                    }
                    .alignItems(HorizontalAlign.Start)
                    .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                    .layoutWeight(1)
                    
                    Text('✏️')
                      .fontSize(this.isSeniorMode ? 28 : 20)
                      .opacity(0.6)
                      .onClick(() => {
                        this.editDiary(diary)
                      })
                  }
                  .width('100%')
                  .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
                  .backgroundColor(this.currentColors.CARD_BG)
                  .borderRadius(this.currentRadius.LARGE)
                  .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                })
              }
              .width('100%')
            }
            .scrollBar(BarState.Auto)
            .scrollBarWidth(4)
            .scrollBarColor(this.currentColors.PRIMARY)
            .width('100%')
            .layoutWeight(1)
          }
        }
        .width('100%')
        .height('100%')
        .backgroundColor(this.currentColors.BG)
        
        if (this.showAddDialog) {
          Column() {
            Blank()
            Column() {
              this.AddDialog()
            }
            .onClick(() => {})
            Blank()
          }
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0, 0, 0, 0.4)')
          .onClick(() => {
            this.showAddDialog = false
            this.resetForm()
          })
        }
        
        if (this.showEditDialog) {
          Column() {
            Blank()
            Column() {
              this.EditDialog()
            }
            .onClick(() => {})
            Blank()
          }
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0, 0, 0, 0.4)')
          .onClick(() => {
            this.showEditDialog = false
            this.editingDiary = null
            this.resetForm()
          })
        }
      }
      .width('100%')
      .height('100%')
    }
  }
}