import { ThemeManager, ThemeType } from './ThemeManager'

export class AppState {
  private static instance: AppState
  private _isSeniorMode: boolean = false
  private _isGuestBrowsing: boolean = false   // 游客浏览模式：未登录但已跳过登录页
  private _tabChangeListener: ((index: number) => void) | null = null
  private themeManager = ThemeManager.getInstance()
  
  private constructor() {}
  
  static getInstance(): AppState {
    if (!AppState.instance) {
      AppState.instance = new AppState()
    }
    return AppState.instance
  }
  
  get isSeniorMode(): boolean {
    return this._isSeniorMode
  }
  
  set isSeniorMode(value: boolean) {
    this._isSeniorMode = value
  }
  
  toggleMode(): boolean {
    this._isSeniorMode = !this._isSeniorMode
    return this._isSeniorMode
  }

  get isGuestBrowsing(): boolean {
    return this._isGuestBrowsing
  }

  set isGuestBrowsing(value: boolean) {
    this._isGuestBrowsing = value
  }

  /** 开启游客浏览（跳过登录页） */
  enterGuestMode(): void {
    this._isGuestBrowsing = true
  }
  /** 退出登录时调用，重新回到登录页 */
  leaveGuestMode(): void {
    this._isGuestBrowsing = false
  }
  
  get currentTheme(): ThemeType {
    return this.themeManager.currentTheme
  }
  
  set currentTheme(value: ThemeType) {
    this.themeManager.setTheme(value)
  }
  
  toggleTheme(): ThemeType {
    return this.themeManager.toggleTheme()
  }
  
  getThemeName(): string {
    return this.themeManager.getThemeName()
  }
  
  setTheme(type: ThemeType): void {
    this.themeManager.setTheme(type)
  }

  setTabChangeListener(listener: ((index: number) => void) | null): void {
    this._tabChangeListener = listener
  }

  navigateToTab(index: number): void {
    if (this._tabChangeListener !== null) {
      this._tabChangeListener(index)
    }
  }
}