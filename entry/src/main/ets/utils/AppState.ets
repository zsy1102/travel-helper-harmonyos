export class AppState {
  private static instance: AppState
  private _isCompactMode: boolean = false
  
  private constructor() {}
  
  static getInstance(): AppState {
    if (!AppState.instance) {
      AppState.instance = new AppState()
    }
    return AppState.instance
  }
  
  get isCompactMode(): boolean {
    return this._isCompactMode
  }
  
  set isCompactMode(value: boolean) {
    this._isCompactMode = value
  }
  
  toggleMode(): boolean {
    this._isCompactMode = !this._isCompactMode
    return this._isCompactMode
  }
}