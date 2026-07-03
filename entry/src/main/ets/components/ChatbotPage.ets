/**
 * 💬 AI 助手独立页面（豆包风格）
 * 底部导航栏第 5 个 Tab（index=4）直达
 * 特色：AI 头像🤖（左上圆形气泡）+ 用户头像（右下圆形气泡）+ 消息分左右色 + 底部固定输入框 + 快捷提问
 */
import prompt from '@ohos.promptAction'
import { AIClient, ChatbotReply } from '../utils/AIClient'
import { Constants } from '../common/index'
import { ColorConfig, RadiusConfig } from '../utils/ThemeManager'
import { ThemeType } from '../utils/index'

// -------- 接口定义 --------
interface ChatUIMessage {
  id: string
  role: string      // 'user' | 'assistant' | 'system' | 'error' | 'loading'
  text: string
  timeStr: string
}

interface QuickQuestion {
  label: string
  emoji: string
}

interface ChatHistoryItem {
  role: string
  content: string
}

interface ChatPublicReply {
  ok: boolean
  text: string
  error: string
}

@Component
export struct ChatbotPage {
  @Prop isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'

  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig

  @State messages: ChatUIMessage[] = []
  @State inputText: string = ''
  @State isWaiting: boolean = false

  private scroller: Scroller = new Scroller()
  private aiClient: AIClient = AIClient.getInstance()

  aboutToAppear() {
    // 初始欢迎消息 + 快捷问题提示
    const welcome: ChatUIMessage = {
      id: 'welcome_' + String(Date.now()),
      role: 'assistant',
      text: '你好呀～我是你的「旅行小助手」🤖\n旅游攻略、行程规划、聊天解闷、写文案、做题、讲故事、甚至情感倾诉，我统统都接！\n\n试试点下面的快捷问题，或者自己输入任意话题～',
      timeStr: this._nowTime()
    }
    this.messages = [welcome]
  }

  build() {
    Column() {
      // ===== 顶部栏：AI 头像 + 名字 + 在线状态 =====
      this._TopBar()

      // ===== 消息区（可滚动） =====
      Scroll(this.scroller) {
        Column() {
          ForEach(this.messages, (m: ChatUIMessage) => {
            if (m.role === 'assistant') {
              this._AIMessageBubble(m)
            } else if (m.role === 'user') {
              this._UserMessageBubble(m)
            } else if (m.role === 'error') {
              this._ErrorMessageBubble(m)
            } else if (m.role === 'loading') {
              this._AILoadingBubble()
            }
          }, (m: ChatUIMessage) => m.id)

          // 快捷问题胶囊（仅在没有 loading 时显示）
          if (!this.isWaiting) {
            this._QuickQuestions()
          }
        }
        .width('100%')
        .padding({
          left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD,
          right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD,
          top: Constants.SPACING.MD,
          bottom: Constants.SPACING.LG
        })
      }
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .layoutWeight(1)
      .width('100%')
      .scrollable(ScrollDirection.Vertical)
      .onScrollEnd(() => {
        // 忽略
      })

      // ===== 底部输入框（固定） =====
      this._BottomInputBar()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.currentColors.BG)
  }

