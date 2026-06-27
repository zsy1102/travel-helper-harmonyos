/**
 * 足迹地图页面 - 去过的城市点亮 + 成就系统
 */
import { Constants } from '../common/index'
import { FootprintCity, FootprintReport, Achievement } from '../models/index'
import { DataStorage, ThemeType } from '../utils/index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'

@Component
export struct FootprintPage {
  @Prop isSeniorMode: boolean = false
  @Prop currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @State cities: FootprintCity[] = []
  @State report: FootprintReport | null = null
  @State achievements: Achievement[] = []
  @State showAddDialog: boolean = false
  @State newCityName: string = ''
  @State newProvince: string = ''
  @State isReady: boolean = false

  aboutToAppear(): void {
    this.loadData()
  }

  private async loadData(): Promise<void> {
    try {
      const context = getContext(this)
      await DataStorage.init(context)
      const citiesJson = await DataStorage.getPreference('footprint_cities')
      if (citiesJson) {
        const citiesArray = JSON.parse(citiesJson) as Record<string, Object>[]
        this.cities = citiesArray.map(obj => FootprintCity.fromJSON(JSON.stringify(obj)))
      } else {
        this.initDefaultCities()
      }
      
      const achievementsJson = await DataStorage.getPreference('footprint_achievements')
      if (achievementsJson) {
        const achievementsArray = JSON.parse(achievementsJson) as Record<string, Object>[]
        this.achievements = achievementsArray.map(obj => Achievement.fromJSON(JSON.stringify(obj)))
      } else {
        this.initDefaultAchievements()
      }
      
      this.calculateReport()
      this.checkAchievements()
      this.isReady = true
    } catch (e) {
      console.error('加载足迹城市失败', e)
      this.initDefaultCities()
      this.initDefaultAchievements()
      this.calculateReport()
      this.checkAchievements()
      this.isReady = true
    }
  }

  private initDefaultCities(): void {
      const defaultCities: FootprintCity[] = [
        new FootprintCity('', '北京', '北京', 39.9042, 116.4074, '🏛️'),
        new FootprintCity('', '上海', '上海', 31.2304, 121.4737, '🌃'),
        new FootprintCity('', '杭州', '浙江', 30.2741, 120.1551, '西湖'),
        new FootprintCity('', '宁波', '浙江', 29.8683, 121.5440, '🚢'),
        new FootprintCity('', '南京', '江苏', 32.0603, 118.7969, '🏯'),
        new FootprintCity('', '苏州', '江苏', 31.2990, 120.5853, '园林'),
        new FootprintCity('', '广州', '广东', 23.1291, 113.2644, '🍜'),
        new FootprintCity('', '深圳', '广东', 22.5431, 114.0579, '💻'),
        new FootprintCity('', '成都', '四川', 30.5728, 104.0665, '🐼'),
        new FootprintCity('', '西安', '陕西', 34.3416, 108.9398, '🗿'),
        new FootprintCity('', '青岛', '山东', 36.0671, 120.3826, '🍺'),
        new FootprintCity('', '济南', '山东', 36.6512, 116.9972, '泉'),
        new FootprintCity('', '长沙', '湖南', 28.2282, 112.9388, '🌶️'),
        new FootprintCity('', '厦门', '福建', 24.4798, 118.0894, '🏝️'),
        new FootprintCity('', '昆明', '云南', 24.8801, 102.8329, '🌸'),
        new FootprintCity('', '大理', '云南', 25.7064, 100.1567, '洱海'),
        new FootprintCity('', '三亚', '海南', 18.2528, 109.5119, '🏖️'),
        new FootprintCity('', '海口', '海南', 20.0444, 110.1999, '椰'),
        new FootprintCity('', '桂林', '广西', 25.2742, 110.2900, '山水'),
        new FootprintCity('', '重庆', '重庆', 29.5630, 106.5516, '火锅'),
        new FootprintCity('', '天津', '天津', 39.0842, 117.2009, '🏛️')
      ]
      this.cities = defaultCities
      this.saveData()
    }

  private initDefaultAchievements(): void {
    const defaultAchievements: Achievement[] = [
      new Achievement('', '初出茅庐', '访问第一个城市', '🎉', 1, this.currentTheme),
      new Achievement('', '城市探索者', '访问3个城市', '🏆', 3, this.currentTheme),
      new Achievement('', '旅行达人', '访问5个城市', '⭐', 5, this.currentTheme),
      new Achievement('', '足迹遍布', '访问10个城市', '🌟', 10, this.currentTheme),
      new Achievement('', '环球旅行家', '访问20个城市', '👑', 20, this.currentTheme)
    ]
    this.achievements = defaultAchievements
    this.saveAchievements()
  }

  private async saveData(): Promise<void> {
    try {
      const citiesArray = this.cities.map((city: FootprintCity): Record<string, Object> => JSON.parse(city.toJSON()))
      await DataStorage.setPreference('footprint_cities', JSON.stringify(citiesArray))
    } catch (e) {
      console.error('保存足迹城市失败', e)
    }
  }

