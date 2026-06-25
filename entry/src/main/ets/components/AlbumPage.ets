/**
 * 相册页面 - 完整照片管理功能
 * 支持系统相册选择、沙箱存储、网格展示、备注、预览、删除
 */
import { Constants } from '../common/index'
import { Photo } from '../models/index'
import { DataStorage, DateUtil } from '../utils/index'
import { Card, CuteButton, CuteInput, EmptyState, ConfirmDialog } from './index'
import picker from '@ohos.file.picker'
import fs from '@ohos.file.fs'
import image from '@ohos.multimedia.image'

@Component
export struct AlbumPage {
  @Prop isCompactMode: boolean = false
  @State photos: Photo[] = []
  @State isEditing: boolean = false
  @State editingItem: Photo | null = null
  @State showPreview: boolean = false
  @State previewPhoto: Photo | null = null
  @State formNote: string = ''
  
  private dataStorage = DataStorage.getInstance()
  private context: Context | null = null
  
  dialogController: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '删除照片',
      message: '确定要删除这张照片吗？',
      emoji: '📷',
      confirmText: '删除',
      cancelText: '取消',
      onConfirm: () => {
        this.deletePhoto()
      }
    }),
    autoCancel: true
  })
  
  @State deleteItemId: string = ''
  
  async aboutToAppear() {
    this.context = getContext(this) as Context
    await this.loadData()
  }
  
  async aboutToReappear() {
    await this.loadData()
  }
  
  async loadData() {
    const data = await this.dataStorage.getPhotos()
    this.photos = [...data]
  }
  
  // 从系统相册选择照片
  async pickPhoto() {
    try {
      const photoSelectOptions = new picker.PhotoSelectOptions()
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE
      photoSelectOptions.maxSelectNumber = 10
      
      const photoPicker = new picker.PhotoViewPicker()
      const photoSelectResult = await photoPicker.select(photoSelectOptions)
      
      if (photoSelectResult.photoUris && photoSelectResult.photoUris.length > 0) {
        for (const uri of photoSelectResult.photoUris) {
          await this.savePhotoToSandbox(uri)
        }
        await this.loadData()
      }
    } catch (error) {
      console.error('Pick photo failed:', error)
    }
  }
  
  // 将照片保存到应用沙箱
  async savePhotoToSandbox(uri: string) {
    try {
      if (!this.context) return
      
      // 获取文件名
      const timestamp = Date.now()
      const fileName = `photo_${timestamp}.jpg`
      const sandboxPath = `${this.context.filesDir}/${fileName}`
      
      // 复制文件到沙箱
      const file = fs.openSync(uri, fs.OpenMode.READ_ONLY)
      const stat = fs.statSync(file.fd)
      const fileSize = stat.size
      
      const buffer = new ArrayBuffer(fileSize)
      fs.readSync(file.fd, buffer)
      fs.closeSync(file)
      
      const destFile = fs.openSync(sandboxPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY)
      fs.writeSync(destFile.fd, buffer)
      fs.closeSync(destFile)
      
      // 获取图片尺寸
      const imageSource = image.createImageSource(buffer)
      const imageInfo = await imageSource.getImageInfo()
      
      // 创建照片对象
      const photo = new Photo(
        '',
        '',
        sandboxPath,
        '',
        DateUtil.getCurrentDate(),
        imageInfo.size.width,
        imageInfo.size.height
      )
      
      this.photos.push(photo)
      await this.dataStorage.savePhotos(this.photos)
    } catch (error) {
      console.error('Save photo to sandbox failed:', error)
    }
  }
  
  showEditDialog(item: Photo) {
    this.editingItem = item
    this.formNote = item.note
    this.isEditing = true
  }
  
  resetForm() {
    this.formNote = ''
    this.editingItem = null
    this.isEditing = false
  }
  
  async saveNote() {
    if (this.editingItem) {
      const index = this.photos.findIndex(item => item.id === this.editingItem!.id)
      if (index !== -1) {
        this.photos[index].note = this.formNote
        this.photos = [...this.photos]
        await this.dataStorage.savePhotos(this.photos)
      }
    }
    this.resetForm()
  }
  
  confirmDelete(id: string) {
    this.deleteItemId = id
    this.dialogController.open()
  }
  
  async deletePhoto() {
    const photo = this.photos.find(item => item.id === this.deleteItemId)
    if (photo) {
      // 删除沙箱文件
      try {
        fs.unlinkSync(photo.uri)
      } catch (error) {
        console.error('Delete file failed:', error)
      }
    }
    
    this.photos = this.photos.filter(item => item.id !== this.deleteItemId)
    await this.dataStorage.savePhotos(this.photos)
    this.deleteItemId = ''
    this.showPreview = false
    this.previewPhoto = null
  }
  
  openPreview(photo: Photo) {
    this.previewPhoto = photo
    this.showPreview = true
  }
  
  @Builder
  PhotoGridItem(photo: Photo, index: number) {
    Column() {
      Stack() {
        // 照片
        Image(photo.uri)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .borderRadius(Constants.RADIUS.MEDIUM)
        
        // 备注
        if (photo.note) {
          Column() {
            Blank()
            Row() {
              Text(photo.note)
                .fontSize(Constants.FONT_SIZE.XS)
                .fontColor(Constants.COLORS.TEXT_LIGHT)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .backgroundColor('rgba(0, 0, 0, 0.5)')
                .borderRadius(Constants.RADIUS.SMALL)
                .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            }
            .width('100%')
            .padding(Constants.SPACING.XS)
          }
          .width('100%')
          .height('100%')
        }
      }
      .width('100%')
      .height('100%')
      .onClick(() => {
        this.openPreview(photo)
      })
    }
    .width('100%')
    .aspectRatio(1)
  }
  
  @Builder
  PhotoPreview() {
    Column() {
      // 顶部操作栏
      Row() {
        CuteButton({
          text: '返回',
          emoji: '←',
          type: 'outline',
          btnSize: 'small',
          onBtnClick: () => {
            this.showPreview = false
            this.previewPhoto = null
          }
        })
        
        Blank()
        
        CuteButton({
          text: '备注',
          emoji: '✏️',
          type: 'outline',
          btnSize: 'small',
          onBtnClick: () => {
            if (this.previewPhoto) {
              this.showEditDialog(this.previewPhoto)
            }
          }
        })
        
        CuteButton({
          text: '删除',
          emoji: '🗑️',
          type: 'outline',
          btnSize: 'small',
          onBtnClick: () => {
            if (this.previewPhoto) {
              this.confirmDelete(this.previewPhoto.id)
            }
          }
        })
      }
      .width('100%')
      .padding(Constants.SPACING.MD)
      
      // 照片预览
      if (this.previewPhoto) {
        Column() {
          Image(this.previewPhoto.uri)
            .width('100%')
            .objectFit(ImageFit.Contain)
            .borderRadius(Constants.RADIUS.LARGE)
          
          // 照片信息
          Column() {
            Row() {
              Text(Constants.EMOJI.CALENDAR)
                .fontSize(16)
              Text(this.previewPhoto.date)
                .fontSize(Constants.FONT_SIZE.SM)
                .fontColor(Constants.COLORS.TEXT_SECONDARY)
                .margin({ left: 4 })
            }
            .margin({ bottom: Constants.SPACING.SM })
            
            if (this.previewPhoto.note) {
              Row() {
                Text('💭 ')
                  .fontSize(16)
                Text(this.previewPhoto.note)
                  .fontSize(Constants.FONT_SIZE.MD)
                  .fontColor(Constants.COLORS.TEXT_PRIMARY)
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
            }
          }
          .width('100%')
          .padding(Constants.SPACING.MD)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .padding(Constants.SPACING.MD)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Constants.COLORS.BACKGROUND)
  }
  
  @Builder
  EditNoteDialog() {
    Column() {
      Text('编辑备注')
        .fontSize(Constants.FONT_SIZE.XL)
        .fontColor(Constants.COLORS.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: Constants.SPACING.LG })
      
      CuteInput({
        value: $formNote,
        placeholder: '为这张照片添加备注~',
        emoji: '💭'
      })
      .width('100%')
      .margin({ bottom: Constants.SPACING.LG })
      
      Row() {
        CuteButton({
          text: '取消',
          emoji: Constants.EMOJI.CANCEL,
          type: 'outline',
          onBtnClick: () => {
            this.resetForm()
          }
        })
        .layoutWeight(1)
        
        Blank().width(Constants.SPACING.MD)
        
        CuteButton({
          text: '保存',
          emoji: Constants.EMOJI.CONFIRM,
          type: 'primary',
          onBtnClick: () => {
            this.saveNote()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .width('80%')
    .padding(Constants.SPACING.LG)
    .backgroundColor(Constants.COLORS.CARD_BG)
    .borderRadius(Constants.RADIUS.XLARGE)
    .shadow({
      radius: Constants.SHADOW.LARGE.radius,
      color: Constants.SHADOW.LARGE.color,
      offsetX: 0,
      offsetY: 8
    })
  }
  
  build() {
    Stack() {
      // 预览模式
      if (this.showPreview && this.previewPhoto) {
        this.PhotoPreview()
      } else {
        // 正常模式
        Column() {
          // 标题栏
          Row() {
            Text(Constants.EMOJI.ALBUM)
              .fontSize(this.isCompactMode ? 24 : 32)
            
            Text('旅行相册')
              .fontSize(this.isCompactMode ? Constants.FONT_SIZE.LG : Constants.FONT_SIZE.XXL)
              .fontColor(Constants.COLORS.TEXT_PRIMARY)
              .fontWeight(FontWeight.Bold)
              .margin({ left: Constants.SPACING.SM })
            
            Blank()
            
            if (!this.isCompactMode) {
              Text('🖼️')
                .fontSize(20)
                .opacity(0.6)
            }
            
            CuteButton({
              text: this.isCompactMode ? '+' : '添加',
              emoji: Constants.EMOJI.CAMERA,
              type: 'primary',
              btnSize: 'small',
              onBtnClick: () => {
                this.pickPhoto()
              }
            })
          }
          .width('100%')
          .padding(this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD)
          .backgroundColor(this.isCompactMode ? Constants.COLORS.BACKGROUND : Constants.COLORS.CARD_BG)
          .borderRadius(this.isCompactMode ? Constants.RADIUS.SMALL : Constants.RADIUS.LARGE)
          .margin({ bottom: this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD })
          
          // 内容区域
          if (this.photos.length === 0) {
            Column() {
              Blank()
              EmptyState({
                emoji: '📸',
                title: '相册是空的',
                message: '记录你的旅行瞬间吧~',
                actionText: '添加照片',
                onAction: () => {
                  this.pickPhoto()
                }
              })
              Blank()
            }
            .width('100%')
            .layoutWeight(1)
          } else {
            // 照片网格
            Grid() {
              ForEach(this.photos, (photo: Photo, index: number) => {
                GridItem() {
                  this.PhotoGridItem(photo, index)
                }
              })
            }
            .columnsTemplate(this.isCompactMode ? '1fr 1fr 1fr 1fr' : '1fr 1fr 1fr')
            .rowsGap(this.isCompactMode ? Constants.SPACING.XS : Constants.SPACING.SM)
            .columnsGap(this.isCompactMode ? Constants.SPACING.XS : Constants.SPACING.SM)
            .width('100%')
            .layoutWeight(1)
            .padding({ bottom: Constants.SPACING.MD })
          }
        }
        .width('100%')
        .height('100%')
        .padding(this.isCompactMode ? Constants.SPACING.SM : Constants.SPACING.MD)
      }
      
      // 编辑备注弹窗
      if (this.isEditing) {
        Column() {
          Blank()
          this.EditNoteDialog()
          Blank()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.4)')
        .onClick(() => {
          this.resetForm()
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
