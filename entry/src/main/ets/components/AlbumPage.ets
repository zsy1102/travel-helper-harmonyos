import { Photo } from '../models/index'
import { DataStorage, DateUtil, ThemeType } from '../utils/index'
import { Card, CuteButton, CuteInput, EmptyState, ConfirmDialog } from './index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'
import picker from '@ohos.file.picker'
import fs from '@ohos.file.fs'
import image from '@ohos.multimedia.image'

interface PhotoGroup {
  key: string;
  title: string;
  emoji: string;
  photos: Photo[];
}

interface TagItem {
  name: string;
  emoji: string;
}

@Component
export struct AlbumPage {
  @Prop isSeniorMode: boolean = false
  @Prop @Watch('onThemeChange') currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @State private themeRefreshKey: number = 0
  @State photos: Photo[] = []
  @State isEditing: boolean = false
  @State editingItem: Photo | null = null
  @State showPreview: boolean = false
  @State previewPhoto: Photo | null = null
  @State previewIndex: number = 0
  @State formNote: string = ''

  @State isMultiSelectMode: boolean = false
  @State selectedIds: string[] = []

  @State showSearch: boolean = false
  @State searchKeyword: string = ''

  @State isLoading: boolean = true
  @State isRefreshing: boolean = false
  @State photoGroups: PhotoGroup[] = []

  @State groupBy: 'date' | 'location' | 'favorite' = 'date'
  @State showGroupMenu: boolean = false
  @State showOnlyFavorites: boolean = false

  @State showTagDialog: boolean = false
  @State tagEditPhoto: Photo | null = null
  @State formTags: string[] = []
  @State filterTag: string = ''

  @State showTrash: boolean = false
  @State trashPhotos: Photo[] = []
  @State isTrashMultiSelectMode: boolean = false
  @State selectedTrashIds: string[] = []

  private presetTags: TagItem[] = [
    { name: '风景', emoji: '🏞️' },
    { name: '美食', emoji: '🍜' },
    { name: '打卡', emoji: '📸' },
    { name: '人物', emoji: '👥' },
    { name: '住宿', emoji: '🏨' },
    { name: '交通', emoji: '🚗' },
    { name: '购物', emoji: '🎁' },
    { name: '演出', emoji: '🎭' },
  ]

  private dataStorage = DataStorage.getInstance()
  private context: Context | null = null

