/**
 * 足迹城市模型
 */
@Observed
export class FootprintCity {
  id: string = ''
  name: string = ''
  province: string = ''
  country: string = '中国'
  latitude: number = 0
  longitude: number = 0
  visitedAt: number = 0 // 0表示未访问
  visitCount: number = 0
  itineraryId: string = ''
  emoji: string = '📍'
  createdAt: number = Date.now()

  constructor(
    id: string = '',
    name: string = '',
    province: string = '',
    latitude: number = 0,
    longitude: number = 0,
    emoji: string = '📍'
  ) {
    this.id = id || this.generateId()
    this.name = name
    this.province = province
    this.latitude = latitude
    this.longitude = longitude
    this.emoji = emoji
  }

  private generateId(): string {
    return 'footprint_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }

  isVisited(): boolean {
    return this.visitedAt > 0
  }

  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      name: this.name,
      province: this.province,
      country: this.country,
      latitude: this.latitude,
      longitude: this.longitude,
      visitedAt: this.visitedAt,
      visitCount: this.visitCount,
      itineraryId: this.itineraryId,
      emoji: this.emoji,
      createdAt: this.createdAt
    })
  }

  static fromJSON(json: string): FootprintCity {
    const obj: Record<string, Object> = JSON.parse(json)
    const city = new FootprintCity()
    city.id = obj['id'] as string
    city.name = obj['name'] as string
    city.province = obj['province'] as string
    city.country = obj['country'] as string
    city.latitude = obj['latitude'] as number
    city.longitude = obj['longitude'] as number
    city.visitedAt = obj['visitedAt'] as number
    city.visitCount = obj['visitCount'] as number
    city.itineraryId = obj['itineraryId'] as string
    city.emoji = obj['emoji'] as string
    city.createdAt = obj['createdAt'] as number
    return city
  }
}

/**
 * 足迹报告
 */
export class FootprintReport {
  totalCities: number = 0
  visitedCities: number = 0
  totalProvinces: number = 0
  visitedProvinces: number = 0
  totalCountries: number = 0
  visitedCountries: number = 0
  mostVisitedCity: string = ''
  lastVisitedCity: string = ''
  firstVisitDate: string = ''
  totalTravelDays: number = 0

  constructor() {}
}