/**
 * 「我的」页面：整合登录退出、我的日记、我的相册、我的足迹、景点收藏
 * 底部导航共 6 个 Tab，第 6 个（index=5）是本页
 */
import { Constants } from '../common/index'
import { DataStorage, ThemeType, AuthClient, AuthUser, LoginResult, LogoutResult, AppState, AVATAR_POOL } from '../utils/index'
import { ThemeManager, ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'
import { CuteButton, ConfirmDialog, MoodDiaryPage, AlbumPage, FootprintPage } from './index'
import { AttractionPage } from './AttractionPage'
import { Photo, MoodDiary, Attraction, FootprintCity } from '../models/index'
import prompt from '@ohos.promptAction'

// 我的页面入口大卡片
interface MyEntryCard {
  key: string
  emoji: string
  title: string
  subtitle: string
  accent: string // 十六进制颜色
  unit: string // 数量单位，如"篇"
  countKey: 'diary' | 'album' | 'footprint' | 'attraction'
}

// 内嵌子页类型：主视图 / 日记 / 相册 / 足迹
type MySubView = 'main' | 'diary' | 'album' | 'footprint' | 'attraction'

// 子页加载状态显式接口（替代 Record<string, boolean> 字面量）
interface MySubLoadedFlags {
  diary: boolean
  album: boolean
  footprint: boolean
  attraction: boolean
}

// 各栏目数量统计
interface EntryCounts {
  diary: number
  album: number
  footprint: number
  attraction: number
}

/**
 * 🔐 真实登录对话框：账号 + 密码（走 HTTP 真实校验）
 * 演示账号：admin / 123456 ；其他任意账号只要密码>=6位也能登录（开放体验）
 * —— 全部状态通过 @Link/@Prop 由父组件管理，避免实例方法调用导致的闪退
 */
@CustomDialog
export struct LoginDialog {
  @Prop title: string = '登录 / 加入旅行'
  @Prop cancelText: string = '取消'
  @Prop confirmText: string = '登录'
  // ⚠️ @CustomDialog 强制要求字段类型必须是 CustomDialogController（不能 | null）
  // 这里给一个默认 builder=this 的占位符：外部 open() 时框架会替换绑定引用，不会产生双绑定
  controller: CustomDialogController = new CustomDialogController({ builder: this })
  // 由父组件通过 @Link 传入，写回父组件
  @Link inputUser: string
  @Link inputPwd: string
  @Link submitting: boolean
  @Link showPwd: boolean
  // ⚠️ ArkTS V1 不允许 @Prop 修饰 Function 类型变量，所以这里作为普通初始化属性
  // 父组件在 builder 初始化器中直接传闭包即可生效
  onConfirm: (username: string, password: string, doneCtrl: CustomDialogController) => void =
    (_u: string, _p: string, _c: CustomDialogController) => {}
  // ⚠️ @CustomDialog 是全局浮层，不在组件树内，@Consume 会找不到 @Provide 导致闪退
  // 所以这里必须用 @Prop，由父组件显式传入 ColorConfig
  @Prop currentColors: ColorConfig

  build() {
    Column() {
      Text('🔐 登录旅行小本本')
        .fontSize(this.fontSize('LG'))
        .fontWeight(FontWeight.Bold)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .margin({ top: Constants.SPACING.LG, bottom: Constants.SPACING.SM })

      Text('真实 HTTP 校验 · 7 天自动登录')
        .fontSize(this.fontSize('SM'))
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .margin({ bottom: Constants.SPACING.MD })

      // 账号
      Column() {
        Text('账号')
          .fontSize(this.fontSize('SM'))
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .width('100%')
          .margin({ bottom: 6 })
        TextInput({ placeholder: '请输入账号（如 admin）', text: this.inputUser })
          .width('100%')
          .height(46)
          .fontSize(this.fontSize('MD'))
          .backgroundColor(this.currentColors.BG)
          .borderRadius(Constants.RADIUS.MEDIUM)
          .padding({ left: 14, right: 14 })
          .enabled(!this.submitting)
          .onChange((val: string) => {
            this.inputUser = val.length > 20 ? val.substring(0, 20) : val
          })
          .maxLength(20)
      }
      .width('100%')
      .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG })
      .margin({ bottom: Constants.SPACING.MD })

      // 密码
      Column() {
        Text('密码')
          .fontSize(this.fontSize('SM'))
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .width('100%')
          .margin({ bottom: 6 })
        Row() {
          TextInput({ placeholder: '请输入密码（至少 6 位）', text: this.inputPwd })
            .type(this.showPwd ? InputType.Normal : InputType.Password)
            .layoutWeight(1)
            .height(46)
            .fontSize(this.fontSize('MD'))
            .backgroundColor(this.currentColors.BG)
            .borderRadius(Constants.RADIUS.MEDIUM)
            .padding({ left: 14, right: 14 })
            .enabled(!this.submitting)
            .onChange((val: string) => {
              this.inputPwd = val.length > 32 ? val.substring(0, 32) : val
            })
            .maxLength(32)

          Text(this.showPwd ? '🙈' : '👁️')
            .fontSize(this.sp(20))
            .padding({ left: 10, right: 10 })
            .onClick(() => {
              this.showPwd = !this.showPwd
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG })
      .margin({ bottom: Constants.SPACING.MD })

      // 演示账号提示（点击写入父组件的 @Link 变量）
      Row() {
        Text('💡 演示：')
          .fontSize(this.fontSize('XS'))
          .fontColor(this.currentColors.TEXT_SECONDARY)
        Text('admin')
          .fontSize(this.fontSize('XS'))
          .fontColor(this.currentColors.PRIMARY)
          .fontWeight(FontWeight.Medium)
          .padding({ left: 6, right: 8, top: 2, bottom: 2 })
          .backgroundColor(this.currentColors.BG)
          .borderRadius(6)
          .onClick(() => { this.inputUser = 'admin' })
        Text(' / 123456')
          .fontSize(this.fontSize('XS'))
          .fontColor(this.currentColors.PRIMARY)
          .padding({ left: 6, right: 8, top: 2, bottom: 2 })
          .backgroundColor(this.currentColors.BG)
          .borderRadius(6)
          .onClick(() => { this.inputPwd = '123456' })
      }
      .width('100%')
      .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG })
      .margin({ bottom: Constants.SPACING.LG })

      // 按钮
      Row() {
        Button(this.cancelText)
          .layoutWeight(1)
          .height(44)
          .backgroundColor(this.currentColors.BG)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .borderRadius(Constants.RADIUS.MEDIUM)
          .enabled(!this.submitting)
          .onClick(() => {
            try { this.controller.close() } catch (_e) {}
          })

        Blank().width(Constants.SPACING.MD)

        Button(this.submitting ? '登录中…' : this.confirmText)
          .layoutWeight(1)
          .height(44)
          .backgroundColor(this.currentColors.PRIMARY_LIGHT)
          .fontColor(this.currentColors.TEXT_LIGHT)
          .fontWeight(FontWeight.Medium)
          .borderRadius(Constants.RADIUS.MEDIUM)
          .enabled(!this.submitting)
          .onClick(() => {
            const u: string = (this.inputUser || '').trim()
            const p: string = (this.inputPwd || '').trim()
            if (u.length === 0) {
              try { prompt.showToast({ message: '请输入账号', duration: 1200 }) } catch (_e) {}
              return
            }
            if (p.length < 6) {
              try { prompt.showToast({ message: '密码至少 6 位', duration: 1200 }) } catch (_e) {}
              return
            }
            this.submitting = true
            // 把 controller 传给父组件：父组件登录成功后可直接 .close()
            this.onConfirm(u, p, this.controller)
            // 兜底：9s 后强制恢复按钮可用（防止网络 hang 住）
            setTimeout(() => { this.submitting = false }, 9000)
          })
      }
      .width('100%')
      .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG, bottom: Constants.SPACING.LG })
    }
    .width('88%')
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(Constants.RADIUS.XLARGE)
  }

  private fontSize(key: string): number {
    const f = Constants.FONT_SIZE
    if (key === 'XS') return f.XS
    if (key === 'SM') return f.SM
    if (key === 'MD') return f.MD
    if (key === 'LG') return f.LG
    if (key === 'XL') return f.XL
    if (key === 'XXL') return f.XXL
    if (key === 'XXXL') return f.XXXL
    return 14
  }
  private sp(v: number): number { return v }
}