  private async saveAchievements(): Promise<void> {
    try {
      const achievementsArray = this.achievements.map((a: Achievement): Record<string, Object> => JSON.parse(a.toJSON()))
      await DataStorage.setPreference('footprint_achievements', JSON.stringify(achievementsArray))
    } catch (e) {
      console.error('保存成就失败', e)
    }
  }

  private calculateReport(): void {
    this.report = new FootprintReport()
    this.report.totalCities = this.cities.length
    this.report.visitedCities = this.cities.filter(c => c.isVisited()).length
    this.report.totalProvinces = new Set(this.cities.map(c => c.province)).size
    this.report.visitedProvinces = new Set(this.cities.filter(c => c.isVisited()).map(c => c.province)).size
    this.report.totalCountries = 1
    this.report.visitedCountries = this.report.visitedProvinces > 0 ? 1 : 0
    
    const visitedCities = this.cities.filter(c => c.isVisited())
    if (visitedCities.length > 0) {
      const mostVisited = visitedCities.reduce((a, b) => a.visitCount > b.visitCount ? a : b)
      this.report.mostVisitedCity = mostVisited.name
      
      const lastVisited = visitedCities.reduce((a, b) => a.visitedAt > b.visitedAt ? a : b)
      this.report.lastVisitedCity = lastVisited.name
      
      const firstVisited = visitedCities.reduce((a, b) => a.visitedAt < b.visitedAt ? a : b)
      this.report.firstVisitDate = new Date(firstVisited.visitedAt).toLocaleDateString()
    }
  }

  private checkAchievements(): void {
    const visitedCount = this.cities.filter(c => c.isVisited()).length
    let hasChanged = false
    this.achievements.forEach(achievement => {
      // 满足条件且未解锁 → 点亮
      if (!achievement.isUnlocked() && visitedCount >= achievement.requirement) {
        achievement.unlockedAt = Date.now()
        hasChanged = true
      }
      // 已解锁但不再满足条件 → 熄灭
      if (achievement.isUnlocked() && visitedCount < achievement.requirement) {
        achievement.unlockedAt = 0
        hasChanged = true
      }
    })
    if (hasChanged) {
      this.achievements = [...this.achievements]
      this.saveAchievements()
    }
  }

  private async toggleVisited(city: FootprintCity): Promise<void> {
    if (city.isVisited()) {
      city.visitedAt = 0
      city.visitCount = 0
    } else {
      city.visitedAt = Date.now()
      city.visitCount += 1
    }
    this.cities = [...this.cities]
    this.calculateReport()
    this.checkAchievements()
    await this.saveData()
  }

  @Builder
  addDialogBuilder() {
    Column() {
      Text('添加新足迹')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
      
      TextInput({ placeholder: '城市名称' })
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
        .placeholderColor(this.currentColors.TEXT_SECONDARY)
        .onChange((value: string) => {
          this.newCityName = value
        })
        .width('100%')
        .height(this.isSeniorMode ? 68 : 40)
        .borderRadius(this.currentRadius.MEDIUM)
        .backgroundColor(this.currentColors.CARD_BG)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
      
      TextInput({ placeholder: '省份' })
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
        .placeholderColor(this.currentColors.TEXT_SECONDARY)
        .onChange((value: string) => {
          this.newProvince = value
        })
        .width('100%')
        .height(this.isSeniorMode ? 68 : 40)
        .borderRadius(this.currentRadius.MEDIUM)
        .backgroundColor(this.currentColors.CARD_BG)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG })
      
