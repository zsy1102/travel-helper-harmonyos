//////////////////////////////////////////////////////////////////////
/**
 * 行李清单页面 - 完整CRUD功能 + 分类筛选
 */
import { Constants } from '../common/index'
import { LuggageItem } from '../models/index'
import { DataStorage, DateUtil, ThemeType } from '../utils/index'
import { Card, CuteButton, CuteInput, EmptyState, ConfirmDialog } from './index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

interface LuggageCategoryItem {
  value: string
  emoji: string
  label: string
}

@Component
export struct LuggagePage {
  @Prop isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @State luggageItems: LuggageItem[] = []
  @State isEditing: boolean = false
  @State editingItem: LuggageItem | null = null
  @State showAddDialog: boolean = false
  @State selectedCategory: string = 'other'

  // ===== 分类筛选相关状态 =====
  @State showFilterBar: boolean = false  // 筛选栏是否展开
  @State filterCategory: string = 'all'  // 当前筛选的分类，all表示全部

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

  /**
   * ⚠️ 修复：aboutToAppear 绝对不能用 async + await loadData() 阻塞
   * —— 否则会导致：组件创建后 1-2 秒才 first render（因为 aboutToAppear 执行完才会 build），切换卡顿
   * 正确方式：同步方法立刻返回，异步加载 loadData()，第一帧先显示已有 luggageItems（或空数组），数据回来后 setState 刷新
   */
  aboutToAppear(): void {
    // 立刻返回，不阻塞 first render
    this._loadDataNonBlocking(false)
  }

  aboutToReappear(): void {
    // 同样非阻塞
    this._loadDataNonBlocking(true)
  }

  private sp(v: number): number { return v }

  /** 非阻塞异步加载：调用后立刻 return，由内部 Promise 链在数据就绪后刷新 @State */
  private _loadDataNonBlocking(fromReappear: boolean): void {
    // 用 setTimeout(0) 把加载逻辑推到下一个事件循环：让当前 build 先跑
    setTimeout(() => {
      try {
        // 直接调 loadData 的 async Promise 链，不 await
        this.loadData().then(() => {
          // 加载完成后什么都不用做：loadData 内部已经修改了 this.luggageItems（@State 会自动刷新）
        }).catch((_e: Object) => {
          // ignore
        })
      } catch (_e2) {
        // ignore
      }
    }, 0)
  }

