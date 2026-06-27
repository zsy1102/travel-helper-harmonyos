/**
 * 相册页面 - 完整照片管理功能
 * 支持系统相册选择、沙箱存储、网格展示、备注、预览、删除
 */
import { Constants } from '../common/index'
import { Photo } from '../models/index'
import { DataStorage, DateUtil, ThemeType } from '../utils/index'
import { Card, CuteButton, CuteInput, EmptyState, ConfirmDialog } from './index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'
import picker from '@ohos.file.picker'
import fs from '@ohos.file.fs'
import image from '@ohos.multimedia.image'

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
  
  onThemeChange() {
    this.themeRefreshKey++
  }
  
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
        Image(photo.uri)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .borderRadius(this.isSeniorMode ? this.currentRadius.LARGE : this.currentRadius.MEDIUM)
        
        if (photo.note) {
          Column() {
            Blank()
            Row() {
              Text(photo.note)
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.XS)
                .fontColor(this.currentColors.TEXT_LIGHT)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .backgroundColor('rgba(0, 0, 0, 0.6)')
                .borderRadius(this.currentRadius.SMALL)
                .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : 4, right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : 4, top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 2, bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 2 })
            }
            .width('100%')
            .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.XS)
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
        
        CuteButton({
          text: '删除',
          emoji: '🗑️',
          type: 'outline',
          btnSize: this.isSeniorMode ? 'large' : 'small',
          onBtnClick: () => {
            if (this.previewPhoto) {
              this.confirmDelete(this.previewPhoto.id)
            }
          }
        })
      }
      .width('100%')
      .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD)
      
      if (this.previewPhoto) {
        Column() {
          Image(this.previewPhoto.uri)
            .width('100%')
            .objectFit(ImageFit.Contain)
            .borderRadius(this.isSeniorMode ? this.currentRadius.XLARGE : this.currentRadius.LARGE)
          
          Column() {
            Row() {
              Text(Constants.EMOJI.CALENDAR)
                .fontSize(this.isSeniorMode ? 28 : 16)
              Text(this.previewPhoto.date)
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.SM)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
            }
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
            
            if (this.previewPhoto.note) {
              Row() {
                Text('💭 ')
                  .fontSize(this.isSeniorMode ? 28 : 16)
                Text(this.previewPhoto.note)
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.MD)
                  .fontColor(this.currentColors.TEXT_PRIMARY)
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
            }
          }
          .width('100%')
          .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD)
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
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.LG })
      
      CuteInput({
        value: $formNote,
        placeholder: '为这张照片添加备注~',
        emoji: '💭',
        isSeniorMode: this.isSeniorMode
      })
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.LG })
      
      Row() {
        CuteButton({
          text: '取消',
          emoji: Constants.EMOJI.CANCEL,
          type: 'outline',
          btnSize: this.isSeniorMode ? 'medium' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.resetForm()
          }
        })
        .layoutWeight(1)
        
        Blank().width(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
        
        CuteButton({
          text: '保存',
          emoji: Constants.EMOJI.CONFIRM,
          type: 'primary',
          btnSize: this.isSeniorMode ? 'medium' : 'medium',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.saveNote()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .width(this.isSeniorMode ? '92%' : '80%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.LG)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.XLARGE)
    .shadow({
      radius: Constants.SHADOW.LARGE.radius,
      color: Constants.SHADOW.LARGE.color,
      offsetX: 0,
      offsetY: 8
    })
  }
  
  build() {
    Stack() {
      if (this.showPreview && this.previewPhoto) {
        this.PhotoPreview()
      } else {
        Column() {
          Column() {
            Row() {
              Text(Constants.EMOJI.ALBUM)
                .fontSize(this.isSeniorMode ? 36 : 32)
              
              Text('旅行相册')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
                .fontColor(this.currentColors.TEXT_PRIMARY)
                .fontWeight(FontWeight.Bold)
                .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
              
              Blank()
              
              if (!this.isSeniorMode) {
                Text('🖼️')
                  .fontSize(20)
                  .opacity(0.6)
                
                CuteButton({
                  text: '添加',
                  emoji: Constants.EMOJI.CAMERA,
                  type: 'primary',
                  btnSize: 'small',
                  onBtnClick: () => {
                    this.pickPhoto()
                  }
                })
              }
            }
            .width('100%')
            
            if (this.isSeniorMode) {
              CuteButton({
                text: '添加照片',
                emoji: Constants.EMOJI.CAMERA,
                type: 'primary',
                btnSize: 'medium',
                isSeniorMode: this.isSeniorMode,
                onBtnClick: () => {
                  this.pickPhoto()
                }
              })
              .margin({ top: Constants.SENIOR_SPACING.SM })
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
          .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD)
          .backgroundColor(this.isSeniorMode ? this.currentColors.BACKGROUND : this.currentColors.CARD_BG)
          .borderRadius(this.isSeniorMode ? this.currentRadius.MEDIUM : this.currentRadius.LARGE)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          if (this.photos.length === 0) {
            Column() {
              Blank()
              EmptyState({
                emoji: '📸',
                title: '相册是空的',
                message: '记录你的旅行瞬间吧~',
                actionText: '添加照片',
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
            Grid() {
              ForEach(this.photos, (photo: Photo, index: number) => {
                GridItem() {
                  this.PhotoGridItem(photo, index)
                }
              })
            }
            .columnsTemplate(this.isSeniorMode ? '1fr 1fr' : '1fr 1fr 1fr')
            .rowsGap(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM)
            .columnsGap(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM)
            .width('100%')
            .layoutWeight(1)
            .padding({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.MD })
          }
        }
        .width('100%')
        .height('100%')
        .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD)
        .key(this.themeRefreshKey.toString())
      }
      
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
