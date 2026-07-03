/**
 * 景点收藏页面 - 完整CRUD功能
 */
import { Constants } from '../common/index'
import { Attraction } from '../models/index'
import { DataStorage, DateUtil, ThemeType, AIClient } from '../utils/index'
import { GuideSpot, GuideFood, TravelGuide } from '../utils/AIClient'
import { Card, CuteButton, CuteInput, CuteDatePicker, CuteLocationPicker, EmptyState, ConfirmDialog } from './index'
import { ColorConfig, RadiusConfig, ShadowConfig } from '../utils/ThemeManager'
import prompt from '@ohos.promptAction'

@Component
export struct AttractionPage {
  @Prop isSeniorMode: boolean = false
  @Prop @Watch('onThemeChange') currentTheme: ThemeType = 'hellokitty'
  @Consume('currentColors') currentColors: ColorConfig
  @Consume('currentRadius') currentRadius: RadiusConfig
  @Consume('currentShadow') currentShadow: ShadowConfig
  @State private themeRefreshKey: number = 0
  @State attractions: Attraction[] = []
  @State isEditing: boolean = false
  @State editingItem: Attraction | null = null
  @State showAddDialog: boolean = false
  @State formRating: number = 0
  @State currentView: 'collection' | 'guide' = 'collection'
  
  @State showGuideDialog: boolean = false
  @State currentGuide: TravelGuide | null = null
  // AI 生成攻略相关状态
  private aiClient: AIClient = AIClient.getInstance()
  @State showAIDialog: boolean = false
  @State aiCityInput: string = ''
  @State isGenerating: boolean = false

