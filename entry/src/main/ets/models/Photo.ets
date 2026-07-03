import { IdGenerator } from '../utils/index'

interface PhotoJson {
  id: string;
  itineraryId: string;
  uri: string;
  note: string;
  date: string;
  width: number;
  height: number;
  createdAt: number;
  tags: string[];
  isFavorite: boolean;
  location: string;
  rotation: number;
  isDeleted: boolean;
  deletedAt: number;
}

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

  tags: string[] = []
  isFavorite: boolean = false
  location: string = ''
  rotation: number = 0

  isDeleted: boolean = false
  deletedAt: number = 0

  constructor(
    id: string = '',
    itineraryId: string = '',
    uri: string = '',
    note: string = '',
    date: string = '',
    width: number = 0,
    height: number = 0,
    tags: string[] = [],
    isFavorite: boolean = false,
    location: string = '',
    rotation: number = 0,
    isDeleted: boolean = false,
    deletedAt: number = 0
  ) {
    this.id = id || IdGenerator.generate(IdGenerator.PREFIX_PHOTO)
    this.itineraryId = itineraryId
    this.uri = uri
    this.note = note
    this.date = date
    this.width = width
    this.height = height
    this.tags = tags
    this.isFavorite = isFavorite
    this.location = location
    this.rotation = rotation
    this.isDeleted = isDeleted
    this.deletedAt = deletedAt
  }

  toJSON(): string {
    const jsonObj: PhotoJson = {
      id: this.id,
      itineraryId: this.itineraryId,
      uri: this.uri,
      note: this.note,
      date: this.date,
      width: this.width,
      height: this.height,
      createdAt: this.createdAt,
      tags: this.tags,
      isFavorite: this.isFavorite,
      location: this.location,
      rotation: this.rotation,
      isDeleted: this.isDeleted,
      deletedAt: this.deletedAt
    }
    return JSON.stringify(jsonObj)
  }

  static fromJSON(json: string): Photo {
    const obj: PhotoJson = JSON.parse(json) as PhotoJson
    const photo: Photo = new Photo()
    photo.id = obj.id
    photo.itineraryId = obj.itineraryId
    photo.uri = obj.uri
    photo.note = obj.note
    photo.date = obj.date
    photo.width = obj.width
    photo.height = obj.height
    photo.createdAt = obj.createdAt
    photo.tags = obj.tags || []
    photo.isFavorite = obj.isFavorite || false
    photo.location = obj.location || ''
    photo.rotation = obj.rotation || 0
    photo.isDeleted = obj.isDeleted || false
    photo.deletedAt = obj.deletedAt || 0
    return photo
  }

  isExpired(): boolean {
    if (!this.isDeleted || this.deletedAt === 0) {
      return false
    }
    const thirtyDays: number = 30 * 24 * 60 * 60 * 1000
    return Date.now() - this.deletedAt > thirtyDays
  }

  getRemainDays(): number {
    if (!this.isDeleted || this.deletedAt === 0) {
      return 0
    }
    const thirtyDays: number = 30 * 24 * 60 * 60 * 1000
    const remain: number = thirtyDays - (Date.now() - this.deletedAt)
    return Math.max(0, Math.ceil(remain / (24 * 60 * 60 * 1000)))
  }

  clone(): Photo {
    return new Photo(
      this.id,
      this.itineraryId,
      this.uri,
      this.note,
      this.date,
      this.width,
      this.height,
      [...this.tags],
      this.isFavorite,
      this.location,
      this.rotation,
      this.isDeleted,
      this.deletedAt
    )
  }
}