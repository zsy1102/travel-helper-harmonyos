/**
 * 存储辅助工具 - 为 DataStorage 提供通用的列表序列化/反序列化能力
 * 消除各模型 saveXxx/getXxx 方法中重复的 JSON.stringify/parse + try/catch 模式
 */
import preferences from '@ohos.data.preferences'
import { safeParseStringArray, safeErrMsg } from './CommonUtil'

/**
 * 模型类需要实现的可序列化接口
 * 任何能被 StorageHelper 保存/读取的模型都需要：
 * 1. 实例方法 toJSON(): string - 将实例转为 JSON 字符串
 * 2. 静态方法 fromJSON(json: string): T - 从 JSON 字符串还原实例
 */
export interface ISerializableModel<T> {
  toJSON(): string
}

export interface ISerializableModelConstructor<T> {
  fromJSON(json: string): T
}

/**
 * 将模型数组序列化为可存储的字符串数组（每项对应一个模型 toJSON 字符串）
 */
export function serializeList<T extends ISerializableModel<T>>(list: T[]): string {
  const items: string[] = list.map((item: T) => item.toJSON())
  return JSON.stringify(items)
}

/**
 * 从存储的字符串还原模型数组
 * @param data preferences.get 返回的字符串（期望是 JSON.stringify 后的字符串数组）
 * @param ctor 模型类构造器，需要有静态 fromJSON 方法
 */
export function deserializeList<T>(data: string, ctor: ISerializableModelConstructor<T>): T[] {
  if (!data || data.length === 0) {
    return []
  }
  try {
    const items: string[] = safeParseStringArray(data)
    return items.map((itemStr: string) => ctor.fromJSON(itemStr))
  } catch (e) {
    console.error('[StorageHelper] deserializeList failed:', safeErrMsg(e))
    return []
  }
}

/**
 * 通用的"保存模型数组"到 preferences
 * 封装了 put + flush + 错误处理
 */
export async function saveListToPrefs<T extends ISerializableModel<T>>(
  prefs: preferences.Preferences | null,
  key: string,
  list: T[]
): Promise<void> {
  if (!prefs) return
  try {
    await prefs.put(key, serializeList(list))
    await prefs.flush()
  } catch (e) {
    console.error('[StorageHelper] saveListToPrefs key=' + key + ' failed:', safeErrMsg(e))
  }
}

/**
 * 通用的"从 preferences 读取模型数组"
 * 封装了 get + parse + 错误处理 + 默认返回 []
 */
export async function loadListFromPrefs<T>(
  prefs: preferences.Preferences | null,
  key: string,
  ctor: ISerializableModelConstructor<T>
): Promise<T[]> {
  if (!prefs) return []
  try {
    const data: string = await prefs.get(key, '[]') as string
    return deserializeList<T>(data, ctor)
  } catch (e) {
    console.error('[StorageHelper] loadListFromPrefs key=' + key + ' failed:', safeErrMsg(e))
    return []
  }
}