  async loadData() {
    const data = await this.dataStorage.getLuggageItems()
    if (data.length === 0) {
      // 首次使用时添加默认行李物品
      const initialized = await DataStorage.getPreference('luggage_defaults_initialized')
      if (!initialized) {
        const defaults: LuggageItem[] = [
          // 证件文件
          new LuggageItem('', '', '护照', 'documents', false, 1, '出国必备，检查有效期'),
          new LuggageItem('', '', '身份证', 'documents', false, 1, ''),
          new LuggageItem('', '', '机票/车票', 'documents', false, 1, '建议提前打印或存手机'),
          new LuggageItem('', '', '酒店预订确认单', 'documents', false, 1, ''),
          // 衣物
          new LuggageItem('', '', 'T恤', 'clothing', false, 3, '根据天数准备'),
          new LuggageItem('', '', '长裤/短裤', 'clothing', false, 2, ''),
          new LuggageItem('', '', '内衣裤', 'clothing', false, 5, ''),
          new LuggageItem('', '', '袜子', 'clothing', false, 5, ''),
          new LuggageItem('', '', '外套', 'clothing', false, 1, '应对降温/空调'),
          new LuggageItem('', '', '睡衣', 'clothing', false, 1, ''),
          // 洗漱用品
          new LuggageItem('', '', '牙刷牙膏', 'toiletries', false, 1, ''),
          new LuggageItem('', '', '洗面奶', 'toiletries', false, 1, ''),
          new LuggageItem('', '', '防晒霜', 'toiletries', false, 1, 'SPF50+必备'),
          new LuggageItem('', '', '毛巾', 'toiletries', false, 2, ''),
          new LuggageItem('', '', '洗发水沐浴露', 'toiletries', false, 1, '旅行装更方便'),
          // 电子产品
          new LuggageItem('', '', '手机', 'electronics', false, 1, ''),
          new LuggageItem('', '', '充电器', 'electronics', false, 1, ''),
          new LuggageItem('', '', '充电宝', 'electronics', false, 1, '≤20000mAh可带上飞机'),
          new LuggageItem('', '', '耳机', 'electronics', false, 1, ''),
          new LuggageItem('', '', '转换插头', 'electronics', false, 1, '出国必备'),
          // 其他
          new LuggageItem('', '', '雨伞', 'other', false, 1, '晴雨两用'),
          new LuggageItem('', '', '墨镜', 'other', false, 1, ''),
          new LuggageItem('', '', '水杯', 'other', false, 1, '环保又省钱'),
          new LuggageItem('', '', '常用药品', 'other', false, 1, '感冒药/肠胃药/创可贴')
        ]
        this.luggageItems = defaults
        await this.dataStorage.saveLuggageItems(this.luggageItems)
        await DataStorage.setPreference('luggage_defaults_initialized', 'true')
        return
      }
    }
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

  // ===== 筛选相关方法 =====

  // 获取筛选后的物品列表
  getFilteredItems(): LuggageItem[] {
    if (this.filterCategory === 'all') {
      return this.luggageItems
    }
    return this.luggageItems.filter(item => item.category === this.filterCategory)
  }

  // 获取当前筛选分类的打包数量
  getFilteredPackedCount(): number {
    return this.getFilteredItems().filter(item => item.isPacked).length
  }

  // 获取当前筛选分类的总数量
  getFilteredTotalCount(): number {
    return this.getFilteredItems().length
  }

  // 获取某个分类的物品数量（用于筛选栏显示）
  getCategoryCount(categoryValue: string): number {
    if (categoryValue === 'all') {
      return this.luggageItems.length
    }
    return this.luggageItems.filter(item => item.category === categoryValue).length
  }

  // 切换筛选栏展开/收起
  toggleFilterBar() {
    this.showFilterBar = !this.showFilterBar
  }

  // 获取当前筛选的分类信息（用于UI显示）
  getCurrentFilterCategory(): LuggageCategoryItem | null {
    if (this.filterCategory === 'all') {
      return null
    }
    return this.categories.find(c => c.value === this.filterCategory) || null
  }

  // 根据分类获取物品列表（用于Stack叠加渲染）
  getItemsByCategory(category: string): LuggageItem[] {
    if (category === 'all') {
      return this.luggageItems
    }
    return this.luggageItems.filter(item => item.category === category)
  }

  // 获取所有筛选分类的key（包括all）
  getAllCategoryKeys(): string[] {
    const keys: string[] = ['all']
    this.categories.forEach(cat => keys.push(cat.value))
    return keys
  }

  getPackedCount(): number {
    return this.luggageItems.filter(item => item.isPacked).length
  }

  getTotalCount(): number {
    return this.luggageItems.length
  }

  @Builder
  LuggageCard(item: LuggageItem) {
    Swiper() {
      // ========== 第 1 页：卡片内容（默认显示，卡片）==========
      Row() {
        Column() {
          Text(item.isPacked ? '✅' : '⭕')
            .fontSize(this.isSeniorMode ? 28 : 22)
        }
        .width(this.isSeniorMode ? 48 : 44)
        .height(this.isSeniorMode ? 48 : 44)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.togglePacked(item.id)
        })

        Text(item.getCategoryEmoji())
          .fontSize(this.isSeniorMode ? 32 : 28)
          .margin({ right: this.isSeniorMode ? 14 : 10 })

        Column() {
          // 标题：物品名
          Text(item.name)
            .fontSize(this.isSeniorMode ? 21 : 17)
            .fontColor(item.isPacked ? this.currentColors.TEXT_SECONDARY : this.currentColors.TEXT_PRIMARY)
            .fontWeight(FontWeight.Medium)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .decoration({ type: item.isPacked ? TextDecorationType.LineThrough : TextDecorationType.None })

          // 分类 + 数量（同一行，但间距放松）
          Row() {
            Text(item.getCategoryName())
              .fontSize(this.isSeniorMode ? 16 : 13)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)

            if (item.quantity > 1) {
              Text(` × ${item.quantity}`)
                .fontSize(this.isSeniorMode ? 16 : 13)
                .fontColor(this.currentColors.PRIMARY)
                .fontWeight(FontWeight.Medium)
                .margin({ left: 8 })
            }
          }
          .width('100%')
          .margin({ top: this.isSeniorMode ? 8 : 5 })

          // 备注（独立行）
          if (item.note) {
            Text(`备注：${item.note}`)
              .fontSize(this.isSeniorMode ? 15 : 12)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
              .margin({ top: this.isSeniorMode ? 6 : 4 })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
      .padding(this.isSeniorMode ? 16 : 9)
      .backgroundColor(item.isPacked ? this.currentColors.SUCCESS : this.currentColors.CARD_BG)
      .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
      .opacity(item.isPacked ? 0.7 : 1)
      .onClick(() => {
        this.showEditDialog(item)
      })

      // ========== 第 2 页：左滑后出现 → 删除操作区 ==========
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
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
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
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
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
  }

  // ===== 分类筛选栏 Builder =====
  @Builder
  CategoryFilterBar() {
    Column() {
      // 筛选栏标题行（点击可展开/收起）
      Row() {
        Text('🔍')
          .fontSize(this.isSeniorMode ? 22 : 20)

        Text('分类筛选')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .margin({ left: Constants.SPACING.XS })

        // 显示当前选中的分类
        if (this.getCurrentFilterCategory()) {
          Text(`· ${this.getCurrentFilterCategory()!.emoji} ${this.getCurrentFilterCategory()!.label}`)
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
            .fontColor(this.currentColors.PRIMARY)
            .fontWeight(FontWeight.Medium)
            .margin({ left: Constants.SPACING.SM })
        }

        Blank()

        Text(this.showFilterBar ? '收起 ▲' : '展开 ▼')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
          .fontColor(this.currentColors.TEXT_SECONDARY)
      }
      .width('100%')
      .padding({
        left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
        right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
        top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
        bottom: this.showFilterBar ? Constants.SPACING.XS : (this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM)
      })
      .onClick(() => {
        this.toggleFilterBar()
      })

      // 展开时显示分类选项
      if (this.showFilterBar) {
        Scroll() {
          Row() {
            // "全部"选项
            Column() {
              Text('📋')
                .fontSize(this.isSeniorMode ? 24 : 22)
              Text('全部')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
                .fontColor(this.filterCategory === 'all' ? this.currentColors.TEXT_LIGHT : this.currentColors.TEXT_SECONDARY)
                .margin({ top: 4 })
                .maxLines(1)
              Text(`${this.getCategoryCount('all')}`)
                .fontSize(this.isSeniorMode ? 11 : 10)
                .fontColor(this.filterCategory === 'all' ? this.currentColors.TEXT_LIGHT : this.currentColors.TEXT_SECONDARY)
                .opacity(this.filterCategory === 'all' ? 1 : 0.6)
                .margin({ top: 2 })
            }
            .width(this.isSeniorMode ? 65 : 56)
            .height(this.isSeniorMode ? 75 : 66)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .backgroundColor(this.filterCategory === 'all' ? this.currentColors.SECONDARY : this.currentColors.BACKGROUND)
            .borderRadius(this.currentRadius.MEDIUM)
            .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            .onClick(() => {
              this.filterCategory = 'all'
            })

            // 各分类选项
            ForEach(this.categories, (cat: LuggageCategoryItem) => {
              Column() {
                Text(cat.emoji)
                  .fontSize(this.isSeniorMode ? 24 : 22)
                Text(cat.label)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
                  .fontColor(this.filterCategory === cat.value ? this.currentColors.TEXT_LIGHT : this.currentColors.TEXT_SECONDARY)
                  .margin({ top: 4 })
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(`${this.getCategoryCount(cat.value)}`)
                  .fontSize(this.isSeniorMode ? 11 : 10)
                  .fontColor(this.filterCategory === cat.value ? this.currentColors.TEXT_LIGHT : this.currentColors.TEXT_SECONDARY)
                  .opacity(this.filterCategory === cat.value ? 1 : 0.6)
                  .margin({ top: 2 })
              }
              .width(this.isSeniorMode ? 65 : 56)
              .height(this.isSeniorMode ? 75 : 66)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .backgroundColor(this.filterCategory === cat.value ? this.currentColors.SECONDARY : this.currentColors.BACKGROUND)
              .borderRadius(this.currentRadius.MEDIUM)
              .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
              .onClick(() => {
                this.filterCategory = cat.value
              })
            })
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .padding({
          left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
          right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
          bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
        })
      }
    }
    .width('100%')
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.isSeniorMode ? this.currentRadius.MEDIUM : this.currentRadius.LARGE)
    .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : 8 })
  }

  @Builder
  AddEditDialog() {
    Column() {
      Text(this.editingItem ? '编辑物品' : '添加物品')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.LG })

      Scroll() {
        Column() {
          Column() {
            Text('物品名称')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })

            CuteInput({
              value: $formName,
              placeholder: '例如：护照',
              emoji: '📦',
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })

          Column() {
            Text('数量')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })

            CuteInput({
              value: $formQuantity,
              placeholder: '1',
              emoji: '🔢',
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
              ForEach(this.categories, (cat: LuggageCategoryItem) => {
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
                .backgroundColor(this.selectedCategory === cat.value ? this.currentColors.SECONDARY : this.currentColors.BACKGROUND)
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
            this.saveItem()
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
        // ===== 固定的顶部表头 =====
        Column() {
          Row() {
            Text(Constants.EMOJI.LUGGAGE)
              .fontSize(this.isSeniorMode ? 36 : 32)

            Text('行李清单')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Bold)
              .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })

            Blank()

            if (!this.isSeniorMode) {
              Text('👜')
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
              text: '添加物品',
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

        // ===== 可滑动的内容区域 =====
        Scroll() {
          Column() {
            // 分类筛选栏
            if (this.luggageItems.length > 0) {
              this.CategoryFilterBar()
            }

            // 打包进度条
            Column() {
              Row() {
                Text('🧳')
                  .fontSize(this.isSeniorMode ? 24 : 24)
                Text(this.filterCategory === 'all' ? '打包进度' : '当前分类进度')
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .margin({ left: Constants.SPACING.SM })

                Blank()

                Text(`${this.getFilteredPackedCount()}/${this.getFilteredTotalCount()}`)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
                  .fontColor(this.currentColors.SECONDARY)
                  .fontWeight(FontWeight.Bold)
              }
              .width('100%')

              Row() {
                Row()
                  .width(this.getFilteredTotalCount() > 0 ? `${(this.getFilteredPackedCount() / this.getFilteredTotalCount()) * 100}%` : '0%')
                  .height('100%')
                  .backgroundColor(this.currentColors.SECONDARY)
                  .borderRadius(this.currentRadius.SMALL)
              }
              .width('100%')
              .height(this.isSeniorMode ? 12 : 8)
              .backgroundColor(this.currentColors.BACKGROUND)
              .borderRadius(this.currentRadius.SMALL)
              .margin({ top: Constants.SPACING.XS })
            }
            .width('100%')
            .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : 10)
            .backgroundColor(this.currentColors.INFO)
            .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.LARGE)
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : 8 })

            // Stack叠加所有分类的列表，通过opacity切换，布局完全稳定
            Stack({ alignContent: Alignment.Top }) {
              ForEach(this.getAllCategoryKeys(), (catKey: string) => {
                Column() {
                  if (this.getItemsByCategory(catKey).length === 0) {
                    // 空状态
                    EmptyState({
                      emoji: catKey === 'all' ? '🧳' : '🔍',
                      title: catKey === 'all' ? '清单是空的' : '该分类暂无物品',
                      message: catKey === 'all' ? '开始准备你的行李吧~' : '换个分类看看吧',
                      actionText: catKey === 'all' ? '添加物品' : '查看全部',
                      isSeniorMode: this.isSeniorMode,
                      onAction: () => {
                        if (catKey === 'all') {
                          this.showAddDialog = true
                        } else {
                          this.filterCategory = 'all'
                        }
                      }
                    })
                      .margin({ top: this.isSeniorMode ? 80 : 60 })
                  } else {
                    // 物品列表
                    Column() {
                      ForEach(this.getItemsByCategory(catKey), (item: LuggageItem) => {
                        Column() {
                          this.LuggageCard(item)
                        }
                        .width('100%')
                        .margin({
                          left: this.isSeniorMode ? 0 : 10,
                          right: this.isSeniorMode ? 0 : 10,
                          bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : 4
                        })
                      })
                    }
                    .width('100%')
                  }
                }
                .width('100%')
                .opacity(this.filterCategory === catKey ? 1 : 0)
                .enabled(this.filterCategory === catKey)
              }, (catKey: string) => catKey)
            }
            .width('100%')
          }
          .width('100%')
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .width('100%')
        .layoutWeight(1)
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
