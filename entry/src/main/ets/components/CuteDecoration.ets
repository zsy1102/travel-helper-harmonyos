import { Constants } from '../common/index'

@Component
export struct CuteDecoration {
  @State type: string = 'default'
  
  static getEmoji(type: string): string {
    const emojiMap: Record<string, string> = {
      'cloud': '☁️',
      'stars': '✨',
      'hearts': '💕',
      'flowers': '🌸',
      'travel': '✈️',
      'food': '🍜',
      'luggage': '🧳',
      'photo': '📸',
      'default': '✨'
    }
    return emojiMap[type] || emojiMap['default']
  }
  
  build() {
    Stack() {
      if (this.type === 'cloud') {
        Row() {
          Text('☁️')
            .fontSize(24)
            .opacity(0.6)
          Text('☁️')
            .fontSize(18)
            .opacity(0.4)
            .margin({ top: 8 })
        }
      } else if (this.type === 'stars') {
        Row() {
          Text('✨')
            .fontSize(20)
            .opacity(0.7)
          Text('⭐')
            .fontSize(16)
            .opacity(0.5)
            .margin({ left: 4 })
          Text('🌟')
            .fontSize(18)
            .opacity(0.6)
            .margin({ left: 4 })
        }
      } else if (this.type === 'hearts') {
        Row() {
          Text('💕')
            .fontSize(20)
            .opacity(0.6)
          Text('💖')
            .fontSize(16)
            .opacity(0.5)
            .margin({ left: 4 })
        }
      } else if (this.type === 'flowers') {
        Row() {
          Text('🌸')
            .fontSize(20)
            .opacity(0.7)
          Text('🌼')
            .fontSize(16)
            .opacity(0.5)
            .margin({ left: 4 })
          Text('🌺')
            .fontSize(18)
            .opacity(0.6)
            .margin({ left: 4 })
        }
      } else if (this.type === 'travel') {
        Row() {
          Text('✈️')
            .fontSize(20)
            .opacity(0.7)
          Text('🌍')
            .fontSize(16)
            .opacity(0.5)
            .margin({ left: 4 })
          Text('🗺️')
            .fontSize(18)
            .opacity(0.6)
            .margin({ left: 4 })
        }
      } else if (this.type === 'food') {
        Row() {
          Text('🍜')
            .fontSize(20)
            .opacity(0.7)
          Text('🍦')
            .fontSize(16)
            .opacity(0.5)
            .margin({ left: 4 })
          Text('🍰')
            .fontSize(18)
            .opacity(0.6)
            .margin({ left: 4 })
        }
      } else if (this.type === 'luggage') {
        Row() {
          Text('🧳')
            .fontSize(20)
            .opacity(0.7)
          Text('👜')
            .fontSize(16)
            .opacity(0.5)
            .margin({ left: 4 })
          Text('🎒')
            .fontSize(18)
            .opacity(0.6)
            .margin({ left: 4 })
        }
      } else if (this.type === 'photo') {
        Row() {
          Text('📸')
            .fontSize(20)
            .opacity(0.7)
          Text('🎞️')
            .fontSize(16)
            .opacity(0.5)
            .margin({ left: 4 })
          Text('🖼️')
            .fontSize(18)
            .opacity(0.6)
            .margin({ left: 4 })
        }
      } else {
        Row() {
          Text('✨')
            .fontSize(20)
            .opacity(0.7)
        }
      }
    }
  }
}

@Builder
export function CuteHeaderDecoration(type: string = 'default') {
  Row() {
    CuteDecoration({ type: type })
    Blank()
    CuteDecoration({ type: type })
  }
  .width('100%')
  .padding({ left: Constants.SPACING.MD, right: Constants.SPACING.MD })
}

@Builder
export function CuteCornerDecoration(type: string = 'default', position: string = 'top-left') {
  Stack() {
    if (position === 'top-left') {
      Text(CuteDecoration.getEmoji(type))
        .fontSize(32)
        .opacity(0.3)
        .position({ top: -10, left: -10 })
    } else if (position === 'top-right') {
      Text(CuteDecoration.getEmoji(type))
        .fontSize(32)
        .opacity(0.3)
        .position({ top: -10, right: -10 })
    } else if (position === 'bottom-left') {
      Text(CuteDecoration.getEmoji(type))
        .fontSize(32)
        .opacity(0.3)
        .position({ bottom: -10, left: -10 })
    } else if (position === 'bottom-right') {
      Text(CuteDecoration.getEmoji(type))
        .fontSize(32)
        .opacity(0.3)
        .position({ bottom: -10, right: -10 })
    }
  }
}