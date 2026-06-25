/**
 * 日期工具类
 */
export class DateUtil {
  static formatDate(timestamp: number): string {
    const date = new Date(timestamp)
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, '0')
    const day = String(date.getDate()).padStart(2, '0')
    return `${year}-${month}-${day}`
  }
  
  static formatDateTime(timestamp: number): string {
    const date = new Date(timestamp)
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, '0')
    const day = String(date.getDate()).padStart(2, '0')
    const hour = String(date.getHours()).padStart(2, '0')
    const minute = String(date.getMinutes()).padStart(2, '0')
    return `${year}-${month}-${day} ${hour}:${minute}`
  }
  
  static getDaysBetween(startDate: string, endDate: string): number {
    const start = new Date(startDate).getTime()
    const end = new Date(endDate).getTime()
    return Math.ceil((end - start) / (1000 * 60 * 60 * 24)) + 1
  }
  
  static getCurrentDate(): string {
    return DateUtil.formatDate(Date.now())
  }
  
  static getCurrentDateTime(): string {
    return DateUtil.formatDateTime(Date.now())
  }
}