      Row() {
        Button('取消')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(this.currentColors.CARD_BG)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .borderRadius(this.currentRadius.MEDIUM)
          .width(this.isSeniorMode ? '40%' : '45%')
          .onClick(() => {
            this.showAddDialog = false
            this.newCityName = ''
            this.newProvince = ''
          })
        
        Button('添加')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .backgroundColor(this.currentColors.PRIMARY)
          .fontColor('#FFFFFF')
          .borderRadius(this.currentRadius.MEDIUM)
          .width(this.isSeniorMode ? '40%' : '45%')
          .onClick(async () => {
            if (this.newCityName && this.newProvince) {
              const newCity = new FootprintCity('', this.newCityName, this.newProvince, 0, 0, '📍')
              newCity.visitedAt = Date.now()
              this.cities = [...this.cities, newCity]
              this.calculateReport()
              this.checkAchievements()
              await this.saveData()
              this.showAddDialog = false
              this.newCityName = ''
              this.newProvince = ''
            }
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
    }
    .width('85%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.XLARGE)
  }

  build() {
    if (!this.isReady) {
      Column() {
        Text('加载中...')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
          .fontColor(this.currentColors.TEXT_SECONDARY)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    } else {
      Column() {
        Row() {
          Text('足迹地图')
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
            .fontColor(this.currentColors.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
            .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
          
          Blank()
          
          if (!this.isSeniorMode) {
            Text('🗺️')
              .fontSize(24)
              .opacity(0.6)
            
            Button() {
              Text('➕')
                .fontSize(20)
                .fontColor(this.currentColors.PRIMARY)
            }
            .backgroundColor(this.currentColors.CARD_BG)
            .width(40)
            .height(40)
            .borderRadius(this.currentRadius.MEDIUM)
            .onClick(() => {
              this.showAddDialog = true
            })
          }
        }
        .width('100%')
        .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
        
        if (this.report) {
          Row() {
            Column() {
              Text('已访问')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                .fontColor(this.currentColors.TEXT_SECONDARY)
              
              Text(this.report.visitedCities.toString())
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XXL : Constants.FONT_SIZE.XXL)
                .fontColor(this.currentColors.PRIMARY)
                .fontWeight(FontWeight.Bold)
            }
            .alignItems(HorizontalAlign.Center)
            
            Blank()
            
            Column() {
              Text('总城市')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                .fontColor(this.currentColors.TEXT_SECONDARY)
              
              Text(this.report.totalCities.toString())
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XXL : Constants.FONT_SIZE.XXL)
                .fontColor(this.currentColors.TEXT_PRIMARY)
                .fontWeight(FontWeight.Bold)
            }
            .alignItems(HorizontalAlign.Center)
            
            Blank()
            
            Column() {
              Text('成就')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                .fontColor(this.currentColors.TEXT_SECONDARY)
              
              Text(this.achievements.filter(a => a.isUnlocked()).length.toString())
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XXL : Constants.FONT_SIZE.XXL)
                .fontColor(this.currentColors.PRIMARY)
                .fontWeight(FontWeight.Bold)
            }
            .alignItems(HorizontalAlign.Center)
          }
          .width('100%')
          .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(this.currentRadius.LARGE)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
        }
        
        if (this.achievements.length > 0) {
          Column() {
            Text('足迹成就')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Bold)
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            
            Scroll() {
              Row() {
                ForEach(this.achievements, (achievement: Achievement) => {
                  Column() {
                    Text(achievement.emoji)
                      .fontSize(this.isSeniorMode ? 32 : 24)
                      .opacity(achievement.isUnlocked() ? 1 : 0.3)
                    
                    Text(achievement.name)
                      .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
                      .fontColor(achievement.isUnlocked() ? this.currentColors.TEXT_PRIMARY : this.currentColors.TEXT_SECONDARY)
                      .maxLines(this.isSeniorMode ? 2 : 1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .textAlign(TextAlign.Center)
                      .width('100%')
                      .margin({ top: 4 })
                    
                    Text(achievement.isUnlocked() ? '已解锁' : achievement.requirement + '城')
                      .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XS : Constants.FONT_SIZE.XS)
                      .fontColor(achievement.isUnlocked() ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY)
                      .textAlign(TextAlign.Center)
                      .width('100%')
                      .margin({ top: 2 })
                  }
                  .width(this.isSeniorMode ? 100 : 60)
                  .height(this.isSeniorMode ? 110 : 70)
                  .justifyContent(FlexAlign.Center)
                  .alignItems(HorizontalAlign.Center)
                  .backgroundColor(achievement.isUnlocked() ? this.currentColors.PRIMARY_LIGHT : this.currentColors.CARD_BG)
                  .borderRadius(this.currentRadius.MEDIUM)
                  .padding({ left: 2, right: 2 })
                  .margin({ right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                })
              }
              .width('100%')
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
          }
          .width('100%')
          .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(this.currentRadius.LARGE)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
        }
        
        Scroll() {
          Column() {
            ForEach(this.cities, (city: FootprintCity) => {
              Row() {
                Text(city.isVisited() ? '✅' : '⬜')
                  .fontSize(this.isSeniorMode ? 28 : 20)
                  .onClick(() => {
                    this.toggleVisited(city)
                  })
                
                Text(city.emoji)
                  .fontSize(this.isSeniorMode ? 28 : 20)
                  .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                
                Column() {
                  Text(city.name)
                    .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                    .fontColor(city.isVisited() ? this.currentColors.TEXT_PRIMARY : this.currentColors.TEXT_SECONDARY)
                    .fontWeight(city.isVisited() ? FontWeight.Medium : FontWeight.Normal)
                  
                  Text(city.province)
                    .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                    .fontColor(this.currentColors.TEXT_SECONDARY)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
                .layoutWeight(1)
                
                if (city.isVisited()) {
                  Column() {
                    Text(city.visitCount.toString() + '次')
                      .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                      .fontColor(this.currentColors.PRIMARY)
                  }
                  .alignItems(HorizontalAlign.End)
                }
              }
              .width('100%')
              .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)
              .backgroundColor(this.currentColors.CARD_BG)
              .borderRadius(this.currentRadius.MEDIUM)
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            })
          }
          .width('100%')
        }
        .scrollBar(BarState.Auto)
        .scrollBarWidth(4)
        .scrollBarColor(this.currentColors.PRIMARY)
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.currentColors.BG)
      .bindSheet($$this.showAddDialog, this.addDialogBuilder(), {
        height: this.isSeniorMode ? '50%' : '40%',
        backgroundColor: Color.Transparent,
        dragBar: false
      })
    }
  }
}