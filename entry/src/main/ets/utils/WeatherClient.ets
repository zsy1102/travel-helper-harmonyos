/**
 * 🌤️ 实时天气查询客户端
 * ✅ 数据源：Open-Meteo 免费天气 API（全球通用，无需 API Key，完全免费）
 * ✅ 功能：城市名 → 实时天气 + 未来 7 天预报 + 穿衣/出行建议
 * ✅ 兼容：ArkTS Strict 严格模式，所有接口显式定义，零 any
 *
 * API 文档：
 *   - 地理编码（城市→经纬度）：https://geocoding-api.open-meteo.com/v1/search
 *   - 天气查询：https://api.open-meteo.com/v1/forecast
 */

import http from '@ohos.net.http'

// ============================================================
// 🔹 一、接口定义
// ============================================================

/** 地理编码结果 */
interface GeoResult {
  id: number
  name: string
  latitude: number
  longitude: number
  country: string
  admin1?: string
  timezone?: string
}
interface GeoResponse {
  results?: GeoResult[]
  generationtime_ms?: number
}

/** 当前天气 */
export interface WeatherCurrent {
  temperature: number         // 摄氏度
  feelsLike: number           // 体感温度
  humidity: number            // 相对湿度 %
  windSpeed: number           // 风速 km/h
  weatherCode: number         // WMO 天气代码
  weatherText: string         // 转成中文描述
  weatherEmoji: string        // 转成 emoji
}

/** 单日预报 */
export interface WeatherDay {
  date: string                // YYYY-MM-DD
  weekday: string             // 周X
  tempMax: number             // 最高温 ℃
  tempMin: number             // 最低温 ℃
  weatherCode: number
  weatherText: string
  weatherEmoji: string
  precipitation: number       // 累计降水 mm
  rainProb: number            // 降水概率 %
}

/** 天气完整结果 */
export interface WeatherReport {
  ok: boolean
  cityName: string            // 实际命中的城市名
  region: string              // 国家·省份
  timezone: string
  current: WeatherCurrent
  forecast: WeatherDay[]      // 今天起 7 天
  error?: string              // 失败时的错误说明（仅开发者用，不直接显示给用户）
}

// ============================================================
// 🔹 二、WMO 天气代码 → 中文描述 + emoji 映射表
//    参考：https://open-meteo.com/en/docs (Weather codes)
// ============================================================
const CODE_MAP: Record<number, [string, string]> = {
  0: ['晴', '☀️'],
  1: ['大部晴朗', '🌤️'],
  2: ['局部多云', '⛅'],
  3: ['阴', '☁️'],
  45: ['雾', '🌫️'],
  48: ['冻雾', '🌫️'],
  51: ['小毛毛雨', '🌦️'],
  53: ['中毛毛雨', '🌦️'],
  55: ['大毛毛雨', '🌧️'],
  56: ['冻毛毛雨', '🌨️'],
  57: ['强冻毛毛雨', '🌨️'],
  61: ['小雨', '🌧️'],
  63: ['中雨', '🌧️'],
  65: ['大雨', '⛈️'],
  66: ['冻雨', '🌨️'],
  67: ['强冻雨', '🌨️'],
  71: ['小雪', '🌨️'],
  73: ['中雪', '❄️'],
  75: ['大雪', '❄️'],
  77: ['雪粒', '🌨️'],
  80: ['局部阵雨', '🌦️'],
  81: ['中阵雨', '🌧️'],
  82: ['暴雨', '⛈️'],
  85: ['阵雪', '🌨️'],
  86: ['强阵雪', '❄️'],
  95: ['雷阵雨', '⛈️'],
  96: ['雷阵雨伴冰雹', '⛈️'],
  99: ['强雷暴伴大冰雹', '⛈️']
}

function codeToText(code: number): string {
  const pair: [string, string] | undefined = CODE_MAP[code]
  return pair !== undefined ? pair[0] : '未知'
}
function codeToEmoji(code: number): string {
  const pair: [string, string] | undefined = CODE_MAP[code]
  return pair !== undefined ? pair[1] : '🌈'
}

/** 数字星期 → 中文星期 */
const WEEKDAY_MAP: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六']