  @State hotGuides: TravelGuide[] = [
    {
      id: 'tokyo',
      name: '东京',
      emoji: '🗼',
      location: '日本',
      intro: '东京是一座充满活力的国际大都市，既有现代化的高楼大厦，又有传统的寺庙神社。这里汇聚了世界顶级的美食、购物和文化体验。',
      rating: 4.9,
      spots: [
        {
          name: '浅草寺',
          description: '东京最古老的寺庙，建于公元628年。雷门是其标志性建筑，仲见世商店街充满传统风情。',
          tip: '建议清晨前往，可以避开人流，感受宁静的氛围。'
        },
        {
          name: '涩谷十字路口',
          description: '世界上最繁忙的十字路口之一，每次绿灯亮起时，数千人同时过马路，场面壮观。',
          tip: '在星巴克二楼可以俯瞰整个十字路口。'
        },
        {
          name: '东京塔',
          description: '仿照巴黎埃菲尔铁塔建造，高333米，是东京的象征。夜景尤其美丽。',
          tip: '日落前登上展望台，可以同时看到白天和夜景。'
        },
        {
          name: '筑地市场',
          description: '世界著名的海鲜市场，虽然场外市场已搬迁，但仍有众多美食摊位。',
          tip: '一定要尝尝新鲜的寿司和海鲜丼饭。'
        }
      ],
      foods: [
        {
          name: '寿司',
          description: '筑地市场的寿司堪称一绝，新鲜的鱼生搭配醋饭，入口即化。推荐尝试"握寿司套餐"。'
        },
        {
          name: '拉面',
          description: '东京拉面种类繁多，推荐一兰拉面的浓郁豚骨汤底和个性化定制服务。'
        },
        {
          name: '天妇罗',
          description: '酥脆的外皮包裹着新鲜的海鲜和蔬菜，蘸上特制酱汁，美味可口。'
        },
        {
          name: '烧肉',
          description: '高品质的和牛烧肉，肉质鲜嫩多汁，推荐去新宿或涩谷的烧肉店。'
        }
      ],
      tips: [
        '购买Suica或PASMO交通卡，方便乘坐地铁和公交',
        '很多餐厅需要提前预约，尤其是热门店铺',
        '公共场所非常干净，不要乱扔垃圾',
        '大部分便利店和车站都有免费洗手间'
      ]
    },
    {
      id: 'kyoto',
      name: '京都',
      emoji: '🏮',
      location: '日本',
      intro: '京都是日本的古都，拥有17处世界文化遗产。这里保留了大量的传统建筑和庭园，是体验日本传统文化的最佳地点。',
      rating: 4.8,
      spots: [
        {
          name: '清水寺',
          description: '京都最著名的寺庙，悬空的清水舞台是日本国宝级文物。春季樱花和秋季红叶时节尤其美丽。',
          tip: '从清水寺出来可以逛二年坂、三年坂，购买传统手工艺品。'
        },
        {
          name: '金阁寺',
          description: '外墙贴满金箔的舍利殿，倒映在池塘中，金光闪闪，如梦如幻。',
          tip: '清晨或傍晚时分前往，游客较少，光线也更柔和。'
        },
        {
          name: '伏见稻荷大社',
          description: '以"千本鸟居"闻名，红色的鸟居绵延山间，非常壮观。',
          tip: '建议早上7点前到达，可以避开旅行团。'
        },
        {
          name: '祇园艺伎区',
          description: '传统的花见小路两旁是木质町屋，傍晚可能会遇到盛装的艺伎。',
          tip: '注意不要拍照或打扰艺伎，保持尊重。'
        }
      ],
      foods: [
        {
          name: '京料理',
          description: '讲究季节感和精致摆盘的传统料理，推荐"会席料理"体验。'
        },
        {
          name: '抹茶甜品',
          description: '京都的抹茶非常有名，推荐尝试抹茶冰淇淋和抹茶蛋糕。'
        },
        {
          name: '汤豆腐',
          description: '清淡的豆腐料理，突出食材本身的鲜美，是京都冬季的特色美食。'
        },
        {
          name: '鲭鱼寿司',
          description: '京都特有的押寿司，使用腌制的鲭鱼，味道独特。'
        }
      ],
      tips: [
        '京都景点分散，建议购买巴士一日券',
        '参观寺庙需要脱鞋，穿舒适的袜子',
        '和服体验非常受欢迎，提前预约更好',
        '春秋两季是最佳旅游季节'
      ]
    },
    {
      id: 'bangkok',
      name: '曼谷',
      emoji: '🐘',
      location: '泰国',
      intro: '曼谷是泰国的首都，融合了传统与现代。金碧辉煌的寺庙、繁忙的水上市场、美味的街头小吃，让这座城市充满魅力。',
      rating: 4.7,
      spots: [
        {
          name: '大皇宫',
          description: '泰国最壮观的皇家建筑群，金色的尖顶和精美的壁画令人叹为观止。',
          tip: '穿着要得体，不能穿短裤短裙，入口处可以租长裤。'
        },
        {
          name: '玉佛寺',
          description: '泰国最神圣的寺庙，供奉着一尊由整块翡翠雕刻而成的玉佛。',
          tip: '每天早上8点有僧人诵经仪式，可以参加。'
        },
        {
          name: '水上市场',
          description: '丹嫩沙多水上市场是最有名的，商贩们划着小船售卖水果和小吃。',
          tip: '建议早上前往，天气较凉爽，游客也较少。'
        },
        {
          name: '考山路',
          description: '曼谷最热闹的夜生活区，酒吧、餐厅、按摩店林立。',
          tip: '晚上非常热闹，但要注意安全，保管好随身物品。'
        }
      ],
      foods: [
        {
          name: '冬阴功汤',
          description: '酸辣开胃的海鲜汤，是泰国最具代表性的美食之一。'
        },
        {
          name: '咖喱蟹',
          description: '浓郁的咖喱酱汁搭配新鲜螃蟹，拌饭非常美味。'
        },
        {
          name: '芒果糯米饭',
          description: '香甜的芒果配上椰汁糯米饭，是泰国经典的甜品。'
        },
        {
          name: '泰式炒河粉',
          description: '用鱼露、糖、酱油调味的炒河粉，加上花生碎和豆芽，味道鲜美。'
        }
      ],
      tips: [
        '准备小额泰铢现金，很多地方不能刷卡',
        '打车使用Grab软件，避免被宰',
        '注意防晒，紫外线很强',
        '参观寺庙要遵守礼仪，不能触摸佛像'
      ]
    },
    {
      id: 'chengdu',
      name: '成都',
      emoji: '🐼',
      location: '中国四川',
      intro: '成都是一座悠闲的城市，以美食和熊猫闻名。这里的生活节奏慢，人们喜欢喝茶、打麻将，享受生活。',
      rating: 4.8,
      spots: [
        {
          name: '大熊猫基地',
          description: '全球最大的大熊猫人工繁育迁地保护中心，可以近距离观看可爱的熊猫。',
          tip: '早上7:30开园就去，熊猫最活跃，下午大多在睡觉。'
        },
        {
          name: '宽窄巷子',
          description: '由宽巷子、窄巷子和井巷子组成的古街区，充满老成都风情。',
          tip: '晚上的夜景很美，灯光映照下别有韵味。'
        },
        {
          name: '锦里',
          description: '仿古商业街，有很多小吃店和纪念品店，热闹非凡。',
          tip: '建议傍晚去，可以边吃小吃边看表演。'
        },
        {
          name: '杜甫草堂',
          description: '唐代诗人杜甫的故居，环境清幽，文化气息浓厚。',
          tip: '春季有梅花展，非常漂亮。'
        }
      ],
      foods: [
        {
          name: '火锅',
          description: '成都火锅以麻辣鲜香著称，推荐尝试牛油锅底和各种内脏食材。'
        },
        {
          name: '担担面',
          description: '面条劲道，配上肉末和花生碎，香辣可口。'
        },
        {
          name: '夫妻肺片',
          description: '牛头皮、牛心、牛舌等制成的凉菜，麻辣鲜香，非常开胃。'
        },
        {
          name: '龙抄手',
          description: '皮薄馅大的馄饨，汤鲜味美，是成都著名的小吃。'
        }
      ],
      tips: [
        '成都潮湿闷热，夏天注意防暑降温',
        '吃不了辣可以选择微辣或鸳鸯锅',
        '人民公园的鹤鸣茶社可以体验成都慢生活',
        '地铁网络发达，出行很方便'
      ]
    },
    {
      id: 'xiamen',
      name: '厦门',
      emoji: '🌊',
      location: '中国福建',
      intro: '厦门是一座美丽的海滨城市，拥有清新的空气、优美的海景和丰富的美食。鼓浪屿是必去的景点。',
      rating: 4.6,
      spots: [
        {
          name: '鼓浪屿',
          description: '世界文化遗产，岛上有众多欧式建筑和美丽的花园，没有机动车，非常适合散步。',
          tip: '提前在网上预约船票，岛上住宿建议选择民宿。'
        },
        {
          name: '厦门大学',
          description: '中国最美的大学之一，校园内有芙蓉湖、情人谷等景点。',
          tip: '需要提前预约进入，游客较多。'
        },
        {
          name: '曾厝垵',
          description: '文艺小渔村，有很多特色小店和美食，是年轻人喜欢的地方。',
          tip: '晚上非常热闹，可以逛夜市吃小吃。'
        },
        {
          name: '环岛路',
          description: '沿着海岸线的美丽公路，可以骑行或散步，欣赏海景。',
          tip: '租一辆自行车，从白城沙滩骑到会展中心。'
        }
      ],
      foods: [
        {
          name: '沙茶面',
          description: '浓郁的沙茶酱汤底，配上虾、鱿鱼等海鲜，味道独特。'
        },
        {
          name: '土笋冻',
          description: '用沙虫熬制的冻胶，口感Q弹，配上酱油和芥末，是厦门特色小吃。'
        },
        {
          name: '海蛎煎',
          description: '新鲜海蛎配上鸡蛋煎制，外酥里嫩，非常美味。'
        },
        {
          name: '花生汤',
          description: '香甜浓郁的花生汤，是厦门著名的甜品。'
        }
      ],
      tips: [
        '鼓浪屿岛上物价较高，可以在市区买好水和零食',
        '夏天海边紫外线强，注意防晒',
        '中山路步行街可以逛商店吃美食',
        '可以坐船去金门一日游'
      ]
    },
    {
      id: 'chiangmai',
      name: '清迈',
      emoji: '🌺',
      location: '泰国',
      intro: '清迈是泰国北部的古都，气候凉爽，生活悠闲。这里有众多寺庙、夜市和自然景点，是度假的好去处。',
      rating: 4.7,
      spots: [
        {
          name: '双龙寺',
          description: '清迈最著名的寺庙，位于素贴山上，可以俯瞰整个城市。',
          tip: '可以骑大象或坐双条车上山，风景很美。'
        },
        {
          name: '塔佩门',
          description: '清迈古城的东门，古老的砖墙和城门是拍照的好地方。',
          tip: '傍晚时分，鸽子群飞，非常浪漫。'
        },
        {
          name: '大象自然公园',
          description: '可以近距离接触大象，喂食、洗澡，体验与大象互动。',
          tip: '选择不骑大象的项目，保护动物。'
        },
        {
          name: '周末夜市',
          description: '清迈最大的夜市，有各种手工艺品、美食和表演。',
          tip: '周日夜市规模最大，从塔佩门一直延伸到帕辛寺。'
        }
      ],
      foods: [
        {
          name: '泰北咖喱',
          description: '比曼谷咖喱更温和，使用椰奶和香料，味道醇厚。'
        },
        {
          name: '清迈香肠',
          description: '用猪肉和香料制成的烤香肠，香气扑鼻。'
        },
        {
          name: '芒果糯米饭',
          description: '新鲜芒果配上椰汁糯米饭，是清迈必吃的甜品。'
        },
        {
          name: '冬阴功汤',
          description: '酸辣开胃的海鲜汤，在清迈也非常受欢迎。'
        }
      ],
      tips: [
        '清迈天气凉爽，适合长期停留',
        '双条车是主要交通工具，上车前谈好价格',
        '可以参加泰式烹饪课程，学习做泰国菜',
        '古城内步行即可到达大部分景点'
      ]
    },
    {
      id: 'shanghai',
      name: '上海',
      emoji: '🌃',
      location: '中国',
      intro: '上海是中国最国际化的城市，既有外滩的历史建筑，又有陆家嘴的摩天大楼。这里的美食和购物都非常丰富。',
      rating: 4.7,
      spots: [
        {
          name: '外滩',
          description: '上海的标志性景点，可以看到万国建筑博览群和陆家嘴天际线。',
          tip: '晚上的夜景最美，灯光璀璨。'
        },
        {
          name: '东方明珠',
          description: '上海的地标性建筑，高468米，可以登上观光层俯瞰城市。',
          tip: '提前在网上购票，避免排队。'
        },
        {
          name: '豫园',
          description: '江南古典园林的代表，有精致的亭台楼阁和假山流水。',
          tip: '春节期间有灯会，非常热闹。'
        },
        {
          name: '田子坊',
          description: '由老弄堂改造的艺术街区，有很多创意小店和咖啡馆。',
          tip: '适合拍照和逛小店，里面有很多特色餐厅。'
        }
      ],
      foods: [
        {
          name: '小笼包',
          description: '皮薄馅大，汤汁鲜美，推荐去豫园的南翔馒头店。'
        },
        {
          name: '生煎包',
          description: '底部煎得金黄酥脆，配上葱花和芝麻，非常美味。'
        },
        {
          name: '本帮菜',
          description: '浓油赤酱，味道醇厚，推荐尝试红烧肉和油爆虾。'
        },
        {
          name: '蟹粉豆腐',
          description: '新鲜的蟹粉配上嫩豆腐，味道鲜美，是上海名菜。'
        }
      ],
      tips: [
        '地铁非常方便，下载Metro大都会APP',
        '外滩观光隧道可以体验，但性价比不高',
        '南京路步行街人很多，注意保管财物',
        '上海话很多人听不懂，说普通话即可'
      ]
    },
    {
      id: 'sanya',
      name: '三亚',
      emoji: '🏖️',
      location: '中国海南',
      intro: '三亚是中国最南端的热带海滨城市，拥有美丽的海滩和温暖的气候，是度假的天堂。',
      rating: 4.5,
      spots: [
        {
          name: '亚龙湾',
          description: '天下第一湾，海水清澈，沙滩细腻，适合游泳和水上运动。',
          tip: '亚龙湾的酒店大多有私人沙滩，住在这里很舒适。'
        },
        {
          name: '天涯海角',
          description: '三亚的标志性景点，有著名的"天涯石"和"海角石"。',
          tip: '建议下午去，可以看日落。'
        },
        {
          name: '蜈支洲岛',
          description: '三亚最美的岛屿，海水能见度高，适合潜水。',
          tip: '岛上消费较高，可以自带水和零食。'
        },
        {
          name: '南山寺',
          description: '108米高的海上观音像非常壮观，是佛教圣地。',
          tip: '景区很大，可以乘坐电瓶车游览。'
        }
      ],
      foods: [
        {
          name: '海鲜',
          description: '三亚的海鲜非常新鲜，推荐去第一市场购买后加工。'
        },
        {
          name: '文昌鸡',
          description: '海南四大名菜之一，肉质鲜嫩，皮脆肉滑。'
        },
        {
          name: '椰子鸡',
          description: '用椰子水和鸡肉炖煮，味道清甜鲜美。'
        },
        {
          name: '抱罗粉',
          description: '海南特色米粉，汤鲜味美，配上牛肉干和花生。'
        }
      ],
      tips: [
        '三亚紫外线很强，一定要做好防晒',
        '海鲜市场要注意称重，避免被宰',
        '冬季是旅游旺季，酒店价格较高',
        '可以租车自驾，方便前往各个景点'
      ]
    }
  ]
  
