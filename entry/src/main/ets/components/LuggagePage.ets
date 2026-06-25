/**
 * 行李清单页面 - 完整CRUD功能
 */
import { Constants } from '../common/index'
import { LuggageItem } from '../models/index'
import { DataStorage, DateUtil } from '../utils/index'
import { Card, CuteButton, CuteInput, EmptyState, ConfirmDialog } from './index'

// 分类项接口
interface LuggageCategoryItem {
  value: string
  emoji: string
  label: string
}

@Component
export struct LuggagePage {
  @Prop isCompactMode: boolean = false
  @State luggageItems: LuggageItem[] = []
  @State isEditing: boolean = false
  @State editingItem: LuggageItem | null = null
  @State showAddDialog: boolean = false
  @State selectedCategory: string = 'other'
  
  // 表单数据
  @State formName: string = ''
  @State formQuantity: string = '1'
  @State formNote: string = ''
  
  private dataStorage = DataStorage.getInstance()
  
  dialogController: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '删除物品',
      message: '确定要删除这个物品吗？',
      emoji: '🧳',
      confirmText: '删除',
      cancelText: '取消',
      onConfirm: () => {
        this.deleteItem()
      }
    }),
    autoCancel: true
  })
  
  @State deleteItemId: string = ''
  
  private categories: LuggageCategoryItem[] = [
    { value: 'clothing', emoji: '👕', label: '衣物' },
    { value: 'electronics', emoji: '📱', label: '电子产品' },
    { value: 'toiletries', emoji: '🧴', label: '洗漱用品' },
    { value: 'documents', emoji: '📄', label: '证件文件' },
    { value: 'other', emoji: '📦', label: '其他' }
  ]
  
  async aboutToAppear() {
    await this.loadData()
  }
  
  async aboutToReappear() {
    await this.loadData()
  }
  
  async loadData() {
    const data = await this.dataStorage.getLuggageItems()
    this.luggageItems = [...data]
  }
  
  showEditDialog(item: LuggageItem) {
    this.editingItem = item
    this.formName = item.name
    this.formQuantity = item.quantity.toString()
    this.formNote = item.note
    this.selectedCategory = item.category
    this.isEditing = true
  }
  
  resetForm() {
    this.formName = ''
    this.formQuantity = '1'
    this.formNote = ''
    this.selectedCategory = 'other'
    this.editingItem = null
    this.isEditing = false
    this.showAddDialog = false
  }
  
  async saveItem() {
    if (!this.formName) {
      return
    }
    
    const quantity = parseInt(this.formQuantity)
    if (isNaN(quantity) || quantity <= 0) {
      return
    }
    
    if (this.editingItem) {
      const index = this.luggageItems.findIndex(item => item.id === this.editingItem!.id)
      if (index !== -1) {
        this.luggageItems[index].name = this.formName
        this.luggageItems[index].quantity = quantity
        this.luggageItems[index].category = this.selectedCategory
        this.luggageItems[index].note = this.formNote
      }
    } else {
      const newItem = new LuggageItem(
        '',
        '',
        this.formName,
        this.selectedCategory,
        false,
        quantity,
        this.formNote
      )
      this.luggageItems.push(newItem)
    }
    
    this.luggageItems = [...this.luggageItems]
    await this.dataStorage.saveLuggageItems(this.luggageItems)
    this.resetForm()
  }
  
  confirmDelete(id: string) {
    this.deleteItemId = id
    this.dialogController.open()
  }
  
  async deleteItem() {
    this.luggageItems = this.luggageItems.filter(item => item.id !== this.deleteItemId)
    await this.dataStorage.saveLuggageItems(this.luggageItems)
    this.deleteItemId = ''
  }
  
  async togglePacked(id: string) {
    const index = this.luggageItems.findIndex(item => item.id === id)
    if (index !== -1) {
      this.luggageItems[index].isPacked = !this.luggageItems[index].isPacked
      this.luggageItems = [...this.luggageItems]
      await this.dataStorage.saveLuggageItems(this.luggageItems)
    }
  }
  
  getPackedCount(): number {
    return this.luggageItems.filter(item => item.isPacked).length
  }
  
  getTotalCount(): number {
    return this.luggageItems.length
  }
  
  @Builder
  LuggageCard(item: LuggageItem) {
    Row() {
      // 打包状态复选框
      Column() {
        Text(item.isPacked ? '✅' : '⭕')
          .fontSize(28)
          .onClick(() => {
            this.togglePacked(item.id)
          })
      }
      .width(50)
      .justifyContent(FlexAlign.Center)
      
      // 分类图标
      Text(item.getCategoryEmoji())
        .fontSize(32)
        .margin({ right: Constants.SPACING.MD })
      
      // 内容
      Column() {
        Text(item.name)
          .fontSize(Constants.FONT_SIZE.MD)
          .fontColor(item.isPacked ? Constants.COLORS.TEXT_SECONDARY : Constants.COLORS.TEXT_PRIMARY)
          .fontWeight(FontWeight.Medium)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .decoration({ type: item.isPacked ? TextDecorationType.LineThrough : TextDecorationType.None })
        
        Row() {
          Text(item.getCategoryName())
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
          
          if (item.quantity > 1) {
            Text(` × ${item.quantity}`)
              .fontSize(Constants.FONT_SIZE.SM)
              .fontColor(Constants.COLORS.PRIMARY)
              .fontWeight(FontWeight.Medium)
          }
          
          if (item.note) {
            Text(` | ${item.note}`)
              .fontSize(Constants.FONT_SIZE.SM)
              .fontColor(Constants.COLORS.TEXT_SECONDARY)
          }
        }
        .width('100%')
        .margin({ top: Constants.SPACING.XS })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      
      // 操作按钮
      Row() {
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
    }
    .width('100%')
    .padding(Constants.SPACING.SM)
    .backgroundColor(item.isPacked ? Constants.COLORS.SUCCESS : Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.MEDIUM)
    .opacity(item.isPacked ? 0.7 : 1)
  }
  
  @Builder
  AddEditDialog() {
    Column() {
      // 标题
      Text(this.editingItem ? '编辑物品' : '添加物品')
        .fontSize(Constants.FONT_SIZE.XL)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.LG })
      
      // 表单
      Column() {
        // 名称
        Column() {
          Text('物品名称')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formName,
            placeholder: '例如：护照',
            emoji: '📦'
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 数量
        Column() {
          Text('数量')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formQuantity,
            placeholder: '1',
            emoji: '🔢',
            type: InputType.Number
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 分类
        Column() {
          Text('分类')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.SM })
          
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.categories, (cat: LuggageCategoryItem) => {
              Column() {
                Text(cat.emoji)
                  .fontSize(24)
                Text(cat.label)
                  .fontSize(Constants.FONT_SIZE.XS)
                  .fontColor(this.selectedCategory === cat.value ? Constants.COLORS.TEXT_LIGHT : Constants.COLORS.TEXT_SECONDARY)
                  .margin({ top: 4 })
              }
              .width(60)
              .height(70)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .backgroundColor(this.selectedCategory === cat.value ? Constants.COLORS.SECONDARY : Constants.COLORS.BACKGROUND)
              .borderRadius(Constants.RADIUS.MEDIUM)
              .margin({ right: Constants.SPACING.SM, bottom: Constants.SPACING.SM })
              .onClick(() => {
                this.selectedCategory = cat.value
              })
            })
          }
          .width('100%')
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
            this.saveItem()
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
          Text(Constants.EMOJI.LUGGAGE)
            .fontSize(this.isCompactMode ? 24 : 32)
          
          Text('行李清单')
            .fontSize(this.isCompactMode ? Constants.FONT_SIZE.LG : Constants.FONT_SIZE.XXL)
            .fontColor(Constants.COLORS.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
            .margin({ left: Constants.SPACING.SM })
          
          Blank()
          
          if (!this.isCompactMode) {
            Text('👜')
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
        
        // 进度卡片
        if (this.luggageItems.length > 0) {
          Column() {
            Row() {
              Text('🧳')
                .fontSize(this.isCompactMode ? 18 : 24)
              Text('打包进度')
                .fontSize(this.isCompactMode ? Constants.FONT_SIZE.SM : Constants.FONT_SIZE.MD)
                .fontColor(Constants.COLORS.TEXT_SECONDARY)
                .margin({ left: Constants.SPACING.SM })
              
              Blank()
              
              Text(`${this.getPackedCount()}/${this.getTotalCount()}`)
                .fontSize(this.isCompactMode ? Constants.FONT_SIZE.MD : Constants.FONT_SIZE.LG)
                .fontColor(Constants.COLORS.SECONDARY)
                .fontWeight(FontWeight.Bold)
            }
            .width('100%')
            
            // 进度条
            Row() {
              Row()
                .width(`${(this.getPackedCount() / this.getTotalCount()) * 100}%`)
                .height('100%')
                .backgroundColor(Constants.COLORS.SECONDARY)
                .borderRadius(Constants.RADIUS.SMALL)
            }
            .width('100%')
            .height(this.isCompactMode ? 6 : 8)
            .backgroundColor(Constants.COLORS.BACKGROUND)
            .borderRadius(Constants.RADIUS.SMALL)
            .margin({ top: Constants.SPACING.XS })
          }
          .width('100%')
          .padding(this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD)
          .backgroundColor(Constants.COLORS.INFO)
          .borderRadius(this.isCompactMode ? Constants.RADIUS.SMALL : Constants.RADIUS.LARGE)
          .margin({ bottom: this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD })
        }
        
        // 内容区域
        if (this.luggageItems.length === 0) {
          Column() {
            Blank()
            EmptyState({
              emoji: '🧳',
              title: '清单是空的',
              message: '开始准备你的行李吧~',
              actionText: '添加物品',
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
            ForEach(this.luggageItems, (item: LuggageItem) => {
              ListItem() {
                this.LuggageCard(item)
              }
              .margin({ bottom: this.isCompactMode ? Constants.SPACING.XS : Constants.SPACING.SM })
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
