/**
 * 全局常量定义
 */
import { ThemeManager, ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

export { ColorConfig, RadiusConfig, ShadowConfig }

export interface ShadowStyle {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}

export interface SpacingConfig {
  XS: number
  SM: number
  MD: number
  LG: number
  XL: number
  XXL: number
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

// 老年模式字体大小接口
export interface SeniorFontSizeConfig {
  XS: number
  SM: number
  MD: number
  LG: number
  XL: number
  XXL: number
  XXXL: number
}

// 老年模式间距接口
export interface SeniorSpacingConfig {
  XS: number
  SM: number
  MD: number
  LG: number
  XL: number
  XXL: number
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
  MOOD: string
}

export class Constants {
  static get COLORS(): ColorConfig {
    return this.themeManager.colors
  }
  
  static get RADIUS(): RadiusConfig {
    return this.themeManager.radius
  }
  
  static get SHADOW(): ShadowConfig {
    return this.themeManager.shadow
  }
  
  private static get themeManager() {
    return ThemeManager.getInstance()
  }
  
  static readonly SPACING: SpacingConfig = {
    XS: 4,
    SM: 8,
    MD: 16,
    LG: 24,
    XL: 32,
    XXL: 48,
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
  
  static readonly SENIOR_FONT_SIZE: SeniorFontSizeConfig = {
    XS: 14,
    SM: 17,
    MD: 20,
    LG: 24,
    XL: 28,
    XXL: 32,
    XXXL: 40,
  }
  
  static readonly SENIOR_SPACING: SeniorSpacingConfig = {
    XS: 8,
    SM: 14,
    MD: 20,
    LG: 28,
    XL: 40,
    XXL: 56,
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
    MOOD: '📝',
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
