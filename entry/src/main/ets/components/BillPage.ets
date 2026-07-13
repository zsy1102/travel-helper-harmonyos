/**
 * 账单管理页面 - 完整CRUD功能
 */
import { Constants } from '../common/index'
import { Bill } from '../models/index'
import { DataStorage, DateUtil, ThemeType } from '../utils/index'
import { Card, CuteButton, CuteInput, CuteDatePicker, EmptyState, ConfirmDialog } from './index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

interface CategoryItem {
  value: string
  emoji: string
  label: string
}

@Component
export struct BillPage {
  @Prop isSeniorMode: boolean = false
  @Prop @Watch('onThemeChange') currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @State private themeRefreshKey: number = 0
  @State bills: Bill[] = []
  @State isEditing: boolean = false
  @State editingItem: Bill | null = null
  @State showAddDialog: boolean = false
  @State selectedCategory: string = 'other'
  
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
    const data = await this.dataStorage.getBills()
    this.bills = [...data]
    
    // 从存储读取已选择的ID，过滤掉已不存在的账单ID
    const savedSelectedIdsJson = await DataStorage.getPreference('bill_selected_ids')
    if (savedSelectedIdsJson) {
      try {
        const savedIds: string[] = JSON.parse(savedSelectedIdsJson)
        const billIds = this.bills.map(item => item.id)
        this.selectedIds = savedIds.filter(id => billIds.includes(id))
      } catch (e) {
        this.selectedIds = this.bills.map(item => item.id)
      }
    } else {
      this.selectedIds = this.bills.map(item => item.id)
    }
  }
  
  async saveSelectedIds(): Promise<void> {
    try {
      await DataStorage.setPreference('bill_selected_ids', JSON.stringify(this.selectedIds))
    } catch (e) {
      console.error('保存勾选状态失败', e)
    }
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
      // 新增账单默认勾选
      this.selectedIds.push(newItem.id)
      this.selectedIds = [...this.selectedIds]
    }
    
    this.bills = [...this.bills]
    await this.dataStorage.saveBills(this.bills)
    await this.saveSelectedIds()
    this.resetForm()
  }
  
  confirmDelete(id: string) {
    this.deleteItemId = id
    this.dialogController.open()
  }
  
  async deleteBill() {
    this.bills = this.bills.filter(item => item.id !== this.deleteItemId)
    // 从已选列表中移除被删除的账单ID
    const index = this.selectedIds.indexOf(this.deleteItemId)
    if (index !== -1) {
      this.selectedIds.splice(index, 1)
      this.selectedIds = [...this.selectedIds]
    }
    await this.dataStorage.saveBills(this.bills)
    await this.saveSelectedIds()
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
    this.saveSelectedIds()
  }
  
  selectAll() {
    this.selectedIds = this.bills.map(item => item.id)
    this.saveSelectedIds()
  }
  
  deselectAll() {
    this.selectedIds = []
    this.saveSelectedIds()
  }
  
  isAllSelected(): boolean {
    return this.bills.length > 0 && this.selectedIds.length === this.bills.length
  }
  
  private sp(v: number): number { return v }

  @Builder
  BillCard(item: Bill) {
    Swiper() {
      // ========== 第 1 页：卡片内容（默认显示）==========
      Row() {
        Column() {
          if (this.selectedIds.includes(item.id)) {
            Text('✅')
              .fontSize(this.isSeniorMode ? 26 : 22)
          } else {
            Text('⬜')
              .fontSize(this.isSeniorMode ? 26 : 22)
          }
        }
        .width(this.isSeniorMode ? 42 : 36)
        .height(this.isSeniorMode ? 42 : 36)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .margin({ right: this.isSeniorMode ? 8 : Constants.SPACING.SM })
        .onClick(() => {
          this.toggleSelect(item.id)
        })
        
        Text(item.getCategoryEmoji())
          .fontSize(this.isSeniorMode ? 36 : 32)
          .margin({ right: this.isSeniorMode ? 12 : Constants.SPACING.MD })
        
        Column() {
          Text(item.title)
            .fontSize(this.isSeniorMode ? 18 : Constants.FONT_SIZE.MD)
            .fontColor(this.currentColors.TEXT_PRIMARY)
            .fontWeight(FontWeight.Medium)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          
          if (this.isSeniorMode) {
            // 老年模式：分类+日期并排一行，更小字号+紧凑间距，避免省略号
            Row() {
              Text(item.getCategoryName())
                .fontSize(13)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .maxLines(1)
                .layoutWeight(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              
              Text(item.date)
                .fontSize(13)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .margin({ left: 4 })
            }
            .width('100%')
            .margin({ top: 3 })
          } else {
            Column() {
              Text(item.getCategoryName())
                .fontSize(Constants.FONT_SIZE.SM)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .width('100%')
                .maxLines(1)
              
              Text(item.date)
                .fontSize(Constants.FONT_SIZE.SM)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .width('100%')
                .maxLines(1)
                .margin({ top: Constants.SPACING.XS })
            }
            .width('100%')
            .margin({ top: Constants.SPACING.XS })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ right: this.isSeniorMode ? 6 : 0 })
        
        // 右侧：只显示金额（编辑/删除按钮移到 Swiper 第 2 页，左滑露出）
        Text(`¥${item.amount.toFixed(2)}`)
          .fontSize(this.isSeniorMode ? 19 : Constants.FONT_SIZE.LG)
          .fontColor(this.currentColors.ERROR)
          .fontWeight(FontWeight.Bold)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .height('100%')
      .padding(this.isSeniorMode ? 14 : Constants.SPACING.MD)
      .backgroundColor(this.selectedIds.includes(item.id) ? this.currentColors.PRIMARY_LIGHT : this.currentColors.CARD_BG)
      .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.LARGE)
      .onClick(() => {
        if (this.isSeniorMode) {
          if (this.editingItem?.id === item.id) {
            this.resetForm()
          } else {
            this.showEditDialog(item)
          }
        }
      })

      // ========== 第 2 页：左滑后出现 → 编辑 + 删除操作区（完全对齐行李清单样式）==========
      Row() {
        Blank()

        // 编辑按钮（蜡笔小新=主题色，HelloKitty=原二级色）
        Column() {
          Text(Constants.EMOJI.EDIT)
            .fontSize(this.sp(20))
          Text('编辑')
            .fontSize(12)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Medium)
            .margin({ top: 2 })
        }
        .width(80)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(this.currentTheme === 'shinchan' ? this.currentColors.PRIMARY : this.currentColors.SECONDARY)
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.LARGE)
        .onClick(() => {
          this.showEditDialog(item)
        })

        // 删除按钮（统一灰色）
        Column() {
          Text(Constants.EMOJI.DELETE)
            .fontSize(this.sp(22))
          Text('删除')
            .fontSize(12)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Medium)
            .margin({ top: 2 })
        }
        .width(88)
        .height('100%')
        .margin({ left: 8 })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#BDBDBD')
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.LARGE)
        .onClick(() => {
          this.confirmDelete(item.id)
        })
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height(this.isSeniorMode ? 128 : 92)
    .index(0)
    .loop(false)
    .vertical(false)
    .itemSpace(0)
    .displayMode(SwiperDisplayMode.AutoLinear)
    .curve(Curve.EaseOut)
    .duration(220)
    .indicator(false)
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
      Text(this.editingItem ? '编辑账单' : '添加账单')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.LG })
      
      Scroll() {
        Column() {
          Column() {
            Text('账单标题')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formTitle,
              placeholder: '例如：午餐',
              emoji: '📝',
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('金额')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formAmount,
              placeholder: '0.00',
              emoji: '💰',
              type: InputType.Number,
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('分类')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.categories, (cat: CategoryItem) => {
                Column() {
                  Text(cat.emoji)
                    .fontSize(this.isSeniorMode ? 26 : 24)
                  Text(cat.label)
                    .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
                    .fontColor(this.selectedCategory === cat.value ? this.currentColors.TEXT_LIGHT : this.currentColors.TEXT_SECONDARY)
                    .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width(this.isSeniorMode ? 70 : 60)
                .height(this.isSeniorMode ? 80 : 70)
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)
                .backgroundColor(this.selectedCategory === cat.value ? this.currentColors.PRIMARY : this.currentColors.BACKGROUND)
                .borderRadius(this.currentRadius.MEDIUM)
                .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM, bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                .onClick(() => {
                  this.selectedCategory = cat.value
                })
              })
            }
            .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('日期')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteDatePicker({
              selectedDate: $formDate,
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('备注')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formNote,
              placeholder: '添加备注信息~',
              emoji: '💭',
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
            this.saveBill()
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
            Text(Constants.EMOJI.BILL)
              .fontSize(this.isSeniorMode ? 36 : 32)
            
            Text('旅行账单')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Bold)
              .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            
            Blank()
            
            if (!this.isSeniorMode) {
              Text('💰')
                .fontSize(20)
                .opacity(0.6)
              
              CuteButton({
                text: '添加',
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
              text: '添加账单',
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
        
        if (this.bills.length > 0) {
          Row() {
              Column() {
                Row() {
                  Text('💰')
                    .fontSize(this.isSeniorMode ? 24 : 24)
                  Text('总支出')
                    .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                    .fontColor(this.currentColors.TEXT_SECONDARY)
                    .margin({ left: Constants.SPACING.SM })
                }
                
                Text(`¥${this.getTotalAmount().toFixed(2)}`)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.XXL)
                  .fontColor(this.currentColors.ERROR)
                  .fontWeight(FontWeight.Bold)
                  .margin({ top: Constants.SPACING.XS })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              
              Column() {
                Text(`已选 ${this.selectedIds.length}/${this.bills.length} 项`)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                
                Text(this.isAllSelected() ? '取消全选' : '全选')
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.PRIMARY)
                  .margin({ top: Constants.SPACING.XS })
                  .onClick(() => {
                    this.isAllSelected() ? this.deselectAll() : this.selectAll()
                  })
              }
              .alignItems(HorizontalAlign.End)
            }
            .width('100%')
          .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD)
          .backgroundColor(this.currentColors.WARNING)
          .borderRadius(this.currentRadius.LARGE)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
        }
        
        if (this.bills.length === 0) {
          Column() {
            Blank()
            EmptyState({
              emoji: '💰',
              title: '还没有记账哦',
              message: '记录你的旅行花费吧~',
              actionText: '添加账单',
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
            ForEach(this.bills, (item: Bill) => {
              ListItem() {
                this.BillCard(item)
              }
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.SM })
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
      .id(this.themeRefreshKey.toString())
      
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