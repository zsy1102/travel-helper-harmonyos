/**
 * 主页面 - TabBar容器
 */
import { Constants } from '../common/index'
import { BottomNavigation, BillPage, LuggagePage, AttractionPage, AlbumPage, CuteButton } from '../components/index'
import { ItineraryPage } from '../components/ItineraryPage'
import { AppState, DataStorage } from '../utils/index'

@Entry
@Component
struct Index {
  @State currentIndex: number = 0
  @State private opacityValue: number = 1
  @State isCompactMode: boolean = false
  @State isReady: boolean = false
  
  private appState = AppState.getInstance()
  private dataStorage = DataStorage.getInstance()
  
  async aboutToAppear() {
    await this.dataStorage.init(getContext(this) as Context)
    this.isReady = true
  }
  
  build() {
    Column() {
      // 顶部模式切换栏
      Row() {
        Blank()
        
        CuteButton({
          text: this.isCompactMode ? '🍃 精简' : '🌸 完整',
          emoji: '',
          type: this.isCompactMode ? 'outline' : 'primary',
          btnSize: 'small',
          onBtnClick: () => {
            this.isCompactMode = this.appState.toggleMode()
          }
        })
      }
      .width('100%')
      .padding({ right: Constants.SPACING.MD, top: Constants.SPACING.SM })
      
      // 内容区域
      if (this.isReady) {
        Stack() {
          if (this.currentIndex === 0) {
            ItineraryPage({ isCompactMode: this.isCompactMode })
          } else if (this.currentIndex === 1) {
            BillPage({ isCompactMode: this.isCompactMode })
          } else if (this.currentIndex === 2) {
            LuggagePage({ isCompactMode: this.isCompactMode })
          } else if (this.currentIndex === 3) {
            AttractionPage({ isCompactMode: this.isCompactMode })
          } else if (this.currentIndex === 4) {
            AlbumPage({ isCompactMode: this.isCompactMode })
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
      
      // 底部导航栏
      BottomNavigation({
        currentIndex: $currentIndex,
        onTabChange: (index: number) => {
          // 页面切换动画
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
    .backgroundColor(Constants.COLORS.BACKGROUND)
  }
}
