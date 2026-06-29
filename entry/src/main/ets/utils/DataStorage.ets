/**
 * 数据持久化存储工具
 */
import preferences from '@ohos.data.preferences'
import { Itinerary, Bill, LuggageItem, Attraction, Photo, MoodDiary } from '../models/index'

export class DataStorage {
  private static instance: DataStorage
  private preferences: preferences.Preferences | null = null
  private context: Context | null = null
  
  private constructor() {}
  
  static getInstance(): DataStorage {
    if (!DataStorage.instance) {
      DataStorage.instance = new DataStorage()
    }
    return DataStorage.instance
  }
  
  async init(context: Context): Promise<void> {
    this.context = context
    try {
      this.preferences = await preferences.getPreferences(context, 'travel_planner_data')
    } catch (error) {
      console.error('DataStorage init failed:', error)
    }
  }
  
  async saveItineraries(itineraries: Itinerary[]): Promise<void> {
    if (!this.preferences) return
    const data = itineraries.map(item => item.toJSON())
    await this.preferences.put('itineraries', JSON.stringify(data))
    await this.preferences.flush()
  }
  
  async getItineraries(): Promise<Itinerary[]> {
    if (!this.preferences) return []
    try {
      const data = await this.preferences.get('itineraries', '[]') as string
      const items: string[] = JSON.parse(data)
      return items.map((item: string) => Itinerary.fromJSON(item))
    } catch (error) {
      return []
    }
  }
  
  async saveBills(bills: Bill[]): Promise<void> {
    if (!this.preferences) return
    const data = bills.map(item => item.toJSON())
    await this.preferences.put('bills', JSON.stringify(data))
    await this.preferences.flush()
  }
  
  async getBills(): Promise<Bill[]> {
    if (!this.preferences) return []
    try {
      const data = await this.preferences.get('bills', '[]') as string
      const items: string[] = JSON.parse(data)
      return items.map((item: string) => Bill.fromJSON(item))
    } catch (error) {
      return []
    }
  }
  
  async saveLuggageItems(items: LuggageItem[]): Promise<void> {
    if (!this.preferences) return
    const data = items.map(item => item.toJSON())
    await this.preferences.put('luggageItems', JSON.stringify(data))
    await this.preferences.flush()
  }
  
  async getLuggageItems(): Promise<LuggageItem[]> {
    if (!this.preferences) return []
    try {
      const data = await this.preferences.get('luggageItems', '[]') as string
      const items: string[] = JSON.parse(data)
      return items.map((item: string) => LuggageItem.fromJSON(item))
    } catch (error) {
      return []
    }
  }
  
  async saveAttractions(attractions: Attraction[]): Promise<void> {
    if (!this.preferences) return
    const data = attractions.map(item => item.toJSON())
    await this.preferences.put('attractions', JSON.stringify(data))
    await this.preferences.flush()
  }
  
  async getAttractions(): Promise<Attraction[]> {
    if (!this.preferences) return []
    try {
      const data = await this.preferences.get('attractions', '[]') as string
      const items: string[] = JSON.parse(data)
      return items.map((item: string) => Attraction.fromJSON(item))
    } catch (error) {
      return []
    }
  }
  
  async savePhotos(photos: Photo[]): Promise<void> {
    if (!this.preferences) return
    const data = photos.map(item => item.toJSON())
    await this.preferences.put('photos', JSON.stringify(data))
    await this.preferences.flush()
  }
  
  async getPhotos(): Promise<Photo[]> {
    if (!this.preferences) return []
    try {
      const data = await this.preferences.get('photos', '[]') as string
      const items: string[] = JSON.parse(data)
      return items.map((item: string) => Photo.fromJSON(item))
    } catch (error) {
      return []
    }
  }
  
  async saveDiaries(diaries: MoodDiary[]): Promise<void> {
    if (!this.preferences) return
    const data = diaries.map(item => item.toJSON())
    await this.preferences.put('diaries', JSON.stringify(data))
    await this.preferences.flush()
  }
  
  async getDiaries(): Promise<MoodDiary[]> {
    if (!this.preferences) return []
    try {
      const data = await this.preferences.get('diaries', '[]') as string
      const items: string[] = JSON.parse(data)
      return items.map((item: string) => MoodDiary.fromJSON(item))
    } catch (error) {
      return []
    }
  }
  
  async saveTheme(theme: string): Promise<void> {
    if (!this.preferences) return
    await this.preferences.put('currentTheme', theme)
    await this.preferences.flush()
  }
  
  async getTheme(): Promise<string> {
    if (!this.preferences) return 'hellokitty'
    try {
      return await this.preferences.get('currentTheme', 'hellokitty') as string
    } catch (error) {
      return 'hellokitty'
    }
  }
  
  async saveSeniorMode(isSenior: boolean): Promise<void> {
    if (!this.preferences) return
    await this.preferences.put('isSeniorMode', isSenior)
    await this.preferences.flush()
  }
  
  async getSeniorMode(): Promise<boolean> {
    if (!this.preferences) return false
    try {
      return await this.preferences.get('isSeniorMode', false) as boolean
    } catch (error) {
      return false
    }
  }
  
  // 静态方法 - 便捷调用
  static async init(context: Context): Promise<void> {
    await DataStorage.getInstance().init(context)
  }
  
  static async getPreference(key: string): Promise<string> {
    const instance = DataStorage.getInstance()
    if (!instance.preferences) return ''
    try {
      return await instance.preferences.get(key, '') as string
    } catch (error) {
      return ''
    }
  }
  
  static async setPreference(key: string, value: string): Promise<void> {
    const instance = DataStorage.getInstance()
    if (!instance.preferences) return
    try {
      await instance.preferences.put(key, value)
      await instance.preferences.flush()
    } catch (error) {
      console.error('setPreference failed:', error)
    }
  }
}
