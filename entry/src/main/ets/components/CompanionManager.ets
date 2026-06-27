/**
 * 同行人管理组件
 */
import { Constants } from '../common/index'
import { Companion } from '../models/index'
import { DataStorage } from '../utils/index'

@Component
export struct CompanionManager {
  @Prop isSeniorMode: boolean = false
  @Link companions: Companion[]
  @State showAddDialog: boolean = false
  @State newCompanionName: string = ''
  @State newCompanionEmoji: string = '👤'
  @State isReady: boolean = false

  private emojiOptions: string[] = ['👤', '👨', '👩', '👧', '👦', '👴', '👵', '🧑', '👫', '👭', '👬']

  aboutToAppear(): void {
    this.loadData()
  }

  private async loadData(): Promise<void> {
    try {
      const context = getContext(this)
      await DataStorage.init(context)
      const companionsJson = await DataStorage.getPreference('travel_companions')
      if (companionsJson) {
        const companionsArray = JSON.parse(companionsJson) as Record<string, Object>[]
        this.companions = companionsArray.map(obj => Companion.fromJSON(JSON.stringify(obj)))
      }
      this.isReady = true
    } catch (e) {
      console.error('加载同行人失败', e)
      this.isReady = true
    }
  }

  private async saveData(): Promise<void> {
    try {
      const companionsArray: Record<string, Object>[] = this.companions.map((c: Companion): Record<string, Object> => {
        return JSON.parse(c.toJSON()) as Record<string, Object>
      })
      await DataStorage.setPreference('travel_companions', JSON.stringify(companionsArray))
    } catch (e) {
      console.error('保存同行人失败', e)
    }
  }

  private async addCompanion(): Promise<void> {
    const newCompanion = new Companion('', this.newCompanionName, '', this.newCompanionEmoji)
    this.companions = [...this.companions, newCompanion]
    await this.saveData()
    this.showAddDialog = false
    this.newCompanionName = ''
    this.newCompanionEmoji = '👤'
  }

  private async deleteCompanion(companion: Companion): Promise<void> {
    this.companions = this.companions.filter(c => c.id !== companion.id)
    await this.saveData()
  }

  @Builder
  addDialogBuilder() {
    Column() {
      Text('添加同行人')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
      
      // 选择头像emoji
      Row() {
        ForEach(this.emojiOptions, (emoji: string) => {
          Text(emoji)
            .fontSize(this.isSeniorMode ? 32 : 24)
            .opacity(this.newCompanionEmoji === emoji ? 1 : 0.5)
            .backgroundColor(this.newCompanionEmoji === emoji ? Constants.COLORS.PRIMARY_LIGHT : Constants.COLORS.CARD_BG)
            .borderRadius(Constants.RADIUS.MEDIUM)
            .width(this.isSeniorMode ? 48 : 40)
            .height(this.isSeniorMode ? 48 : 40)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.newCompanionEmoji = emoji
            })
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
      
      // 输入姓名
      TextInput({ placeholder: '同行人姓名' })
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
        .placeholderColor(Constants.COLORS.TEXT_SECONDARY)
        .onChange((value: string) => {
          this.newCompanionName = value
        })
        .width('100%')
        .height(this.isSeniorMode ? 68 : 40)
        .borderRadius(Constants.RADIUS.MEDIUM)
        .backgroundColor(Constants.COLORS.CARD_BG)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG })
      
      Row() {
        Button('取消')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(Constants.COLORS.CARD_BG)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .borderRadius(Constants.RADIUS.MEDIUM)
          .width(this.isSeniorMode ? '40%' : '45%')
          .onClick(() => {
            this.showAddDialog = false
            this.newCompanionName = ''
            this.newCompanionEmoji = '👤'
          })
        
        Button('添加')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(Constants.COLORS.PRIMARY)
          .fontColor('#FFFFFF')
          .borderRadius(Constants.RADIUS.MEDIUM)
          .width(this.isSeniorMode ? '40%' : '45%')
          .onClick(() => {
            if (this.newCompanionName) {
              this.addCompanion()
            }
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
    }
    .width('85%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG)
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.XLARGE)
  }

  build() {
    if (!this.isReady) {
      Column() {
        Text('加载中...')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
      }
    } else {
      Column() {
        // 标题
        Row() {
          Text('同行人')
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
            .fontColor(Constants.COLORS.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
          
          Blank()
          
          Button() {
            Text('➕')
              .fontSize(this.isSeniorMode ? 28 : 20)
              .fontColor(Constants.COLORS.PRIMARY)
          }
          .backgroundColor(Constants.COLORS.CARD_BG)
          .width(this.isSeniorMode ? 48 : 36)
          .height(this.isSeniorMode ? 48 : 36)
          .borderRadius(Constants.RADIUS.MEDIUM)
          .onClick(() => {
            this.showAddDialog = true
          })
        }
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
        
        // 同行人列表
        if (this.companions.length === 0) {
          Text('还没有添加同行人')
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
        } else {
          Row() {
            ForEach(this.companions, (companion: Companion) => {
              Column() {
                Text(companion.emoji)
                  .fontSize(this.isSeniorMode ? 28 : 20)
                
                Text(companion.name)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
                  .fontColor(Constants.COLORS.TEXT_PRIMARY)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ top: 4 })
              }
              .width(this.isSeniorMode ? 70 : 56)
              .height(this.isSeniorMode ? 70 : 56)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .backgroundColor(Constants.COLORS.CARD_BG)
              .borderRadius(Constants.RADIUS.MEDIUM)
              .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
              .onClick(() => {
                this.deleteCompanion(companion)
              })
            })
          }
          .width('100%')
        }
      }
      .width('100%')
      .bindSheet($$this.showAddDialog, this.addDialogBuilder(), {
        height: this.isSeniorMode ? '50%' : '40%',
        backgroundColor: Color.Transparent,
        dragBar: false
      })
    }
  }
}