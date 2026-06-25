/**
 * 主页面 - TabBar容器
 */
import { Constants } from '../common/index'
import { BottomNavigation, BillPage, LuggagePage, AttractionPage, AlbumPage } from '../components/index'
import { ItineraryPage } from '../components/ItineraryPage'

@Entry
@Component
struct Index {
  @State currentIndex: number = 0
  @State private opacityValue: number = 1
  
  build() {
    Column() {
      // 内容区域
      Stack() {
        if (this.currentIndex === 0) {
          ItineraryPage()
        } else if (this.currentIndex === 1) {
          BillPage()
        } else if (this.currentIndex === 2) {
          LuggagePage()
        } else if (this.currentIndex === 3) {
          AttractionPage()
        } else if (this.currentIndex === 4) {
          AlbumPage()
        }
      }
      .width('100%')
      .layoutWeight(1)
      .opacity(this.opacityValue)
      .animation({
        duration: 200,
        curve: Curve.EaseOut
      })
      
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