// ============================================================
// 🔹 三、HTTP 响应解析辅助
// ============================================================
interface ForecastCurrentRaw {
  temperature_2m: number
  apparent_temperature: number
  relative_humidity_2m: number
  wind_speed_10m: number
  weather_code: number
  time: string
}
interface ForecastDailyRaw {
  time: string[]
  weather_code: number[]
  temperature_2m_max: number[]
  temperature_2m_min: number[]
  precipitation_sum: number[]
  precipitation_probability_max: number[]
}
interface ForecastResponse {
  current?: ForecastCurrentRaw
  daily?: ForecastDailyRaw
  timezone?: string
  error?: boolean
  reason?: string
}

// 避免 any：JSON.parse 后的空对象接口
interface EmptyWeatherObj {}

function parseWeatherJSONSafe<T>(raw: string): T {
  try {
    const obj: Object = JSON.parse(raw) as Object
    return obj as T
  } catch (e) {
    const empty: EmptyWeatherObj = {}
    return empty as T
  }
}

function safeStr(v: Object | null | undefined): string {
  if (v === null || v === undefined) return ''
  return String(v)
}
function safeNum(v: Object | null | undefined, def: number): number {
  if (v === null || v === undefined) return def
  const n: number = Number(v)
  return isNaN(n) ? def : n
}

// ============================================================
// 🔹 四、单例实现
// ============================================================
export class WeatherClient {
  private static instance: WeatherClient
  private constructor() {}
  static getInstance(): WeatherClient {
    if (!WeatherClient.instance) {
      WeatherClient.instance = new WeatherClient()
    }
    return WeatherClient.instance
  }

  // ==========================================================
  // 🚀 主入口：传入城市名 + 可选国家代码，返回完整天气报告
  // ==========================================================
  async queryWeather(cityRaw: string, countryCode: string = 'CN'): Promise<WeatherReport> {
    const city: string = (cityRaw || '').trim()
    if (city.length === 0) {
      return this._failReport('城市名为空')
    }
    try {
      // Step 1: 地理编码（城市名 → 经纬度）
      const geo: GeoResult | null = await this._geocode(city, countryCode)
      if (geo === null) {
        return this._failReport('未找到城市：' + city)
      }
      // Step 2: 用经纬度查天气
      const report: WeatherReport = await this._queryByLatLon(geo)
      return report
    } catch (rawErr) {
      let msg: string = '未知异常'
      try {
        if (rawErr instanceof Error) msg = rawErr.message
        else {
          const rec: Record<string, Object> = rawErr as Record<string, Object>
          if (rec.message !== undefined && rec.message !== null) msg = String(rec.message)
          else if (rec.code !== undefined && rec.code !== null) msg = '错误码=' + String(rec.code)
        }
      } catch (_e) {
        // 忽略
      }
      console.error('[WeatherClient] queryWeather 异常：' + msg)
      return this._failReport(msg)
    }
  }

