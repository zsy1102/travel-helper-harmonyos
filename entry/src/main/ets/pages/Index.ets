/**
 * 主页面 - TabBar容器（5 个 Tab：行程/账单/行李/AI助手/我的）
 * 新增：启动时未登录 → 全屏显示 LoginPage（登录/注册），已登录/游客模式 → 显示主Tab
 */
import { Constants } from '../common/index'
import { BottomNavigation, BillPage, LuggagePage, AttractionPage, CuteButton, MyPage, ChatbotPage, LoginPage } from '../components/index'
import { ItineraryPage } from '../components/ItineraryPage'
import { AppState, DataStorage, ThemeType, AuthClient, AuthUser } from '../utils/index'
import { ThemeManager, ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

/**
 * Tab 配置项 - 显式接口，避免 ArkTS 对象字面量类型报错
 */
interface TabPageConfig {
  key: string
}

@Entry
@Component
struct Index {
  @State currentIndex: number = 0
  @State private opacityValue: number = 1
  @State private slideOffsetX: number = 0
  @State isSeniorMode: boolean = false
  @State isReady: boolean = false
  @State currentTheme: ThemeType = 'hellokitty'
  @Provide('currentColors') currentColors: ColorConfig = ThemeManager.getInstance().colors
  @Provide('currentRadius') currentRadius: RadiusConfig = ThemeManager.getInstance().radius
  @Provide('currentShadow') currentShadow: ShadowConfig = ThemeManager.getInstance().shadow
  // 登录用户：null = 未登录，否则为已登录信息（统一使用 AuthUser）
  @Provide('loginUser') loginUser: AuthUser | null = null
  // 5 个底部Tab（行程/账单/行李/AI助手/我的）是否已加载过（首次 None→之后 Hidden 常驻）
  @State private pageLoaded: boolean[] = [true, false, false, false, false]
  // 触发 build 重建的计数器（AppState 属性不是 @State，需要 trigger 触发 UI 重建）
  @State private _authTick: number = 0

  private readonly tabPageConfigs: TabPageConfig[] = [
    { key: 'itinerary' } as TabPageConfig,
    { key: 'bill' } as TabPageConfig,
    { key: 'luggage' } as TabPageConfig,
    { key: 'chatbot' } as TabPageConfig,
    { key: 'my' } as TabPageConfig
  ]

  private appState = AppState.getInstance()
  private dataStorage = DataStorage.getInstance()
  private authClient: AuthClient = AuthClient.getInstance()

  @Builder
  TabPage(index: number) {
    if (index === 0) {
      ItineraryPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
    } else if (index === 1) {
      BillPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
    } else if (index === 2) {
      LuggagePage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
    } else if (index === 3) {
      ChatbotPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
    } else if (index === 4) {
      MyPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
    }
  }

  private _kickAuthView(): void {
    this._authTick = (this._authTick + 1) & 0xffff
  }

  private async _restoreLogin(): Promise<void> {
    // 兼容旧版本（travel_user 老格式）→ 读到后迁移成新 AuthUser 格式
    try {
      const oldSaved: string = await DataStorage.getPreference('travel_user')
      if (oldSaved.length > 0) {
        const parts: string[] = oldSaved.split('|||')
        if (parts.length >= 3) {
          // 迁移：生成一个永不过期（30天）的 AuthUser，避免老用户被登出
          const ts: number = Date.now()
          const auth: AuthUser = {
            username: parts[0],
            nickname: parts[0],
            avatar: parts[2] || '🙂',
            loginAt: parts[1] || (new Date(ts)).toLocaleString(),
            token: 'migrated_' + ts.toString(16),
            expireAt: ts + 30 * 24 * 60 * 60 * 1000
          }
          this.loginUser = auth
          // 清掉老 key，避免下次重复迁移
          try { await DataStorage.setPreference('travel_user', '') } catch (_e) {}
          return
        }
      }
    } catch (_e) {
      // ignore
    }
    // 新格式：AuthClient 恢复会话
    try {
      const restored: AuthUser | null = await this.authClient.restoreSession()
      if (restored !== null) {
        this.loginUser = restored
      }
    } catch (_e) {
      // ignore
    }
  }

  async aboutToAppear() {
    await this.dataStorage.init(getContext(this) as Context)

    const savedTheme = await this.dataStorage.getTheme() as ThemeType
    this.currentTheme = savedTheme
    this.appState.setTheme(savedTheme)
    this.updateThemeConfig()

    const savedSeniorMode = await this.dataStorage.getSeniorMode()
    this.isSeniorMode = savedSeniorMode
    this.appState.isSeniorMode = savedSeniorMode

    await this._restoreLogin()
    this.isReady = true
    this.appState.setTabChangeListener((index: number) => {
      this._switchTab(index)
    })
    // ========== 🔹 页面预热：首屏显示后延迟 250ms 把剩余 4 个 Tab 预创建为 Hidden 常驻 ==========
    setTimeout(() => {
      const preLoaded: boolean[] = this.pageLoaded.slice()
      if (preLoaded.length >= 5) {
        preLoaded[1] = true   // 💰 账单
        preLoaded[2] = true   // 🧳 行李
        preLoaded[3] = true   // 💬 AI 助手
        preLoaded[4] = true   // 👤 我的
        this.pageLoaded = preLoaded
      }
    }, 250)
  }

  private _switchTab(index: number): void {
    if (index < 0 || index > 4) return
    if (index === this.currentIndex) return
    // 标记该页已加载（之后就一直常驻不销毁）
    const newLoaded: boolean[] = this.pageLoaded.slice()
    newLoaded[index] = true
    this.pageLoaded = newLoaded
    // 左右滑动方向
    const direction: number = index > this.currentIndex ? 1 : -1
    this.slideOffsetX = direction * 40
    this.opacityValue = 0.7
    setTimeout(() => {
      this.currentIndex = index
      this.slideOffsetX = 0
      this.opacityValue = 1
    }, 50)
  }
  
  updateThemeConfig() {
    const themeManager = ThemeManager.getInstance()
    this.currentColors = themeManager.colors
    this.currentRadius = themeManager.radius
    this.currentShadow = themeManager.shadow
  }

  /** 登录/注册成功回调 */
  private _onAuthSuccess(user: AuthUser): void {
    this.loginUser = user
    this.appState.leaveGuestMode()
    this._kickAuthView()
  }

  /** 进入游客浏览模式（跳过登录） */
  private _onGuestEntry(): void {
    this.appState.enterGuestMode()
    this._kickAuthView()
  }

  /** 退出登录：从 MyPage 通过 AppState 触发 → 清 guestBrowsing → 自动回到 LoginPage */
  build() {
    // 显式读取 @State _authTick，让 ArkUI 把它加入依赖追踪
    // _kickAuthView() 递增后会强制重建当前组件（从而重新评估 isGuestBrowsing/loginUser）
    Column() {
      if (!this.isReady) {
        // 启动白屏占位
        Column() {
          Text('✈️').fontSize(64)
          Text('加载中…').fontSize(14).fontColor(this.currentColors.TEXT_SECONDARY).margin({ top: 8 })
        }
        .width('100%').height('100%').justifyContent(FlexAlign.Center)
        .backgroundColor(this.currentColors.BACKGROUND)
      } else if (this.loginUser === null && !this.appState.isGuestBrowsing) {
        // ========== 🔐 未登录 & 未选游客模式 → 全屏登录/注册页 ==========
        LoginPage({
          isSeniorMode: this.isSeniorMode,
          onAuthSuccess: (user: AuthUser) => { this._onAuthSuccess(user) },
          onGuestEntry: (): void => { this._onGuestEntry() }
        })
      } else {
        // ========== ✅ 已登录 或 游客模式 → 正常 Tab 主界面 ==========
        Column() {
          Row() {
            CuteButton({
              text: this.currentTheme === 'hellokitty' ? '🐱 HelloKitty' : '👦 蜡笔小新',
              emoji: '',
              type: 'outline',
              btnSize: 'small',
              isSeniorMode: this.isSeniorMode,
              onBtnClick: () => {
                this.currentTheme = this.currentTheme === 'hellokitty' ? 'shinchan' : 'hellokitty'
                this.appState.setTheme(this.currentTheme)
                this.updateThemeConfig()
                this.dataStorage.saveTheme(this.currentTheme)
              }
            })
            
            Blank()
            
            CuteButton({
              text: this.isSeniorMode ? '👴 老年模式' : '👱 普通模式',
              emoji: '',
              type: this.isSeniorMode ? 'primary' : 'outline',
              btnSize: 'small',
              isSeniorMode: this.isSeniorMode,
              onBtnClick: () => {
                this.isSeniorMode = this.appState.toggleMode()
                this.dataStorage.saveSeniorMode(this.isSeniorMode)
              }
            })
          }
          .width('100%')
          .padding({
            left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
            right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
            top: this.isSeniorMode ? 4 : 2,
            bottom: 0
          })
          
          Stack({ alignContent: Alignment.Center }) {
            ForEach(this.tabPageConfigs, (_cfg: TabPageConfig, idx: number) => {
              Column() {
                this.TabPage(idx)
              }
              .width('100%')
              .height('100%')
              .visibility(this.currentIndex === idx ? Visibility.Visible : (this.pageLoaded[idx] ? Visibility.Hidden : Visibility.None))
            }, (cfg: TabPageConfig, idx: number) => cfg.key + '_' + idx.toString())
          }
          .width('100%')
          .layoutWeight(1)
          .opacity(this.opacityValue)
          .translate({ x: this.slideOffsetX, y: 0 })
          .animation({
            duration: 230,
            curve: Curve.EaseOut,
            delay: 0,
            iterations: 1,
            playMode: PlayMode.Normal
          })
          
          BottomNavigation({
            currentIndex: $currentIndex,
            isSeniorMode: this.isSeniorMode,
            currentTheme: this.currentTheme,
            onTabChange: (index: number) => {
              this._switchTab(index)
            }
          })
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.currentColors.BACKGROUND)
    // 显式引用 @State _authTick：ArkUI 只有追踪到实际读取才会在变化时重建
    .id('Index_' + String(this._authTick))
  }
}