  // 表单数据
  @State formName: string = ''
  @State formLocation: string = ''
  @State formDescription: string = ''
  @State formVisitDate: string = DateUtil.getCurrentDate()
  @State formNote: string = ''
  
  private dataStorage = DataStorage.getInstance()
  
  dialogController: CustomDialogController = new CustomDialogController({
    builder: ConfirmDialog({
      title: '删除景点',
      message: '确定要删除这个景点吗？',
      emoji: '🗺️',
      confirmText: '删除',
      cancelText: '取消',
      onConfirm: () => {
        this.deleteAttraction()
      }
    }),
    autoCancel: true
  })
  
  @State deleteItemId: string = ''
  
  onThemeChange() {
    this.themeRefreshKey++
  }
  
  async aboutToAppear() {
    await this.loadData()
  }
  
  async aboutToReappear() {
    await this.loadData()
  }
  
  async loadData() {
    const data = await this.dataStorage.getAttractions()
    if (data.length === 0) {
      // 首次使用时添加默认景点收藏
      const initialized = await DataStorage.getPreference('attractions_defaults_initialized')
      if (!initialized) {
        const yesterday = this.getDateOffset(-1)
        const weekAgo = this.getDateOffset(-7)
        const defaults: Attraction[] = [
          // 已打卡景点
          new Attraction('', '', '万里长城', '中国 · 北京',
            '不到长城非好汉！世界文化遗产，绵延万里的人类建筑奇迹。建议一早前往，避开人流。',
            5, yesterday, true, '', '推荐慕田峪段，人少景美'),
          new Attraction('', '', '西湖', '中国 · 浙江杭州',
            '欲把西湖比西子，淡妆浓抹总相宜。断桥残雪、苏堤春晓，每一步都是风景。',
            4.5, weekAgo, true, '', '傍晚在西湖边散步最惬意'),
          new Attraction('', '', '上海迪士尼乐园', '中国 · 上海',
            '梦幻般的童话世界，必玩项目：创极速光轮、加勒比海盗、七个小矮人矿山车。',
            4, weekAgo, true, '', '记得抢预约等候卡，穿舒适的鞋子！'),
          new Attraction('', '', '鼓浪屿', '中国 · 福建厦门',
            '海上花园，万国建筑博览。琴声悠扬，沙滩浪漫，小岛处处是惊喜。',
            4.5, '', false, '', '建议早上第一班船上岛，避开旅行团'),
          // 想去的景点
          new Attraction('', '', '埃菲尔铁塔', '法国 · 巴黎',
            '浪漫之都的地标，夜晚整点有灯光秀，美轮美奂让人沉醉。',
            5, '', false, '', '想在铁塔下野餐看日落 🌅'),
          new Attraction('', '', '东京铁塔', '日本 · 东京',
            '东京的象征，登上展望台可俯瞰整个城市夜景，浪漫指数满分。',
            4.5, '', false, '', '搭配芝公园一起玩，拍照绝佳位置'),
          new Attraction('', '', '圣托里尼', '希腊',
            '蓝白相间的梦幻小岛，爱琴海的珍珠。伊亚的日落是世界最美日落之一。',
            5, '', false, '', '一定要住洞穴酒店看海景！'),
          new Attraction('', '', '马尔代夫', '马尔代夫',
            '一岛一酒店的蜜月圣地，水清沙幼，浮潜就能看到鲸鲨和魔鬼鱼。',
            5, '', false, '', '水屋+沙屋组合住最划算')
        ]
        this.attractions = defaults
        await this.dataStorage.saveAttractions(this.attractions)
        await DataStorage.setPreference('attractions_defaults_initialized', 'true')
        return
      }
    }
    this.attractions = [...data]
  }
  