  // ==========================================================
  // 🧠 根据天气 + 温度生成穿衣/出行建议
  // ==========================================================
  buildAdvice(report: WeatherReport): string {
    if (!report.ok) {
      return '天气数据暂时无法获取，建议出发前打开天气 APP 确认一下哦～'
    }
    const cur: WeatherCurrent = report.current
    const city: string = report.cityName
    const today: WeatherDay | null = report.forecast.length > 0 ? report.forecast[0] : null
    const t: number = cur.temperature
    const lines: string[] = []

    // 1) 基础总结
    const rainTip: string = today !== null && today.rainProb >= 50 ? `，今天降水概率 ${today.rainProb}%` : ''
    lines.push(`📍 ${report.region}${city} · 实时天气：${cur.weatherEmoji} ${cur.weatherText} ${t.toFixed(1)}℃（体感 ${cur.feelsLike.toFixed(1)}℃）${rainTip}`)
    lines.push('')

    // 2) 穿衣建议（按温度分档）
    lines.push('👕 穿衣建议：')
    if (t >= 30) {
      lines.push('  · 超热！短袖 + 短裤/裙子 + 凉鞋，一定要带遮阳帽+墨镜+防晒霜 SPF50+')
    } else if (t >= 25) {
      lines.push('  · 较热，短袖 + 薄长裤/七分裤 + 透气运动鞋，带防晒装备')
    } else if (t >= 20) {
      lines.push('  · 舒适温度，长袖 T 恤 + 薄外套 + 长裤，早晚微凉备个开衫')
    } else if (t >= 15) {
      lines.push('  · 微凉，卫衣/针织衫 + 风衣/牛仔外套 + 长裤，怕冷加件薄毛衣')
    } else if (t >= 10) {
      lines.push('  · 偏冷，毛衣 + 厚外套/棉服 + 长裤，带个围巾更保暖')
    } else if (t >= 0) {
      lines.push('  · 寒冷，羽绒服/厚棉服 + 毛衣 + 加绒裤 + 靴子，围巾帽子手套三件套')
    } else {
      lines.push('  · 严寒！厚羽绒服+保暖内衣+雪地靴+暖宝宝，皮肤尽量别裸露在外')
    }

    // 3) 天气相关特殊建议（下雨/下雪/大风/雾霾）
    const wc: number = cur.weatherCode
    if (wc >= 51 && wc <= 67) {
      lines.push('🌧️ 雨天提示：带把结实的雨伞，鞋子要防水，别穿白鞋～')
    } else if (wc >= 71 && wc <= 86) {
      lines.push('❄️ 雪天提示：路面易滑，穿防滑鞋，走路慢一点，注意保暖防冻伤')
    } else if (wc >= 95) {
      lines.push('⛈️ 雷暴提示：尽量待在室内，不要在空旷地方停留，远离大树电线杆')
    } else if (wc === 45 || wc === 48) {
      lines.push('🌫️ 大雾提示：能见度低，出行注意安全，开车开雾灯别开远光')
    }
    if (cur.windSpeed >= 30) {
      lines.push('💨 大风提示：风大到能吹跑帽子！发型已放弃治疗，别站在广告牌/临时搭建物下')
    }
    if (cur.humidity >= 80) {
      lines.push('💧 湿度提示：湿度大+高温=桑拿天，多补水，空调别对着吹～')
    }

    // 4) 未来 3 天气温趋势
    lines.push('')
    lines.push('📅 未来 3 天天气预报：')
    const maxDay: number = Math.min(3, report.forecast.length)
    for (let i = 0; i < maxDay; i++) {
      const d: WeatherDay = report.forecast[i]
      const label: string = i === 0 ? '今天' : (i === 1 ? '明天' : '后天')
      const rainTag: string = d.rainProb >= 50 ? `  🌧️${d.rainProb}%` : ''
      lines.push(`  ${label}(${d.date} ${d.weekday})：${d.weatherEmoji} ${d.weatherText}  ${d.tempMin.toFixed(0)}~${d.tempMax.toFixed(0)}℃${rainTag}`)
    }

    lines.push('')
    lines.push('✅ 数据来源：Open-Meteo 实时天气 · 祝您旅途愉快～🗺️')
    let result: string = ''
    for (let i = 0; i < lines.length; i++) {
      result += lines[i] + '\n'
    }
    return result.trim()
  }

  // ==========================================================
  // 内部：地理编码
  // ==========================================================
  private async _geocode(city: string, countryCode: string): Promise<GeoResult | null> {
    const url: string =
      'https://geocoding-api.open-meteo.com/v1/search' +
      '?name=' + encodeURIComponent(city) +
      '&count=5' +
      '&language=zh' +
      '&format=json'
    const httpRequest = http.createHttp()
    try {
      const resp: http.HttpResponse = await httpRequest.request(url, {
        method: http.RequestMethod.GET,
        connectTimeout: 15000,
        readTimeout: 15000
      })
      httpRequest.destroy()
      if (resp.responseCode !== 200) {
        console.warn('[WeatherClient] 地理编码 HTTP ' + resp.responseCode)
        return null
      }
      const raw: string = String(resp.result || '')
      const data: GeoResponse = parseWeatherJSONSafe<GeoResponse>(raw)
      const list: GeoResult[] = (data && data.results) ? data.results : []
      if (list.length === 0) return null

      // 优先命中和 countryCode 一致的（默认 CN=中国）
      let bestIdx: number = -1
      for (let i = 0; i < list.length; i++) {
        const it: GeoResult = list[i]
        if (safeStr(it.country).indexOf(countryCode) >= 0 ||
            safeStr(it.country).indexOf('China') >= 0 && countryCode === 'CN') {
          bestIdx = i
          break
        }
      }
      if (bestIdx < 0) bestIdx = 0
      return list[bestIdx]
    } catch (err) {
      httpRequest.destroy()
      throw err instanceof Error ? err : new Error(String(err))
    }
  }