  batchDeleteDialog: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '移到回收站',
      message: '确定要把选中的照片移到回收站吗？',
      emoji: '🗑️',
      confirmText: '移到回收站',
      cancelText: '取消',
      onConfirm: () => {
        this.batchMoveToTrash()
      }
    }),
    autoCancel: true
  })

  singleDeleteDialog: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '删除照片',
      message: '确定要把这张照片移到回收站吗？',
      emoji: '📷',
      confirmText: '移到回收站',
      cancelText: '取消',
      onConfirm: () => {
        this.moveToTrash()
      }
    }),
    autoCancel: true
  })

  emptyTrashDialog: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '清空回收站',
      message: '清空后照片将无法恢复，确定继续吗？',
      emoji: '⚠️',
      confirmText: '清空',
      cancelText: '取消',
      onConfirm: () => {
        this.emptyTrash()
      }
    }),
    autoCancel: true,
    width: '82%',    // 加宽一点，不再窄

  })
  permanentDeleteDialog: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '永久删除',
      message: '永久删除后无法恢复，确定继续吗？',
      emoji: '⚠️',
      confirmText: '删除',
      cancelText: '取消',
      onConfirm: () => {
        this.batchPermanentDelete()
      }
    }),
    autoCancel: true
  })

  @State deleteItemId: string = ''

  onThemeChange() {
    this.themeRefreshKey++
  }

  async aboutToAppear() {
    this.context = getContext(this) as Context
    try {
      await DataStorage.init(this.context)
    } catch (e) {
      console.error('DataStorage init failed:', e)
    }
    await this.loadData()
  }

  async aboutToReappear() {
    await this.loadData()
  }

  async loadData() {
    this.isLoading = true
    try {
      const data = await this.dataStorage.getPhotos()
      this.photos = [...data]
      this.groupPhotos()
    } catch (error) {
      console.error('Load photos failed:', error)
    } finally {
      this.isLoading = false
    }
  }

  groupPhotos() {
    let targetPhotos = [...this.photos]

    if (this.searchKeyword && this.searchKeyword.trim().length > 0) {
      const keyword = this.searchKeyword.toLowerCase()
      targetPhotos = targetPhotos.filter(photo =>
      (photo.note && photo.note.toLowerCase().includes(keyword)) ||
        (photo.location && photo.location.toLowerCase().includes(keyword)) ||
        (photo.tags && photo.tags.some(t => t.toLowerCase().includes(keyword)))
      )
    }

    if (this.showOnlyFavorites) {
      targetPhotos = targetPhotos.filter(p => p.isFavorite)
    }

    if (this.filterTag) {
      targetPhotos = targetPhotos.filter(p => p.tags && p.tags.includes(this.filterTag))
    }

    targetPhotos.sort((a, b) => {
      return new Date(b.date).getTime() - new Date(a.date).getTime()
    })

    if (this.groupBy === 'date') {
      this.groupByDate(targetPhotos)
    } else if (this.groupBy === 'location') {
      this.groupByLocation(targetPhotos)
    } else if (this.groupBy === 'favorite') {
      this.groupByFavorite(targetPhotos)
    }
  }

  private groupByDate(photos: Photo[]) {
    const groupObj: Record<string, Photo[]> = {}
    for (let i = 0; i < photos.length; i++) {
      const photo = photos[i]
      const key = photo.date || '未知日期'
      if (!groupObj[key]) {
        groupObj[key] = []
      }
      groupObj[key].push(photo)
    }

    const result: PhotoGroup[] = []
    const keys = Object.keys(groupObj)
    for (let i = 0; i < keys.length; i++) {
      result.push({
        key: keys[i],
        title: keys[i],
        emoji: '📅',
        photos: groupObj[keys[i]]
      })
    }
    this.photoGroups = result
  }

  private groupByLocation(photos: Photo[]) {
    const groupObj: Record<string, Photo[]> = {}
    for (let i = 0; i < photos.length; i++) {
      const photo = photos[i]
      const key = photo.location || '📍 未分类'
      if (!groupObj[key]) {
        groupObj[key] = []
      }
      groupObj[key].push(photo)
    }

    const result: PhotoGroup[] = []
    const keys = Object.keys(groupObj)
    for (let i = 0; i < keys.length; i++) {
      result.push({
        key: keys[i],
        title: keys[i],
        emoji: '📍',
        photos: groupObj[keys[i]]
      })
    }
    this.photoGroups = result
  }

  private groupByFavorite(photos: Photo[]) {
    const favs: Photo[] = []
    const others: Photo[] = []
    for (let i = 0; i < photos.length; i++) {
      if (photos[i].isFavorite) {
        favs.push(photos[i])
      } else {
        others.push(photos[i])
      }
    }

    const result: PhotoGroup[] = []
    if (favs.length > 0) {
      result.push({
        key: 'favorites',
        title: '我的收藏',
        emoji: '❤️',
        photos: favs
      })
    }
    if (others.length > 0) {
      result.push({
        key: 'others',
        title: '其他照片',
        emoji: '📷',
        photos: others
      })
    }
    this.photoGroups = result
  }

  async pickPhoto() {
    try {
      const photoSelectOptions = new picker.PhotoSelectOptions()
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE
      photoSelectOptions.maxSelectNumber = 10

      const photoPicker = new picker.PhotoViewPicker()
      const photoSelectResult = await photoPicker.select(photoSelectOptions)

      if (photoSelectResult.photoUris && photoSelectResult.photoUris.length > 0) {
        for (let i = 0; i < photoSelectResult.photoUris.length; i++) {
          await this.savePhotoToSandbox(photoSelectResult.photoUris[i])
        }
        this.loadData()
      }
    } catch (error) {
      console.error('Pick photo failed:', error)
    }
  }

  async savePhotoToSandbox(uri: string) {
    try {
      if (!this.context) return

      const timestamp = Date.now()
      const fileName = `photo_${timestamp}.jpg`
      const sandboxPath = `${this.context.filesDir}/${fileName}`

      const file = fs.openSync(uri, fs.OpenMode.READ_ONLY)
      const stat = fs.statSync(file.fd)
      const buffer = new ArrayBuffer(stat.size)
      fs.readSync(file.fd, buffer)
      fs.closeSync(file)

      const destFile = fs.openSync(sandboxPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY)
      fs.writeSync(destFile.fd, buffer)
      fs.closeSync(destFile)

      const imageSource = image.createImageSource(buffer)
      const imageInfo = await imageSource.getImageInfo()

      const photo = new Photo(
        '', '', sandboxPath, '', DateUtil.getCurrentDate(),
        imageInfo.size.width, imageInfo.size.height,
        [], false, '', 0
      )

      this.photos.push(photo)
      this.dataStorage.savePhotos(this.photos)

    } catch (error) {
      console.error('Save photo to sandbox failed:', error)
    }
  }

  showEditDialog(item: Photo) {
    this.editingItem = item
    this.formNote = item.note || ''
    this.isEditing = true
  }

  resetForm() {
    this.formNote = ''
    this.editingItem = null
    this.isEditing = false
  }

  async saveNote() {
    if (!this.editingItem) {
      this.resetForm()
      return
    }

    const photoId = this.editingItem.id
    const index = this.photos.findIndex(item => item.id === photoId)
    if (index !== -1) {
      const updatedPhoto = new Photo(
        this.photos[index].id,
        this.photos[index].itineraryId,
        this.photos[index].uri,
        this.formNote,
        this.photos[index].date,
        this.photos[index].width,
        this.photos[index].height,
        this.photos[index].tags,
        this.photos[index].isFavorite,
        this.photos[index].location,
        this.photos[index].rotation
      )
      this.photos[index] = updatedPhoto
      this.photos = [...this.photos]

      this.groupPhotos()
      this.dataStorage.savePhotos(this.photos)

      if (this.previewPhoto && this.previewPhoto.id === photoId) {
        this.previewPhoto = updatedPhoto
      }
    }

    this.resetForm()
  }

  async toggleFavorite(photoId: string) {
    const index = this.photos.findIndex(item => item.id === photoId)
    if (index !== -1) {
      const updatedPhoto = new Photo(
        this.photos[index].id,
        this.photos[index].itineraryId,
        this.photos[index].uri,
        this.photos[index].note,
        this.photos[index].date,
        this.photos[index].width,
        this.photos[index].height,
        this.photos[index].tags,
        !this.photos[index].isFavorite,
        this.photos[index].location,
        this.photos[index].rotation
      )
      this.photos[index] = updatedPhoto
      this.photos = [...this.photos]

      this.groupPhotos()
      this.dataStorage.savePhotos(this.photos)

      if (this.previewPhoto && this.previewPhoto.id === photoId) {
        this.previewPhoto = updatedPhoto
      }
    }
  }

  async rotatePhoto(photoId: string) {
    const index = this.photos.findIndex(item => item.id === photoId)
    if (index !== -1) {
      const newRotation = (this.photos[index].rotation + 90) % 360
      const updatedPhoto = new Photo(
        this.photos[index].id,
        this.photos[index].itineraryId,
        this.photos[index].uri,
        this.photos[index].note,
        this.photos[index].date,
        this.photos[index].width,
        this.photos[index].height,
        this.photos[index].tags,
        this.photos[index].isFavorite,
        this.photos[index].location,
        newRotation
      )
      this.photos[index] = updatedPhoto
      this.photos = [...this.photos]

      this.groupPhotos()
      await this.dataStorage.savePhotos(this.photos)

      if (this.previewPhoto && this.previewPhoto.id === photoId) {
        this.previewPhoto = updatedPhoto
      }
    }
  }

  showTagEditDialog(photo: Photo) {
    this.tagEditPhoto = photo
    this.formTags = [...(photo.tags || [])]
    this.showTagDialog = true
  }

  toggleTag(tagName: string) {
    const index = this.formTags.indexOf(tagName)
    if (index > -1) {
      this.formTags.splice(index, 1)
    } else {
      this.formTags.push(tagName)
    }
    this.formTags = [...this.formTags]
  }

  async saveTags() {
    if (!this.tagEditPhoto) {
      this.showTagDialog = false
      return
    }

    const photoId = this.tagEditPhoto.id
    const index = this.photos.findIndex(item => item.id === photoId)
    if (index !== -1) {
      const updatedPhoto = new Photo(
        this.photos[index].id,
        this.photos[index].itineraryId,
        this.photos[index].uri,
        this.photos[index].note,
        this.photos[index].date,
        this.photos[index].width,
        this.photos[index].height,
        [...this.formTags],
        this.photos[index].isFavorite,
        this.photos[index].location,
        this.photos[index].rotation
      )
      this.photos[index] = updatedPhoto
      this.photos = [...this.photos]

      this.groupPhotos()
      this.dataStorage.savePhotos(this.photos)

      if (this.previewPhoto && this.previewPhoto.id === photoId) {
        this.previewPhoto = updatedPhoto
      }
    }

    this.showTagDialog = false
    this.tagEditPhoto = null
  }

  filterByTag(tag: string) {
    if (this.filterTag === tag) {
      this.filterTag = ''
    } else {
      this.filterTag = tag
    }
    this.groupPhotos()
  }

  confirmDelete(id: string) {
    this.deleteItemId = id
    this.moveToTrash()
  }

  async moveToTrash() {
    const photo = this.photos.find(item => item.id === this.deleteItemId)

    this.showPreview = false
    this.previewPhoto = null
    this.previewIndex = 0

    if (photo) {
      this.trashPhotos.push(photo)
      this.photos = this.photos.filter(item => item.id !== this.deleteItemId)
      this.groupPhotos()
      this.photoGroups = [...this.photoGroups]
      this.dataStorage.savePhotos(this.photos)
    }

    this.deleteItemId = ''
  }

  enterMultiSelectMode() {
    this.isMultiSelectMode = true
    this.selectedIds = []
  }

  exitMultiSelectMode() {
    this.isMultiSelectMode = false
    this.selectedIds = []
  }

  toggleSelect(id: string) {
    const index = this.selectedIds.indexOf(id)
    if (index > -1) {
      this.selectedIds.splice(index, 1)
    } else {
      this.selectedIds.push(id)
    }
  }

  isSelected(id: string): boolean {
    return this.selectedIds.indexOf(id) > -1
  }

  selectAll() {
    const allIds: string[] = []
    for (let i = 0; i < this.photoGroups.length; i++) {
      const group = this.photoGroups[i]
      for (let j = 0; j < group.photos.length; j++) {
        if (group.photos[j].id) {
          allIds.push(group.photos[j].id)
        }
      }
    }
    this.selectedIds = allIds
  }

  unselectAll() {
    this.selectedIds = []
  }

  get isAllSelected(): boolean {
    let total = 0
    for (let i = 0; i < this.photoGroups.length; i++) {
      total += this.photoGroups[i].photos.length
    }
    return total > 0 && this.selectedIds.length === total
  }
  confirmBatchDelete() {
    if (this.selectedIds.length === 0) return
    this.batchMoveToTrash()
  }
  async batchMoveToTrash() {
    this.showPreview = false
    this.previewPhoto = null
    this.previewIndex = 0

    for (let i = 0; i < this.selectedIds.length; i++) {
      const id = this.selectedIds[i]
      const photo = this.photos.find(item => item.id === id)
      if (photo) {
        this.trashPhotos.push(photo)
        this.photoGroups = [...this.photoGroups]
      }
    }

    this.photos = this.photos.filter(item => this.selectedIds.indexOf(item.id) === -1)
    this.groupPhotos()
    this.dataStorage.savePhotos(this.photos)

    this.exitMultiSelectMode()
  }

  async restorePhoto(id: string) {
    const photo = this.trashPhotos.find(item => item.id === id)
    if (photo) {
      this.photos.push(photo)
      this.trashPhotos = this.trashPhotos.filter(item => item.id !== id)
      this.groupPhotos()
      this.dataStorage.savePhotos(this.photos)
    }
  }

  async batchRestore() {
    for (let i = 0; i < this.selectedTrashIds.length; i++) {
      const id = this.selectedTrashIds[i]
      const photo = this.trashPhotos.find(item => item.id === id)
      if (photo) {
        this.photos.push(photo)
      }
    }

    this.trashPhotos = this.trashPhotos.filter(item => this.selectedTrashIds.indexOf(item.id) === -1)
    this.groupPhotos()
    this.dataStorage.savePhotos(this.photos)

    this.exitTrashMultiSelectMode()
  }

  confirmPermanentDelete() {
    if (this.selectedTrashIds.length === 0) return
    this.permanentDeleteDialog.open()
  }

  async batchPermanentDelete() {
    for (let i = 0; i < this.selectedTrashIds.length; i++) {
      const id = this.selectedTrashIds[i]
      const photo = this.trashPhotos.find(item => item.id === id)
      if (photo && photo.uri) {
        try {
          fs.unlinkSync(photo.uri)
        } catch (error) {
          console.error('Delete file failed:', error)
        }
      }
    }

    this.trashPhotos = this.trashPhotos.filter(item => this.selectedTrashIds.indexOf(item.id) === -1)
    this.exitTrashMultiSelectMode()
  }

  confirmEmptyTrash() {
    if (this.trashPhotos.length === 0) return
    this.emptyTrashDialog.open()
  }

  async emptyTrash() {
    for (let i = 0; i < this.trashPhotos.length; i++) {
      const photo = this.trashPhotos[i]
      if (photo && photo.uri) {
        try {
          fs.unlinkSync(photo.uri)
        } catch (error) {
          console.error('Delete file failed:', error)
        }
      }
    }
    this.trashPhotos = []
  }

  enterTrashMultiSelectMode() {
    this.isTrashMultiSelectMode = true
    this.selectedTrashIds = []
  }

  exitTrashMultiSelectMode() {
    this.isTrashMultiSelectMode = false
    this.selectedTrashIds = []
  }

  toggleTrashSelect(id: string) {
    const index = this.selectedTrashIds.indexOf(id)
    if (index > -1) {
      this.selectedTrashIds.splice(index, 1)
    } else {
      this.selectedTrashIds.push(id)
    }
  }

  isTrashSelected(id: string): boolean {
    return this.selectedTrashIds.indexOf(id) > -1
  }

  selectAllTrash() {
    const allIds: string[] = []
    for (let i = 0; i < this.trashPhotos.length; i++) {
      if (this.trashPhotos[i].id) {
        allIds.push(this.trashPhotos[i].id)
      }
    }
    this.selectedTrashIds = allIds
  }

  unselectAllTrash() {
    this.selectedTrashIds = []
  }

  get isAllTrashSelected(): boolean {
    return this.trashPhotos.length > 0 && this.selectedTrashIds.length === this.trashPhotos.length
  }

  openPreview(photo: Photo) {
    this.previewPhoto = photo
    const allPhotos = this.getPreviewPhotos()
    this.previewIndex = allPhotos.findIndex(p => p.id === photo.id)
    this.showPreview = true
  }

  private getPreviewPhotos(): Photo[] {
    if (!this.photoGroups || this.photoGroups.length === 0) {
      return []
    }
    let result: Photo[] = []
    for (let i = 0; i < this.photoGroups.length; i++) {
      const group = this.photoGroups[i]
      if (group && group.photos && group.photos.length > 0) {
        result = result.concat(group.photos)
      }
    }
    return result
  }

  private getPreviewCount(): number {
    return this.getPreviewPhotos().length
  }

  onPreviewChange(index: number) {
    const allPhotos = this.getPreviewPhotos()
    if (allPhotos && index >= 0 && index < allPhotos.length) {
      this.previewPhoto = allPhotos[index]
      this.previewIndex = index
    }
  }

  toggleSearch() {
    this.showSearch = !this.showSearch
    if (!this.showSearch) {
      this.searchKeyword = ''
      this.groupPhotos()
    }
  }

  toggleTrash() {
    this.showTrash = !this.showTrash
    if (this.showTrash) {
      this.isTrashMultiSelectMode = false
      this.selectedTrashIds = []
    }
  }

  onSearchChange(value: string) {
    this.searchKeyword = value
    this.groupPhotos()
  }

  async onRefresh() {
    this.isRefreshing = true
    await this.loadData()
    this.isRefreshing = false
  }

  getFileSize(photo: Photo): string {
    try {
      if (photo && photo.uri && this.context) {
        const file = fs.openSync(photo.uri, fs.OpenMode.READ_ONLY)
        const stat = fs.statSync(file.fd)
        fs.closeSync(file)
        const size = stat.size
        if (size < 1024) {
          return size + ' B'
        } else if (size < 1024 * 1024) {
          return (size / 1024).toFixed(1) + ' KB'
        } else {
          return (size / (1024 * 1024)).toFixed(2) + ' MB'
        }
      }
    } catch (e) {
      console.error('Get file size failed:', e)
    }
    return '未知'
  }

  private getNoteText(photo: Photo | null): string {
    if (!photo) return ''
    const note = photo.note
    if (note === null || note === undefined) return ''
    return note
  }

  private hasNote(photo: Photo | null): boolean {
    if (!photo) return false
    const note = photo.note
    if (note === null || note === undefined) return false
    if (typeof note !== 'string') return false
    return note.length > 0
  }

  private getTagEmoji(tagName: string): string {
    for (let i = 0; i < this.presetTags.length; i++) {
      if (this.presetTags[i].name === tagName) {
        return this.presetTags[i].emoji
      }
    }
    return '🏷️'
  }

  @Builder
  PhotoGridItem(photo: Photo) {
    Stack() {
      Image('file://' + photo.uri)
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
        .rotate({ angle: photo.rotation || 0 })
        .onError(() => {
          console.error('图片加载失败:', photo.uri)
        })

      if (this.isMultiSelectMode) {
        Stack() {
          if (this.isSelected(photo.id)) {
            Column() {
              Row() {
                Blank()
                Text('✓')
                  .fontSize(this.isSeniorMode ? 24 : 16)
                  .fontColor('#FFFFFF')
                  .width(this.isSeniorMode ? 36 : 24)
                  .height(this.isSeniorMode ? 36 : 24)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(this.currentColors.PRIMARY)
                  .borderRadius(12)
                  .margin(4)
              }
              .width('100%')
              Blank()
            }
            .width('100%')
            .height('100%')
            .backgroundColor('rgba(255, 255, 255, 0.2)')
          } else {
            Column() {
              Row() {
                Blank()
                Circle()
                  .width(this.isSeniorMode ? 36 : 24)
                  .height(this.isSeniorMode ? 36 : 24)
                  .fill('rgba(0, 0, 0, 0.3)')
                  .stroke('#FFFFFF')
                  .strokeWidth(2)
                  .margin(4)
              }
              .width('100%')
              Blank()
            }
            .width('100%')
            .height('100%')
          }
        }
        .width('100%')
        .height('100%')
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
      }

      if (photo.isFavorite && !this.isMultiSelectMode) {
        Column() {
          Row() {
            Text('❤️')
              .fontSize(this.isSeniorMode ? 28 : 18)
              .margin(4)
            Blank()
          }
          .width('100%')
          Blank()
        }
        .width('100%')
        .height('100%')
      }

      if (photo.tags && photo.tags.length > 0 && !this.isMultiSelectMode && !photo.isFavorite) {
        Column() {
          Row() {
            Text(this.getTagEmoji(photo.tags[0]))
              .fontSize(this.isSeniorMode ? 20 : 14)
              .margin(4)
            Blank()
          }
          .width('100%')
          Blank()
        }
        .width('100%')
        .height('100%')
      }

      if (this.hasNote(photo) && !this.isMultiSelectMode) {
        Column() {
          Blank()
          Row() {
            Text(this.getNoteText(photo))
              .fontSize(this.isSeniorMode ? 14 : 11)
              .fontColor('#FFFFFF')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .backgroundColor('rgba(0, 0, 0, 0.6)')
              .borderRadius(this.currentRadius.SMALL)
              .padding({ left: 6, right: 6, top: 3, bottom: 3 })
          }
          .width('100%')
          .padding(4)
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .aspectRatio(1)
    .onClick(() => {
      if (this.isMultiSelectMode) {
        this.toggleSelect(photo.id)
      } else {
        this.openPreview(photo)
      }
    })
    .gesture(
      LongPressGesture({
        repeat: false,
        duration: 300
      })
        .onAction(() => {
          if (!this.isMultiSelectMode) {
            this.enterMultiSelectMode()
            this.toggleSelect(photo.id)
          }
        })
    )
  }

  @Builder
  TrashPhotoGridItem(photo: Photo) {
    Stack() {
      Image('file://' + photo.uri)
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
        .rotate({ angle: photo.rotation || 0 })
        .opacity(0.7)

      if (this.isTrashMultiSelectMode) {
        Stack() {
          if (this.isTrashSelected(photo.id)) {
            Column() {
              Row() {
                Blank()
                Text('')
                  .fontSize(this.isSeniorMode ? 24 : 16)
                  .fontColor('#FFFFFF')
                  .width(this.isSeniorMode ? 36 : 24)
                  .height(this.isSeniorMode ? 36 : 24)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(this.currentColors.PRIMARY)
                  .borderRadius(12)
                  .margin(4)
              }
              .width('100%')
              Blank()
            }
            .width('100%')
            .height('100%')
            .backgroundColor('rgba(255, 255, 255, 0.2)')
          } else {
            Column() {
              Row() {
                Blank()
                Circle()
                  .width(this.isSeniorMode ? 36 : 24)
                  .height(this.isSeniorMode ? 36 : 24)
                  .fill('rgba(0, 0, 0, 0.3)')
                  .stroke('#FFFFFF')
                  .strokeWidth(2)
                  .margin(4)
              }
              .width('100%')
              Blank()
            }
            .width('100%')
            .height('100%')
          }
        }
        .width('100%')
        .height('100%')
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
      }
    }
    .width('100%')
    .aspectRatio(1)
    .onClick(() => {
      if (this.isTrashMultiSelectMode) {
        this.toggleTrashSelect(photo.id)
      }
    })
    .gesture(
      LongPressGesture({
        repeat: false,
        duration: 120
      })
        .onAction(() => {
          if (!this.isTrashMultiSelectMode) {
            this.enterTrashMultiSelectMode()
            this.toggleTrashSelect(photo.id)
          }
        })
    )
  }

  @Builder
  GroupHeader(group: PhotoGroup) {
    Row() {
      Text(group.emoji)
        .fontSize(this.isSeniorMode ? 24 : 16)
      Text(group.title)
        .fontSize(this.isSeniorMode ? 18 : 14)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .fontWeight(FontWeight.Medium)
        .margin({ left: 4 })

      Blank()

      Text(`${group.photos.length}张`)
        .fontSize(this.isSeniorMode ? 14 : 11)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .opacity(0.6)
    }
    .width('100%')
    .padding({
      top: this.isSeniorMode ? 24 : 12,
      bottom: this.isSeniorMode ? 16 : 6
    })
  }

  @Builder
  PhotoPreview() {
    Column() {
      Row() {
        CuteButton({
          text: '返回',
          emoji: '←',
          type: 'outline',
          btnSize: this.isSeniorMode ? 'large' : 'small',
          onBtnClick: () => {
            this.showPreview = false
            this.previewPhoto = null
          }
        })

        Blank()

        Text(`${this.previewIndex + 1}/${this.getPreviewCount()}`)
          .fontSize(this.isSeniorMode ? 18 : 13)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .margin({ right: 12 })

        if (this.previewPhoto && !this.showTrash) {
          CuteButton({
            text: '',
            emoji: this.previewPhoto.isFavorite ? '❤️' : '🤍',
            type: 'outline',
            btnSize: this.isSeniorMode ? 'large' : 'small',
            onBtnClick: () => {
              if (this.previewPhoto) {
                this.toggleFavorite(this.previewPhoto.id)
              }
            }
          })
            .margin({ right: 6 })
        }

        if (!this.showTrash) {
          CuteButton({
            text: '备注',
            emoji: '✏️',
            type: 'outline',
            btnSize: this.isSeniorMode ? 'large' : 'small',
            onBtnClick: () => {
              if (this.previewPhoto) {
                this.showEditDialog(this.previewPhoto)
              }
            }
          })
            .margin({ right: 6 })
        }

        CuteButton({
          text: this.showTrash ? '恢复' : '删除',
          emoji: this.showTrash ? '↩️' : '🗑️',
          type: 'outline',
          btnSize: this.isSeniorMode ? 'large' : 'small',
          onBtnClick: () => {
            if (this.previewPhoto) {
              if (this.showTrash) {
                this.restorePhoto(this.previewPhoto.id)
                this.showPreview = false
                this.previewPhoto = null
              } else {
                this.confirmDelete(this.previewPhoto.id)
              }
            }
          }
        })
      }
      .width('100%')
      .padding(12)

      if (this.getPreviewCount() > 0) {
        Swiper() {
          ForEach(this.getPreviewPhotos(), (photo: Photo) => {
            Column() {
              Image('file://' + photo.uri)
                .width('100%')
                .layoutWeight(1)
                .objectFit(ImageFit.Contain)
                .rotate({ angle: photo.rotation || 0 })
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
          }, (photo: Photo) => photo.id)
        }
        .index(this.previewIndex)
        .onChange((index: number) => {
          this.onPreviewChange(index)
        })
        .width('100%')
        .layoutWeight(1)
        .autoPlay(false)
        .loop(false)
        .indicator(false)
      }

      if (this.previewPhoto) {
        Column() {
          Row() {
            Text('📅')
              .fontSize(this.isSeniorMode ? 28 : 16)
            Text(this.previewPhoto.date || '')
              .fontSize(this.isSeniorMode ? 18 : 13)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .margin({ left: 4 })

            Blank()

            Text('📐')
              .fontSize(this.isSeniorMode ? 28 : 16)
            Text(`${this.previewPhoto.width} × ${this.previewPhoto.height}`)
              .fontSize(this.isSeniorMode ? 16 : 13)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .margin({ left: 4 })

            Text('💾')
              .fontSize(this.isSeniorMode ? 28 : 16)
              .margin({ left: 12 })
            Text(this.getFileSize(this.previewPhoto))
              .fontSize(this.isSeniorMode ? 16 : 13)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .margin({ left: 4 })
          }
          .margin({ bottom: 10 })

          if (this.previewPhoto.tags && this.previewPhoto.tags.length > 0) {
            Scroll() {
              Row() {
                ForEach(this.previewPhoto.tags, (tag: string) => {
                  Text(`${this.getTagEmoji(tag)} ${tag}`)
                    .fontSize(this.isSeniorMode ? 14 : 12)
                    .fontColor(this.currentColors.PRIMARY)
                    .backgroundColor(this.currentColors.PRIMARY + '15')
                    .borderRadius(999)
                    .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                    .margin({ right: 6 })
                    .onClick(() => {
                      this.filterByTag(tag)
                      this.showPreview = false
                    })
                }, (tag: string) => tag)
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .width('100%')
            .margin({ bottom: 10 })
          }

          if (this.hasNote(this.previewPhoto)) {
            Row() {
              Text('💭 ')
                .fontSize(this.isSeniorMode ? 28 : 16)
              Text(this.getNoteText(this.previewPhoto))
                .fontSize(this.isSeniorMode ? 20 : 15)
                .fontColor(this.currentColors.TEXT_PRIMARY)
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
          } else if (!this.showTrash) {
            Row() {
              Text('💭 ')
                .fontSize(this.isSeniorMode ? 28 : 16)
              Text('点击上方"备注"添加描述')
                .fontSize(this.isSeniorMode ? 16 : 13)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .opacity(0.6)
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .padding(10)
        .backgroundColor(this.currentColors.CARD_BG)
        .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
        .margin(12)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.currentColors.BACKGROUND)
  }

  @Builder
  EditNoteDialog() {
    Column() {
      Text('编辑备注')
        .fontSize(20)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      TextInput({
        text: this.formNote,
        placeholder: '为这张照片添加备注~'
      })
        .width('100%')
        .height(this.isSeniorMode ? 60 : 44)
        .fontSize(this.isSeniorMode ? 18 : 15)
        .backgroundColor(this.currentColors.CARD_BG)
        .borderRadius(this.currentRadius.MEDIUM)
        .padding({ left: 12, right: 12 })
        .margin({ bottom: 16 })
        .onChange((value: string) => {
          this.formNote = value
        })

      Row() {
        CuteButton({
          text: '取消',
          emoji: '✕',
          type: 'outline',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.resetForm()
          }
        })
          .layoutWeight(1)

        Blank().width(12)

        CuteButton({
          text: '保存',
          emoji: '',
          type: 'primary',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.saveNote()
          }
        })
          .layoutWeight(1)
      }
      .width('100%')
    }
    .width('85%')
    .padding(16)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.XLARGE)
    .shadow({
      radius: 20,
      color: 'rgba(0, 0, 0, 0.15)',
      offsetX: 0,
      offsetY: 8
    })
  }

  @Builder
  TagEditDialog() {
    Column() {
      Text('编辑标签')
        .fontSize(20)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      Text('常用标签')
        .fontSize(13)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .width('100%')
        .margin({ bottom: 8 })

      Grid() {
        ForEach(this.presetTags, (tag: TagItem) => {
          GridItem() {
            Text(`${tag.emoji} ${tag.name}`)
              .fontSize(this.isSeniorMode ? 16 : 14)
              .fontColor(this.formTags.includes(tag.name) ? '#FFFFFF' : this.currentColors.TEXT_PRIMARY)
              .backgroundColor(this.formTags.includes(tag.name) ? this.currentColors.PRIMARY : this.currentColors.CARD_BG)
              .borderRadius(999)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .border({
                width: 1,
                color: this.formTags.includes(tag.name) ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY + '30'
              })
              .onClick(() => {
                this.toggleTag(tag.name)
              })
          }
        }, (tag: TagItem) => tag.name)
      }
      .columnsTemplate('1fr 1fr 1fr 1fr')
      .rowsGap(8)
      .columnsGap(8)
      .width('100%')
      .height('auto')
      .margin({ bottom: 16 })

      if (this.formTags.length > 0) {
        Text('已选标签')
          .fontSize(13)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .width('100%')
          .margin({ bottom: 8 })

        Scroll() {
          Row() {
            ForEach(this.formTags, (tag: string) => {
              Text(`${this.getTagEmoji(tag)} ${tag} ✕`)
                .fontSize(this.isSeniorMode ? 14 : 12)
                .fontColor('#FFFFFF')
                .backgroundColor(this.currentColors.PRIMARY)
                .borderRadius(999)
                .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                .margin({ right: 6 })
                .onClick(() => {
                  this.toggleTag(tag)
                })
            }, (tag: string) => tag)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .margin({ bottom: 16 })
      }

      Row() {
        CuteButton({
          text: '取消',
          emoji: '✕',
          type: 'outline',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.showTagDialog = false
            this.tagEditPhoto = null
          }
        })
          .layoutWeight(1)

        Blank().width(12)

        CuteButton({
          text: '保存',
          emoji: '✓',
          type: 'primary',
          btnSize: 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.saveTags()
          }
        })
          .layoutWeight(1)
      }
      .width('100%')
    }
    .width('85%')
    .padding(16)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.XLARGE)
    .shadow({
      radius: 20,
      color: 'rgba(0, 0, 0, 0.15)',
      offsetX: 0,
      offsetY: 8
    })
  }

  @Builder
  GroupMenu() {
    Column() {
      Text('分组方式')
        .fontSize(18)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 12 })

      Column() {
        this.GroupMenuItem('📅', '按日期', 'date')
        this.GroupMenuItem('❤️', '按收藏', 'favorite')
      }
      .width('100%')
      .borderRadius(this.currentRadius.MEDIUM)
      .clip(true)
      .margin({ bottom: 12 })

      Row() {
        Text('只看收藏')
          .fontSize(this.isSeniorMode ? 18 : 15)
          .fontColor(this.currentColors.TEXT_PRIMARY)
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.showOnlyFavorites })
          .onChange((isOn: boolean) => {
            this.showOnlyFavorites = isOn
            this.groupPhotos()
          })
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius(this.currentRadius.MEDIUM)

      if (this.filterTag) {
        Row() {
          Text('当前筛选：')
            .fontSize(13)
            .fontColor(this.currentColors.TEXT_SECONDARY)
          Text(`${this.getTagEmoji(this.filterTag)} ${this.filterTag}`)
            .fontSize(13)
            .fontColor(this.currentColors.PRIMARY)
            .backgroundColor(this.currentColors.PRIMARY + '15')
            .borderRadius(999)
            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
          Blank()
          Text('清除')
            .fontSize(13)
            .fontColor(this.currentColors.PRIMARY)
            .onClick(() => {
              this.filterTag = ''
              this.groupPhotos()
            })
        }
        .width('100%')
        .padding(12)
        .margin({ top: 8 })
      }

      CuteButton({
        text: '关闭',
        emoji: '✕',
        type: 'outline',
        btnSize: 'medium',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          this.showGroupMenu = false
        }
      })
        .width('100%')
        .margin({ top: 8 })
    }
    .width('85%')
    .padding(16)
    .backgroundColor(this.currentColors.BACKGROUND)
    .borderRadius(this.currentRadius.XLARGE)
    .shadow({
      radius: 20,
      color: 'rgba(0, 0, 0, 0.15)',
      offsetX: 0,
      offsetY: 8
    })
  }

  @Builder
  GroupMenuItem(emoji: string, title: string, value: string) {
    Row() {
      Text(emoji)
        .fontSize(this.isSeniorMode ? 28 : 20)
      Text(title)
        .fontSize(this.isSeniorMode ? 18 : 15)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .margin({ left: 8 })
      Blank()
      if (this.groupBy === value) {
        Text('')
          .fontSize(this.isSeniorMode ? 18 : 15)
          .fontColor(this.currentColors.PRIMARY)
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.groupBy === value ? this.currentColors.PRIMARY + '10' : this.currentColors.CARD_BG)
    .onClick(() => {
      this.groupBy = value as 'date' | 'location' | 'favorite'
      this.groupPhotos()
    })
  }

  @Builder
  MultiSelectActionBar() {
    Row() {
      CuteButton({
        text: this.isAllSelected ? '取消全选' : '全选',
        emoji: this.isAllSelected ? '📋' : '☑️',
        type: 'outline',
        btnSize: this.isSeniorMode ? 'large' : 'small',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          if (this.isAllSelected) {
            this.unselectAll()
          } else {
            this.selectAll()
          }
        }
      })
        .layoutWeight(1)

      Blank().width(6)

      CuteButton({
        text: '删除',
        emoji: '🗑️',
        type: this.selectedIds.length > 0 ? 'primary' : 'outline',
        btnSize: this.isSeniorMode ? 'large' : 'small',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          this.confirmBatchDelete()
        }
      })
        .layoutWeight(1)

      Blank().width(6)

      CuteButton({
        text: '取消',
        emoji: '✕',
        type: 'outline',
        btnSize: this.isSeniorMode ? 'large' : 'small',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          this.exitMultiSelectMode()
        }
      })
        .layoutWeight(1)
    }
    .width('100%')
    .padding(8)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
    .margin({ bottom: 8 })
  }

  @Builder
  TrashMultiSelectActionBar() {
    Row() {
      CuteButton({
        text: this.isAllTrashSelected ? '取消全选' : '全选',
        emoji: this.isAllTrashSelected ? '📋' : '☑️',
        type: 'outline',
        btnSize: this.isSeniorMode ? 'large' : 'small',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          if (this.isAllTrashSelected) {
            this.unselectAllTrash()
          } else {
            this.selectAllTrash()
          }
        }
      })
        .layoutWeight(1)

      Blank().width(6)

      CuteButton({
        text: '恢复',
        emoji: '↩️',
        type: this.selectedTrashIds.length > 0 ? 'primary' : 'outline',
        btnSize: this.isSeniorMode ? 'large' : 'small',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          this.batchRestore()
        }
      })
        .layoutWeight(1)

      Blank().width(6)

      CuteButton({
        text: '删除',
        emoji: '🗑️',
        type: this.selectedTrashIds.length > 0 ? 'primary' : 'outline',
        btnSize: this.isSeniorMode ? 'large' : 'small',
        isSeniorMode: this.isSeniorMode,
        onBtnClick: () => {
          this.confirmPermanentDelete()
        }
      })
        .layoutWeight(1)
    }
    .width('100%')
    .padding(8)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
    .margin({ bottom: 8 })
  }

  @Builder
  SearchBar() {
    Row() {
      Text('🔍')
        .fontSize(this.isSeniorMode ? 28 : 16)
        .margin({ right: 6 })

      TextInput({
        text: this.searchKeyword,
        placeholder: '搜索备注、地点、标签...'
      })
        .layoutWeight(1)
        .fontSize(this.isSeniorMode ? 16 : 13)
        .backgroundColor(Color.Transparent)
        .onChange((value: string) => {
          this.onSearchChange(value)
        })

      if (this.searchKeyword) {
        Text('✕')
          .fontSize(this.isSeniorMode ? 24 : 14)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .onClick(() => {
            this.searchKeyword = ''
            this.onSearchChange('')
          })
      }
    }
    .width('100%')
    .padding(8)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
    .margin({ bottom: 8 })
  }

  @Builder
  LoadingState() {
    Column() {
      Blank()
      Text('⏳')
        .fontSize(48)
      Text('加载中...')
        .fontSize(this.isSeniorMode ? 18 : 15)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .margin({ top: 8 })
      Blank()
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  TrashPage() {
    Column() {
      Column() {
        Row() {
          CuteButton({
            text: '返回',
            emoji: '←',
            type: 'outline',
            btnSize: this.isSeniorMode ? 'medium' : 'small',
            isSeniorMode: this.isSeniorMode,
            onBtnClick: () => {
              this.toggleTrash()
            }
          })

          Blank()

          Text('🗑️ 回收站')
            .fontSize(this.isSeniorMode ? 20 : 18)
            .fontColor(this.currentColors.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)

          Blank()

          CuteButton({
            text: '清空',
            emoji: '🧹',
            type: 'outline',
            btnSize: this.isSeniorMode ? 'medium' : 'small',
            isSeniorMode: this.isSeniorMode,
            onBtnClick: () => {
              this.confirmEmptyTrash()
            }
          })
        }
        .width('100%')

        Row() {
          Text(`共 ${this.trashPhotos.length} 张照片`)
            .fontSize(13)
            .fontColor(this.currentColors.TEXT_SECONDARY)
            .opacity(0.6)
          Blank()
          Text('长按可多选')
            .fontSize(13)
            .fontColor(this.currentColors.TEXT_SECONDARY)
            .opacity(0.6)
        }
        .width('100%')
        .margin({ top: 4 })
      }
      .width('100%')
      .padding(8)
      .backgroundColor(this.currentColors.CARD_BG)
      .borderRadius(this.isSeniorMode ? this.currentRadius.MEDIUM : this.currentRadius.LARGE)
      .margin({ bottom: 6 })

      if (this.isTrashMultiSelectMode) {
        this.TrashMultiSelectActionBar()
      }

      if (this.trashPhotos.length === 0) {
        Column() {
          Blank()
          EmptyState({
            emoji: '🗑️',
            title: '回收站是空的',
            message: '删除的照片会暂时存放在这里~',
            actionText: '',
            isSeniorMode: this.isSeniorMode,
            onAction: () => {
            }
          })
          Blank()
        }
        .width('100%')
        .layoutWeight(1)
      } else {
        Column() {
          Grid() {
            ForEach(this.trashPhotos, (photo: Photo) => {
              GridItem() {
                this.TrashPhotoGridItem(photo)
              }
            }, (photo: Photo) => photo.id)
          }
          .columnsTemplate(this.isSeniorMode ? '1fr 1fr' : '1fr 1fr 1fr')
          .rowsGap(this.isSeniorMode ? 24 : 10)
          .columnsGap(this.isSeniorMode ? 24 : 10)
          .width('100%')
          .height('auto')

          Row() {
            Text(`共 ${this.trashPhotos.length} 张照片`)
              .fontSize(11)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .opacity(0.6)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ top: 24, bottom: 16 })
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .padding(8)
    .backgroundColor(this.currentColors.BACKGROUND)
  }

  build() {
    Stack() {
      if (this.showTrash) {
        this.TrashPage()
      } else if (this.showPreview && this.previewPhoto) {
        this.PhotoPreview()
      } else {
        Column() {
          Column() {
            Row() {
              Text('📷')
                .fontSize(this.isSeniorMode ? 36 : 32)

              Text('旅行相册')
                .fontSize(this.isSeniorMode ? 20 : 24)
                .fontColor(this.currentColors.TEXT_PRIMARY)
                .fontWeight(FontWeight.Bold)
                .margin({ left: 8 })

              Blank()
            }
            .width('100%')

            Row() {
              CuteButton({
                text: '分组',
                emoji: this.groupBy === 'date' ? '📅' : this.groupBy === 'location' ? '📍' : '❤️',
                type: 'outline',
                btnSize: this.isSeniorMode ? 'medium' : 'small',
                isSeniorMode: this.isSeniorMode,
                onBtnClick: () => {
                  this.showGroupMenu = true
                }
              })
                .layoutWeight(1)

              Blank().width(this.isSeniorMode ? 8 : 6)

              CuteButton({
                text: '搜索',
                emoji: '🔍',
                type: 'outline',
                btnSize: this.isSeniorMode ? 'medium' : 'small',
                isSeniorMode: this.isSeniorMode,
                onBtnClick: () => {
                  this.toggleSearch()
                }
              })
                .layoutWeight(1)

              Blank().width(this.isSeniorMode ? 8 : 6)

              CuteButton({
                text: '回收站',
                emoji: '🗑️',
                type: 'outline',
                btnSize: this.isSeniorMode ? 'medium' : 'small',
                isSeniorMode: this.isSeniorMode,
                onBtnClick: () => {
                  this.toggleTrash()
                }
              })
                .layoutWeight(1)

              Blank().width(this.isSeniorMode ? 8 : 6)

              CuteButton({
                text: '添加',
                emoji: '📸',
                type: 'primary',
                btnSize: this.isSeniorMode ? 'medium' : 'small',
                isSeniorMode: this.isSeniorMode,
                onBtnClick: () => {
                  this.pickPhoto()
                }
              })
                .layoutWeight(1)
            }
            .width('100%')
            .margin({ top: this.isSeniorMode ? 8 : 10 })

            if (this.filterTag) {
              Row() {
                Text('🏷️ 筛选标签：')
                  .fontSize(13)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                Text(`${this.getTagEmoji(this.filterTag)} ${this.filterTag}`)
                  .fontSize(13)
                  .fontColor('#FFFFFF')
                  .backgroundColor(this.currentColors.PRIMARY)
                  .borderRadius(999)
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                Blank()
                Text('清除 ✕')
                  .fontSize(13)
                  .fontColor(this.currentColors.PRIMARY)
                  .onClick(() => {
                    this.filterTag = ''
                    this.groupPhotos()
                  })
              }
              .width('100%')
              .padding({ top: 8 })
            }

            if (this.showOnlyFavorites) {
              Row() {
                Text('❤️ 只显示收藏的照片')
                  .fontSize(13)
                  .fontColor(this.currentColors.PRIMARY)
                Blank()
                Text('取消')
                  .fontSize(13)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .onClick(() => {
                    this.showOnlyFavorites = false
                    this.groupPhotos()
                  })
              }
              .width('100%')
              .padding({ top: 6 })
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
          .padding(12)
          .backgroundColor(this.isSeniorMode ? this.currentColors.BACKGROUND : this.currentColors.CARD_BG)
          .borderRadius(this.isSeniorMode ? this.currentRadius.MEDIUM : this.currentRadius.LARGE)
          .margin({ bottom: 12 })

          if (this.isMultiSelectMode) {
            this.MultiSelectActionBar()
          }

          if (this.showSearch) {
            this.SearchBar()
          }

          if (this.isLoading) {
            this.LoadingState()
          } else if (this.photoGroups.length === 0) {
            Column() {
              Blank()
              EmptyState({
                emoji: this.searchKeyword || this.filterTag || this.showOnlyFavorites ? '🔍' : '📸',
                title: this.photos.length === 0 ? '相册是空的' : '没有找到相关照片',
                message: this.photos.length === 0 ? '记录你的旅行瞬间吧~' : '换个条件试试吧~',
                actionText: this.photos.length === 0 ? '添加照片' : '',
                isSeniorMode: this.isSeniorMode,
                onAction: () => {
                  this.pickPhoto()
                }
              })
              Blank()
            }
            .width('100%')
            .layoutWeight(1)
          } else {
            Refresh({ refreshing: this.isRefreshing }) {
              Scroll() {
                Column() {
                  ForEach(this.photoGroups, (group: PhotoGroup) => {
                    Column() {
                      this.GroupHeader(group)

                      Grid() {
                        ForEach(group.photos, (photo: Photo) => {
                          GridItem() {
                            this.PhotoGridItem(photo)
                          }
                        }, (photo: Photo) => photo.id)
                      }
                      .columnsTemplate(this.isSeniorMode ? '1fr 1fr' : '1fr 1fr 1fr')
                      .rowsGap(this.isSeniorMode ? 24 : 10)
                      .columnsGap(this.isSeniorMode ? 24 : 10)
                      .width('100%')
                      .height('auto')
                    }
                    .width('100%')
                  }, (group: PhotoGroup) => group.key)

                  Row() {
                    Text(`共 ${this.photos.length} 张照片`)
                      .fontSize(11)
                      .fontColor(this.currentColors.TEXT_SECONDARY)
                      .opacity(0.6)
                  }
                  .width('100%')
                  .justifyContent(FlexAlign.Center)
                  .padding({ top: 24, bottom: 16 })
                }
                .width('100%')
              }
              .scrollBar(BarState.Off)
              .width('100%')
              .layoutWeight(1)
            }
            .onStateChange((state: RefreshStatus) => {
              if (state === RefreshStatus.Refresh) {
                this.onRefresh()
              }
            })
            .width('100%')
            .layoutWeight(1)
          }
        }
        .width('100%')
        .height('100%')
        .padding(12)
        .id(this.themeRefreshKey.toString())
      }

      if (this.isEditing) {
        Column() {
          Blank()
          this.EditNoteDialog()
          Blank()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.resetForm()
        })
      }

      if (this.showTagDialog) {
        Column() {
          Blank()
          this.TagEditDialog()
          Blank()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.showTagDialog = false
          this.tagEditPhoto = null
        })
      }

      if (this.showGroupMenu) {
        Column() {
          Blank()
          this.GroupMenu()
          Blank()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.showGroupMenu = false
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}