@Component
export struct MyPage {
  @Prop isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'

  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @Consume('loginUser') loginUser: AuthUser | null

  private dataStorage = DataStorage.getInstance()
  private authClient: AuthClient = AuthClient.getInstance()
  private appState: AppState = AppState.getInstance()

  // ====== 登录对话框表单状态（@Link 源）======
  @State loginUserInput: string = ''
  @State loginPwdInput: string = ''
  @State loginSubmitting: boolean = false
  @State loginShowPwd: boolean = false

  @State private myView: MySubView = 'main'
  @State private subLoaded: MySubLoadedFlags = {
    diary: false,
    album: false,
    footprint: false,
    attraction: false
  }
  @State private transitionOpacity: number = 1
  @State private logoutConfirmOpen: boolean = false

  // ====== 头像选择弹窗 ======
  @State private avatarPickerOpen: boolean = false
  @State private guestAvatar: string = '' // 游客模式下自定义头像持久化

  // ====== 各栏目数据量统计（显示在卡片右侧，填补空白）======
  @State private counts: EntryCounts = { diary: 0, album: 0, footprint: 0, attraction: 0 }

  // 退出登录二次确认 controller
  private logoutCtrl: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '退出登录吗？',
      message: '退出后本地日记和相册不会丢，只是昵称会清空，下次需重新登录。',
      emoji: '😢',
      confirmText: '退出',
      cancelText: '再想想',
      onConfirm: () => {
        this._doLogout()
      }
    }),
    alignment: DialogAlignment.Center,
    customStyle: true
  })

  // ⚠️ 登录对话框 controller：必须在【字段初始化器】里创建，@Link 绑定（$xxx）只能在此阶段传入
  // —— ArkTS 严格禁止在普通方法（aboutToAppear 等）里用 this.$xxx 传 @Link，会运行时闪退！
  // currentColors 用 ThemeManager 单例直接取（完全不访问 this.currentColors），避免 used before init
  private loginCtrl: CustomDialogController = new CustomDialogController({
    builder: LoginDialog({
      inputUser: $loginUserInput,
      inputPwd: $loginPwdInput,
      submitting: $loginSubmitting,
      showPwd: $loginShowPwd,
      currentColors: ThemeManager.getInstance().colors,
      onConfirm: (u: string, p: string, ctrl: CustomDialogController): void => {
        this._doLogin(u, p, ctrl)
      }
    }),
    alignment: DialogAlignment.Center,
    customStyle: true,
    autoCancel: false
  })

  aboutToAppear(): void {
    // 进入页面时重置登录表单（防止上次打开残留）
    this._resetLoginForm()
    // 非阻塞：加载各栏目数量、游客自定义头像
    setTimeout(() => {
      this._loadCountsAndGuestAvatar()
    }, 0)
  }

  aboutToReappear(): void {
    setTimeout(() => {
      this._loadCountsAndGuestAvatar()
    }, 0)
  }

  /** 加载各栏目数量统计、游客自定义头像（非阻塞） */
  private async _loadCountsAndGuestAvatar(): Promise<void> {
    try {
      const ds: DataStorage = this.dataStorage
      const diaries: MoodDiary[] = await ds.getDiaries()
      const photos: Photo[] = await ds.getPhotos()
      const attractions: Attraction[] = await ds.getAttractions()
      let footprintCount: number = 0
      try {
        const raw: string = await DataStorage.getPreference('footprint_cities')
        if (raw && raw.length > 2) {
          const arr: Record<string, Object>[] = JSON.parse(raw) as Record<string, Object>[]
          footprintCount = arr.length
        }
      } catch (_f) { footprintCount = 0 }
      this.counts = {
        diary: diaries.length,
        album: photos.length,
        footprint: footprintCount,
        attraction: attractions.length
      }
      // 游客自定义头像
      const ga: string = await DataStorage.getPreference('guest_avatar_emoji')
      if (ga && ga.length > 0) {
        this.guestAvatar = ga
      }
    } catch (_e) {
      // ignore
    }
  }

  private _resetLoginForm(): void {
    this.loginUserInput = ''
    this.loginPwdInput = ''
    this.loginShowPwd = false
    this.loginSubmitting = false
  }

  private _openLoginDialog(): void {
    // 每次打开都先重置，避免显示上次残留内容
    this._resetLoginForm()
    try {
      this.loginCtrl.open()
    } catch (err) {
      // 兜底：打开失败不闪退，显示友好提示
      try {
        const msg: string = err instanceof Error ? (err.message || '打开失败') : '请稍后重试'
        prompt.showToast({ message: '登录框打开失败：' + msg, duration: 2000 })
      } catch (_e2) {
        // ignore
      }
    }
  }

  build() {
    Stack() {
      Column() {
        if (this.myView === 'main') {
          // ========== 我的主页 ==========
          Scroll() {
            Column() {
              this._HeaderCard()
              this._EntryCardsGrid()
              this._FooterHint()
            }
            .width('100%')
            .padding({ bottom: 40 })
          }
          .width('100%')
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .opacity(this.transitionOpacity)
          .animation({ duration: 180, curve: Curve.EaseOut })
        } else {
          // ========== 内嵌子页：日记 / 相册 / 足迹 ==========
          Column() {
            // 子页顶部导航：带返回箭头
            this._SubHeader()

            // 子页内容，占满剩余高度（Visibility 常驻不销毁，切换流畅）
            Stack({ alignContent: Alignment.Center }) {
              Column() {
                MoodDiaryPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
              }
              .width('100%').height('100%')
              .visibility(this.myView === 'diary' ? Visibility.Visible
                : (this.subLoaded.diary ? Visibility.Hidden : Visibility.None))

              Column() {
                AlbumPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
              }
              .width('100%').height('100%')
              .visibility(this.myView === 'album' ? Visibility.Visible
                : (this.subLoaded.album ? Visibility.Hidden : Visibility.None))

              Column() {
                FootprintPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
              }
              .width('100%').height('100%')
              .visibility(this.myView === 'footprint' ? Visibility.Visible
                : (this.subLoaded.footprint ? Visibility.Hidden : Visibility.None))

              Column() {
                AttractionPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
              }
              .width('100%').height('100%')
              .visibility(this.myView === 'attraction' ? Visibility.Visible
                : (this.subLoaded.attraction ? Visibility.Hidden : Visibility.None))
            }
            .width('100%')
            .layoutWeight(1)
          }
          .width('100%')
          .height('100%')
          .opacity(this.transitionOpacity)
          .animation({ duration: 180, curve: Curve.EaseOut })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.currentColors.BG)

      // ========== 头像选择弹层 ==========
      if (this.avatarPickerOpen) {
        this._AvatarPickerSheet()
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 头像选择底部弹层 */
  @Builder
  _AvatarPickerSheet() {
    Column() {
      Blank()
      // 遮罩 + 内容
      Column() {
        // 标题行
        Row() {
          Text('选择头像')
            .fontSize(this.fs('LG'))
            .fontWeight(FontWeight.Bold)
            .fontColor(this.currentColors.TEXT_PRIMARY)
          Blank()
          Text('✕')
            .fontSize(this.sp(20))
            .fontColor(this.currentColors.TEXT_SECONDARY)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .onClick(() => { this.avatarPickerOpen = false })
        }
        .width('100%')
        .margin({ bottom: Constants.SPACING.MD })

        // 头像网格
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(AVATAR_POOL, (emoji: string) => {
            Column() {
              Text(emoji)
                .fontSize(this.isSeniorMode ? this.sp(34) : this.sp(28))
            }
            .width(this.isSeniorMode ? 64 : 54)
            .height(this.isSeniorMode ? 64 : 54)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .borderRadius(999)
            .backgroundColor(this._avatar() === emoji ? this.currentColors.PRIMARY_LIGHT + '66' : this.currentColors.BG)
            .border({
              width: this._avatar() === emoji ? 2 : 1,
              color: this._avatar() === emoji ? this.currentColors.PRIMARY_LIGHT : this.currentColors.TEXT_SECONDARY + '33'
            })
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            .onClick(() => {
              this._onAvatarPicked(emoji)
            })
          }, (emoji: string) => emoji)
        }
        .width('100%')

        // 关闭按钮
        Row() {
          Text('取消')
            .fontSize(this.fs('MD'))
            .fontColor(this.currentColors.TEXT_SECONDARY)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: Constants.SPACING.MD, bottom: Constants.SPACING.MD })
            .backgroundColor(this.currentColors.BG)
            .borderRadius(this.currentRadius.MEDIUM)
            .onClick(() => { this.avatarPickerOpen = false })
        }
        .width('100%')
        .margin({ top: Constants.SPACING.MD })
      }
      .width('100%')
      .padding(Constants.SPACING.LG)
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius({
        topLeft: this.currentRadius.XLARGE,
        topRight: this.currentRadius.XLARGE
      })
      .shadow({
        radius: this.currentShadow.LARGE.radius,
        color: this.currentShadow.LARGE.color,
        offsetX: 0,
        offsetY: -4
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0,0,0,0.45)')
    .onClick(() => {
      this.avatarPickerOpen = false
    })
  }

  // ========== 顶部：头像 + 昵称 + 登录/退出 ==========
  @Builder
  _HeaderCard() {
    Column() {
      Row() {
        // 头像圆圈（点击可换头像）
        Stack({ alignContent: Alignment.BottomEnd }) {
          Column() {
            Text(this._avatar())
              .fontSize(this.isSeniorMode ? this.sp(52) : this.sp(40))
              .maxLines(1)
          }
          .width(this.isSeniorMode ? 96 : 72)
          .height(this.isSeniorMode ? 96 : 72)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .borderRadius(999)
          .backgroundColor(this.currentColors.CARD_BG)
          .border({ width: 3, color: this.currentColors.PRIMARY_LIGHT })
          .clip(true)

          // 相机小标：提示可点击换头像
          Column() {
            Text('📷')
              .fontSize(this.isSeniorMode ? this.sp(16) : this.sp(12))
          }
          .width(this.isSeniorMode ? 30 : 22)
          .height(this.isSeniorMode ? 30 : 22)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .borderRadius(999)
          .backgroundColor(this.currentColors.PRIMARY_LIGHT)
          .border({ width: 2, color: '#FFFFFF' })
          .margin({ right: -2, bottom: -2 })
        }
        .onClick(() => {
          this._openAvatarPicker()
        })

        Column() {
          Text(this._displayName())
            .fontSize(this.fs('LG'))
            .fontWeight(FontWeight.Bold)
            .fontColor(this.currentColors.TEXT_PRIMARY)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          // 游客 / 已登录副标题区分
          if (this.loginUser !== null) {
            // 显示登录时间 + 剩余有效天数
            Text(this._loginSubtitle(this.loginUser))
              .fontSize(this.fs('SM'))
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .margin({ top: 4 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            // 账号标签
            Text('账号：' + (this.loginUser as AuthUser).username)
              .fontSize(this.fs('XS'))
              .fontColor(this.currentColors.PRIMARY)
              .margin({ top: 2 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          } else if (this.appState.isGuestBrowsing) {
            Text('👤 游客模式 · 点击左侧「登录」可保存你的数据哦')
              .fontSize(this.fs('SM'))
              .fontColor('#FF9F43')
              .margin({ top: 4 })
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          } else {
            Text('登录后可以拥有专属昵称和 Token 哦～')
              .fontSize(this.fs('SM'))
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .margin({ top: 4 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: Constants.SPACING.MD })

        if (this.loginUser === null) {
          CuteButton({
            text: this.appState.isGuestBrowsing ? '去登录' : '登录',
            emoji: '🔑',
            type: 'primary',
            btnSize: this.isSeniorMode ? 'medium' : 'small',
            isSeniorMode: this.isSeniorMode,
            onBtnClick: () => {
              this._openLoginDialog()
            }
          })
        } else {
          CuteButton({
            text: '退出',
            emoji: '🚪',
            type: 'outline',
            btnSize: this.isSeniorMode ? 'medium' : 'small',
            isSeniorMode: this.isSeniorMode,
            onBtnClick: () => {
              this.logoutCtrl.open()
            }
          })
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
    .margin({
      top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
      left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
      right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
    })
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.LARGE)
    .shadow({
      radius: this.currentShadow.MEDIUM.radius,
      color: this.currentShadow.MEDIUM.color,
      offsetX: 0,
      offsetY: 2
    })
  }

  // ========== 入口卡片（日记 / 相册 / 足迹）==========
  @Builder
  _EntryCardsGrid() {
    Column() {
      ForEach(this._entryCards(), (card: MyEntryCard) => {
        Row() {
          // ========== 左侧：大图标 + 标题/说明 ==========
          Column() {
            Text(card.emoji)
              .fontSize(this.sp(36))
              .margin({ bottom: 6 })
            Text(card.title)
              .fontSize(this.fs('MD'))
              .fontWeight(FontWeight.Bold)
              .fontColor(this.currentColors.TEXT_PRIMARY)
            Text(card.subtitle)
              .fontSize(this.fs('SM'))
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .margin({ top: 4 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          // ========== 右侧：数量 + 进入 合并为一个胶囊（单块彩色，精致统一）==========
          Column() {
            // 上：数量 + 单位（白字大号，强调）
            Row() {
              Text(String(this._getCountByKey(card.countKey)))
                .fontSize(this.isSeniorMode ? this.sp(28) : this.sp(24))
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
                .maxLines(1)
              Text(card.unit)
                .fontSize(this.isSeniorMode ? this.fs('XS') : this.fs('XS'))
                .fontColor(Color.White)
                .opacity(0.85)
                .margin({ left: 2, bottom: -2 })
                .maxLines(1)
            }

            // 细分隔线（白透明，不引入新颜色）
            Row()
              .width(this.isSeniorMode ? 52 : 42)
              .height(1)
              .backgroundColor(Color.White)
              .opacity(0.3)
              .margin({ top: 6, bottom: 6 })

            // 下：进入 ›（白底半透明小药丸，不新增颜色）
            Row() {
              Text('进入')
                .fontSize(this.isSeniorMode ? this.fs('XS') : this.fs('XS'))
                .fontColor(Color.White)
                .fontWeight(FontWeight.Medium)
                .maxLines(1)
              Text('›')
                .fontSize(this.sp(15))
                .fontColor(Color.White)
                .margin({ left: 2 })
            }
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .backgroundColor('#33FFFFFF')
            .borderRadius(999)
          }
          .width(this.isSeniorMode ? 108 : 92)
          .height(this.isSeniorMode ? 100 : 84)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor(card.accent)
          .borderRadius(this.currentRadius.XLARGE)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
        .backgroundColor(this.currentColors.CARD_BG)
        .borderRadius(this.currentRadius.LARGE)
        .shadow({
          radius: this.currentShadow.SMALL.radius,
          color: this.currentShadow.SMALL.color,
          offsetX: 0,
          offsetY: 2
        })
        .onClick(() => {
          this._onEntryTap(card.key)
        })
      }, (card: MyEntryCard) => card.key)
    }
    .width('100%')
    .margin({
      top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
      left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
      right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
    })
  }

  // ========== 底部小提示 ==========
  @Builder
  _FooterHint() {
    Text('💡 小提示：点击底部「AI」Tab 随时聊天；「景点收藏」可生成 AI 攻略')
      .fontSize(this.fs('SM'))
      .fontColor(this.currentColors.TEXT_SECONDARY)
      .textAlign(TextAlign.Center)
      .width('100%')
      .padding({ left: 20, right: 20, top: 16, bottom: 16 })
      .margin({
        top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
        left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
        right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
      })
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius(this.currentRadius.LARGE)
  }

  // ========== 子页顶部返回栏 ==========
  @Builder
  _SubHeader() {
    Row() {
      Row() {
        Text('‹')
          .fontSize(this.sp(26))
          .fontColor(this.currentColors.TEXT_PRIMARY)
          .fontWeight(FontWeight.Bold)
        Text('返回我的')
          .fontSize(this.fs('MD'))
          .fontColor(this.currentColors.TEXT_PRIMARY)
          .margin({ left: 4 })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .padding({ left: 8, right: 12, top: 6, bottom: 6 })
      .onClick(() => {
        this.myView = 'main'
      })

      Blank()

      Text(this._subViewTitle())
        .fontSize(this.fs('MD'))
        .fontWeight(FontWeight.Bold)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({
      left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
      right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
      top: 10,
      bottom: 10
    })
    .backgroundColor(this.currentColors.CARD_BG)
    .shadow({
      radius: this.currentShadow.SMALL.radius,
      color: this.currentShadow.SMALL.color,
      offsetX: 0,
      offsetY: 2
    })
  }

  // ==================================================
  // 数据与行为方法
  // ==================================================

  private _entryCards(): MyEntryCard[] {
    const cards: MyEntryCard[] = [
      { key: 'diary', emoji: '📝', title: '我的日记', subtitle: '心情日历 + 文字记录每一天', accent: '#FF9FB3', unit: '篇', countKey: 'diary' },
      { key: 'album', emoji: '📸', title: '我的相册', subtitle: '旅行中的每个精彩瞬间', accent: '#9FC8FF', unit: '张', countKey: 'album' },
      { key: 'footprint', emoji: '🗺️', title: '我的足迹', subtitle: '看看自己去过哪些城市', accent: '#B5A6F2', unit: '座', countKey: 'footprint' },
      { key: 'attraction', emoji: '🏞️', title: '景点收藏', subtitle: '收藏景点 + AI 生成攻略', accent: '#FFB366', unit: '个', countKey: 'attraction' }
    ]
    return cards
  }

  private _subViewTitle(): string {
    if (this.myView === 'diary') return '📝 我的日记'
    if (this.myView === 'album') return '📸 我的相册'
    if (this.myView === 'footprint') return '🗺️ 我的足迹'
    if (this.myView === 'attraction') return '🏞️ 景点收藏'
    return '我的'
  }

  private _onEntryTap(key: string): void {
    // 先淡入淡出动画，再切换
    this.transitionOpacity = 0.6
    setTimeout(() => {
      // 标记子页已加载（之后就常驻不销毁），用显式接口，避免Record字面量
      const loaded: MySubLoadedFlags = {
        diary: this.subLoaded.diary,
        album: this.subLoaded.album,
        footprint: this.subLoaded.footprint,
        attraction: this.subLoaded.attraction
      }
      if (key === 'diary') loaded.diary = true
      else if (key === 'album') loaded.album = true
      else if (key === 'footprint') loaded.footprint = true
      else if (key === 'attraction') loaded.attraction = true
      this.subLoaded = loaded
      if (key === 'diary') this.myView = 'diary'
      else if (key === 'album') this.myView = 'album'
      else if (key === 'footprint') this.myView = 'footprint'
      else if (key === 'attraction') this.myView = 'attraction'
      setTimeout(() => { this.transitionOpacity = 1 }, 20)
    }, 100)
  }

  // 根据 countKey 获取对应的计数值（ArkTS 不支持索引访问字段）
  private _getCountByKey(key: 'diary' | 'album' | 'footprint' | 'attraction'): number {
    if (key === 'diary') {
      return this.counts.diary
    } else if (key === 'album') {
      return this.counts.album
    } else if (key === 'footprint') {
      return this.counts.footprint
    } else {
      return this.counts.attraction
    }
  }

  private _avatar(): string {
    if (this.loginUser !== null) return this.loginUser.avatar
    if (this.guestAvatar && this.guestAvatar.length > 0) return this.guestAvatar
    if (this.appState.isGuestBrowsing) return '👀'
    return '🙂'
  }

  /** 打开头像选择弹窗 */
  private _openAvatarPicker(): void {
    this.avatarPickerOpen = true
  }

  /** 用户选了一个新头像：登录用户写回持久化；游客存 preference */
  private async _onAvatarPicked(emoji: string): Promise<void> {
    this.avatarPickerOpen = false
    if (!emoji || emoji.length === 0) return
    try {
      if (this.loginUser !== null) {
        const updated: AuthUser | null = await this.authClient.updateAvatar(this.loginUser, emoji)
        if (updated !== null) {
          this.loginUser = updated
        }
      } else {
        // 游客模式
        this.guestAvatar = emoji
        await DataStorage.setPreference('guest_avatar_emoji', emoji)
      }
      try { prompt.showToast({ message: '头像已更换 🎉', duration: 1200 }) } catch (_t) {}
    } catch (_e) {
      try { prompt.showToast({ message: '更换失败，请重试', duration: 1200 }) } catch (_t) {}
    }
  }

  /** struct 级辅助方法：@Builder 内不能写 const，把字符串拼接放外面 */
  private _loginSubtitle(user: AuthUser): string {
    const remain: number = this.authClient.remainingDays(user)
    return '登录于 ' + this._fullDate(user.loginAt) +
      ' · Token 剩余 ' + String(remain) + ' 天'
  }

  private _displayName(): string {
    if (this.loginUser !== null) {
      const nick: string = this.loginUser.nickname && this.loginUser.nickname.length > 0
        ? this.loginUser.nickname : this.loginUser.username
      return nick
    }
    if (this.appState.isGuestBrowsing) return '游客·先逛逛'
    return '游客·旅行中'
  }

  private _shortDate(s: string): string {
    // s: YYYY-MM-DD HH:mm → 取 MM-DD
    if (s.length >= 10) return s.substring(5, 10)
    return s || '刚刚'
  }

  private _fullDate(s: string): string {
    // s: YYYY-MM-DD HH:mm → 取 YYYY-MM-DD HH:mm（最多前 16 位）
    if (s.length === 0) return '刚刚'
    if (s.length <= 16) return s
    return s.substring(0, 16)
  }

  // ========== 真实登录：调用 AuthClient 发 HTTP 请求 ==========
  // —— 所有状态写回父组件 @State 变量 + 通过传入的 controller.close() 关闭（ArkTS 标准模式，避免闪退）
  private async _doLogin(username: string, password: string, ctrl: CustomDialogController): Promise<void> {
    try {
      const result: LoginResult = await this.authClient.login(username, password)
      if (result.ok && result.user !== null) {
        this.loginUser = result.user
        // 先写回父组件表单状态（submitting 通过 @Link 自动同步给 dialog）
        this.loginSubmitting = false
        // 关闭对话框（用声明式传进来的 controller，不访问 dialog 实例）
        try { ctrl.close() } catch (_e) {}
        this.authClient.toast('🎉 登录成功！欢迎 ' + result.user.nickname)
      } else {
        // 登录失败：恢复 submitting，@Link 会自动同步，对话框保持打开
        this.loginSubmitting = false
        const errMsg: string = result.error && result.error.length > 0 ? result.error : '登录失败，请重试'
        this.authClient.toast('❌ ' + errMsg)
      }
    } catch (_err) {
      this.loginSubmitting = false
      this.authClient.toast('❌ 登录异常')
    }
  }

  // ========== 真实退出：调用 AuthClient 清 Token + 清游客模式 → 回到全屏登录页 ==========
  private async _doLogout(): Promise<void> {
    const userCopy: AuthUser | null = this.loginUser
    this.loginUser = null
    // 关闭游客浏览模式 → Index 的 showLogin 会变 true → 自动回到全屏 LoginPage
    this.appState.leaveGuestMode()
    try {
      const result: LogoutResult = await this.authClient.logout(userCopy)
      if (result.ok) {
        this.authClient.toast('已退出登录，下次再见👋')
      } else {
        try { prompt.showToast({ message: '已退出', duration: 1200 }) } catch (_e) {}
      }
    } catch (_e) {
      try { prompt.showToast({ message: '已退出登录', duration: 1200 }) } catch (_e2) {}
    }
  }

  // ---------- 尺寸工具：普通/老年模式自动放大 ----------
  private fs(key: string): number {
    if (this.isSeniorMode) {
      const s = Constants.SENIOR_FONT_SIZE
      if (key === 'XS') return s.XS
      if (key === 'SM') return s.SM
      if (key === 'MD') return s.MD
      if (key === 'LG') return s.LG
      if (key === 'XL') return s.XL
      if (key === 'XXL') return s.XXL
      if (key === 'XXXL') return s.XXXL
      return 18
    }
    const f = Constants.FONT_SIZE
    if (key === 'XS') return f.XS
    if (key === 'SM') return f.SM
    if (key === 'MD') return f.MD
    if (key === 'LG') return f.LG
    if (key === 'XL') return f.XL
    if (key === 'XXL') return f.XXL
    if (key === 'XXXL') return f.XXXL
    return 14
  }
  private sp(v: number): number {
    return this.isSeniorMode ? Math.round(v * 1.25) : v
  }
}
