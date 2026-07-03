/**
 * 🔐 完整的独立登录 / 注册页面
 * 两个 Tab：登录 / 注册
 * - 登录：账号 + 密码（支持历史自动登录用户快速填入）
 * - 注册：账号 + 昵称 + 密码 + 确认密码 + 密码强度条 + 用户协议勾选
 * - 成功后回调父组件：onAuthSuccess(user: AuthUser)
 * - 所有按钮有 loading 状态、错误信息在表单底部 toast 红色显示
 *
 * 设计要点：
 * - 全屏渐变背景 + 中间白色卡片（圆角+阴影），典型应用启动登录页
 * - 不依赖父组件 @Provide/@Consume（启动时 Index 还没渲染完 Provide），全部 @Prop 传入
 * - 完整的表单验证（用户名格式、密码>=6位、两次密码一致、用户协议勾选等）
 */
import promptAction from '@ohos.promptAction'
import { Constants } from '../common/index'
import { AuthClient, AuthUser, LoginResult, RegisterResult, PwdStrength } from '../utils/index'
import { ThemeManager, ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

type AuthTabIndex = 0 | 1  // 0=登录，1=注册

// _TextField 参数接口定义
interface TextFieldParams {
  label: string
  placeholder: string
  value: string
  isPwd?: boolean
  onChange: (v: string) => void
  // 显示眼睛图标：密码框用（替代原先函数式suffixBuilder，避免@Builder内函数调用语法错误）
  showEyeIcon?: boolean
  eyeShowPwd?: boolean
  onEyeClick?: () => void
}

@Component
export struct LoginPage {
  // 父组件会在成功后把 loginUser 设为 user，从而切回主 Tab 容器
  onAuthSuccess: (user: AuthUser) => void = (_u: AuthUser) => {}
  // 可选：点击"访客/稍后登录"直接进入（给游客体验）。传 null 表示不显示该按钮
  onGuestEntry: (() => void) | null = null

  // —— 主题（默认取 HelloKitty 色，因为未登录还没选主题，给个好看的默认）——
  @Prop isSeniorMode: boolean = false
  private theme: ThemeManager = ThemeManager.getInstance()
  private colors: ColorConfig = this.theme.colors
  private radius: RadiusConfig = this.theme.radius
  private shadowConfig: ShadowConfig = this.theme.shadow

  private authClient: AuthClient = AuthClient.getInstance()

  // ============================================================
  // 状态
  // ============================================================
  @State private tabIdx: AuthTabIndex = 0
  @State private submitting: boolean = false
  @State private errorMsg: string = ''

  // 登录表单
  @State private loginUser: string = ''
  @State private loginPwd: string = ''
  @State private loginShowPwd: boolean = false

  // 注册表单
  @State private regUser: string = ''
  @State private regNick: string = ''
  @State private regPwd: string = ''
  @State private regPwd2: string = ''
  @State private regShowPwd: boolean = false
  @State private regShowPwd2: boolean = false
  @State private regAgree: boolean = false

  // ============================================================
  // 生命周期
  // ============================================================
  aboutToAppear(): void {
    // 启动时把 ThemeManager 当前色拉一次，保持与全局一致
    this.colors = this.theme.colors
    this.radius = this.theme.radius
    this.shadowConfig = this.theme.shadow
  }

  // ============================================================
  // 工具
  // ============================================================
  private fs(key: string): number {
    if (this.isSeniorMode) {
      const s = Constants.SENIOR_FONT_SIZE
      if (key === 'XS') return s.XS
      if (key === 'SM') return s.SM
      if (key === 'MD') return s.MD
      if (key === 'LG') return s.LG
      if (key === 'XL') return s.XL
      return 18
    }
    const f = Constants.FONT_SIZE
    if (key === 'XS') return f.XS
    if (key === 'SM') return f.SM
    if (key === 'MD') return f.MD
    if (key === 'LG') return f.LG
    if (key === 'XL') return f.XL
    return 14
  }
  private sp(v: number): number {
    return this.isSeniorMode ? Math.round(v * 1.25) : v
  }
  private toast(msg: string, durationMs: number = 1500): void {
    try { promptAction.showToast({ message: msg, duration: durationMs }) } catch (_e) {}
  }

  // 密码强度：评估返回 PwdStrength
  private pwdStrength(pwd: string): PwdStrength {
    return this.authClient.evaluatePasswordStrength(pwd)
  }
  // —— @Builder 内不能写 const，以下三个方法把密码强度各个字段暴露给 UI ——
  private _pwdStPercent(): number {
    return this.pwdStrength(this.regPwd).percent
  }
  private _pwdStColor(): string {
    return this.pwdStrength(this.regPwd).color
  }
  private _pwdStLabel(): string {
    return this.pwdStrength(this.regPwd).label
  }

  // ============================================================
  // 业务：登录 / 注册
  // ============================================================
  private async _doLogin(): Promise<void> {
    const u: string = (this.loginUser || '').trim()
    const p: string = (this.loginPwd || '').trim()
    if (u.length === 0) {
      this.errorMsg = '请输入账号'
      return
    }
    if (p.length === 0) {
      this.errorMsg = '请输入密码'
      return
    }
    if (p.length < 6) {
      this.errorMsg = '密码至少 6 位'
      return
    }
    this.errorMsg = ''
    this.submitting = true
    try {
      const res: LoginResult = await this.authClient.login(u, p)
      if (res.ok && res.user !== null) {
        this.toast('🎉 登录成功！欢迎 ' + res.user.nickname)
        this.onAuthSuccess(res.user)
      } else {
        this.errorMsg = res.error && res.error.length > 0 ? res.error : '登录失败，请重试'
      }
    } catch (_err) {
      this.errorMsg = '登录异常，请稍后再试'
    } finally {
      this.submitting = false
    }
  }

  private async _doRegister(): Promise<void> {
    const u: string = (this.regUser || '').trim()
    const n: string = (this.regNick || '').trim()
    const p1: string = (this.regPwd || '').trim()
    const p2: string = (this.regPwd2 || '').trim()
    if (u.length === 0) { this.errorMsg = '请输入账号'; return }
    if (u.length < 2) { this.errorMsg = '账号至少 2 个字'; return }
    if (n.length === 0) { this.errorMsg = '请输入昵称'; return }
    if (p1.length < 6) { this.errorMsg = '密码至少 6 位'; return }
    if (p1 !== p2) { this.errorMsg = '两次输入的密码不一致'; return }
    if (!this.regAgree) { this.errorMsg = '请先阅读并同意《用户协议》和《隐私政策》'; return }
    const st: PwdStrength = this.pwdStrength(p1)
    if (st.level <= 0) { this.errorMsg = '密码强度太弱，建议包含字母和数字'; return }

    this.errorMsg = ''
    this.submitting = true
    try {
      const res: RegisterResult = await this.authClient.register(u, n, p1, p2)
      if (res.ok && res.user !== null) {
        this.toast('🎊 注册成功！已自动登录，欢迎加入旅行小本本')
        this.onAuthSuccess(res.user)
      } else {
        this.errorMsg = res.error && res.error.length > 0 ? res.error : '注册失败，请重试'
      }
    } catch (_err) {
      this.errorMsg = '注册异常，请稍后再试'
    } finally {
      this.submitting = false
    }
  }

  // ============================================================
  // 渲染
  // ============================================================
  build() {
    Stack({ alignContent: Alignment.Center }) {
      // —— 背景：上下渐变色块（未登录页也要美）——
      Column() {
        Column()
          .width('100%')
          .layoutWeight(2)
          .linearGradient({
            angle: 135,
            colors: [[this.colors.PRIMARY_LIGHT, 0.0], [this.colors.PRIMARY, 1.0]]
          })
        Column()
          .width('100%')
          .layoutWeight(3)
          .backgroundColor(this.colors.BACKGROUND)
      }
      .width('100%')
      .height('100%')

      // —— 滚动内容：防止小屏/键盘弹起溢出 ——
      Scroll() {
        Column() {
          Blank().height(this.sp(30))

          // ====== 顶部 Logo + 标语 ======
          Column({ space: 8 }) {
            Text('✈️')
              .fontSize(this.sp(64))
              .margin({ bottom: 4 })
            Text('旅行小本本')
              .fontSize(this.fs('XXL'))
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
            Text('每一次出发，都值得被记录')
              .fontSize(this.fs('SM'))
              .fontColor('#FCE7EC')
              .margin({ top: 4 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
          .margin({ top: this.sp(24), bottom: this.sp(28) })

          // ====== 中间卡片：Tab + 表单 ======
          Column() {
            // Tab 切换
            this._TabBar()

            // 登录 Tab
            if (this.tabIdx === 0) {
              this._LoginForm()
            } else {
              this._RegisterForm()
            }

            // 错误信息提示
            if (this.errorMsg.length > 0) {
              Row() {
                Text('⚠️ ' + this.errorMsg)
                  .fontSize(this.fs('SM'))
                  .fontColor(this.colors.ERROR)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .width('100%')
              .padding({ left: 20, right: 20, top: 4, bottom: 4 })
              .margin({ top: 4 })
            }

            // 底部协议/忘记密码
            this._BottomHints()
          }
          .width(this.isSeniorMode ? '94%' : '88%')
          .backgroundColor(this.colors.CARD_BG)
          .borderRadius(this.radius.XLARGE)
          .shadow({
            radius: this.shadowConfig.LARGE.radius,
            color: this.shadowConfig.LARGE.color,
            offsetX: 0,
            offsetY: 6
          })
          .margin({ left: this.isSeniorMode ? 8 : 0, right: this.isSeniorMode ? 8 : 0 })

          // ====== 底部：游客模式入口（可选） ======
          if (this.onGuestEntry !== null) {
            Text('先逛逛，稍后登录 ›')
              .fontSize(this.fs('SM'))
              .fontColor(this.colors.TEXT_SECONDARY)
              .margin({ top: this.sp(20) })
              .padding({ left: 18, right: 18, top: 10, bottom: 10 })
              .onClick(() => {
                if (this.onGuestEntry !== null) {
                  this.toast('👋 好的，游客模式启动～', 1000)
                  // 延迟 80ms 让 toast 先弹出，然后回调父组件切页
                  setTimeout(() => {
                    if (this.onGuestEntry !== null) this.onGuestEntry()
                  }, 80)
                }
              })
          }

          Blank().height(this.sp(40))
        }
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors.BACKGROUND)
  }

  // ==========================================================
  // Tab 切换栏
  // ==========================================================
  @Builder
  _TabBar() {
    Row() {
      this._TabItem('🔑 登录', 0 as AuthTabIndex)
      this._TabItem('✨ 注册', 1 as AuthTabIndex)
    }
    .width('100%')
    .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG, top: Constants.SPACING.LG })

    // 下划线动画条
    Row() {
      Column()
        .width('40%')
        .height(3)
        .backgroundColor(this.colors.PRIMARY)
        .borderRadius(2)
        .margin({
          left: this.tabIdx === 0
            ? Constants.SPACING.LG + 8
            : '50%'
        })
        .animation({ duration: 220, curve: Curve.EaseOut })
    }
    .width('100%')
    .margin({ top: 6 })
  }

  @Builder
  _TabItem(label: string, idx: AuthTabIndex) {
    Column() {
      Text(label)
        .fontSize(this.fs('MD'))
        .fontWeight(this.tabIdx === idx ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.tabIdx === idx ? this.colors.TEXT_PRIMARY : this.colors.TEXT_SECONDARY)
    }
    .layoutWeight(1)
    .padding({ bottom: 8 })
    .onClick(() => {
      if (this.submitting) return
      this.tabIdx = idx
      this.errorMsg = ''
    })
  }

  // ==========================================================
  // 登录表单
  // ==========================================================
  @Builder
  _LoginForm() {
    Column({ space: Constants.SPACING.MD }) {
      // 账号
      this._TextField({
        label: '账号',
        placeholder: '请输入账号（如 admin）',
        value: this.loginUser,
        onChange: (v: string) => { this.loginUser = v.length > 20 ? v.substring(0, 20) : v },
        showEyeIcon: false
      })

      // 密码
      this._TextField({
        label: '密码',
        placeholder: '请输入密码（至少 6 位）',
        value: this.loginPwd,
        isPwd: !this.loginShowPwd,
        onChange: (v: string) => { this.loginPwd = v.length > 32 ? v.substring(0, 32) : v },
        showEyeIcon: true,
        eyeShowPwd: this.loginShowPwd,
        onEyeClick: () => { this.loginShowPwd = !this.loginShowPwd }
      })

      // 主按钮
      Button(this.submitting ? '登录中…' : '登 录')
        .width('100%')
        .height(this.isSeniorMode ? 56 : 48)
        .fontSize(this.fs('MD'))
        .fontWeight(FontWeight.Bold)
        .backgroundColor(this.colors.PRIMARY_LIGHT)
        .fontColor(Color.White)
        .borderRadius(Constants.RADIUS.LARGE)
        .enabled(!this.submitting)
        .onClick(() => { this._doLogin() })
        .margin({ top: 8 })
    }
    .width('100%')
    .padding({
      left: Constants.SPACING.LG,
      right: Constants.SPACING.LG,
      top: Constants.SPACING.SM,
      bottom: Constants.SPACING.MD
    })
  }

  // ==========================================================
  // 注册表单
  // ==========================================================
  @Builder
  _RegisterForm() {
    Column({ space: Constants.SPACING.MD }) {
      // 账号
      this._TextField({
        label: '账号',
        placeholder: '2-20 字（中英文/数字/_）',
        value: this.regUser,
        onChange: (v: string) => { this.regUser = v.length > 20 ? v.substring(0, 20) : v },
        showEyeIcon: false
      })
      // 昵称
      this._TextField({
        label: '昵称',
        placeholder: '给自己取个好听的名字吧～',
        value: this.regNick,
        onChange: (v: string) => { this.regNick = v.length > 20 ? v.substring(0, 20) : v },
        showEyeIcon: false
      })
      // 密码 + 强度
      Column() {
        this._TextField({
          label: '密码',
          placeholder: '至少 6 位，建议字母+数字',
          value: this.regPwd,
          isPwd: !this.regShowPwd,
          onChange: (v: string) => { this.regPwd = v.length > 32 ? v.substring(0, 32) : v },
          showEyeIcon: true,
          eyeShowPwd: this.regShowPwd,
          onEyeClick: () => { this.regShowPwd = !this.regShowPwd }
        })
        // 密码强度条（@Builder 内不能写 const，直接调用 struct 级辅助方法）
        Row() {
          Row()
            .width(this._pwdStPercent() + '%')
            .height(6)
            .backgroundColor(this._pwdStColor())
            .borderRadius(3)
            .animation({ duration: 180 })
          Blank()
          Text(this._pwdStLabel())
            .fontSize(this.fs('XS'))
            .fontColor(this._pwdStColor())
            .fontWeight(FontWeight.Medium)
        }
        .width('100%')
        .margin({ top: 8 })
        .backgroundColor('#F2F2F2')
        .borderRadius(3)
        .height(8)
        .clip(true)
      }
      .width('100%')

      // 确认密码
      this._TextField({
        label: '确认密码',
        placeholder: '再输入一次密码',
        value: this.regPwd2,
        isPwd: !this.regShowPwd2,
        onChange: (v: string) => { this.regPwd2 = v.length > 32 ? v.substring(0, 32) : v },
        showEyeIcon: true,
        eyeShowPwd: this.regShowPwd2,
        onEyeClick: () => { this.regShowPwd2 = !this.regShowPwd2 }
      })

      // 用户协议勾选
      Row() {
        Text(this.regAgree ? '✅' : '⬜')
          .fontSize(this.sp(16))
          .onClick(() => {
            if (this.submitting) return
            this.regAgree = !this.regAgree
          })
        Text(' 我已阅读并同意 ')
          .fontSize(this.fs('XS'))
          .fontColor(this.colors.TEXT_SECONDARY)
        Text('《用户协议》')
          .fontSize(this.fs('XS'))
          .fontColor(this.colors.PRIMARY)
        Text(' 和 ')
          .fontSize(this.fs('XS'))
          .fontColor(this.colors.TEXT_SECONDARY)
        Text('《隐私政策》')
          .fontSize(this.fs('XS'))
          .fontColor(this.colors.PRIMARY)
        Blank()
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .margin({ top: 4 })
      .onClick(() => {
        if (this.submitting) return
        this.regAgree = !this.regAgree
      })

      // 主按钮
      Button(this.submitting ? '注册中…' : '✨  注 册 并 登 录')
        .width('100%')
        .height(this.isSeniorMode ? 56 : 48)
        .fontSize(this.fs('MD'))
        .fontWeight(FontWeight.Bold)
        .backgroundColor(this.colors.PRIMARY_LIGHT)
        .fontColor(Color.White)
        .borderRadius(Constants.RADIUS.LARGE)
        .enabled(!this.submitting)
        .margin({ top: 8 })
        .onClick(() => { this._doRegister() })
    }
    .width('100%')
    .padding({
      left: Constants.SPACING.LG,
      right: Constants.SPACING.LG,
      top: Constants.SPACING.SM,
      bottom: Constants.SPACING.MD
    })
  }

  // ==========================================================
  // 复用：带 Label 的 TextInput
  // ==========================================================
  @Builder
  _TextField(params: TextFieldParams) {
    Column() {
      Text(params.label)
        .fontSize(this.fs('SM'))
        .fontColor(this.colors.TEXT_SECONDARY)
        .width('100%')
        .margin({ bottom: 6 })
      Row() {
        TextInput({ placeholder: params.placeholder, text: params.value })
          .type((params.isPwd === true) ? InputType.Password : InputType.Normal)
          .layoutWeight(1)
          .height(this.isSeniorMode ? 54 : 46)
          .fontSize(this.fs('MD'))
          .backgroundColor(this.colors.BG)
          .borderRadius(Constants.RADIUS.MEDIUM)
          .padding({ left: 14, right: 8 })
          .enabled(!this.submitting)
          .onChange((val: string) => params.onChange(val))
        // @Builder 内不允许直接调用函数式 params.suffixBuilder()；
        // 改为显式判断 showEyeIcon，直接在 UI 里画眼睛图标。
        if (params.showEyeIcon === true && params.onEyeClick !== undefined) {
          Text(params.eyeShowPwd ? '🙈' : '👁️')
            .fontSize(this.sp(18))
            .padding({ left: 8, right: 2 })
            .onClick(() => {
              if (params.onEyeClick !== undefined) params.onEyeClick()
            })
        }
      }
      .width('100%')
    }
    .width('100%')
  }

  // ==========================================================
  // 底部辅助文字
  // ==========================================================
  @Builder
  _BottomHints() {
    if (this.tabIdx === 0) {
      Row() {
        Blank()
        Text('忘记密码？')
          .fontSize(this.fs('XS'))
          .fontColor(this.colors.TEXT_SECONDARY)
          .onClick(() => {
            this.toast('👉 注册时未绑定手机/邮箱，建议重新注册一个新账号～')
          })
      }
      .width('100%')
      .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG, bottom: Constants.SPACING.SM })
    }
    // 账号切换指引
    Row() {
      if (this.tabIdx === 0) {
        Text('还没有账号？')
          .fontSize(this.fs('SM'))
          .fontColor(this.colors.TEXT_SECONDARY)
        Text('去注册 ›')
          .fontSize(this.fs('SM'))
          .fontColor(this.colors.PRIMARY)
          .fontWeight(FontWeight.Medium)
          .onClick(() => {
            if (this.submitting) return
            this.tabIdx = 1
            this.errorMsg = ''
          })
      } else {
        Text('已有账号？')
          .fontSize(this.fs('SM'))
          .fontColor(this.colors.TEXT_SECONDARY)
        Text('去登录 ›')
          .fontSize(this.fs('SM'))
          .fontColor(this.colors.PRIMARY)
          .fontWeight(FontWeight.Medium)
          .onClick(() => {
            if (this.submitting) return
            this.tabIdx = 0
            this.errorMsg = ''
          })
      }
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Constants.SPACING.LG, right: Constants.SPACING.LG, bottom: Constants.SPACING.LG })
  }
}
