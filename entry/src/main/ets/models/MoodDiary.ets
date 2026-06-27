/**
 * 心情日记模型
 */
@Observed
export class MoodDiary {
  id: string = ''
  itineraryId: string = ''
  date: string = ''
  mood: 'happy' | 'excited' | 'relaxed' | 'tired' | 'sad' | 'neutral' = 'happy'
  emoji: string = '😊'
  content: string = ''
  photos: string[] = []
  location: string = ''
  createdAt: number = Date.now()
  updatedAt: number = Date.now()

  constructor(
    id: string = '',
    itineraryId: string = '',
    date: string = '',
    mood: 'happy' | 'excited' | 'relaxed' | 'tired' | 'sad' | 'neutral' = 'happy'
  ) {
    this.id = id || this.generateId()
    this.itineraryId = itineraryId
    this.date = date
    this.mood = mood
    this.emoji = this.getMoodEmoji(mood)
  }

  private generateId(): string {
    return 'mooddiary_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9)
  }

  getMoodEmoji(mood: string): string {
    const emojiMap: Record<string, string> = {
      'happy': '😊',
      'excited': '🎉',
      'relaxed': '😌',
      'tired': '😴',
      'sad': '😢',
      'neutral': '😐'
    }
    return emojiMap[mood] || '😊'
  }

  getMoodName(): string {
    const nameMap: Record<string, string> = {
      'happy': '开心',
      'excited': '兴奋',
      'relaxed': '放松',
      'tired': '疲惫',
      'sad': '难过',
      'neutral': '平静'
    }
    return nameMap[this.mood] || '开心'
  }

  toJSON(): string {
    return JSON.stringify({
      id: this.id,
      itineraryId: this.itineraryId,
      date: this.date,
      mood: this.mood,
      emoji: this.emoji,
      content: this.content,
      photos: this.photos,
      location: this.location,
      createdAt: this.createdAt,
      updatedAt: this.updatedAt
    })
  }

  static fromJSON(json: string): MoodDiary {
    const obj: Record<string, Object> = JSON.parse(json)
    const diary = new MoodDiary()
    diary.id = obj['id'] as string
    diary.itineraryId = obj['itineraryId'] as string
    diary.date = obj['date'] as string
    diary.mood = obj['mood'] as 'happy' | 'excited' | 'relaxed' | 'tired' | 'sad' | 'neutral'
    diary.emoji = obj['emoji'] as string
    diary.content = obj['content'] as string
    diary.photos = obj['photos'] as string[]
    diary.location = obj['location'] as string
    diary.createdAt = obj['createdAt'] as number
    diary.updatedAt = obj['updatedAt'] as number
    return diary
  }
}