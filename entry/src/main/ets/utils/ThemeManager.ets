/**
 * 主题管理器 - 支持全局动态换肤
 */

export type ThemeType = 'hellokitty' | 'shinchan'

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
  BORDER: string
  BG: string
  MACARON_PINK: string
  MACARON_PEACH: string
  MACARON_MINT: string
  MACARON_LAVENDER: string
  MACARON_BLUE: string
  MACARON_YELLOW: string
  MACARON_CORAL: string
}

export interface RadiusConfig {
  SMALL: number
  MEDIUM: number
  LARGE: number
  XLARGE: number
}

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

export interface ThemeConfig {
  name: string
  type: ThemeType
  colors: ColorConfig
  radius: RadiusConfig
  shadow: ShadowConfig
}

export interface ThemesConfig {
  hellokitty: ThemeConfig
  shinchan: ThemeConfig
}

export class ThemeManager {
  private static instance: ThemeManager
  private _currentTheme: ThemeType = 'hellokitty'
  
  private constructor() {}
  
  static getInstance(): ThemeManager {
    if (!ThemeManager.instance) {
      ThemeManager.instance = new ThemeManager()
    }
    return ThemeManager.instance
  }
  
  get currentTheme(): ThemeType {
    return this._currentTheme
  }
  
  set currentTheme(value: ThemeType) {
    this._currentTheme = value
  }
  
  getThemeConfig(): ThemeConfig {
    if (this._currentTheme === 'hellokitty') {
      return this.themes.hellokitty
    } else {
      return this.themes.shinchan
    }
  }
  
  get colors(): ColorConfig {
    return this.getThemeConfig().colors
  }
  
  get radius(): RadiusConfig {
    return this.getThemeConfig().radius
  }
  
  get shadow(): ShadowConfig {
    return this.getThemeConfig().shadow
  }
  
  private readonly themes: ThemesConfig = {
    hellokitty: {
      name: 'HelloKitty',
      type: 'hellokitty',
      colors: {
        PRIMARY: '#FF91A4',
        PRIMARY_LIGHT: '#FFB4C4',
        PRIMARY_DARK: '#E67A8A',
        SECONDARY: '#FFB6C1',
        SECONDARY_LIGHT: '#FFE4EC',
        SECONDARY_DARK: '#FF8599',
        BACKGROUND: '#FFFBFC',
        CARD_BG: '#FFFFFF',
        TEXT_PRIMARY: '#4A4A4A',
        TEXT_SECONDARY: '#9B9B9B',
        TEXT_LIGHT: '#FFFFFF',
        SUCCESS: '#A8E6CF',
        WARNING: '#FFD3B6',
        ERROR: '#FFAAA5',
        INFO: '#B5EAD7',
        BORDER: '#E5E5E5',
        BG: '#FFFBFC',
        MACARON_PINK: '#FF91A4',
        MACARON_PEACH: '#FFDAB9',
        MACARON_MINT: '#98D8C8',
        MACARON_LAVENDER: '#E6E6FA',
        MACARON_BLUE: '#B0E0E6',
        MACARON_YELLOW: '#FFFACD',
        MACARON_CORAL: '#FF91A4',
      },
      radius: {
        SMALL: 12,
        MEDIUM: 20,
        LARGE: 28,
        XLARGE: 36,
      },
      shadow: {
        SMALL: {
          radius: 6,
          color: '#2AFF69B4',
          offsetX: 0,
          offsetY: 3
        },
        MEDIUM: {
          radius: 10,
          color: '#2AFF69B4',
          offsetX: 0,
          offsetY: 5
        },
        LARGE: {
          radius: 14,
          color: '#2AFF69B4',
          offsetX: 0,
          offsetY: 7
        }
      }
    },
    shinchan: {
      name: '蜡笔小新',
      type: 'shinchan',
      colors: {
        PRIMARY: '#87CEEB',
        PRIMARY_LIGHT: '#B8E4F0',
        PRIMARY_DARK: '#5BA8C7',
        SECONDARY: '#FFD3A8',
        SECONDARY_LIGHT: '#FFF0E0',
        SECONDARY_DARK: '#E5B78F',
        BACKGROUND: '#F0FFFF',
        CARD_BG: '#FFFFFF',
        TEXT_PRIMARY: '#4A4A4A',
        TEXT_SECONDARY: '#9B9B9B',
        TEXT_LIGHT: '#FFFFFF',
        SUCCESS: '#A8E6CF',
        WARNING: '#F7D8A0',
        ERROR: '#EDABA2',
        INFO: '#87CEEB',
        BORDER: '#E5E5E5',
        BG: '#F0FFFF',
        MACARON_PINK: '#FFB6C1',
        MACARON_PEACH: '#FFDAB9',
        MACARON_MINT: '#98D8C8',
        MACARON_LAVENDER: '#E6E6FA',
        MACARON_BLUE: '#87CEEB',
        MACARON_YELLOW: '#FFF0C0',
        MACARON_CORAL: '#FFB6C1',
      },
      radius: {
        SMALL: 8,
        MEDIUM: 12,
        LARGE: 18,
        XLARGE: 24,
      },
      shadow: {
        SMALL: {
          radius: 4,
          color: '#2A87CEEB',
          offsetX: 0,
          offsetY: 2
        },
        MEDIUM: {
          radius: 8,
          color: '#2A87CEEB',
          offsetX: 0,
          offsetY: 4
        },
        LARGE: {
          radius: 12,
          color: '#2A87CEEB',
          offsetX: 0,
          offsetY: 6
        }
      }
    }
  }
  
  toggleTheme(): ThemeType {
    this._currentTheme = this._currentTheme === 'hellokitty' ? 'shinchan' : 'hellokitty'
    return this._currentTheme
  }
  
  setTheme(type: ThemeType): void {
    this._currentTheme = type
  }
  
  getThemeName(): string {
    if (this._currentTheme === 'hellokitty') {
      return this.themes.hellokitty.name
    } else {
      return this.themes.shinchan.name
    }
  }
}
