import { IdGenerator } from '../utils/index'

/**
 * 行程数据模型
 */
@Observed
export class Itinerary {
  id: string = ''
  title: string = ''
  destination: string = ''
  startDate: string = ''
  endDate: string = ''
  description: string = ''
  coverImage: string = ''
  createdAt: number = Date.now()
  updatedAt: number = Date.now()
  
  constructor(
    id: string = '',
    title: string = '',
    destination: string = '',
    startDate: string = '',
    endDate: string = '',
    description: string = '',
    coverImage: string = ''
  ) {
    this.id = id || IdGenerator.generate(IdGenerator.PREFIX_ITINERARY)
    this.title = title
    this.destination = destination
    this.startDate = startDate
    this.endDate = endDate
    this.description = description
    this.coverImage = coverImage
  }
  
  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      title: this.title,
      destination: this.destination,
      startDate: this.startDate,
      endDate: this.endDate,
      description: this.description,
      coverImage: this.coverImage,
      createdAt: this.createdAt,
      updatedAt: this.updatedAt
    })
  }
  
  static fromJSON(json: string): Itinerary {
    const obj: Record<string, Object> = JSON.parse(json)
    const itinerary = new Itinerary()
    itinerary.id = obj['id'] as string
    itinerary.title = obj['title'] as string
    itinerary.destination = obj['destination'] as string
    itinerary.startDate = obj['startDate'] as string
    itinerary.endDate = obj['endDate'] as string
    itinerary.description = obj['description'] as string
    itinerary.coverImage = obj['coverImage'] as string
    itinerary.createdAt = obj['createdAt'] as number
    itinerary.updatedAt = obj['updatedAt'] as number
    return itinerary
  }
}
