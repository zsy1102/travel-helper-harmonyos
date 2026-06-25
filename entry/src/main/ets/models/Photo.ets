/**
 * 照片数据模型
 */
@Observed
export class Photo {
  id: string = ''
  itineraryId: string = ''
  uri: string = ''
  note: string = ''
  date: string = ''
  width: number = 0
  height: number = 0
  createdAt: number = Date.now()
  
  constructor(
    id: string = '',
    itineraryId: string = '',
    uri: string = '',
    note: string = '',
    date: string = '',
    width: number = 0,
    height: number = 0
  ) {
    this.id = id || this.generateId()
    this.itineraryId = itineraryId
    this.uri = uri
    this.note = note
    this.date = date
    this.width = width
    this.height = height
  }
  
  private generateId(): string {
    return 'photo_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }
  
  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      itineraryId: this.itineraryId,
      uri: this.uri,
      note: this.note,
      date: this.date,
      width: this.width,
      height: this.height,
      createdAt: this.createdAt
    })
  }
  
  static fromJSON(json: string): Photo {
    const obj: Record<string, Object> = JSON.parse(json)
    const photo = new Photo()
    photo.id = obj['id'] as string
    photo.itineraryId = obj['itineraryId'] as string
    photo.uri = obj['uri'] as string
    photo.note = obj['note'] as string
    photo.date = obj['date'] as string
    photo.width = obj['width'] as number
    photo.height = obj['height'] as number
    photo.createdAt = obj['createdAt'] as number
    return photo
  }
}
