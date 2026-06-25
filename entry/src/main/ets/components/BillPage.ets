/**
 * 账单管理页面 - 完整CRUD功能
 */
import { Constants } from '../common/index'
import { Bill } from '../models/index'
import { DataStorage, DateUtil } from '../utils/index'
import { Card, CuteButton, CuteInput, CuteDatePicker, EmptyState, ConfirmDialog } from './index'

// 分类项接口
interface CategoryItem {
  value: string
  emoji: string
  label: string
}

@Component
export struct BillPage {
  @Prop isCompactMode: boolean = false
  @State bills: Bill[] = []
  @State isEditing: boolean = false
  @State editingItem: Bill | null = null
  @State showAddDialog: boolean = false
  @State selectedCategory: string = 'other'
  
  // 表单数据
  @State formTitle: string = ''
  @State formAmount: string = ''
  @State formDate: string = DateUtil.getCurrentDate()
  @State formNote: string = ''
  
  private dataStorage = DataStorage.getInstance()
  
  dialogController: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '删除账单',
      message: '确定要删除这条账单记录吗？',
      emoji: '💸',
      confirmText: '删除',
      cancelText: '取消',
      onConfirm: () => {
        this.deleteBill()
      }
    }),
    autoCancel: true
  })
  
  @State deleteItemId: string = ''
  @State selectedIds: string[] = []
  
  private categories: CategoryItem[] = [
    { value: 'food', emoji: '🍜', label: '餐饮' },
    { value: 'transport', emoji: '🚗', label: '交通' },
    { value: 'accommodation', emoji: '🏨', label: '住宿' },
    { value: 'ticket', emoji: '🎫', label: '门票' },
    { value: 'shopping', emoji: '🛍️', label: '购物' },
    { value: 'other', emoji: '💰', label: '其他' }
  ]
  
  async aboutToAppear() {
    await this.loadData()
  }
  
  async aboutToReappear() {
    await this.loadData()
  }
  
  async loadData() {
    const data = await this.dataStorage.getBills()
    this.bills = [...data]
    this.selectedIds = this.bills.map(item => item.id)
  }
  
  showEditDialog(item: Bill) {
    this.editingItem = item
    this.formTitle = item.title
    this.formAmount = item.amount.toString()
    this.formDate = item.date
    this.formNote = item.note
    this.selectedCategory = item.category
    this.isEditing = true
  }
  
  resetForm() {
    this.formTitle = ''
    this.formAmount = ''
    this.formDate = DateUtil.getCurrentDate()
    this.formNote = ''
    this.selectedCategory = 'other'
    this.editingItem = null
    this.isEditing = false
    this.showAddDialog = false
  }
  
  async saveBill() {
    if (!this.formTitle || !this.formAmount) {
      return
    }
    
    const amount = parseFloat(this.formAmount)
    if (isNaN(amount) || amount <= 0) {
      return
    }
    
    if (this.editingItem) {
      const index = this.bills.findIndex(item => item.id === this.editingItem!.id)
      if (index !== -1) {
        this.bills[index].title = this.formTitle
        this.bills[index].amount = amount
        this.bills[index].category = this.selectedCategory
        this.bills[index].date = this.formDate
        this.bills[index].note = this.formNote
      }
    } else {
      const newItem = new Bill(
        '',
        '',
        this.formTitle,
        amount,
        this.selectedCategory,
        this.formDate,
        this.formNote
      )
      this.bills.push(newItem)
    }
    
    this.bills = [...this.bills]
    await this.dataStorage.saveBills(this.bills)
    this.resetForm()
  }
  
  confirmDelete(id: string) {
    this.deleteItemId = id
    this.dialogController.open()
  }
  
  async deleteBill() {
    this.bills = this.bills.filter(item => item.id !== this.deleteItemId)
    await this.dataStorage.saveBills(this.bills)
    this.deleteItemId = ''
  }
  
  getTotalAmount(): number {
    return this.bills
      .filter(item => this.selectedIds.includes(item.id))
      .reduce((sum, item) => sum + item.amount, 0)
  }
  
  toggleSelect(id: string) {
    const index = this.selectedIds.indexOf(id)
    if (index !== -1) {
      this.selectedIds.splice(index, 1)
    } else {
      this.selectedIds.push(id)
    }
    this.selectedIds = [...this.selectedIds]
  }
  
  selectAll() {
    this.selectedIds = this.bills.map(item => item.id)
  }
  
  deselectAll() {
    this.selectedIds = []
  }
  
  isAllSelected(): boolean {
    return this.bills.length > 0 && this.selectedIds.length === this.bills.length
  }
  
  getCategoryTotal(category: string): number {
    return this.bills
      .filter(item => item.category === category)
      .reduce((sum, item) => sum + item.amount, 0)
  }
  
  @Builder
  BillCard(item: Bill) {
    Row() {
      // 勾选框
      Column() {
        if (this.selectedIds.includes(item.id)) {
          Text('✅')
            .fontSize(22)
        } else {
          Text('⬜')
            .fontSize(22)
        }
      }
      .width(36)
      .height(36)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .margin({ right: Constants.SPACING.SM })
      .onClick(() => {
        this.toggleSelect(item.id)
      })
      
      // 分类图标
      Text(item.getCategoryEmoji())
        .fontSize(32)
        .margin({ right: Constants.SPACING.MD })
      
      // 内容
      Column() {
        Text(item.title)
          .fontSize(Constants.FONT_SIZE.MD)
          .fontColor(Constants.COLORS.TEXT_PRIMARY)
          .fontWeight(FontWeight.Medium)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        
        Row() {
          Text(item.getCategoryName())
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
          
          Text(' | ')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
          
          Text(item.date)
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
        }
        .width('100%')
        .margin({ top: Constants.SPACING.XS })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      
      // 金额
      Column() {
        Text(`¥${item.amount.toFixed(2)}`)
          .fontSize(Constants.FONT_SIZE.LG)
          .fontColor(Constants.COLORS.ERROR)
          .fontWeight(FontWeight.Bold)
        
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
        .margin({ top: Constants.SPACING.XS })
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding(Constants.SPACING.MD)
    .backgroundColor(this.selectedIds.includes(item.id) ? Constants.COLORS.PRIMARY_LIGHT : Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.LARGE)
    .shadow({
      radius: Constants.SHADOW.SMALL.radius,
      color: Constants.SHADOW.SMALL.color,
      offsetX: 0,
      offsetY: 2
    })
  }
  
  @Builder
  AddEditDialog() {
    Column() {
      // 标题
      Text(this.editingItem ? '编辑账单' : '添加账单')
        .fontSize(Constants.FONT_SIZE.XL)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.LG })
      
      // 表单
      Column() {
        // 标题
        Column() {
          Text('账单标题')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formTitle,
            placeholder: '例如：午餐',
            emoji: '📝'
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: Constants.SPACING.MD })
        
        // 金额
        Column() {
          Text('金额')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteInput({
            value: $formAmount,
            placeholder: '0.00',
            emoji: '💰',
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
            ForEach(this.categories, (cat: CategoryItem) => {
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
              .backgroundColor(this.selectedCategory === cat.value ? Constants.COLORS.PRIMARY : Constants.COLORS.BACKGROUND)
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
        
        // 日期
        Column() {
          Text('日期')
            .fontSize(Constants.FONT_SIZE.SM)
            .fontColor(Constants.COLORS.TEXT_SECONDARY)
            .width('100%')
            .margin({ bottom: Constants.SPACING.XS })
          
          CuteDatePicker({
            selectedDate: $formDate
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
            this.saveBill()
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
          Text(Constants.EMOJI.BILL)
            .fontSize(this.isCompactMode ? 24 : 32)
          
          Text('旅行账单')
            .fontSize(this.isCompactMode ? Constants.FONT_SIZE.LG : Constants.FONT_SIZE.XXL)
            .fontColor(Constants.COLORS.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
            .margin({ left: Constants.SPACING.SM })
          
          Blank()
          
          if (!this.isCompactMode) {
            Text('💰')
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
        
        // 总计卡片
        if (this.bills.length > 0) {
          Column() {
            Row() {
              Text('💰')
                .fontSize(this.isCompactMode ? 18 : 24)
              Text('总支出')
                .fontSize(this.isCompactMode ? Constants.FONT_SIZE.SM : Constants.FONT_SIZE.MD)
                .fontColor(Constants.COLORS.TEXT_SECONDARY)
                .margin({ left: Constants.SPACING.SM })
              
              Blank()
              
              Text(`¥${this.getTotalAmount().toFixed(2)}`)
                .fontSize(this.isCompactMode ? Constants.FONT_SIZE.LG : Constants.FONT_SIZE.XXL)
                .fontColor(Constants.COLORS.ERROR)
                .fontWeight(FontWeight.Bold)
            }
            .width('100%')
            
            Row() {
              Text(`已选 ${this.selectedIds.length}/${this.bills.length} 项`)
                .fontSize(Constants.FONT_SIZE.SM)
                .fontColor(Constants.COLORS.TEXT_SECONDARY)
              
              Blank()
              
              if (this.isAllSelected()) {
                Text('取消全选')
                  .fontSize(Constants.FONT_SIZE.SM)
                  .fontColor(Constants.COLORS.PRIMARY)
                  .onClick(() => {
                    this.deselectAll()
                  })
              } else {
                Text('全选')
                  .fontSize(Constants.FONT_SIZE.SM)
                  .fontColor(Constants.COLORS.PRIMARY)
                  .onClick(() => {
                    this.selectAll()
                  })
              }
            }
            .width('100%')
            .margin({ top: Constants.SPACING.XS })
          }
          .width('100%')
          .padding(this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD)
          .backgroundColor(Constants.COLORS.WARNING)
          .borderRadius(this.isCompactMode ? Constants.RADIUS.SMALL : Constants.RADIUS.LARGE)
          .margin({ bottom: this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD })
        }
        
        // 内容区域
        if (this.bills.length === 0) {
          Column() {
            Blank()
            EmptyState({
              emoji: '💰',
              title: '还没有记账哦',
              message: '记录你的旅行花费吧~',
              actionText: '添加账单',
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
            ForEach(this.bills, (item: Bill) => {
              ListItem() {
                this.BillCard(item)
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
