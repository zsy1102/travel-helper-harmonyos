/**
 * 主题装饰组件 - 根据当前主题显示卡通形象
 * HelloKitty模式：显示Hello Kitty相关图案
 * 蜡笔小新模式：显示蜡笔小新相关图案
 */
import { Constants } from '../common/index'
import { ThemeType } from '../utils/ThemeManager'

@Component
export struct ThemeDecoration {
  @Prop currentTheme: ThemeType = 'hellokitty'
  
  build() {
    Stack() {
      if (this.currentTheme === 'hellokitty') {
        // Hello Kitty 风格装饰
        Column() {
          // Hello Kitty 头像
          Column() {
            // 蝴蝶结
            Row() {
              Text('🎀')
                .fontSize(20)
                .rotate({ angle: -15 })
              Text('🎀')
                .fontSize(28)
              Text('🎀')
                .fontSize(20)
                .rotate({ angle: 15 })
            }
            .margin({ bottom: -8 })
            
            // 脸部和耳朵
            Stack() {
              // 左耳
              Text('👂')
                .fontSize(16)
                .position({ x: -8, y: 0 })
                .rotate({ angle: -30 })
              
              // 右耳
              Text('👂')
                .fontSize(16)
                .position({ x: 52, y: 0 })
                .rotate({ angle: 30 })
              
              // 脸
              Column() {
                // 眼睛
                Row() {
                  Text('⚫')
                    .fontSize(8)
                  Text('⚫')
                    .fontSize(8)
                }
                .width(50)
                .justifyContent(FlexAlign.SpaceBetween)
                .margin({ top: 12 })
                
                // 鼻子
                Text('💛')
                  .fontSize(10)
                  .margin({ top: 4 })
                
                // 胡须
                Row() {
                  Text('〰️')
                    .fontSize(8)
                  Text('〰️')
                    .fontSize(8)
                }
                .margin({ top: 2 })
              }
              .width(50)
              .height(45)
              .backgroundColor('#FFFFFF')
              .borderRadius(25)
            }
            .width(60)
            .height(50)
          }
          .alignItems(HorizontalAlign.Center)
          
          Text('Hello Kitty')
            .fontSize(10)
            .fontColor(Constants.COLORS.PRIMARY_DARK)
            .margin({ top: 4 })
            .fontWeight(FontWeight.Bold)
        }
        .backgroundColor(Constants.COLORS.SECONDARY_LIGHT)
        .padding({ top: 8, bottom: 6, left: 12, right: 12 })
        .borderRadius(Constants.RADIUS.XLARGE)
        .shadow({
          radius: Constants.SHADOW.MEDIUM.radius,
          color: Constants.SHADOW.MEDIUM.color,
          offsetX: 0,
          offsetY: 4
        })
      } else {
        // 蜡笔小新风格装饰
        Column() {
          // 蜡笔小新头像
          Column() {
            // 头发
            Row() {
              Text('〰️')
                .fontSize(12)
                .rotate({ angle: -20 })
              Text('〰️')
                .fontSize(14)
              Text('〰️')
                .fontSize(12)
                .rotate({ angle: 20 })
            }
            .margin({ bottom: -4 })
            
            // 脸部
            Stack() {
              Column() {
                // 眉毛（粗粗的）
                Row() {
                  Text('▬')
                    .fontSize(10)
                    .fontColor('#000000')
                  Text('▬')
                    .fontSize(10)
                    .fontColor('#000000')
                }
                .width(50)
                .justifyContent(FlexAlign.SpaceBetween)
                .margin({ top: 8 })
                
                // 眼睛（大大的）
                Row() {
                  Text('⚫')
                    .fontSize(12)
                  Text('⚫')
                    .fontSize(12)
                }
                .width(50)
                .justifyContent(FlexAlign.SpaceBetween)
                .margin({ top: 4 })
                
                // 脸颊红晕
                Row() {
                  Text('😊')
                    .fontSize(8)
                  Blank()
                  Text('😊')
                    .fontSize(8)
                }
                .width(50)
                .margin({ top: 2 })
                
                // 嘴巴
                Text('👄')
                  .fontSize(10)
                  .margin({ top: 2 })
              }
              .width(50)
              .height(50)
              .backgroundColor('#FFE4C4')
              .borderRadius(25)
            }
            .width(60)
            .height(55)
          }
          .alignItems(HorizontalAlign.Center)
          
          Text('蜡笔小新')
            .fontSize(10)
            .fontColor(Constants.COLORS.PRIMARY_DARK)
            .margin({ top: 4 })
            .fontWeight(FontWeight.Bold)
        }
        .backgroundColor(Constants.COLORS.SECONDARY_LIGHT)
        .padding({ top: 8, bottom: 6, left: 12, right: 12 })
        .borderRadius(Constants.RADIUS.XLARGE)
        .shadow({
          radius: Constants.SHADOW.MEDIUM.radius,
          color: Constants.SHADOW.MEDIUM.color,
          offsetX: 0,
          offsetY: 4
        })
      }
    }
  }
}
