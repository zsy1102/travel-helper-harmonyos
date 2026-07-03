/**
 * 通用工具函数 - 精简版（只保留 StorageHelper 实际用到的 3 个函数）
 */

/**
 * 提取错误信息为人类可读字符串
 * 避免 console.error 直接打印对象得到 [object Object]
 */
export function safeErrMsg(err: Object): string {
  if (err === null || err === undefined) {
    return '未知错误'
  }
  if (typeof err === 'string') {
    return err
  }
  if (err instanceof Error) {
    return err.message || String(err)
  }
  try {
    const msg: string = JSON.stringify(err)
    if (msg && msg !== '{}') {
      return msg
    }
  } catch (_e) {
    // ignore
  }
  return String(err)
}

/**
 * 安全解析 JSON，解析失败返回默认值
 */
export function safeParseJSON<T>(jsonStr: string, defaultValue: T): T {
  try {
    return JSON.parse(jsonStr) as T
  } catch (_e) {
    return defaultValue
  }
}

/**
 * 解析字符串数组 JSON，失败返回空数组
 */
export function safeParseStringArray(jsonStr: string): string[] {
  return safeParseJSON<string[]>(jsonStr, [])
}
