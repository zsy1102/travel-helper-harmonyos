/**
 * 行程管理页面 - 完整CRUD功能
 */
import { Constants } from '../common/index'
import { Itinerary } from '../models/index'
import { DataStorage, DateUtil, ThemeType } from '../utils/index'
import { Card, CuteButton, CuteInput, CuteDatePicker, CuteHeaderDecoration, EmptyState, ConfirmDialog, CountdownCard } from './index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

@Component
export struct ItineraryPage {
  @Prop isSeniorMode: boolean = false
  @Prop @Watch('onThemeChange') currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @State private themeRefreshKey: number = 0
  @State itineraries: Itinerary[] = []
  @State isEditing: boolean = false
  @State editingItem: Itinerary | null = null
  @State showAddDialog: boolean = false
  
  @State formTitle: string = ''
  @State formDestination: string = ''
  @State formStartDate: string = DateUtil.getCurrentDate()
  @State formEndDate: string = DateUtil.getCurrentDate()
  @State formDescription: string = ''
  
  private dataStorage = DataStorage.getInstance()
  
  dialogController: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '删除行程',
      message: '确定要删除这个行程吗？删除后无法恢复哦~',
      emoji: '😢',
      confirmText: '删除',
      cancelText: '取消',
      onConfirm: () => {
        this.deleteItinerary()
      }
    }),
    autoCancel: true
  })
  
  @State deleteItemId: string = ''
  
  onThemeChange() {
    this.themeRefreshKey++
  }
  
  async aboutToAppear() {
    await this.loadData()
  }
  
  async aboutToReappear() {
    await this.loadData()
  }
  
  async loadData() {
    const data = await this.dataStorage.getItineraries()
    this.itineraries = [...data]
  }
  
  showEditDialog(item: Itinerary) {
    this.editingItem = item
    this.formTitle = item.title
    this.formDestination = item.destination
    this.formStartDate = item.startDate
    this.formEndDate = item.endDate
    this.formDescription = item.description
    this.isEditing = true
  }
  
  resetForm() {
    this.formTitle = ''
    this.formDestination = ''
    this.formStartDate = DateUtil.getCurrentDate()
    this.formEndDate = DateUtil.getCurrentDate()
    this.formDescription = ''
    this.editingItem = null
    this.isEditing = false
    this.showAddDialog = false
  }
  
  async saveItinerary() {
    if (!this.formTitle || !this.formDestination) {
      return
    }
    
    if (this.editingItem) {
      const index = this.itineraries.findIndex(item => item.id === this.editingItem!.id)
      if (index !== -1) {
        this.itineraries[index].title = this.formTitle
        this.itineraries[index].destination = this.formDestination
        this.itineraries[index].startDate = this.formStartDate
        this.itineraries[index].endDate = this.formEndDate
        this.itineraries[index].description = this.formDescription
        this.itineraries[index].updatedAt = Date.now()
      }
    } else {
      const newItem = new Itinerary(
        '',
        this.formTitle,
        this.formDestination,
        this.formStartDate,
        this.formEndDate,
        this.formDescription
      )
      this.itineraries.push(newItem)
    }
    
    this.itineraries = [...this.itineraries]
    await this.dataStorage.saveItineraries(this.itineraries)
    this.resetForm()
  }
  
  confirmDelete(id: string) {
    this.deleteItemId = id
    this.dialogController.open()
  }
  
  async deleteItinerary() {
    this.itineraries = this.itineraries.filter(item => item.id !== this.deleteItemId)
    await this.dataStorage.saveItineraries(this.itineraries)
    this.deleteItemId = ''
  }
  
  @Builder
  ItineraryCard(item: Itinerary) {
    Column() {
      Row() {
        Text(Constants.EMOJI.ITINERARY)
          .fontSize(this.isSeniorMode ? 48 : 32)
        Blank()
        Text(Constants.EMOJI.LOCATION)
          .fontSize(this.isSeniorMode ? 36 : 24)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      
      Text(item.title)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.LG)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
      
      Row() {
        Text(Constants.EMOJI.LOCATION)
          .fontSize(this.isSeniorMode ? 24 : 16)
        Text(item.destination)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      
      Row() {
        Text(Constants.EMOJI.CALENDAR)
          .fontSize(this.isSeniorMode ? 24 : 16)
        Text(`${item.startDate} ~ ${item.endDate}`)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
        
        Blank()
        
        Text(`${DateUtil.getDaysBetween(item.startDate, item.endDate)}天`)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
          .fontColor(this.currentColors.PRIMARY)
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
      
      if (item.description) {
        Text(item.description)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
      }
      
      Row() {
        CuteButton({
          text: '编辑',
          emoji: Constants.EMOJI.EDIT,
          type: 'outline',
          btnSize: this.isSeniorMode ? 'large' : 'small',
          onBtnClick: () => {
            this.showEditDialog(item)
          }
        })
        
        Blank()
        
        CuteButton({
          text: '删除',
          emoji: Constants.EMOJI.DELETE,
          type: 'outline',
          btnSize: this.isSeniorMode ? 'large' : 'small',
          onBtnClick: () => {
            this.confirmDelete(item.id)
          }
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.LARGE)
    .shadow({
      radius: Constants.SHADOW.MEDIUM.radius,
      color: Constants.SHADOW.MEDIUM.color,
      offsetX: 0,
      offsetY: 4
    })
  }
  
  @Builder
  AddEditDialog() {
    Column() {
      Text(this.editingItem ? '编辑行程' : '新建行程')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.LG })
      
      Scroll() {
        Column() {
          Column() {
            Text('行程标题')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formTitle,
              placeholder: '例如：日本关西之旅',
              emoji: '✈️',
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('目的地')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formDestination,
              placeholder: '例如：大阪、京都',
              emoji: '📍',
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          if (!this.isSeniorMode) {
            Row() {
              Column() {
                Text('开始日期')
                  .fontSize(Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .width('100%')
                  .margin({ bottom: Constants.SPACING.XS })
                
                CuteDatePicker({
                  selectedDate: $formStartDate,
                  isSeniorMode: this.isSeniorMode
                })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              
              Blank().width(Constants.SPACING.MD)
              
              Column() {
                Text('结束日期')
                  .fontSize(Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .width('100%')
                  .margin({ bottom: Constants.SPACING.XS })
                
                CuteDatePicker({
                  selectedDate: $formEndDate,
                  isSeniorMode: this.isSeniorMode
                })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .margin({ bottom: Constants.SPACING.MD })
          } else {
            Column() {
              Text('开始日期')
                .fontSize(Constants.SENIOR_FONT_SIZE.MD)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .width('100%')
                .margin({ bottom: Constants.SENIOR_SPACING.XS })
              
              CuteDatePicker({
                selectedDate: $formStartDate,
                isSeniorMode: this.isSeniorMode
              })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .margin({ bottom: Constants.SENIOR_SPACING.SM })
            
            Column() {
              Text('结束日期')
                .fontSize(Constants.SENIOR_FONT_SIZE.MD)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .width('100%')
                .margin({ bottom: Constants.SENIOR_SPACING.XS })
              
              CuteDatePicker({
                selectedDate: $formEndDate,
                isSeniorMode: this.isSeniorMode
              })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .margin({ bottom: Constants.SENIOR_SPACING.SM })
          }
          
          Column() {
            Text('行程描述')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formDescription,
              placeholder: '简单描述一下这次旅行~',
              emoji: '📝',
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.LG })
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      
      Row() {
        CuteButton({
          text: '取消',
          emoji: Constants.EMOJI.CANCEL,
          type: 'outline',
          btnSize: this.isSeniorMode ? 'medium' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.resetForm()
          }
        })
        .layoutWeight(1)
        
        Blank().width(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
        
        CuteButton({
          text: '保存',
          emoji: Constants.EMOJI.CONFIRM,
          type: 'primary',
          btnSize: this.isSeniorMode ? 'medium' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.saveItinerary()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .width(this.isSeniorMode ? '92%' : '90%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.LG)
    .constraintSize({
      maxHeight: this.isSeniorMode ? '85%' : '80%'
    })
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
    Stack() {
      Column() {
        Column() {
          Row() {
            Text(Constants.EMOJI.ITINERARY)
              .fontSize(this.isSeniorMode ? 36 : 32)
            
            Text('我的行程')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Bold)
              .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            
            Blank()
            
            if (!this.isSeniorMode) {
              Text('🌍')
                .fontSize(20)
                .opacity(0.6)
              
              CuteButton({
                text: '新建',
                emoji: Constants.EMOJI.ADD,
                type: 'primary',
                btnSize: 'small',
                onBtnClick: () => {
                  this.showAddDialog = true
                }
              })
            }
          }
          .width('100%')
          
          if (this.isSeniorMode) {
            CuteButton({
              text: '新建行程',
              emoji: Constants.EMOJI.ADD,
              type: 'primary',
              btnSize: 'medium',
              isSeniorMode: this.isSeniorMode,
              onBtnClick: () => {
                this.showAddDialog = true
              }
            })
            .margin({ top: Constants.SENIOR_SPACING.SM })
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
        .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD)
        .backgroundColor(this.isSeniorMode ? this.currentColors.BACKGROUND : this.currentColors.CARD_BG)
        .borderRadius(this.isSeniorMode ? this.currentRadius.MEDIUM : this.currentRadius.LARGE)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
        
        // 出发倒计时卡片
        CountdownCard({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
        
        if (this.itineraries.length === 0) {
          Column() {
            Blank()
            EmptyState({
              emoji: '✈️',
              title: '还没有行程哦',
              message: '快去规划你的第一次旅行吧~',
              actionText: '创建行程',
              isSeniorMode: this.isSeniorMode,
              onAction: () => {
                this.showAddDialog = true
              }
            })
            Blank()
          }
          .width('100%')
          .layoutWeight(1)
        } else {
          List() {
            ForEach(this.itineraries, (item: Itinerary) => {
              ListItem() {
                this.ItineraryCard(item)
              }
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
            })
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
        }
      }
      .width('100%')
      .height('100%')
      .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD)
      
      if (this.showAddDialog || this.isEditing) {
        Column() {
          Blank()
          Column() {
            this.AddEditDialog()
          }
          .onClick(() => {})
          Blank()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.4)')
        .onClick(() => {
          this.resetForm()
          this.showAddDialog = false
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}