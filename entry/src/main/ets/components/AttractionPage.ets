/**
 * 景点收藏页面 - 完整CRUD功能
 */
import { Constants } from '../common/index'
import { Attraction } from '../models/index'
import { DataStorage, DateUtil } from '../utils/index'
import { Card, CuteButton, CuteInput, CuteDatePicker, CuteLocationPicker, EmptyState, ConfirmDialog } from './index'

@Component
export struct AttractionPage {
  @Prop isCompactMode: boolean = false
  @State attractions: Attraction[] = []
  @State isEditing: boolean = false
  @State editingItem: Attraction | null = null
  @State showAddDialog: boolean = false
  @State formRating: number = 0
  
  // 表单数据
  @State formName: string = ''
  @State formLocation: string = ''
  @State formDescription: string = ''
  @State formVisitDate: string = DateUtil.getCurrentDate()
  @State formNote: string = ''
  
  private dataStorage = DataStorage.getInstance()
  
  dialogController: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '删除景点',
      message: '确定要删除这个景点吗？',
      emoji: '🗺️',
      confirmText: '删除',
      cancelText: '取消',
      onConfirm: () => {
        this.deleteAttraction()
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
    const data = await this.dataStorage.getAttractions()
    this.attractions = [...data]
  }
  
  showEditDialog(item: Attraction) {
    this.editingItem = item
    this.formName = item.name
    this.formLocation = item.location
    this.formDescription = item.description
    this.formVisitDate = item.visitDate
    this.formNote = item.note
    this.formRating = item.rating
    this.isEditing = true
  }
  
  resetForm() {
    this.formName = ''
    this.formLocation = ''
    this.formDescription = ''
    this.formVisitDate = DateUtil.getCurrentDate()
    this.formNote = ''
    this.formRating = 0
    this.editingItem = null
    this.isEditing = false
    this.showAddDialog = false
  }
  
  async saveAttraction() {
    if (!this.formName) {
      return
    }
    
    if (this.editingItem) {
      const index = this.attractions.findIndex(item => item.id === this.editingItem!.id)
      if (index !== -1) {
        this.attractions[index].name = this.formName
        this.attractions[index].location = this.formLocation
        this.attractions[index].description = this.formDescription
        this.attractions[index].visitDate = this.formVisitDate
        this.attractions[index].note = this.formNote
        this.attractions[index].rating = this.formRating
      }
    } else {
      const newItem = new Attraction(
        '',
        '',
        this.formName,
        this.formLocation,
        this.formDescription,
        this.formRating,
        this.formVisitDate,
        false,
        '',
        this.formNote
      )
      this.attractions.push(newItem)
    }
    
    this.attractions = [...this.attractions]
    await this.dataStorage.saveAttractions(this.attractions)
    this.resetForm()
  }
  
  confirmDelete(id: string) {
    this.deleteItemId = id
    this.dialogController.open()
  }
  
  async deleteAttraction() {
    this.attractions = this.attractions.filter(item => item.id !== this.deleteItemId)
    await this.dataStorage.saveAttractions(this.attractions)
    this.deleteItemId = ''
  }
  
  async toggleVisited(id: string) {
    const index = this.attractions.findIndex(item => item.id === id)
    if (index !== -1) {
      this.attractions[index].isVisited = !this.attractions[index].isVisited
      this.attractions = [...this.attractions]
      await this.dataStorage.saveAttractions(this.attractions)
    }
  }
  