  private getDateOffset(days: number): string {
    const date = new Date()
    date.setDate(date.getDate() + days)
    const y = date.getFullYear()
    const m = (date.getMonth() + 1).toString().padStart(2, '0')
    const d = date.getDate().toString().padStart(2, '0')
    return `${y}-${m}-${d}`
  }
  
  showEditDialog(item: Attraction) {
    this.editingItem = item
    this.formName = item.name
    this.formLocation = item.location
    this.formDescription = item.description
    this.formVisitDate = item.visitDate
    this.formNote = item.note
    this.formRating = item.rating
    this.isEditing = true
  }
  
  resetForm() {
    this.formName = ''
    this.formLocation = ''
    this.formDescription = ''
    this.formVisitDate = DateUtil.getCurrentDate()
    this.formNote = ''
    this.formRating = 0
    this.editingItem = null
    this.isEditing = false
    this.showAddDialog = false
  }
  
  async saveAttraction() {
    if (!this.formName) {
      return
    }
    
    if (this.editingItem) {
      const index = this.attractions.findIndex(item => item.id === this.editingItem!.id)
      if (index !== -1) {
        this.attractions[index].name = this.formName
        this.attractions[index].location = this.formLocation
        this.attractions[index].description = this.formDescription
        this.attractions[index].visitDate = this.formVisitDate
        this.attractions[index].note = this.formNote
        this.attractions[index].rating = this.formRating
      }
    } else {
      const newItem = new Attraction(
        '',
        '',
        this.formName,
        this.formLocation,
        this.formDescription,
        this.formRating,
        this.formVisitDate,
        false,
        '',
        this.formNote
      )
      this.attractions.push(newItem)
    }
    
    this.attractions = [...this.attractions]
    await this.dataStorage.saveAttractions(this.attractions)
    this.resetForm()
  }
  
  confirmDelete(id: string) {
    this.deleteItemId = id
    this.dialogController.open()
  }
  
  async deleteAttraction() {
    this.attractions = this.attractions.filter(item => item.id !== this.deleteItemId)
    await this.dataStorage.saveAttractions(this.attractions)
    this.deleteItemId = ''
  }
  
  async toggleVisited(id: string) {
    const index = this.attractions.findIndex(item => item.id === id)
    if (index !== -1) {
      this.attractions[index].isVisited = !this.attractions[index].isVisited
      this.attractions = [...this.attractions]
      await this.dataStorage.saveAttractions(this.attractions)
    }
  }
  