  // ==========================================================
  // 内部：按经纬度查天气
  // ==========================================================
  private async _queryByLatLon(geo: GeoResult): Promise<WeatherReport> {
    const url: string =
      'https://api.open-meteo.com/v1/forecast' +
      '?latitude=' + String(geo.latitude) +
      '&longitude=' + String(geo.longitude) +
      '&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m' +
      '&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max' +
      '&timezone=Asia%2FShanghai' +
      '&forecast_days=7'
    const httpRequest = http.createHttp()
    try {
      const resp: http.HttpResponse = await httpRequest.request(url, {
        method: http.RequestMethod.GET,
        connectTimeout: 20000,
        readTimeout: 20000
      })
      httpRequest.destroy()
      if (resp.responseCode !== 200) {
        return this._failReport('天气 HTTP ' + resp.responseCode)
      }
      const raw: string = String(resp.result || '')
      const data: ForecastResponse = parseWeatherJSONSafe<ForecastResponse>(raw)
      if (!data.current || !data.daily) {
        return this._failReport('天气返回字段缺失')
      }
      const curRaw: ForecastCurrentRaw = data.current
      const dailyRaw: ForecastDailyRaw = data.daily

      // 组装当前天气
      const wc: number = safeNum(curRaw.weather_code, 3)
      const current: WeatherCurrent = {
        temperature: safeNum(curRaw.temperature_2m, 25),
        feelsLike: safeNum(curRaw.apparent_temperature, 25),
        humidity: safeNum(curRaw.relative_humidity_2m, 50),
        windSpeed: safeNum(curRaw.wind_speed_10m, 0),
        weatherCode: wc,
        weatherText: codeToText(wc),
        weatherEmoji: codeToEmoji(wc)
      }

      // 组装 7 天预报
      const forecast: WeatherDay[] = []
      const times: string[] = dailyRaw.time ? dailyRaw.time : []
      const len: number = times.length
      for (let i = 0; i < len; i++) {
        const dStr: string = safeStr(times[i])
        const dwc: number = safeNum(dailyRaw.weather_code ? dailyRaw.weather_code[i] : 3, 3)
        const dayDate: Date = new Date(dStr + 'T00:00:00')
        const wIdx: number = isNaN(dayDate.getTime()) ? 0 : dayDate.getDay()
        const day: WeatherDay = {
          date: dStr,
          weekday: WEEKDAY_MAP[wIdx] || '',
          tempMax: safeNum(dailyRaw.temperature_2m_max ? dailyRaw.temperature_2m_max[i] : 28, 28),
          tempMin: safeNum(dailyRaw.temperature_2m_min ? dailyRaw.temperature_2m_min[i] : 20, 20),
          weatherCode: dwc,
          weatherText: codeToText(dwc),
          weatherEmoji: codeToEmoji(dwc),
          precipitation: safeNum(dailyRaw.precipitation_sum ? dailyRaw.precipitation_sum[i] : 0, 0),
          rainProb: safeNum(dailyRaw.precipitation_probability_max ? dailyRaw.precipitation_probability_max[i] : 0, 0)
        }
        forecast.push(day)
      }

      // 组装地区信息
      const regionParts: string[] = []
      const country: string = safeStr(geo.country)
      const admin1: string = geo.admin1 !== undefined && geo.admin1 !== null ? safeStr(geo.admin1) : ''
      if (country.length > 0) regionParts.push(country)
      if (admin1.length > 0) regionParts.push(admin1)

      const report: WeatherReport = {
        ok: true,
        cityName: safeStr(geo.name),
        region: regionParts.length > 0 ? regionParts.join('·') + ' · ' : '',
        timezone: safeStr(data.timezone || geo.timezone || 'Asia/Shanghai'),
        current: current,
        forecast: forecast,
        error: undefined
      }
      return report
    } catch (err) {
      httpRequest.destroy()
      throw err instanceof Error ? err : new Error(String(err))
    }
  }

  // ==========================================================
  // 内部：失败报告
  // ==========================================================
  private _failReport(reason: string): WeatherReport {
    const emptyCurrent: WeatherCurrent = {
      temperature: 0, feelsLike: 0, humidity: 0, windSpeed: 0,
      weatherCode: 0, weatherText: '无数据', weatherEmoji: '🌈'
    }
    return {
      ok: false,
      cityName: '',
      region: '',
      timezone: 'Asia/Shanghai',
      current: emptyCurrent,
      forecast: [],
      error: reason
    }
  }
}
