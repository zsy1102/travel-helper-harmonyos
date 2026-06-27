/**
 * 印章模型 - 用于打卡收集
 */
@Observed
export class Stamp {
  id: string = ''
  name: string = ''
  city: string = ''
  location: string = ''
  theme: 'hellokitty' | 'shinchan' = 'hellokitty'
  emoji: string = '⭐'
  collectedAt: number = 0 // 0表示未收集
  collectedLocation: string = '' // 收集时的位置
  imageUrl: string = ''
  createdAt: number = Date.now()

  constructor(
    id: string = '',
    name: string = '',
    city: string = '',
    location: string = '',
    theme: 'hellokitty' | 'shinchan' = 'hellokitty',
    emoji: string = '⭐'
  ) {
    this.id = id || this.generateId()
    this.name = name
    this.city = city
    this.location = location
    this.theme = theme
    this.emoji = emoji
  }

  private generateId(): string {
    return 'stamp_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }

  isCollected(): boolean {
    return this.collectedAt > 0
  }

  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      name: this.name,
      city: this.city,
      location: this.location,
      theme: this.theme,
      emoji: this.emoji,
      collectedAt: this.collectedAt,
      collectedLocation: this.collectedLocation,
      imageUrl: this.imageUrl,
      createdAt: this.createdAt
    })
  }

  static fromJSON(json: string): Stamp {
    const obj: Record<string, Object> = JSON.parse(json)
    const stamp = new Stamp()
    stamp.id = obj['id'] as string
    stamp.name = obj['name'] as string
    stamp.city = obj['city'] as string
    stamp.location = obj['location'] as string
    stamp.theme = obj['theme'] as 'hellokitty' | 'shinchan'
    stamp.emoji = obj['emoji'] as string
    stamp.collectedAt = obj['collectedAt'] as number
    stamp.collectedLocation = obj['collectedLocation'] as string
    stamp.imageUrl = obj['imageUrl'] as string
    stamp.createdAt = obj['createdAt'] as number
    return stamp
  }
}

/**
 * 成就模型
 */
@Observed
export class Achievement {
  id: string = ''
  name: string = ''
  description: string = ''
  emoji: string = '🏆'
  requirement: number = 0 // 需要收集的印章数量
  unlockedAt: number = 0 // 0表示未解锁
  theme: 'hellokitty' | 'shinchan' = 'hellokitty'
  createdAt: number = Date.now()

  constructor(
    id: string = '',
    name: string = '',
    description: string = '',
    emoji: string = '🏆',
    requirement: number = 0,
    theme: 'hellokitty' | 'shinchan' = 'hellokitty'
  ) {
    this.id = id || this.generateId()
    this.name = name
    this.description = description
    this.emoji = emoji
    this.requirement = requirement
    this.theme = theme
  }

  private generateId(): string {
    return 'achievement_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }

  isUnlocked(): boolean {
    return this.unlockedAt > 0
  }

  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      name: this.name,
      description: this.description,
      emoji: this.emoji,
      requirement: this.requirement,
      unlockedAt: this.unlockedAt,
      theme: this.theme,
      createdAt: this.createdAt
    })
  }

  static fromJSON(json: string): Achievement {
    const obj: Record<string, Object> = JSON.parse(json)
    const achievement = new Achievement()
    achievement.id = obj['id'] as string
    achievement.name = obj['name'] as string
    achievement.description = obj['description'] as string
    achievement.emoji = obj['emoji'] as string
    achievement.requirement = obj['requirement'] as number
    achievement.unlockedAt = obj['unlockedAt'] as number
    achievement.theme = obj['theme'] as 'hellokitty' | 'shinchan'
    achievement.createdAt = obj['createdAt'] as number
    return achievement
  }
}

/**
 * 印章收集册
 */
@Observed
export class StampCollection {
  id: string = ''
  userId: string = ''
  stamps: Stamp[] = []
  achievements: Achievement[] = []
  totalCollected: number = 0
  createdAt: number = Date.now()
  updatedAt: number = Date.now()

  constructor(
    id: string = '',
    userId: string = ''
  ) {
    this.id = id || this.generateId()
    this.userId = userId
  }

  private generateId(): string {
    return 'collection_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }

  addStamp(stamp: Stamp): void {
    this.stamps.push(stamp)
    this.totalCollected = this.stamps.filter(s => s.isCollected()).length
    this.updatedAt = Date.now()
  }

  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      userId: this.userId,
      stamps: this.stamps.map((s: Stamp): Record<string, Object> => JSON.parse(s.toJSON())),
      achievements: this.achievements.map((a: Achievement): Record<string, Object> => JSON.parse(a.toJSON())),
      totalCollected: this.totalCollected,
      createdAt: this.createdAt,
      updatedAt: this.updatedAt
    })
  }

  static fromJSON(json: string): StampCollection {
    const obj: Record<string, Object> = JSON.parse(json)
    const collection = new StampCollection()
    collection.id = obj['id'] as string
    collection.userId = obj['userId'] as string
    collection.totalCollected = obj['totalCollected'] as number
    collection.createdAt = obj['createdAt'] as number
    collection.updatedAt = obj['updatedAt'] as number
    collection.stamps = (obj['stamps'] as Record<string, Object>[]).map(sObj => {
      return Stamp.fromJSON(JSON.stringify(sObj))
    })
    collection.achievements = (obj['achievements'] as Record<string, Object>[]).map(aObj => {
      return Achievement.fromJSON(JSON.stringify(aObj))
    })
    return collection
  }
}