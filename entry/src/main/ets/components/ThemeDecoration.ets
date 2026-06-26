/**
 * 主题装饰组件 - 根据当前主题显示卡通形象图片
 * HelloKitty模式：显示Hello Kitty卡通图片
 * 蜡笔小新模式：显示蜡笔小新卡通图片
 */
import { Constants } from '../common/index'
import { ThemeType } from '../utils/ThemeManager'

@Component
export struct ThemeDecoration {
  @Prop currentTheme: ThemeType = 'hellokitty'
  
  build() {
    Stack() {
      if (this.currentTheme === 'hellokitty') {
        Column() {
          Image('https://trae-api-cn.mchost.guru/api/ide/v1/text_to_image?prompt=cute%20white%20cat%20character%20Hello%20Kitty%20with%20red%20bow%20kawaii%20style%20pink%20background%20simple%20cute&image_size=square')
            .width(60)
            .height(60)
            .borderRadius(30)
            .border({ width: 3, color: '#FFB6C1' })
            .shadow({
              radius: 8,
              color: 'rgba(255, 182, 193, 0.5)',
              offsetX: 0,
              offsetY: 4
            })
          
          Text('Hello Kitty')
            .fontSize(10)
            .fontColor('#FF69B4')
            .margin({ top: 4 })
            .fontWeight(FontWeight.Bold)
        }
        .backgroundColor('#FFF0F5')
        .padding({ top: 8, bottom: 6, left: 12, right: 12 })
        .borderRadius(24)
        .shadow({
          radius: 10,
          color: 'rgba(255, 182, 193, 0.4)',
          offsetX: 0,
          offsetY: 4
        })
      } else {
        Column() {
          Image('https://trae-api-cn.mchost.guru/api/ide/v1/text_to_image?prompt=cute%20cartoon%20boy%20shinchan%20character%20yellow%20background%20funny%20expression%20simple%20style&image_size=square')
            .width(60)
            .height(60)
            .borderRadius(30)
            .border({ width: 3, color: '#FFD700' })
            .shadow({
              radius: 8,
              color: 'rgba(255, 215, 0, 0.5)',
              offsetX: 0,
              offsetY: 4
            })
          
          Text('蜡笔小新')
            .fontSize(10)
            .fontColor('#FFA500')
            .margin({ top: 4 })
            .fontWeight(FontWeight.Bold)
        }
        .backgroundColor('#FFF8DC')
        .padding({ top: 8, bottom: 6, left: 12, right: 12 })
        .borderRadius(24)
        .shadow({
          radius: 10,
          color: 'rgba(255, 215, 0, 0.4)',
          offsetX: 0,
          offsetY: 4
        })
      }
    }
  }
}