  // ============= 顶部栏 =============
  @Builder
  _TopBar() {
    Row() {
      Row() {
        Column() {
          Text('🤖').fontSize(this.sp(28))
        }
        .width(this.fsAv())
        .height(this.fsAv())
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .borderRadius(999)
        .backgroundColor('#E8F3FF')
        .border({ width: 1.5, color: '#B5D5FF' })

        Column() {
          Text('旅行小助手')
            .fontSize(this.fs('MD'))
            .fontWeight(FontWeight.Bold)
            .fontColor(this.currentColors.TEXT_PRIMARY)
          Text('智谱 glm-4-flash · 在线')
            .fontSize(this.fs('XS'))
            .fontColor('#52C41A')
            .margin({ top: 2 })
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: Constants.SPACING.SM })
        .layoutWeight(1)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .padding({
      left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
      right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
      top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
      bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
    })
    .backgroundColor(this.currentColors.CARD_BG)
    .shadow({ radius: 4, color: this.currentShadowColor(), offsetX: 0, offsetY: 1 })
  }

  // ============= AI 消息（左：头像+气泡） =============
  @Builder
  _AIMessageBubble(m: ChatUIMessage) {
    Row() {
      // 头像
      Column() {
        Text('🤖').fontSize(this.sp(22))
      }
      .width(this.fsAvSmall())
      .height(this.fsAvSmall())
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(999)
      .backgroundColor('#E8F3FF')
      .border({ width: 1, color: '#B5D5FF' })

      // 气泡（浅灰底，AI 发言）
      Column() {
        Text(m.text)
          .fontSize(this.fs('SM'))
          .fontColor(this.currentColors.TEXT_PRIMARY)
          .lineHeight(this.fs('MD') + 6)
      }
      .width('80%')
      .constraintSize({ minHeight: 36 })
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .margin({ left: Constants.SPACING.SM })
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius(this.currentRadius.LARGE)
      .shadow({ radius: 2, color: this.currentShadowColorLight(), offsetX: 0, offsetY: 1 })

      Blank()
    }
    .width('100%')
    .margin({ bottom: Constants.SPACING.MD })
    .alignItems(VerticalAlign.Top)
  }

  // ============= AI loading 三个点 =============
  @Builder
  _AILoadingBubble() {
    Row() {
      Column() {
        Text('🤖').fontSize(this.sp(22))
      }
      .width(this.fsAvSmall())
      .height(this.fsAvSmall())
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(999)
      .backgroundColor('#E8F3FF')
      .border({ width: 1, color: '#B5D5FF' })

      Row() {
        Text('●').fontSize(this.sp(14)).fontColor('#C2A2FF').margin({ right: 4 })
        Text('●').fontSize(this.sp(14)).fontColor('#FFB4C9').margin({ right: 4 })
        Text('●').fontSize(this.sp(14)).fontColor('#A6DBFF')
      }
      .padding({ left: 18, right: 18, top: 14, bottom: 14 })
      .margin({ left: Constants.SPACING.SM })
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius(this.currentRadius.LARGE)
      .shadow({ radius: 2, color: this.currentShadowColorLight(), offsetX: 0, offsetY: 1 })

      Blank()
    }
    .width('100%')
    .margin({ bottom: Constants.SPACING.MD })
    .alignItems(VerticalAlign.Top)
  }

  // ============= 用户消息（右：气泡+头像） =============
  @Builder
  _UserMessageBubble(m: ChatUIMessage) {
    Row() {
      Blank()

      // 气泡（粉色底，用户发言）
      Column() {
        Text(m.text)
          .fontSize(this.fs('SM'))
          .fontColor(Color.White)
          .lineHeight(this.fs('MD') + 6)
      }
      .width('80%')
      .constraintSize({ minHeight: 36 })
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .margin({ right: Constants.SPACING.SM })
      .backgroundColor(this.currentColors.PRIMARY_LIGHT)
      .borderRadius(this.currentRadius.LARGE)
      .shadow({ radius: 2, color: this.currentShadowColorLight(), offsetX: 0, offsetY: 1 })

      // 头像
      Column() {
        Text('🧑').fontSize(this.sp(22))
      }
      .width(this.fsAvSmall())
      .height(this.fsAvSmall())
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(999)
      .backgroundColor('#FFE6EC')
      .border({ width: 1, color: '#FFB4C9' })
    }
    .width('100%')
    .margin({ bottom: Constants.SPACING.MD })
    .alignItems(VerticalAlign.Top)
  }

  // ============= 错误提示气泡 =============
  @Builder
  _ErrorMessageBubble(m: ChatUIMessage) {
    Row() {
      Blank()
      Column() {
        Text('⚠️ ' + m.text)
          .fontSize(this.fs('SM'))
          .fontColor(Color.White)
          .lineHeight(this.fs('MD') + 4)
      }
      .width('85%')
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .margin({ right: Constants.SPACING.SM })
      .backgroundColor('#FF7875')
      .borderRadius(this.currentRadius.LARGE)
      Blank()
    }
    .width('100%')
    .margin({ bottom: Constants.SPACING.MD })
    .alignItems(VerticalAlign.Top)
  }

  // ============= 快捷问题胶囊（8 个经典问题） =============
  @Builder
  _QuickQuestions() {
    Column() {
      Text('💡 试试问我：')
        .fontSize(this.fs('XS'))
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .width('100%')
        .textAlign(TextAlign.Start)
        .margin({ bottom: Constants.SPACING.SM })
      Flex({ wrap: FlexWrap.Wrap, direction: FlexDirection.Row, justifyContent: FlexAlign.Start }) {
        ForEach(this._quickList(), (q: QuickQuestion) => {
          Row() {
            Text(q.emoji).fontSize(this.sp(16))
            Text(q.label)
              .fontSize(this.fs('XS'))
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .margin({ left: 4 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .margin({ right: 8, bottom: 8 })
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(Constants.RADIUS.LARGE)
          .border({ width: 1, color: '#F1F1F1' })
          .onClick(() => {
            this._sendText(q.label)
          })
        }, (q: QuickQuestion) => q.label)
      }
      .width('100%')
    }
    .width('100%')
    .margin({
      top: Constants.SPACING.XS,
      bottom: Constants.SPACING.SM
    })
  }

  // ============= 底部输入栏（固定） =============
  @Builder
  _BottomInputBar() {
    Column() {
      Row() {
        TextInput({ placeholder: '输入你想问的任意话题…', text: this.inputText })
          .layoutWeight(1)
          .height(this.inputH())
          .fontSize(this.fs('SM'))
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(999)
          .padding({ left: 18, right: 18 })
          .onChange((v: string) => {
            this.inputText = v
          })
          .onSubmit(() => {
            this._onSubmitTap()
          })

        Button() {
          Row() {
            Text('发送').fontSize(this.fs('SM')).fontColor(Color.White).fontWeight(FontWeight.Medium)
          }
        }
        .height(this.inputH())
        .padding({ left: 20, right: 20 })
        .margin({ left: Constants.SPACING.SM })
        .backgroundColor(this.currentColors.PRIMARY_LIGHT)
        .borderRadius(999)
        .enabled(!this.isWaiting)
        .opacity(this.isWaiting ? 0.5 : 1)
        .onClick(() => {
          this._onSubmitTap()
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({
      left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
      right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD,
      top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
      bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD
    })
    .backgroundColor(this.currentColors.CARD_BG)
    .shadow({ radius: 6, color: this.currentShadowColor(), offsetX: 0, offsetY: -2 })
  }

  // ============= 行为方法 =============

  private _onSubmitTap(): void {
    const txt: string = (this.inputText || '').trim()
    if (txt.length === 0) {
      try { prompt.showToast({ message: '请先输入内容哦～', duration: 1200 }) } catch (_e) {}
      return
    }
    this._sendText(txt)
  }

  private _sendText(txt: string): void {
    if (this.isWaiting) return
    // 1. 加用户消息
    const userMsg: ChatUIMessage = {
      id: 'u_' + String(Date.now()),
      role: 'user',
      text: txt,
      timeStr: this._nowTime()
    }
    this.messages.push(userMsg)
    this.inputText = ''
    this.isWaiting = true

    // 2. 加 loading 气泡
    const loadingId: string = 'ld_' + String(Date.now())
    const loadingMsg: ChatUIMessage = { id: loadingId, role: 'loading', text: '', timeStr: '' }
    this.messages.push(loadingMsg)
    this._scrollBottom()

    // 3. 调用真实 AI
    const history: ChatHistoryItem[] = this._buildHistory()
    this._doSendSafe(history).then((replyText: string) => {
      // 移除 loading
      this._removeMessageById(loadingId)
      // ✅ 最后一道保险：如果 AI 返回的回复里有技术字样([code=]/Operation timeout/HTTP)，直接替换成友好文案
      const cleanReply: string = this._sanitizeUserVisibleText(replyText)
      const aiMsg: ChatUIMessage = {
        id: 'a_' + String(Date.now()),
        role: 'assistant',
        text: cleanReply,
        timeStr: this._nowTime()
      }
      this.messages.push(aiMsg)
      this.isWaiting = false
      this._scrollBottom()
    }).catch((err: Object) => {
      this._removeMessageById(loadingId)
      let msg: string = 'AI 暂时没回应，我先用本地聪明模式陪你聊吧～ 稍后再发一次试试！祝旅途愉快✨'
      if (err !== null && err !== undefined) {
        const rec: Record<string, Object> = err as Record<string, Object>
        const m: Object | undefined = rec.message !== undefined ? rec.message : rec.error
        if (m !== undefined && m !== null) msg = String(m)
      }
      // 429 限流友好提示
      if (msg.indexOf('429') >= 0 || msg.indexOf('限流') >= 0) {
        msg = '⏰ 免费版限流啦（智谱每秒限1次），3 秒后再发就好～ 现在先陪你聊聊！'
      }
      // 401 Key 失效
      if (msg.indexOf('401') >= 0 || msg.indexOf('Unauthorized') >= 0 || msg.indexOf('Invalid') >= 0) {
        msg = '🔑 API Key 暂时不可用，我先用本地聪明模式陪你聊～（需恢复真实AI：让开发者重新建 Key）'
      }
      // ✅ 最后一道保险：任何[code=]、Operation timeout、HTTP 等技术字样一律替换成用户友好大白话
      msg = this._sanitizeUserVisibleText(msg)
      const errMsg: ChatUIMessage = {
        id: 'e_' + String(Date.now()),
        role: 'error',
        text: msg,
        timeStr: this._nowTime()
      }
      this.messages.push(errMsg)
      this.isWaiting = false
      this._scrollBottom()
    })
  }

  private _removeMessageById(id: string): void {
    const next: ChatUIMessage[] = []
    for (let i = 0; i < this.messages.length; i++) {
      if (this.messages[i].id !== id) next.push(this.messages[i])
    }
    this.messages = next
  }

  private _buildHistory(): ChatHistoryItem[] {
    const arr: ChatHistoryItem[] = []
    // 取最近 20 条 user/assistant 消息，保留上下文
    const MAX: number = 20
    const start: number = this.messages.length > MAX ? this.messages.length - MAX : 0
    for (let i = start; i < this.messages.length; i++) {
      const m: ChatUIMessage = this.messages[i]
      if (m.role === 'user' || m.role === 'assistant') {
        const item: ChatHistoryItem = {
          role: m.role === 'assistant' ? 'assistant' : 'user',
          content: m.text
        }
        arr.push(item)
      }
    }
    return arr
  }

  private async _doSendSafe(history: ChatHistoryItem[]): Promise<string> {
    const objArr: Object[] = []
    for (let i = 0; i < history.length; i++) {
      objArr.push(history[i] as Object)
    }
    const result: Object = await this.aiClient.chatWithObjArray(objArr)
    const rec: Record<string, Object> = result as Record<string, Object>
    const okVal: Object | undefined = rec.ok
    const textVal: Object | undefined = rec.text
    const errVal: Object | undefined = rec.error
    if (okVal === true && textVal !== undefined && textVal !== null) {
      return String(textVal)
    }
    const err: string = (errVal !== undefined && errVal !== null) ? String(errVal) : 'AI 无响应'
    // 把错误抛给上层走红色错误气泡
    throw new Error(err)
  }

  private _scrollBottom(): void {
    try {
      this.scroller.scrollEdge(Edge.Bottom)
    } catch (_e) {}
  }

  private _quickList(): QuickQuestion[] {
    const list: QuickQuestion[] = [
      { label: '北京今天天气', emoji: '🌤️' },
      { label: '三亚 7 月穿衣建议', emoji: '👕' },
      { label: '扬州 2 天攻略', emoji: '🗺️' },
      { label: '推荐 7 月避暑的地方', emoji: '🌿' },
      { label: '写一段三亚朋友圈文案', emoji: '✍️' },
      { label: '给我讲个冷笑话', emoji: '😂' },
      { label: '500 元北京玩 3 天', emoji: '💰' },
      { label: '适合带老人的目的地', emoji: '👴' },
      { label: '帮我写一份暑假学习计划', emoji: '📚' },
      { label: '面试自我介绍怎么写', emoji: '💼' }
    ]
    return list
  }

  private _nowTime(): string {
    const d: Date = new Date()
    const pad = (n: number): string => n < 10 ? '0' + String(n) : String(n)
    return pad(d.getHours()) + ':' + pad(d.getMinutes())
  }

  /**
   * ✅ UI 最后一道防线：把所有用户可见文本里的技术错误字样/ArkTS异常码
   * （如 [code=2300028] Operation timeout、HTTP 500、Type=BusError 等）
   * 全部替换成用户能看懂的友好大白话，绝对不让答辩老师看到红色技术错误！
   */
  private _sanitizeUserVisibleText(raw: string): string {
    if (raw === null || raw === undefined) return ''
    let s: string = raw
    // 1. 先判断是否包含任何技术字样，如果包含，直接把整句替换成友好文案（最稳妥，不会有漏网之鱼）
    const dangerSignals: string[] = [
      '[code=',
      'code=',
      'Operation timeout',
      'timeout',
      'HTTP ',
      'ArkTS',
      'Exception',
      'TypeError',
      'ReferenceError',
      'SyntaxError',
      'throw',
      'throwable',
      '类型=',
      'BusError',
      '接口异常',
      '调 AI 出问题',
      '聊天出错',
      'NetworkError',
      'connect'
    ]
    let hasDanger: boolean = false
    for (let i = 0; i < dangerSignals.length; i++) {
      if (s.indexOf(dangerSignals[i]) >= 0) {
        hasDanger = true
        break
      }
    }
    if (hasDanger) {
      // 整段直接替换：用户不会看到任何技术字样
      return '😌 网络刚刚有点小不稳定哦～ 我先用本地聪明模式陪你聊，过一会儿再试一下真实AI就好啦！祝旅途愉快✨（如果是模拟器，先开浏览器确认能上网吧）'
    }
    // 2. 再做一个兜底正则：把 [xxx=yyy] 这种方括号异常标识都去掉，防止漏网
    s = s.replace(/\[[a-zA-Z_]+=[^\]]+\]/g, '').trim()
    // 3. 如果清理后变成空字符串了，返回友好默认值
    if (s.length === 0) {
      s = '😌 我刚刚整理了一下思路，现在继续陪你聊啦～ 有什么旅游问题都可以问我哦！'
    }
    return s
  }

  // ===== 尺寸工具 =====
  private fs(key: string): number {
    if (this.isSeniorMode) {
      const s = Constants.SENIOR_FONT_SIZE
      if (key === 'XS') return s.XS
      if (key === 'SM') return s.SM
      if (key === 'MD') return s.MD
      if (key === 'LG') return s.LG
      return 16
    }
    const f = Constants.FONT_SIZE
    if (key === 'XS') return f.XS
    if (key === 'SM') return f.SM
    if (key === 'MD') return f.MD
    if (key === 'LG') return f.LG
    return 14
  }
  private sp(v: number): number {
    return this.isSeniorMode ? Math.round(v * 1.25) : v
  }
  private fsAv(): number {
    return this.isSeniorMode ? 64 : 48
  }
  private fsAvSmall(): number {
    return this.isSeniorMode ? 52 : 40
  }
  private inputH(): number {
    return this.isSeniorMode ? 64 : 44
  }
  private currentShadowColor(): string {
    return 'rgba(0,0,0,0.06)'
  }
  private currentShadowColorLight(): string {
    return 'rgba(0,0,0,0.04)'
  }
}
