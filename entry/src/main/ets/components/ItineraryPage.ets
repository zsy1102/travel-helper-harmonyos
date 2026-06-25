/**
 * 行程管理页面 - 完整CRUD功能
 */
import { Constants } from '../common/index'
import { Itinerary } from '../models/index'
import { DataStorage, DateUtil } from '../utils/index'
import { Card, CuteButton, CuteInput, CuteDatePicker, CuteHeaderDecoration, EmptyState, ConfirmDialog } from './index'

@Component
export struct ItineraryPage {
  @Prop isCompactMode: boolean = false
  @State itineraries: Itinerary[] = []
  @State isEditing: boolean = false
  @State editingItem: Itinerary | null = null
  @State showAddDialog: boolean = false
  
  // 表单数据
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
      // 顶部装饰
      Row() {
        Text(Constants.EMOJI.ITINERARY)
          .fontSize(32)
        Blank()
        Text(Constants.EMOJI.LOCATION)
          .fontSize(24)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ bottom: Constants.SPACING.SM })
      
      // 标题
      Text(item.title)
        .fontSize(Constants.FONT_SIZE.LG)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ bottom: Constants.SPACING.XS })
      
      // 目的地
      Row() {
        Text(Constants.EMOJI.LOCATION)
          .fontSize(16)
        Text(item.destination)
          .fontSize(Constants.FONT_SIZE.MD)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .margin({ left: 4 })
      }
      .width('100%')
      .margin({ bottom: Constants.SPACING.SM })
      
      // 日期
      Row() {
        Text(Constants.EMOJI.CALENDAR)
          .fontSize(16)
        Text(`${item.startDate} ~ ${item.endDate}`)
          .fontSize(Constants.FONT_SIZE.SM)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .margin({ left: 4 })
        
        Blank()
        
        // 天数
        Text(`${DateUtil.getDaysBetween(item.startDate, item.endDate)}天`)
          .fontSize(Constants.FONT_SIZE.SM)
          .fontColor(Constants.COLORS.PRIMARY)
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .margin({ bottom: Constants.SPACING.MD })
      
      // 描述
      if (item.description) {
        Text(item.description)
          .fontSize(Constants.FONT_SIZE.SM)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ bottom: Constants.SPACING.MD })
      }
      
      // 操作按钮
      Row() {
        CuteButton({
          text: '编辑',
          emoji: Constants.EMOJI.EDIT,
          type: 'outline',
          btnSize: 'small',
          onBtnClick: () => {
            this.showEditDialog(item)
          }
        })
        
        Blank()
        
        CuteButton({
          text: '删除',
          emoji: Constants.EMOJI.DELETE,
          type: 'outline',
          btnSize: 'small',
          onBtnClick: () => {
            this.confirmDelete(item.id)
          }
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(Constants.SPACING.MD)
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.LARGE)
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
      // 标题
      Text(this.editingItem ? '编辑行程' : '新建行程')
        .fontSize(Constants.FONT_SIZE.XL)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.LG })
      
      // 表单
      Column() {
        // 行程标题
        Column() {
          Text('行程标题')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formTitle,
            placeholder: '例如：日本关西之旅',
            emoji: '✈️'
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 目的地
        Column() {
          Text('目的地')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formDestination,
            placeholder: '例如：大阪、京都',
            emoji: '📍'
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 日期
        Row() {
          Column() {
            Text('开始日期')
              .fontSize(Constants.FONT_SIZE.SM)
              .fontColor(Constants.COLORS.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: Constants.SPACING.XS })
            
            CuteDatePicker({
              selectedDate: $formStartDate
            })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          
          Blank().width(Constants.SPACING.MD)
          
          Column() {
            Text('结束日期')
              .fontSize(Constants.FONT_SIZE.SM)
              .fontColor(Constants.COLORS.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: Constants.SPACING.XS })
            
            CuteDatePicker({
              selectedDate: $formEndDate
            })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .margin({ bottom: Constants.SPACING.MD })
        
        // 描述
        Column() {
          Text('行程描述')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formDescription,
            placeholder: '简单描述一下这次旅行~',
            emoji: '📝'
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.LG })
      }
      .width('100%')
      
      // 按钮
      Row() {
        CuteButton({
          text: '取消',
          emoji: Constants.EMOJI.CANCEL,
          type: 'outline',
          onBtnClick: () => {
            this.resetForm()
          }
        })
        .layoutWeight(1)
        
        Blank().width(Constants.SPACING.MD)
        
        CuteButton({
          text: '保存',
          emoji: Constants.EMOJI.CONFIRM,
          type: 'primary',
          onBtnClick: () => {
            this.saveItinerary()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .width('90%')
    .padding(Constants.SPACING.LG)
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.XLARGE)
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
        // 标题栏
        Row() {
          Text(Constants.EMOJI.ITINERARY)
            .fontSize(this.isCompactMode ? 24 : 32)
          
          Text('我的行程')
            .fontSize(this.isCompactMode ? Constants.FONT_SIZE.LG : Constants.FONT_SIZE.XXL)
            .fontColor(Constants.COLORS.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
            .margin({ left: Constants.SPACING.SM })
          
          Blank()
          
          if (!this.isCompactMode) {
            Text('🌍')
              .fontSize(20)
              .opacity(0.6)
          }
          
          CuteButton({
            text: this.isCompactMode ? '+' : '新建',
            emoji: Constants.EMOJI.ADD,
            type: 'primary',
            btnSize: this.isCompactMode ? 'small' : 'small',
            onBtnClick: () => {
              this.showAddDialog = true
            }
          })
        }
        .width('100%')
        .padding(this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD)
        .backgroundColor(this.isCompactMode ? Constants.COLORS.BACKGROUND : Constants.COLORS.CARD_BG)
        .borderRadius(this.isCompactMode ? Constants.RADIUS.SMALL : Constants.RADIUS.LARGE)
        .margin({ bottom: this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD })
        
        // 内容区域
        if (this.itineraries.length === 0) {
          Column() {
            Blank()
            EmptyState({
              emoji: '✈️',
              title: '还没有行程哦',
              message: '快去规划你的第一次旅行吧~',
              actionText: '创建行程',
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
              .margin({ bottom: this.isCompactMode ? Constants.SPACING.XS : Constants.SPACING.MD })
            })
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ bottom: Constants.SPACING.MD })
        }
      }
      .width('100%')
      .height('100%')
      .padding(this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD)
      
      // 添加/编辑弹窗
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
