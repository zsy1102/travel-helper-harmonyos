/**
 * 全局常量定义
 */

// 颜色接口
export interface ColorConfig {
  PRIMARY: string
  PRIMARY_LIGHT: string
  PRIMARY_DARK: string
  SECONDARY: string
  SECONDARY_LIGHT: string
  SECONDARY_DARK: string
  BACKGROUND: string
  CARD_BG: string
  TEXT_PRIMARY: string
  TEXT_SECONDARY: string
  TEXT_LIGHT: string
  SUCCESS: string
  WARNING: string
  ERROR: string
  INFO: string
  MACARON_PINK: string
  MACARON_PEACH: string
  MACARON_MINT: string
  MACARON_LAVENDER: string
  MACARON_BLUE: string
  MACARON_YELLOW: string
  MACARON_CORAL: string
}

// 圆角接口
export interface RadiusConfig {
  SMALL: number
  MEDIUM: number
  LARGE: number
  XLARGE: number
}

// 阴影接口
export interface ShadowStyle {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}

export interface ShadowConfig {
  SMALL: ShadowStyle
  MEDIUM: ShadowStyle
  LARGE: ShadowStyle
}

// 间距接口
export interface SpacingConfig {
  XS: number
  SM: number
  MD: number
  LG: number
  XL: number
}

// 字体大小接口
export interface FontSizeConfig {
  XS: number
  SM: number
  MD: number
  LG: number
  XL: number
  XXL: number
  XXXL: number
}

// Emoji图标接口
export interface EmojiConfig {
  HOME: string
  ITINERARY: string
  BILL: string
  LUGGAGE: string
  ATTRACTION: string
  ALBUM: string
  ADD: string
  EDIT: string
  DELETE: string
  SAVE: string
  CANCEL: string
  CONFIRM: string
  SEARCH: string
  FILTER: string
  FOOD: string
  TRANSPORT: string
  ACCOMMODATION: string
  TICKET: string
  SHOPPING: string
  SUCCESS: string
  WARNING: string
  ERROR: string
  INFO: string
  EMPTY: string
  STAR: string
  HEART: string
  CAMERA: string
  CALENDAR: string
  LOCATION: string
  CLOCK: string
}

export class Constants {
  // 马卡龙暖调配色
  static readonly COLORS: ColorConfig = {
    PRIMARY: '#FFB6C1',
    PRIMARY_LIGHT: '#FFC8D0',
    PRIMARY_DARK: '#FF9FAB',
    SECONDARY: '#98D8C8',
    SECONDARY_LIGHT: '#B5E8D8',
    SECONDARY_DARK: '#7BC8B5',
    BACKGROUND: '#FFF9F0',
    CARD_BG: '#FFFFFF',
    TEXT_PRIMARY: '#4A4A4A',
    TEXT_SECONDARY: '#9B9B9B',
    TEXT_LIGHT: '#FFFFFF',
    SUCCESS: '#A8E6CF',
    WARNING: '#FFD3B6',
    ERROR: '#FFAAA5',
    INFO: '#B5EAD7',
    MACARON_PINK: '#FFB6C1',
    MACARON_PEACH: '#FFDAB9',
    MACARON_MINT: '#98D8C8',
    MACARON_LAVENDER: '#E6E6FA',
    MACARON_BLUE: '#B0E0E6',
    MACARON_YELLOW: '#FFFACD',
    MACARON_CORAL: '#FFB6C1',
  }
  
  static readonly RADIUS: RadiusConfig = {
    SMALL: 8,
    MEDIUM: 16,
    LARGE: 24,
    XLARGE: 32,
  }
  
  static readonly SHADOW: ShadowConfig = {
    SMALL: {
      radius: 4,
      color: '#1A000000',
      offsetX: 0,
      offsetY: 2
    },
    MEDIUM: {
      radius: 8,
      color: '#1A000000',
      offsetX: 0,
      offsetY: 4
    },
    LARGE: {
      radius: 12,
      color: '#1A000000',
      offsetX: 0,
      offsetY: 6
    }
  }
  
  static readonly SPACING: SpacingConfig = {
    XS: 4,
    SM: 8,
    MD: 16,
    LG: 24,
    XL: 32,
  }
  
  static readonly FONT_SIZE: FontSizeConfig = {
    XS: 10,
    SM: 12,
    MD: 14,
    LG: 16,
    XL: 20,
    XXL: 24,
    XXXL: 32,
  }
  
  static readonly EMOJI: EmojiConfig = {
    HOME: '🏠',
    ITINERARY: '✈️',
    BILL: '💰',
    LUGGAGE: '🧳',
    ATTRACTION: '🗺️',
    ALBUM: '📸',
    ADD: '➕',
    EDIT: '✏️',
    DELETE: '🗑️',
    SAVE: '💾',
    CANCEL: '❌',
    CONFIRM: '✅',
    SEARCH: '🔍',
    FILTER: '🔖',
    FOOD: '🍜',
    TRANSPORT: '🚗',
    ACCOMMODATION: '🏨',
    TICKET: '🎫',
    SHOPPING: '🛍️',
    SUCCESS: '✨',
    WARNING: '⚠️',
    ERROR: '❌',
    INFO: 'ℹ️',
    EMPTY: '📭',
    STAR: '⭐',
    HEART: '❤️',
    CAMERA: '📷',
    CALENDAR: '📅',
    LOCATION: '📍',
    CLOCK: '⏰',
  }
}

export enum BillCategory {
  FOOD = 'food',
  TRANSPORT = 'transport',
  ACCOMMODATION = 'accommodation',
  TICKET = 'ticket',
  SHOPPING = 'shopping',
  OTHER = 'other'
}

export enum LuggageCategory {
  CLOTHING = 'clothing',
  ELECTRONICS = 'electronics',
  TOILETRIES = 'toiletries',
  DOCUMENTS = 'documents',
  OTHER = 'other'
}
