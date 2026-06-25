/**
 * 景点数据模型
 */
@Observed
export class Attraction {
  id: string = ''
  itineraryId: string = ''
  name: string = ''
  location: string = ''
  description: string = ''
  rating: number = 0
  visitDate: string = ''
  isVisited: boolean = false
  coverImage: string = ''
  note: string = ''
  createdAt: number = Date.now()
  
  constructor(
    id: string = '',
    itineraryId: string = '',
    name: string = '',
    location: string = '',
    description: string = '',
    rating: number = 0,
    visitDate: string = '',
    isVisited: boolean = false,
    coverImage: string = '',
    note: string = ''
  ) {
    this.id = id || this.generateId()
    this.itineraryId = itineraryId
    this.name = name
    this.location = location
    this.description = description
    this.rating = rating
    this.visitDate = visitDate
    this.isVisited = isVisited
    this.coverImage = coverImage
    this.note = note
  }
  
  private generateId(): string {
    return 'attraction_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }
  
  getRatingStars(): string {
    const fullStars = Math.floor(this.rating)
    const hasHalfStar = this.rating % 1 >= 0.5
    let stars = '⭐'.repeat(fullStars)
    if (hasHalfStar) {
      stars += '✨'
    }
    return stars + '☆'.repeat(5 - Math.ceil(this.rating))
  }
  
  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      itineraryId: this.itineraryId,
      name: this.name,
      location: this.location,
      description: this.description,
      rating: this.rating,
      visitDate: this.visitDate,
      isVisited: this.isVisited,
      coverImage: this.coverImage,
      note: this.note,
      createdAt: this.createdAt
    })
  }
  
  static fromJSON(json: string): Attraction {
    const obj: Record<string, Object> = JSON.parse(json)
    const attraction = new Attraction()
    attraction.id = obj['id'] as string
    attraction.name = obj['name'] as string
    attraction.itineraryId = obj['itineraryId'] as string
    attraction.location = obj['location'] as string
    attraction.description = obj['description'] as string
    attraction.rating = obj['rating'] as number
    attraction.visitDate = obj['visitDate'] as string
    attraction.isVisited = obj['isVisited'] as boolean
    attraction.coverImage = obj['coverImage'] as string
    attraction.note = obj['note'] as string
    attraction.createdAt = obj['createdAt'] as number
    return attraction
  }
}