  @Builder
  AttractionCard(item: Attraction) {
    Column() {
      Row() {
        Text(Constants.EMOJI.ATTRACTION)
          .fontSize(this.isSeniorMode ? 48 : 32)
        
        Blank()
        
        if (item.isVisited) {
          Text('✅ 已打卡')
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.SM)
            .fontColor(this.currentColors.TEXT_LIGHT)
            .backgroundColor(this.currentColors.SUCCESS)
            .borderRadius(this.currentRadius.SMALL)
            .padding({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : 8, right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : 8, top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4, bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
        }
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      
      Text(item.name)
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.LG)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
      
      Row() {
        Text(Constants.EMOJI.LOCATION)
          .fontSize(this.isSeniorMode ? 24 : 16)
        Text(item.location)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.MD)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      
      if (item.rating > 0) {
        Row() {
          Text(item.getRatingStars())
            .fontSize(this.isSeniorMode ? 28 : 16)
          Text(` ${item.rating.toFixed(1)}`)
            .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
            .fontColor(this.currentColors.TEXT_SECONDARY)
        }
        .width('100%')
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      }
      
      if (item.description) {
        Text(item.description)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM })
      }
      
      Row() {
        Text(Constants.EMOJI.CALENDAR)
          .fontSize(this.isSeniorMode ? 24 : 16)
        Text(item.visitDate)
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
          .fontColor(this.currentColors.TEXT_SECONDARY)
          .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
      
      Row() {
        CuteButton({
          text: item.isVisited ? '取消打卡' : '打卡',
          emoji: item.isVisited ? '❌' : '✅',
          type: item.isVisited ? 'outline' : 'secondary',
          btnSize: this.isSeniorMode ? 'large' : 'small',
          onBtnClick: () => {
            this.toggleVisited(item.id)
          }
        })
        
        Blank()
        
        if (!this.isSeniorMode) {
          CuteButton({
            text: '',
            emoji: Constants.EMOJI.EDIT,
            type: 'outline',
            btnSize: 'small',
            onBtnClick: () => {
              this.showEditDialog(item)
            }
          })
          
          CuteButton({
            text: '',
            emoji: Constants.EMOJI.DELETE,
            type: 'outline',
            btnSize: 'small',
            onBtnClick: () => {
              this.confirmDelete(item.id)
            }
          })
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD)
    .backgroundColor(item.isVisited ? this.currentColors.SUCCESS : this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.LARGE)
    .shadow({
      radius: Constants.SHADOW.MEDIUM.radius,
      color: Constants.SHADOW.MEDIUM.color,
      offsetX: 0,
      offsetY: 4
    })
    .opacity(item.isVisited ? 0.8 : 1)
    .onClick(() => {
      if (this.isSeniorMode) {
        this.showEditDialog(item)
      }
    })
  }
  
  @Builder
  GuideCard(guide: TravelGuide) {
    Column() {
      Row() {
        Text(guide.emoji)
          .fontSize(this.isSeniorMode ? 40 : 36)
        
        Column() {
          Text(guide.name)
            .fontSize(this.isSeniorMode ? 22 : Constants.FONT_SIZE.LG)
            .fontColor(this.currentColors.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          
          Row() {
            Text(Constants.EMOJI.LOCATION)
              .fontSize(this.isSeniorMode ? 16 : 14)
            Text(guide.location)
              .fontSize(this.isSeniorMode ? 15 : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .margin({ left: this.isSeniorMode ? 3 : 4 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
          }
          .width('100%')
        }
        .margin({ left: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
        .layoutWeight(1)
        
        Row() {
          Text('⭐')
            .fontSize(this.isSeniorMode ? 18 : 18)
          Text(guide.rating.toFixed(1))
            .fontSize(this.isSeniorMode ? 15 : Constants.FONT_SIZE.SM)
            .fontColor(this.currentColors.TEXT_SECONDARY)
        }
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.SM })
      
      Text(guide.intro)
        .fontSize(this.isSeniorMode ? 16 : Constants.FONT_SIZE.SM)
        .fontColor(this.currentColors.TEXT_SECONDARY)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      
      Row() {
        Column() {
          Text(`${guide.spots.length}个景点`)
            .fontSize(this.isSeniorMode ? 14 : Constants.FONT_SIZE.XS)
            .fontColor(this.currentColors.TEXT_SECONDARY)
        }
        .padding({ left: this.isSeniorMode ? 8 : Constants.SPACING.SM, right: this.isSeniorMode ? 8 : Constants.SPACING.SM, top: 2, bottom: 2 })
        .backgroundColor(this.currentColors.BACKGROUND)
        .borderRadius(this.currentRadius.SMALL)
        .margin({ right: this.isSeniorMode ? 6 : Constants.SPACING.SM })
        
        Column() {
          Text(`${guide.foods.length}种美食`)
            .fontSize(this.isSeniorMode ? 14 : Constants.FONT_SIZE.XS)
            .fontColor(this.currentColors.TEXT_SECONDARY)
        }
        .padding({ left: this.isSeniorMode ? 8 : Constants.SPACING.SM, right: this.isSeniorMode ? 8 : Constants.SPACING.SM, top: 2, bottom: 2 })
        .backgroundColor(this.currentColors.BACKGROUND)
        .borderRadius(this.currentRadius.SMALL)
        
        Blank()
        
        Text('查看详情 →')
          .fontSize(this.isSeniorMode ? 15 : Constants.FONT_SIZE.SM)
          .fontColor(this.currentColors.PRIMARY)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .margin({ top: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
    }
    .width('100%')
    .padding(this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.MD)
    .backgroundColor(this.currentColors.CARD_BG)
    .borderRadius(this.currentRadius.LARGE)
    .shadow({
      radius: Constants.SHADOW.MEDIUM.radius,
      color: Constants.SHADOW.MEDIUM.color,
      offsetX: 0,
      offsetY: 4
    })
    .onClick(() => {
      this.currentGuide = guide
      this.showGuideDialog = true
    })
  }
  
  @Builder
  GuideDetailDialog() {
    if (this.currentGuide) {
      Column() {
        // 头部
        Column() {
          Row() {
            Text(this.currentGuide.emoji)
              .fontSize(this.isSeniorMode ? 48 : 44)
            
            Column() {
              Text(this.currentGuide.name)
                .fontSize(this.isSeniorMode ? 24 : Constants.FONT_SIZE.XL)
                .fontColor(this.currentColors.TEXT_PRIMARY)
                .fontWeight(FontWeight.Bold)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              
              Row() {
                Text(Constants.EMOJI.LOCATION)
                  .fontSize(this.isSeniorMode ? 18 : 16)
                Text(this.currentGuide.location)
                  .fontSize(this.isSeniorMode ? 17 : Constants.FONT_SIZE.MD)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .margin({ left: this.isSeniorMode ? 3 : 4 })
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
              }
              .width('100%')
            }
            .margin({ left: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.MD })
            .layoutWeight(1)
            
            Row() {
              Text('⭐')
                .fontSize(this.isSeniorMode ? 22 : 22)
              Text(this.currentGuide.rating.toFixed(1))
                .fontSize(this.isSeniorMode ? 19 : Constants.FONT_SIZE.MD)
                .fontColor(this.currentColors.TEXT_PRIMARY)
                .fontWeight(FontWeight.Bold)
                .margin({ left: this.isSeniorMode ? 3 : 4 })
            }
          }
          .width('100%')
          
          Text(this.currentGuide.intro)
            .fontSize(this.isSeniorMode ? 16 : Constants.FONT_SIZE.SM)
            .fontColor(this.currentColors.TEXT_SECONDARY)
            .width('100%')
            .margin({ top: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
        }
        .width('100%')
        .padding({
          left: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.LG,
          right: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.LG,
          top: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.LG,
          bottom: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.MD
        })
        .backgroundColor(this.currentColors.PRIMARY_LIGHT)
        .borderRadius({
          topLeft: this.currentRadius.XLARGE,
          topRight: this.currentRadius.XLARGE
        })
        
        // 内容
        Scroll() {
          Column() {
            // 推荐景点
            Column() {
              Row() {
                Text('📍')
                  .fontSize(this.isSeniorMode ? 26 : 26)
                Text('推荐景点')
                  .fontSize(this.isSeniorMode ? 22 : Constants.FONT_SIZE.LG)
                  .fontColor(this.currentColors.TEXT_PRIMARY)
                  .fontWeight(FontWeight.Bold)
                  .margin({ left: this.isSeniorMode ? 3 : 4 })
              }
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
              
              ForEach(this.currentGuide.spots, (spot: GuideSpot) => {
                Column() {
                  Row() {
                    Text('🎯')
                      .fontSize(this.isSeniorMode ? 20 : 20)
                    Text(spot.name)
                      .fontSize(this.isSeniorMode ? 20 : Constants.FONT_SIZE.MD)
                      .fontColor(this.currentColors.TEXT_PRIMARY)
                      .fontWeight(FontWeight.Bold)
                      .margin({ left: this.isSeniorMode ? 3 : 4 })
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .layoutWeight(1)
                  }
                  .width('100%')
                  .margin({ bottom: this.isSeniorMode ? Constants.SPACING.XS : Constants.SPACING.XS })
                  
                  Text(spot.description)
                    .fontSize(this.isSeniorMode ? 16 : Constants.FONT_SIZE.SM)
                    .fontColor(this.currentColors.TEXT_SECONDARY)
                    .width('100%')
                    .margin({ bottom: this.isSeniorMode ? Constants.SPACING.XS : Constants.SPACING.XS })
                  
                  Row() {
                    Text('💡')
                      .fontSize(this.isSeniorMode ? 18 : 16)
                    Text(spot.tip)
                      .fontSize(this.isSeniorMode ? 16 : Constants.FONT_SIZE.SM)
                      .fontColor(this.currentColors.TEXT_LIGHT)
                      .margin({ left: this.isSeniorMode ? 3 : 4 })
                      .layoutWeight(1)
                  }
                  .width('100%')
                  .padding(this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM)
                  .backgroundColor(this.currentColors.PRIMARY_LIGHT)
                  .borderRadius(this.currentRadius.MEDIUM)
                }
                .width('100%')
                .padding(this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.MD)
                .backgroundColor(this.currentColors.CARD_BG)
                .borderRadius(this.currentRadius.MEDIUM)
                .margin({ bottom: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.MD })
              })
            }
            .width('100%')
            .margin({ bottom: this.isSeniorMode ? Constants.SPACING.LG : Constants.SPACING.LG })
            
            // 必吃美食
            Column() {
              Row() {
                Text('🍜')
                  .fontSize(this.isSeniorMode ? 26 : 26)
                Text('必吃美食')
                  .fontSize(this.isSeniorMode ? 22 : Constants.FONT_SIZE.LG)
                  .fontColor(this.currentColors.TEXT_PRIMARY)
                  .fontWeight(FontWeight.Bold)
                  .margin({ left: this.isSeniorMode ? 3 : 4 })
              }
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
              
              ForEach(this.currentGuide.foods, (food: GuideFood) => {
                Column() {
                  Row() {
                    Text('🍽️')
                      .fontSize(this.isSeniorMode ? 20 : 20)
                    Text(food.name)
                      .fontSize(this.isSeniorMode ? 20 : Constants.FONT_SIZE.MD)
                      .fontColor(this.currentColors.TEXT_PRIMARY)
                      .fontWeight(FontWeight.Bold)
                      .margin({ left: this.isSeniorMode ? 3 : 4 })
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .layoutWeight(1)
                  }
                  .width('100%')
                  .margin({ bottom: this.isSeniorMode ? Constants.SPACING.XS : Constants.SPACING.XS })
                  
                  Text(food.description)
                    .fontSize(this.isSeniorMode ? 16 : Constants.FONT_SIZE.SM)
                    .fontColor(this.currentColors.TEXT_SECONDARY)
                    .width('100%')
                }
                .width('100%')
                .padding(this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.MD)
                .backgroundColor(this.currentColors.CARD_BG)
                .borderRadius(this.currentRadius.MEDIUM)
                .margin({ bottom: this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.MD })
              })
            }
            .width('100%')
            .margin({ bottom: this.isSeniorMode ? Constants.SPACING.LG : Constants.SPACING.LG })
            
            // 旅行小贴士
            Column() {
              Row() {
                Text('💡')
                  .fontSize(this.isSeniorMode ? 26 : 26)
                Text('旅行小贴士')
                  .fontSize(this.isSeniorMode ? 22 : Constants.FONT_SIZE.LG)
                  .fontColor(this.currentColors.TEXT_PRIMARY)
                  .fontWeight(FontWeight.Bold)
                  .margin({ left: this.isSeniorMode ? 3 : 4 })
              }
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
              
              ForEach(this.currentGuide.tips, (tip: string, index: number) => {
                Row() {
                  Column() {
                    Text(`${index + 1}`)
                      .fontSize(this.isSeniorMode ? 16 : Constants.FONT_SIZE.SM)
                      .fontColor('#FFFFFF')
                      .fontWeight(FontWeight.Bold)
                  }
                  .width(this.isSeniorMode ? 30 : 28)
                  .height(this.isSeniorMode ? 30 : 28)
                  .borderRadius(this.isSeniorMode ? 15 : 14)
                  .backgroundColor(this.currentColors.PRIMARY)
                  .justifyContent(FlexAlign.Center)
                  
                  Text(tip)
                    .fontSize(this.isSeniorMode ? 16 : Constants.FONT_SIZE.SM)
                    .fontColor(this.currentColors.TEXT_SECONDARY)
                    .margin({ left: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
                    .layoutWeight(1)
                }
                .width('100%')
                .padding({ top: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM, bottom: this.isSeniorMode ? Constants.SPACING.SM : Constants.SPACING.SM })
              })
            }
            .width('100%')
            .padding(this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.MD)
            .backgroundColor(this.currentColors.CARD_BG)
            .borderRadius(this.currentRadius.MEDIUM)
            .margin({ bottom: this.isSeniorMode ? Constants.SPACING.LG : Constants.SPACING.LG })
            
            // 关闭按钮
            CuteButton({
              text: '关闭攻略',
              emoji: '✕',
              type: 'secondary',
              btnSize: this.isSeniorMode ? 'medium' : 'medium',
              isSeniorMode: this.isSeniorMode,
              onBtnClick: () => {
                this.showGuideDialog = false
                this.currentGuide = null
              }
            })
            .width('100%')
          }
          .width('100%')
          .padding(this.isSeniorMode ? Constants.SPACING.MD : Constants.SPACING.LG)
        }
        .width('100%')
        .layoutWeight(1)
        .backgroundColor(this.currentColors.BACKGROUND)
      }
      .width(this.isSeniorMode ? '94%' : '90%')
      .height(this.isSeniorMode ? '88%' : '85%')
      .backgroundColor(this.currentColors.BACKGROUND)
      .borderRadius(this.currentRadius.XLARGE)
      .shadow({
        radius: Constants.SHADOW.LARGE.radius,
        color: Constants.SHADOW.LARGE.color,
        offsetX: 0,
        offsetY: 8
      })
    }
  }
  
  @Builder
  GuideSection() {
    Column() {
      Row() {
        Text('🔥')
          .fontSize(this.isSeniorMode ? 32 : 24)
        Text('热门景点攻略')
          .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
          .fontColor(this.currentColors.TEXT_PRIMARY)
          .fontWeight(FontWeight.Bold)
          .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : 4 })

        Blank()

        // AI 生成攻略入口按钮
        CuteButton({
          text: 'AI 生成',
          emoji: '🤖',
          type: 'primary',
          btnSize: this.isSeniorMode ? 'medium' : 'small',
          isSeniorMode: this.isSeniorMode,
          onBtnClick: () => {
            this.showAIDialog = true
            this.aiCityInput = ''
          }
        })
          .margin({ left: 0 })
      }
      .width('100%')
      .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
      
      List() {
        ForEach(this.hotGuides, (guide: TravelGuide) => {
          ListItem() {
            this.GuideCard(guide)
          }
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
        })
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.MD })
    }
    .width('100%')
  }
  
  @Builder
  AddEditDialog() {
    Column() {
      Text(this.editingItem ? '编辑景点' : '添加景点')
        .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XL)
        .fontColor(this.currentColors.TEXT_PRIMARY)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.LG })
      
      Scroll() {
        Column() {
          Column() {
            Text('景点名称')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formName,
              placeholder: '例如：清水寺',
              emoji: '🏛️',
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('位置')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteLocationPicker({
              selectedLocation: $formLocation,
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('描述')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formDescription,
              placeholder: '简单描述一下这个景点~',
              emoji: '📝',
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('评分')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            
            Row() {
              ForEach([1, 2, 3, 4, 5], (star: number) => {
                Text(star <= this.formRating ? '⭐' : '☆')
                  .fontSize(this.isSeniorMode ? 28 : 32)
                  .onClick(() => {
                    this.formRating = star
                  })
              })
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceEvenly)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('计划访问日期')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteDatePicker({
              selectedDate: $formVisitDate,
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD })
          
          Column() {
            Text('备注')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
              .fontColor(this.currentColors.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
            
            CuteInput({
              value: $formNote,
              placeholder: '添加备注信息~',
              emoji: '💭',
              isSeniorMode: this.isSeniorMode
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.LG })
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      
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
            this.saveAttraction()
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .width(this.isSeniorMode ? '92%' : '90%')
    .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.LG)
    .constraintSize({
      maxHeight: this.isSeniorMode ? '85%' : '80%'
    })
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
      Column() {
        Column() {
          Row() {
            Text(Constants.EMOJI.ATTRACTION)
              .fontSize(this.isSeniorMode ? 36 : 32)
            
            Text('景点收藏')
              .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.XL : Constants.FONT_SIZE.XXL)
              .fontColor(this.currentColors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Bold)
              .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
            
            Blank()
            
            if (!this.isSeniorMode && this.currentView === 'collection') {
              Text('🌸')
                .fontSize(20)
                .opacity(0.6)
              
              CuteButton({
                text: '添加',
                emoji: Constants.EMOJI.ADD,
                type: 'primary',
                btnSize: 'small',
                onBtnClick: () => {
                  this.showAddDialog = true
                }
              })
            }
          }
          .width('100%')
          
          Row() {
            Column() {
              Text('我的收藏')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                .fontColor(this.currentView === 'collection' ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY)
                .fontWeight(this.currentView === 'collection' ? FontWeight.Bold : FontWeight.Normal)
              if (this.currentView === 'collection') {
                Column()
                  .width(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG)
                  .height(4)
                  .backgroundColor(this.currentColors.PRIMARY)
                  .borderRadius(this.currentRadius.SMALL)
                  .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
              }
            }
            .layoutWeight(1)
            .height('100%')
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .onClick(() => {
              this.currentView = 'collection'
              this.showGuideDialog = false
              this.currentGuide = null
            })
            
            Column() {
              Text('热门攻略')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                .fontColor(this.currentView === 'guide' ? this.currentColors.PRIMARY : this.currentColors.TEXT_SECONDARY)
                .fontWeight(this.currentView === 'guide' ? FontWeight.Bold : FontWeight.Normal)
              if (this.currentView === 'guide') {
                Column()
                  .width(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG)
                  .height(4)
                  .backgroundColor(this.currentColors.PRIMARY)
                  .borderRadius(this.currentRadius.SMALL)
                  .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
              }
            }
            .layoutWeight(1)
            .height('100%')
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .onClick(() => {
              this.currentView = 'guide'
            })
          }
          .width('100%')
          .height(this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.XL)
          .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
          
          if (this.isSeniorMode && this.currentView === 'collection') {
            CuteButton({
              text: '添加景点',
              emoji: Constants.EMOJI.ADD,
              type: 'primary',
              btnSize: 'medium',
              isSeniorMode: this.isSeniorMode,
              onBtnClick: () => {
                this.showAddDialog = true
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
        
        if (this.currentView === 'collection') {
          if (this.attractions.length === 0) {
            Column() {
              Blank()
              EmptyState({
                emoji: '🗺️',
                title: '还没有收藏景点',
                message: '添加你想去的景点吧~',
                actionText: '添加景点',
                isSeniorMode: this.isSeniorMode,
                onAction: () => {
                  this.showAddDialog = true
                }
              })
              Blank()
            }
            .width('100%')
            .layoutWeight(1)
          } else {
            List() {
              ForEach(this.attractions, (item: Attraction) => {
                ListItem() {
                  this.AttractionCard(item)
                }
                .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
              })
            }
            .width('100%')
            .layoutWeight(1)
            .padding({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XL : Constants.SPACING.MD })
          }
        } else {
          Column() {
            this.GuideSection()
          }
          .width('100%')
          .layoutWeight(1)
        }
      }
      .width('100%')
      .height('100%')
      .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.MD)
      .key(this.themeRefreshKey.toString())
      
      if (this.showAddDialog || this.isEditing) {
        Column() {
          Blank()
          Column() {
            this.AddEditDialog()
          }
          .onClick(() => {})
          Blank()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.4)')
        .onClick(() => {
          this.resetForm()
          this.showAddDialog = false
        })
      }
      
      if (this.showGuideDialog) {
        Column() {
          Blank()
          this.GuideDetailDialog()
          Blank()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.showGuideDialog = false
          this.currentGuide = null
        })
      }

      // AI 生成攻略弹窗
      if (this.showAIDialog) {
        Stack() {
          // 半透明遮罩
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor('rgba(0, 0, 0, 0.5)')
            .onClick(() => {
              if (!this.isGenerating) {
                this.showAIDialog = false
              }
            })

          // 弹窗主体
          Column() {
            Row() {
              Text('🤖')
                .fontSize(this.isSeniorMode ? 36 : 28)
              Text('AI 生成旅行攻略')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.LG : Constants.FONT_SIZE.LG)
                .fontColor(this.currentColors.TEXT_PRIMARY)
                .fontWeight(FontWeight.Bold)
                .margin({ left: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })
              Blank()
              if (!this.isGenerating) {
                Text('✕')
                  .fontSize(this.isSeniorMode ? 28 : 22)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .onClick(() => {
                    this.showAIDialog = false
                  })
              }
            }
            .width('100%')
            .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG })

            Column() {
              Text('输入城市名')
                .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.SM)
                .fontColor(this.currentColors.TEXT_SECONDARY)
                .width('100%')
                .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })

              CuteInput({
                placeholder: '例如：西安、重庆、成都',
                value: $aiCityInput,
                emoji: '🌆',
                isSeniorMode: this.isSeniorMode
              })
                .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })

              // 快捷城市推荐
              if (!this.isGenerating) {
                Text('💡 热门城市，点击直接生成：')
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.XS)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .width('100%')
                  .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM })

                Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                  ForEach(['西安', '重庆', '成都', '北京', '上海', '长沙', '厦门', '三亚'], (c: string) => {
                    Text(c)
                      .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                      .fontColor(this.currentColors.PRIMARY)
                      .padding({
                        left: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM,
                        right: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM,
                        top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS,
                        bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS
                      })
                      .backgroundColor(this.currentColors.PRIMARY_LIGHT)
                      .borderRadius(this.currentRadius.MEDIUM)
                      .margin({
                        right: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM,
                        bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.SM : Constants.SPACING.SM
                      })
                      .onClick(() => {
                        this.aiCityInput = c
                      })
                  }, (c: string) => c)
                }
                .width('100%')
                .margin({ bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.MD })
              }
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            // Loading 或 操作按钮
            if (this.isGenerating) {
              Column() {
                LoadingProgress()
                  .color(this.currentColors.PRIMARY)
                  .width(this.isSeniorMode ? 48 : 36)
                  .height(this.isSeniorMode ? 48 : 36)
                Text('AI 正在精心撰写攻略...')
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.MD : Constants.FONT_SIZE.MD)
                  .fontColor(this.currentColors.TEXT_PRIMARY)
                  .fontWeight(FontWeight.Medium)
                  .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD })
                Text('大约需要 1 秒，请稍候 ✨')
                  .fontSize(this.isSeniorMode ? Constants.SENIOR_FONT_SIZE.SM : Constants.FONT_SIZE.SM)
                  .fontColor(this.currentColors.TEXT_SECONDARY)
                  .margin({ top: this.isSeniorMode ? Constants.SENIOR_SPACING.XS : Constants.SPACING.XS })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Center)
              .padding({
                top: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM,
                bottom: this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.SM
              })
            } else {
              Row() {
                CuteButton({
                  text: '取消',
                  type: 'outline',
                  btnSize: this.isSeniorMode ? 'medium' : 'medium',
                  isSeniorMode: this.isSeniorMode,
                  onBtnClick: () => {
                    this.showAIDialog = false
                  }
                })
                  .layoutWeight(1)

                Blank().width(this.isSeniorMode ? Constants.SENIOR_SPACING.MD : Constants.SPACING.MD)

                CuteButton({
                  text: '生成攻略',
                  emoji: '✨',
                  type: 'primary',
                  btnSize: this.isSeniorMode ? 'medium' : 'medium',
                  isSeniorMode: this.isSeniorMode,
                  onBtnClick: async () => {
                    const input = this.aiCityInput.trim()
                    if (!input) {
                      prompt.showToast({ message: '请先输入城市名' })
                      return
                    }
                    // 👇 第0步：先在本地 hotGuides 里查是否已有该城市的真实攻略（名字完全一致），有就直接用（避免调AI失败把真实攻略覆盖了）
                    const localGuide: TravelGuide | undefined = this.hotGuides.find((g: TravelGuide) => {
                      if (g.name === input) return true
                      // 模糊匹配：hotGuides[i].name 包含 input，或反过来
                      return g.name.indexOf(input) >= 0 || input.indexOf(g.name) >= 0
                    })
                    if (localGuide !== undefined) {
                      const intro: string = localGuide.intro || ''
                      const isBadIntro: boolean =
                        intro.indexOf('无法连接网络') >= 0 ||
                        intro.indexOf('通用旅行建议') >= 0 ||
                        intro.indexOf('连接不稳定') >= 0 ||
                        intro.indexOf('异常') >= 0 ||
                        intro.indexOf('接口') >= 0
                      // 本地已经有好的攻略（不是失败兜底），直接打开详情，不调AI
                      if (!isBadIntro) {
                        prompt.showToast({ message: `已加载「${localGuide.name}」本地攻略 ✅` })
                        this.currentGuide = localGuide
                        this.showGuideDialog = true
                        this.isGenerating = false
                        this.showAIDialog = false
                        return
                      }
                    }
                    this.isGenerating = true
                    try {
                      const guide: TravelGuide = await this.aiClient.generateTravelGuide(input)
                      // 1. 优化同名攻略更新：只有新攻略比旧攻略好（新的不是失败兜底）才替换；否则保留本地好的
                      const existingIdx: number = this.hotGuides.findIndex((g: TravelGuide) => {
                        return g.name === guide.name ||
                          g.name.indexOf(guide.name) >= 0 ||
                          guide.name.indexOf(g.name) >= 0
                      })
                      const newGuideIntro: string = guide.intro || ''
                      const newIsBad: boolean =
                        newGuideIntro.indexOf('无法连接网络') >= 0 ||
                        newGuideIntro.indexOf('通用旅行建议') >= 0 ||
                        newGuideIntro.indexOf('连接不稳定') >= 0 ||
                        newGuideIntro.indexOf('异常') >= 0 ||
                        newGuideIntro.indexOf('接口') >= 0
                      if (existingIdx >= 0) {
                        const existingGuide: TravelGuide = this.hotGuides[existingIdx]
                        const oldIntro: string = existingGuide.intro || ''
                        const oldIsBad: boolean =
                          oldIntro.indexOf('无法连接网络') >= 0 ||
                          oldIntro.indexOf('通用旅行建议') >= 0 ||
                          oldIntro.indexOf('连接不稳定') >= 0 ||
                          oldIntro.indexOf('异常') >= 0 ||
                          oldIntro.indexOf('接口') >= 0
                        // 新攻略是好的 → 替换；新是坏的但旧也是坏的 → 替换新的；新是坏的旧是好的 → 保留旧的不动
                        if (!newIsBad || oldIsBad) {
                          const copy: TravelGuide[] = this.hotGuides.slice()
                          copy[existingIdx] = guide
                          // 把新生成的移到最前面
                          const saved: TravelGuide = copy.splice(existingIdx, 1)[0]
                          copy.unshift(saved)
                          this.hotGuides = copy
                        }
                      } else {
                        // 2. 没有同名攻略，新生成的放到最前面
                        this.hotGuides = [guide, ...this.hotGuides]
                      }
                      // 3. 自动打开攻略详情
                      this.currentGuide = guide
                      this.showGuideDialog = true
                      prompt.showToast({ message: `已生成「${guide.name}」攻略 ✅` })
                    } catch (e) {
                      console.error('AI generate guide error:', JSON.stringify(e))
                      prompt.showToast({ message: '生成失败，请重试' })
                    } finally {
                      this.isGenerating = false
                      this.showAIDialog = false
                    }
                  }
                })
                  .layoutWeight(1)
              }
              .width('100%')
            }
          }
          .width(this.isSeniorMode ? '92%' : '82%')
          .padding(this.isSeniorMode ? Constants.SENIOR_SPACING.LG : Constants.SPACING.LG)
          .backgroundColor(this.currentColors.CARD_BG)
          .borderRadius(this.currentRadius.XLARGE)
          .shadow({
            radius: Constants.SHADOW.LARGE.radius,
            color: Constants.SHADOW.LARGE.color,
            offsetX: 0,
            offsetY: 8
          })
        }
        .width('100%')
        .height('100%')
        .alignContent(Alignment.Center)
        .zIndex(999)
      }
    }
    .width('100%')
    .height('100%')
  }
}