  @Builder
  AttractionCard(item: Attraction) {
    Column() {
      // 顶部装饰
      Row() {
        Text(Constants.EMOJI.ATTRACTION)
          .fontSize(32)
        
        Blank()
        
        // 已访问标签
        if (item.isVisited) {
          Text('✅ 已打卡')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_LIGHT)
            .backgroundColor(Constants.COLORS.SUCCESS)
            .borderRadius(Constants.RADIUS.SMALL)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        }
      }
      .width('100%')
      .margin({ bottom: Constants.SPACING.SM })
      
      // 名称
      Text(item.name)
        .fontSize(Constants.FONT_SIZE.LG)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ bottom: Constants.SPACING.XS })
      
      // 位置
      Row() {
        Text(Constants.EMOJI.LOCATION)
          .fontSize(16)
        Text(item.location)
          .fontSize(Constants.FONT_SIZE.MD)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .margin({ left: 4 })
      }
      .width('100%')
      .margin({ bottom: Constants.SPACING.SM })
      
      // 评分
      if (item.rating > 0) {
        Row() {
          Text(item.getRatingStars())
            .fontSize(16)
          Text(` ${item.rating.toFixed(1)}`)
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
        }
        .width('100%')
        .margin({ bottom: Constants.SPACING.SM })
      }
      
      // 描述
      if (item.description) {
        Text(item.description)
          .fontSize(Constants.FONT_SIZE.SM)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ bottom: Constants.SPACING.SM })
      }
      
      // 访问日期
      Row() {
        Text(Constants.EMOJI.CALENDAR)
          .fontSize(16)
        Text(item.visitDate)
          .fontSize(Constants.FONT_SIZE.SM)
          .fontColor(Constants.COLORS.TEXT_SECONDARY)
          .margin({ left: 4 })
      }
      .width('100%')
      .margin({ bottom: Constants.SPACING.MD })
      
      // 操作按钮
      Row() {
        CuteButton({
          text: item.isVisited ? '取消打卡' : '打卡',
          emoji: item.isVisited ? '❌' : '✅',
          type: item.isVisited ? 'outline' : 'secondary',
          btnSize: 'small',
          onBtnClick: () => {
            this.toggleVisited(item.id)
          }
        })
        
        Blank()
        
        CuteButton({
          text: '',
          emoji: Constants.EMOJI.EDIT,
          type: 'outline',
          btnSize: 'small',
          onBtnClick: () => {
            this.showEditDialog(item)
          }
        })
        
        CuteButton({
          text: '',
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
    .backgroundColor(item.isVisited ? Constants.COLORS.SUCCESS : Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.LARGE)
    .shadow({
      radius: Constants.SHADOW.MEDIUM.radius,
      color: Constants.SHADOW.MEDIUM.color,
      offsetX: 0,
      offsetY: 4
    })
    .opacity(item.isVisited ? 0.8 : 1)
  }
  
  @Builder
  AddEditDialog() {
    Column() {
      // 标题
      Text(this.editingItem ? '编辑景点' : '添加景点')
        .fontSize(Constants.FONT_SIZE.XL)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.LG })
      
      // 表单
      Column() {
        // 名称
        Column() {
          Text('景点名称')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formName,
            placeholder: '例如：清水寺',
            emoji: '🏛️'
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 位置
        Column() {
          Text('位置')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteLocationPicker({
            selectedLocation: $formLocation
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 描述
        Column() {
          Text('描述')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formDescription,
            placeholder: '简单描述一下这个景点~',
            emoji: '📝'
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 评分
        Column() {
          Text('评分')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.SM })
          
          Row() {
            ForEach([1, 2, 3, 4, 5], (star: number) => {
              Text(star <= this.formRating ? '⭐' : '☆')
                .fontSize(32)
                .onClick(() => {
                  this.formRating = star
                })
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceEvenly)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 访问日期
        Column() {
          Text('计划访问日期')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteDatePicker({
            selectedDate: $formVisitDate
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 备注
        Column() {
          Text('备注')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formNote,
            placeholder: '添加备注信息~',
            emoji: '💭'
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
            this.saveAttraction()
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
          Text(Constants.EMOJI.ATTRACTION)
            .fontSize(this.isCompactMode ? 24 : 32)
          
          Text('景点收藏')
            .fontSize(this.isCompactMode ? Constants.FONT_SIZE.LG : Constants.FONT_SIZE.XXL)
            .fontColor(Constants.COLORS.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
            .margin({ left: Constants.SPACING.SM })
          
          Blank()
          
          if (!this.isCompactMode) {
            Text('🌸')
              .fontSize(20)
              .opacity(0.6)
          }
          
          CuteButton({
            text: this.isCompactMode ? '+' : '添加',
            emoji: Constants.EMOJI.ADD,
            type: 'primary',
            btnSize: 'small',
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
        if (this.attractions.length === 0) {
          Column() {
            Blank()
            EmptyState({
              emoji: '🗺️',
              title: '还没有收藏景点',
              message: '添加你想去的景点吧~',
              actionText: '添加景点',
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
            ForEach(this.attractions, (item: Attraction) => {
              ListItem() {
                this.AttractionCard(item)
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
