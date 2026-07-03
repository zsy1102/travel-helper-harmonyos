/**
 * 数据持久化存储工具
 */
import preferences from '@ohos.data.preferences'
import { Itinerary, Bill, LuggageItem, Attraction, Photo, MoodDiary } from '../models/index'
import { saveListToPrefs, loadListFromPrefs, ISerializableModelConstructor } from './StorageHelper'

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
    await saveListToPrefs(this.preferences, 'itineraries', itineraries)
  }

  async getItineraries(): Promise<Itinerary[]> {
    return await loadListFromPrefs(this.preferences, 'itineraries', Itinerary as ISerializableModelConstructor<Itinerary>)
  }
  
  async saveBills(bills: Bill[]): Promise<void> {
    await saveListToPrefs(this.preferences, 'bills', bills)
  }

  async getBills(): Promise<Bill[]> {
    return await loadListFromPrefs(this.preferences, 'bills', Bill as ISerializableModelConstructor<Bill>)
  }
  
  async saveLuggageItems(items: LuggageItem[]): Promise<void> {
    await saveListToPrefs(this.preferences, 'luggageItems', items)
  }

  async getLuggageItems(): Promise<LuggageItem[]> {
    return await loadListFromPrefs(this.preferences, 'luggageItems', LuggageItem as ISerializableModelConstructor<LuggageItem>)
  }
  
  async saveAttractions(attractions: Attraction[]): Promise<void> {
    await saveListToPrefs(this.preferences, 'attractions', attractions)
  }

  async getAttractions(): Promise<Attraction[]> {
    return await loadListFromPrefs(this.preferences, 'attractions', Attraction as ISerializableModelConstructor<Attraction>)
  }
  
  async savePhotos(photos: Photo[]): Promise<void> {
    await saveListToPrefs(this.preferences, 'photos', photos)
  }

  async getPhotos(): Promise<Photo[]> {
    return await loadListFromPrefs(this.preferences, 'photos', Photo as ISerializableModelConstructor<Photo>)
  }
  
  async saveDiaries(diaries: MoodDiary[]): Promise<void> {
    await saveListToPrefs(this.preferences, 'diaries', diaries)
  }

  async getDiaries(): Promise<MoodDiary[]> {
    return await loadListFromPrefs(this.preferences, 'diaries', MoodDiary as ISerializableModelConstructor<MoodDiary>)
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
