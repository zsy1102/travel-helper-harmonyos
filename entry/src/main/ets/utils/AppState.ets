import { ThemeManager, ThemeType } from './ThemeManager'

export class AppState {
  private static instance: AppState
  private _isSeniorMode: boolean = false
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
}