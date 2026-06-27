/**
 * 主页面 - TabBar容器
 */
import { Constants } from '../common/index'
import { BottomNavigation, BillPage, LuggagePage, AttractionPage, AlbumPage, CuteButton, FootprintPage, MoodDiaryPage } from '../components/index'
import { ItineraryPage } from '../components/ItineraryPage'
import { AppState, DataStorage, ThemeType } from '../utils/index'
import { ThemeManager, ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

@Entry
@Component
struct Index {
  @State currentIndex: number = 0
  @State private opacityValue: number = 1
  @State isSeniorMode: boolean = false
  @State isReady: boolean = false
  @State currentTheme: ThemeType = 'hellokitty'
  @Provide('currentColors') currentColors: ColorConfig = ThemeManager.getInstance().colors
  @Provide('currentRadius') currentRadius: RadiusConfig = ThemeManager.getInstance().radius
  @Provide('currentShadow') currentShadow: ShadowConfig = ThemeManager.getInstance().shadow
  
  private appState = AppState.getInstance()
  private dataStorage = DataStorage.getInstance()
  
  async aboutToAppear() {
    await this.dataStorage.init(getContext(this) as Context)
    
    const savedTheme = await this.dataStorage.getTheme() as ThemeType
    this.currentTheme = savedTheme
    this.appState.setTheme(savedTheme)
    this.updateThemeConfig()
    
    const savedSeniorMode = await this.dataStorage.getSeniorMode()
    this.isSeniorMode = savedSeniorMode
    this.appState.isSeniorMode = savedSeniorMode
    
    this.isReady = true
  }
  
  updateThemeConfig() {
    const themeManager = ThemeManager.getInstance()
    this.currentColors = themeManager.colors
    this.currentRadius = themeManager.radius
    this.currentShadow = themeManager.shadow
  }
  
  build() {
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
      .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD, right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD, top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
      
      if (this.isReady) {
        Stack() {
          if (this.currentIndex === 0) {
            ItineraryPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
          } else if (this.currentIndex === 1) {
            BillPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
          } else if (this.currentIndex === 2) {
            LuggagePage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
          } else if (this.currentIndex === 3) {
            AttractionPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
          } else if (this.currentIndex === 4) {
            FootprintPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
          } else if (this.currentIndex === 5) {
            MoodDiaryPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
          } else if (this.currentIndex === 6) {
            AlbumPage({ isSeniorMode: this.isSeniorMode, currentTheme: this.currentTheme })
          }
        }
        .width('100%')
        .layoutWeight(1)
        .opacity(this.opacityValue)
        .animation({
          duration: 200,
          curve: Curve.EaseOut
        })
      }
      
      BottomNavigation({
        currentIndex: $currentIndex,
        isSeniorMode: this.isSeniorMode,
        currentTheme: this.currentTheme,
        onTabChange: (index: number) => {
          this.opacityValue = 0.8
          setTimeout(() => {
            this.currentIndex = index
            this.opacityValue = 1
          }, 100)
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.currentColors.BACKGROUND)
  }
}