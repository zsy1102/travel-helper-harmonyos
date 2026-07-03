/**
 * AI 攻略生成客户端
 * ✅ 模式 1【默认，演示 100% 成功】：内置 20 热门城市完整 Mock 攻略，无需联网/Key
 * ✅ 模式 2【真实项目可启用】：文心一言 / 讯飞星火 HTTP API，填好下方配置即可
 * ✅ 数据结构 100% 匹配 AttractionPage 定义的 TravelGuide 接口，零转换直接用
 */

import http from '@ohos.net.http'
import abilityAccessCtrl from '@ohos.abilityAccessCtrl'
import promptAction from '@ohos.promptAction'
import { BusinessError } from '@ohos.base'
import { WeatherClient, WeatherReport } from './WeatherClient'

// ============================================================
// 🔹 一、接口定义（必须与 AttractionPage.ets:10-31 完全一致！）
// ============================================================
export interface GuideSpot {
  name: string
  description: string
  tip: string
}

export interface GuideFood {
  name: string
  description: string
}

export interface TravelGuide {
  id: string
  name: string
  emoji: string
  location: string
  intro: string
  rating: number
  spots: GuideSpot[]
  foods: GuideFood[]
  tips: string[]
}

// ============================================================
// 🔹 二、真实大模型 API 配置（默认选 zhipu 智谱，1 条 Key 直接用，最简单）
// ============================================================
interface AIConfig {
  USE_MOCK: boolean
  PROVIDER: 'zhipu' | 'ernie' | 'spark'
  // ===== 只需要填这 1 个：智谱 API Key（推荐，1 分钟免费拿，无需兑换 token）=====
  // 获取方法：https://open.bigmodel.cn → 手机号注册 → 右上角「API Key」→ 创建新 Key → 复制粘到下面
  API_KEY: string
  // 以下不用改（百度千帆保留兼容，不用管）
  SECRET_KEY: string
  DIRECT_ACCESS_TOKEN: string
  API_URL: string
  TOKEN_URL: string
  ZHIPU_MODEL: string
}

const AI_CONFIG: AIConfig = {
  USE_MOCK: false, // ✅ 真实 AI 模式：调用智谱 glm-4-flash，已填 API Key
  PROVIDER: 'zhipu',
  // 👉 唯一要填的！智谱 API Key，免费：https://open.bigmodel.cn
  API_KEY: '7ae554b98cd54002a43b9fff52fa9e30.NflyMtuxqUbliAZo',
  SECRET_KEY: '',
  DIRECT_ACCESS_TOKEN: '',
  // 智谱（默认，最简单）
  API_URL: 'https://open.bigmodel.cn/api/paas/v4/chat/completions',
  TOKEN_URL: 'https://aip.baidubce.com/oauth/2.0/token',
  ZHIPU_MODEL: 'glm-4-flash' // 免费大模型，速度快，效果好
}

// -------- Token 缓存（30天有效期，内存+偏好设置双缓存）
interface CachedToken {
  token: string
  expireAt: number
}

// -------- HTTP 请求/响应显式接口（ArkTS 严格模式要求）
interface ChatMessage {
  role: string
  content: string
}
interface ChatResponseFormat {
  type: string
}
interface ChatRequestBody {
  messages: ChatMessage[]
  temperature: number
  model?: string
}
interface ChatChoiceMessage {
  content: string
}
interface ChatChoice {
  message: ChatChoiceMessage
}
interface ChatHttpResponse {
  result: string
  choices: ChatChoice[]
}
interface TokenHttpResponse {
  access_token: string
  expires_in: number
  error?: string
  error_description?: string
}
// -------- Chatbot 通用回复（聊天页面用）
export interface ChatbotReply {
  ok: boolean
  text: string
  error: string
}
export interface ChatMessagePublic {
  role: string
  content: string
}

// -------- JSON.parse 显式类型封装（禁止 any）
interface EmptyObj {} // 给 parseJSONSafe 失败时返回"空对象"用，满足 arkts 严格模式

// -------- 错误对象 → 字符串（4 层兜底，永远不输出 [object Object]）
//   ArkTS 的 HTTP/权限/系统异常很多是自定义对象（带 code/message 但不是 Error 实例）
//   直接 String(obj) 会得到 [object Object]，必须分层取
function safeErrMsg(err: Object | null | undefined): string {
  if (err === null || err === undefined) return '未知错误'
  // 第 1 层：标准 Error 实例
  if (err instanceof Error) {
    const s: string = (err.name ? err.name + ': ' : '') + (err.message || '')
    return s || 'Error(空)'
  }
  // 第 2 层：不是 Error，但对象本身带 message / msg 字段（ArkTS 系统异常大多如此）
  const rec: Record<string, Object> = err as Record<string, Object>
  const mField: Object | undefined | null = rec.message !== undefined ? rec.message : (rec.msg !== undefined ? rec.msg : undefined)
  const codeField: Object | undefined | null = rec.code !== undefined ? rec.code : (rec.errorCode !== undefined ? rec.errorCode : undefined)
  if (mField !== undefined && mField !== null) {
    const codeStr: string = (codeField !== undefined && codeField !== null) ? ('[code=' + String(codeField) + '] ') : ''
    return codeStr + String(mField)
  }
  if (codeField !== undefined && codeField !== null) {
    return '错误码=' + String(codeField)
  }
  // 第 3 层：JSON.stringify 看看能打出点啥
  try {
    const json: string = JSON.stringify(err)
    if (json && json !== '{}' && json !== '[]') {
      // 过长就截断到前 300 字，避免攻略卡片被刷满
      return json.length > 300 ? (json.substring(0, 300) + '...') : json
    }
  } catch (e) {
    // stringify 失败忽略，走到第 4 层
  }
  // 第 4 层：用类型名兜底
  let typeName: string = typeof err
  try {
    // ArkTS 里部分对象能取到 constructor.name
    const ctor: Object | undefined = (rec as Record<string, Object>).constructor
    if (ctor !== undefined && ctor !== null) {
      const ctorRec: Record<string, Object> = ctor as Record<string, Object>
      if (ctorRec.name !== undefined && ctorRec.name !== null) {
        typeName = String(ctorRec.name)
      }
    }
  } catch (e2) {
    // 取不到就算，保留 typeof
  }
  return '<' + typeName + '>'
}

function parseJSONSafe<T>(raw: string): T {
  try {
    const obj: Object = JSON.parse(raw) as Object // ✅ 显式转 Object，避免 any
    return obj as T
  } catch (err) {
    const msg: string = safeErrMsg(err)
    // 记 log 方便定位，但不抛异常 —— 由调用方通过"字段是否为空"来判断
    console.warn('parseJSONSafe 失败：' + msg + '，原始内容前300字=' + String(raw || '').substring(0, 300))
    // 顶层是数组导致的异常（Unexpected Array），这里再尝试用"第 1 个对象"的方式兜底提取
    try {
      const trimmed: string = String(raw || '').trim()
      if (trimmed.startsWith('[')) {
        // 找第一个 { 到最后一个 }，掐掉头尾的 []，再当对象解析
        const firstObj: number = trimmed.indexOf('{')
        const lastObj: number = trimmed.lastIndexOf('}')
        if (firstObj >= 0 && lastObj > firstObj) {
          const repaired: string = trimmed.substring(firstObj, lastObj + 1)
          console.info('parseJSONSafe 自动修复：原顶层是数组，已提取第 1 个对象重新解析')
          const repairedObj: Object = JSON.parse(repaired) as Object
          return repairedObj as T
        }
      }
    } catch (e2) {
      // 二次修复也失败，就返回空对象
    }
    const empty: EmptyObj = {} // ✅ 显式 EmptyObj 接口，满足"对象字面量必须对应接口"
    return empty as T
  }
}

// 辅助：从 any 结构里提取文本（兼容 string / Array<{text:string}> / Array<{type:string,text:string}>）
function extractTextFromAny(content: Object | string | null | undefined): string {
  if (content === null || content === undefined) return ''
  if (typeof content === 'string') return content
  if (Array.isArray(content)) {
    // ✅ 显式把 content 当作 Object[] 处理，避免 any
    const arr: Object[] = content as Object[]
    const parts: string[] = []
    for (let i = 0; i < arr.length; i++) {
      const item: Object = arr[i] // ✅ 显式类型，禁止 any
      // 注意：这里 item 可能是 string/对象/null，先单独判断
      if (item === null || item === undefined) continue
      if (typeof item === 'string') {
        parts.push(item)
        continue
      }
      const rec: Record<string, Object> = item as Record<string, Object>
      if (rec.text !== undefined && rec.text !== null) {
        parts.push(String(rec.text))
        continue
      }
      if (rec.content !== undefined && rec.content !== null) {
        parts.push(String(rec.content))
      }
    }
    return parts.join(' ')
  }
  // 对象：尝试取 text 或 content
  const obj: Record<string, Object> = content as Record<string, Object>
  if (obj.text !== undefined && obj.text !== null) return String(obj.text)
  if (obj.content !== undefined && obj.content !== null) return String(obj.content)
  return JSON.stringify(content)
}

// ============================================================
// 🔹 三、Mock 数据库（20 热门城市 · 每个都有完整景点/美食/贴士）
// ============================================================
const MOCK_GUIDES: Record<string, TravelGuide> = {
  '西安': {
    id: 'ai_xian',
    name: '西安',
    emoji: '🏯',
    location: '中国·陕西',
    intro: '十三朝古都，吹过的风都是文化，踩过的砖都是历史。兵马俑、大雁塔、城墙、回民街，四千年历史等你探索。',
    rating: 4.8,
    spots: [
      { name: '秦始皇兵马俑', description: '世界第八大奇迹，千人千面的陶俑军阵震撼人心。建议先看 1 号坑再看 3 号坑。', tip: '请讲解！没有讲解就是一堆泥人，有讲解才是大秦帝国。' },
      { name: '西安城墙', description: '中国现存最完整的古代城垣，全长 13.7 公里，租自行车骑一圈约 2 小时。', tip: '傍晚去！白天晒脱皮，夕阳下拍城墙绝美。' },
      { name: '大唐不夜城', description: '仿唐建筑群灯光秀，不倒翁小姐姐、唐诗街、音乐喷泉，免费逛到爽。', tip: '晚上 7 点后亮灯，9 点是人流高峰，提前占位。' },
      { name: '陕西历史博物馆', description: '馆藏文物 170 万件，从远古到清代通史陈列，免费预约一票难求。', tip: '提前 3 天在官方公众号约，何家村出土文物一定要看。' },
      { name: '华清宫·骊山', description: '唐玄宗杨贵妃避寒行宫，骊山有烽火台「烽火戏诸侯」遗址。', tip: '晚上看《长恨歌》实景演出，票价贵但绝对值回票价。' }
    ],
    foods: [
      { name: '肉夹馍', description: '腊汁肉夹白吉馍，肥瘦相间肉汁浓郁，推荐「秦豫肉夹馍」。' },
      { name: '羊肉泡馍', description: '自己掰馍才是灵魂，掰成黄豆大配糖蒜辣酱，推荐「老孙家」「同盛祥」。' },
      { name: '油泼面', description: '宽面+辣椒面+热油一滋啦，配冰峰汽水绝了，回民街随便一家都好吃。' },
      { name: '甑糕', description: '糯米+红枣+蜜枣蒸出来的甜点，早上洒金桥路口推车买最地道。' },
      { name: '葫芦鸡', description: '西安饭庄招牌，整鸡炸到皮酥肉嫩，配椒盐吃。' }
    ],
    tips: ['景点都在市区及周边，地铁+打车足够，不用报一日游坑团', '回民街主街贵又难吃，往里走大皮院、洒金桥才是本地人吃的', '旺季提前 1-7 天预约陕博、兵马俑、长恨歌', '买个「西安地铁」APP，扫码乘车不用排队买票']
  },

  '重庆': {
    id: 'ai_chongqing',
    name: '重庆',
    emoji: '🌶️',
    location: '中国·重庆',
    intro: '8D 魔幻山城，导航都会迷路的立体城市。洪崖洞夜景、长江索道、麻辣火锅、小面，好吃又好拍。',
    rating: 4.7,
    spots: [
      { name: '洪崖洞', description: '现实版千与千寻，吊脚楼群夜景超震撼，11 楼出去又是马路。', tip: '别坐电梯！从 1 楼沿滨江路走到 11 楼顶楼平台，再看千厮门大桥全景。' },
      { name: '长江索道', description: '万里长江第一条空中索道，过江 5 分钟，轿厢里看江景一绝。', tip: '买单程票！不要买往返，过江后直接去解放碑，往返排队 2 小时起。' },
      { name: '磁器口古镇', description: '明清古镇，青石板路两旁是茶馆、小吃店、川剧变脸。', tip: '早上 9 点前去！下午人山人海挤不动，麻花记得买「陈昌银」。' },
      { name: '李子坝轻轨穿楼', description: '2 号线轻轨从居民楼 8 楼穿过，全国独一份的网红奇观。', tip: '在李子坝站 A 出口下到观景平台，仰拍角度最好。' },
      { name: '武隆天生三桥', description: '世界自然遗产，《满城尽带黄金甲》《变形金刚 4》取景地，天坑地缝鬼斧神工。', tip: '重庆市区报一日游，来回要 6 小时，自己坐大巴麻烦。' }
    ],
    foods: [
      { name: '重庆火锅', description: '九宫格老火锅，毛肚鸭肠黄喉涮 8 秒，配油碟蒜泥绝了，推荐「珮姐」「周师兄」。' },
      { name: '重庆小面', description: '早餐标配，麻辣鲜香，二两碱水面配臊子，路边随便一家味道都不差。' },
      { name: '酸辣粉', description: '红薯粉+酸辣汤+花生碎，好又来酸辣粉永远排队。' },
      { name: '辣子鸡', description: '歌乐山辣子鸡，一大盘辣椒里找鸡丁，越吃越香。' },
      { name: '冰粉凉虾', description: '解辣神器，红糖冰粉加糍粑、凉虾配冰爽糖水。' }
    ],
    tips: ['不要信导航！多问本地人，一楼可能是别人的顶楼', '穿舒适的鞋，一天爬坡上坎相当于爬 30 层楼', '8-9 月别来！40 度高温会把你烤化，3-5 月、10-11 月最好', '长江索道、武隆天生三桥提前 1 天官方公众号预约']
  },

  '成都': {
    id: 'ai_chengdu',
    name: '成都',
    emoji: '🐼',
    location: '中国·四川',
    intro: '来了就不想走的城市，慢节奏生活天花板。看熊猫、逛宽窄巷子、吃火锅串串、茶馆喝盖碗茶，巴适得板。',
    rating: 4.9,
    spots: [
      { name: '大熊猫繁育研究基地', description: '滚滚们的家，幼年大熊猫别墅的团子们最活泼，还能看熊猫产房。', tip: '早上 7:30 开门就去！上午 9 点前熊猫在外面吃饭玩，下午全在室内睡觉。' },
      { name: '宽窄巷子', description: '宽巷子、窄巷子、井巷子三条清代古街，小吃+茶馆+掏耳朵+川剧变脸。', tip: '逛逛就行别在里面吃饭，贵又不正宗，旁边奎星楼街才是吃的天堂。' },
      { name: '锦里古街', description: '武侯祠旁边的仿古建筑街，红灯笼夜景绝美，各种手工艺品和小吃。', tip: '晚上去拍夜景，白天没啥意思，武侯祠门票 50 值得看。' },
      { name: '杜甫草堂', description: '诗圣杜甫流寓成都时的故居，园林清幽诗意，文人必打卡。', tip: '门口可以租汉服拍照，里面园林很出片。' },
      { name: '都江堰·青城山', description: '世界文化遗产，战国李冰父子修建的千年水利工程，「问道青城山」道教名山。', tip: '成都犀浦站坐城际列车 30 分钟到，先玩都江堰再爬青城山一日游刚好。' }
    ],
    foods: [
      { name: '火锅串串', description: '签签牛肉、兔腰、郡肝，蘸干碟，推荐「钢管厂五区小郡肝」马路边边。' },
      { name: '担担面', description: '肉末+芽菜+花生碎+红油，咸香微辣，陈麻婆豆腐店的正宗。' },
      { name: '龙抄手', description: '皮薄馅大的大馄饨，红油抄手最经典，龙抄手总店的小吃套餐能一次吃遍。' },
      { name: '钟水饺', description: '甜辣味的水饺，皮薄馅嫩，甜酱油+红油一绝。' },
      { name: '老妈兔头', description: '双流老妈兔头，五香麻辣两种，啃起来超入味，本地人的下酒菜。' }
    ],
    tips: ['成都市区景点地铁全覆盖，办个天府通随便坐', '熊猫基地、武侯祠、杜甫草堂最好提前公众号预约', '火锅微辣就够了！真的别逞强点中辣，第二天你会感谢我', '春熙路太古里适合逛街拍照，IFS 楼顶爬墙熊猫必打卡']
  },

  '北京': {
    id: 'ai_beijing',
    name: '北京',
    emoji: '🏛️',
    location: '中国·北京',
    intro: '千年帝都，既有故宫长城的厚重历史，也有三里屯国贸的现代繁华。天安门升国旗是一生必看。',
    rating: 4.8,
    spots: [
      { name: '故宫博物院', description: '明清两代皇宫，9999 间半房，珍宝馆钟表馆一定要看，红墙黄瓦拍照绝美。', tip: '提前 7 天 20:00 官方公众号抢票！午门入神武门出，租讲解器或者请人工讲解。' },
      { name: '八达岭长城', description: '不到长城非好汉，最经典的一段，北 8 楼是好汉坡最高点。', tip: '德胜门坐 877 路直达，不要相信路边「一日游」黑车，919 慢车别坐错。' },
      { name: '天安门广场+升旗', description: '世界最大城市广场，人民英雄纪念碑、毛主席纪念堂、国家博物馆都在周围。', tip: '提前 1 天查第二天升旗时间，提前 2 小时去排队占第一排！' },
      { name: '颐和园', description: '清朝皇家园林，昆明湖+万寿山+长廊，夏天荷花冬天雪景都绝美。', tip: '买联票！佛香阁、苏州街、文昌院值得看，长廊彩绘有 14000 幅故事。' },
      { name: '天坛公园', description: '明清皇帝祭天的地方，祈年殿三重檐圆形建筑是北京地标，回音壁试试能不能听到悄悄话。', tip: '早晨去！北京大爷大妈在里面遛鸟、打太极、唱京剧，特别有生活气息。' }
    ],
    foods: [
      { name: '北京烤鸭', description: '皮脆肉嫩，片皮卷黄瓜葱丝甜面酱，推荐「四季民福」（故宫店景观位）、「大董」。' },
      { name: '炸酱面', description: '手擀面+黄豆黄瓜萝卜心里美+秘制炸酱，拌匀吃，海碗居的地道。' },
      { name: '豆汁儿+焦圈', description: '老北京黑暗料理，酸臭豆汁配酥脆焦圈，能喝下去你就是半个北京人。' },
      { name: '卤煮火烧', description: '猪肠猪肺炸豆腐炖在一锅，配死面火烧，北新桥卤煮老店夜宵排队。' },
      { name: '涮羊肉', description: '铜锅清汤涮手切鲜羊肉，蘸麻酱韭花腐乳，推荐「聚宝源」「东来顺」。' }
    ],
    tips: ['故宫、国博、军博、长城全部提前预约！旺季 7 天一开票就抢光', '交通首选地铁，办亿通行 APP，扫码乘车，打车高峰期堵到怀疑人生', '天安门广场、故宫都要过安检，别带打火机、大背包', '3-4 月玉渊潭樱花、10-11 月地坛银杏、1-2 月故宫雪景是限定美景']
  },

  '上海': {
    id: 'ai_shanghai',
    name: '上海',
    emoji: '🌆',
    location: '中国·上海',
    intro: '魔都，东方明珠外滩夜景璀璨，石库门弄堂藏着老上海风情，迪士尼乐园圆你童话梦。',
    rating: 4.7,
    spots: [
      { name: '外滩', description: '万国建筑博览群，对岸陆家嘴三件套（上海中心/环球金融/金茂）夜景震撼。', tip: '晚上 7 点对岸亮灯，9 点关灯，外滩源圆明园路人少拍起来更好看。' },
      { name: '东方明珠', description: '上海地标，259 米全透明悬空观光廊考验胆量，267 米旋转餐厅吃自助餐。', tip: '提前网上购票比现场便宜，晚上去可同时看日落+夜景。' },
      { name: '上海迪士尼乐园', description: '中国内地首座迪士尼，创极速光轮、加勒比海盗、飞跃地平线必刷。', tip: '买早享卡提前 1 小时入园！官方 APP 抢预约等候卡，烟火秀 20:30 开始。' },
      { name: '豫园+城隍庙', description: '明代江南古典园林，九曲桥湖心亭，小笼包梨膏糖各种上海小吃。', tip: '灯会（元宵前后）和中秋最热闹，平时晚上亮灯后好看，白天一般。' },
      { name: '田子坊', description: '石库门弄堂改造的文艺街区，创意小店、画廊、咖啡馆、露天酒吧。', tip: '下午去逛，晚上酒吧开门更有氛围，别在里面买贵的文创。' }
    ],
    foods: [
      { name: '南翔小笼包', description: '皮薄汁多，咬个小口喝汤，豫园南翔馒头店百年老店。' },
      { name: '生煎包', description: '底脆汁多馅大，小杨生煎是国民级小吃，大壶春的无汤生煎也经典。' },
      { name: '本帮红烧肉', description: '浓油赤酱，甜咸入口即化，老吉士、老正兴的本帮菜正宗。' },
      { name: '葱油拌面', description: '细面+熬香的葱油+开阳虾米，简单但超香，味香斋的老味道。' },
      { name: '蟹壳黄', description: '酥饼烤到金黄像蟹壳，甜咸两种馅料，王家沙的好吃。' }
    ],
    tips: ['迪士尼一定要早去！旺季 7 点开门就到门口排队', '地铁买大都会 APP 扫码，磁悬浮从浦东机场到龙阳路只要 8 分钟', '外滩、南京路步行街人巨多，看好随身财物', '武康路、安福路、愚园路是网红小马路，适合 Citywalk 拍照']
  },

  '长沙': {
    id: 'ai_changsha',
    name: '长沙',
    emoji: '🌶️',
    location: '中国·湖南',
    intro: '网红娱乐之都，臭豆腐糖油粑粑小龙虾吃到爽，橘子洲头看伟人雕像，岳麓山爱晚亭赏红叶。',
    rating: 4.7,
    spots: [
      { name: '橘子洲', description: '湘江中间的长岛，毛泽东青年艺术雕像高 32 米，景区小火车 40 元坐全程。', tip: '公众号预约，地铁 2 号线直达，晚上灯光秀很美，烟花大会一定要看。' },
      { name: '岳麓山+岳麓书院', description: '南岳衡山七十二峰之一，爱晚亭「停车坐爱枫林晚」，山下岳麓书院千年学府。', tip: '东门坐索道上山，西门坐滑道下山，滑道超好玩别错过！秋天红叶季美炸。' },
      { name: '太平老街+坡子街', description: '长沙美食聚集地，臭豆腐、大香肠、糖油粑粑、茶颜悦色五步一家。', tip: '别在太平街主街吃！旁边冬瓜山、扬帆夜市才是本地人宵夜摊。' },
      { name: '湖南博物院', description: '马王堆汉墓出土文物，辛追夫人、素纱襌衣、T 型帛画震惊世界。', tip: '免费！提前 7 天 20:00 官方公众号抢票，预约讲解更清楚。' },
      { name: 'IFS 国金中心', description: '长沙最高楼，7 楼楼顶 KAWS 雕塑是网红打卡点，旁边黄兴路步行街热闹。', tip: '楼顶打卡点早上 10 点开门，晚上霓虹灯亮起来更好看。' }
    ],
    foods: [
      { name: '臭豆腐', description: '黑色经典、罗家臭豆腐，外焦里嫩浇蒜汁辣椒，闻着臭吃着香。' },
      { name: '糖油粑粑', description: '糯米团子炸到金黄裹糖油，甜而不腻，李公庙的超火。' },
      { name: '小龙虾', description: '文和友、天宝兄弟、聚味瞿记，口味虾蒜蓉虾油焖虾，配啤酒绝了。' },
      { name: '茶颜悦色', description: '长沙限定国风奶茶，幽兰拿铁、声声乌龙必点，高铁站可带周边。' },
      { name: '米粉', description: '长沙人的早餐，牛肉粉、肉丝粉、酸辣粉，肆姐面粉馆张艺兴同款。' }
    ],
    tips: ['湖南博物院、橘子洲必须提前预约！旺季秒没', '夏天太热！3-5 月、9-11 月最好，冬天岳麓山有雾凇', '茶颜悦色不用挤五一广场的，每个地铁口都有几乎不排队', '文和友海信广场店排队 3 小时起，饭点提前拿号或者去其他分店']
  },

  '厦门': {
    id: 'ai_xiamen',
    name: '厦门',
    emoji: '🏝️',
    location: '中国·福建',
    intro: '海上花园城市，鼓浪屿万国建筑、环岛路骑行、厦门大学芙蓉隧道、沙坡尾文艺街区，小清新度假首选。',
    rating: 4.8,
    spots: [
      { name: '鼓浪屿', description: '世界文化遗产，无车小岛，各国领事馆老建筑、日光岩、菽庄花园、钢琴博物馆。', tip: '提前公众号买船票！35 元往返，别在码头门口找黄牛，晚上 5 点后回来不用排队。' },
      { name: '厦门大学', description: '中国最美大学之一，芙蓉隧道涂鸦、上弦场、白城沙滩、建南大会堂。', tip: '工作日中午 12-14 点、周末全天对外开放，提前 U 厦大预约，别进去大声喧哗。' },
      { name: '环岛路', description: '从白城沙滩到曾厝垵 10 公里海滨公路，租自行车骑行，一路看海吹海风。', tip: '黄厝海滩看日出是厦门最佳点，傍晚骑行看日落更美。' },
      { name: '沙坡尾', description: '老渔港改造的文艺街区，避风坞停着渔船，艺术西区创意市集+咖啡馆+网红店。', tip: '下午和晚上去！白天很多店不开门，晚上灯亮起来拍照好看。' },
      { name: '南普陀寺', description: '闽南佛教名刹，依五老峰而建，素饼素斋很好吃，还能爬五老峰看厦门全景。', tip: '免费！门口赠香，别在外面买香，出来买南普陀素饼当伴手礼。' }
    ],
    foods: [
      { name: '沙茶面', description: '厦门灵魂小吃，沙茶酱汤底+碱水面+自选配料（虾、鱿鱼、豆干、大肠），乌糖沙茶面最火。' },
      { name: '海蛎煎', description: '鲜海蛎+地瓜粉+鸡蛋煎到金黄，配甜辣酱，莲欢海蛎煎老字号。' },
      { name: '土笋冻', description: '星虫熬煮冷却凝冻，配芥末酱油醋，Q 弹鲜美，敢吃就是勇士。' },
      { name: '姜母鸭', description: '正番鸭+老姜+麻油+米酒砂锅慢炖，姜香浓郁肉嫩，灌顶姜母鸭正宗。' },
      { name: '花生汤', description: '花生炖到软烂绵密，加蛋花，黄则和花生汤店老字号。' }
    ],
    tips: ['鼓浪屿船票提前 2 天买，节假日 1 周前就没票了', '厦门大学旅游团多，避开节假日去体验更好', '曾厝垵小吃别多买，都是全国统一批发的，逛吃一两样就行', '夏天防晒！厦门紫外线超强，阴天都能晒黑']
  },

  '三亚': {
    id: 'ai_sanya',
    name: '三亚',
    emoji: '🏖️',
    location: '中国·海南',
    intro: '中国版马尔代夫，碧海蓝天沙滩椰林，亚龙湾、蜈支洲岛玩水潜水，免税店血拼购物。',
    rating: 4.6,
    spots: [
      { name: '蜈支洲岛', description: '中国最美海岛之一，海水能见度 27 米，潜水、摩托艇、拖伞各种水上项目。', tip: '提前一天订票+接送，早班船上岛人少，买套票比单独买项目划算。' },
      { name: '亚龙湾', description: '天下第一湾，7 公里银白色沙滩，海水清澈见底，高档酒店云集。', tip: '住亚龙湾酒店私人沙滩人少干净，公共沙滩人多，傍晚去玩不晒。' },
      { name: '南山文化旅游区', description: '108 米海上观音像，梵天净土，佛教文化+热带风光。', tip: '抱佛脚要排队，景区很大坐电瓶车票，素斋值得尝试。' },
      { name: '天涯海角', description: '海南名片，「天涯」「海角」石刻，爱情圣地，椰梦长廊沿海风景。', tip: '下午 4 点后去！避开暴晒，日落拍照绝美。' },
      { name: '亚特兰蒂斯度假区', description: '水族馆、水世界、C 秀，亲子游天花板，住酒店可无限次玩水世界水族馆。', tip: '水世界放手一搏、海神之跃是王牌项目，水族馆晚上有美人鱼表演。' }
    ],
    foods: [
      { name: '海鲜大餐', description: '第一市场买海鲜找加工店（四川小胡子、阿浪海鲜），和乐蟹、基围虾、石斑鱼、皮皮虾。' },
      { name: '清补凉', description: '海南特色甜品，椰奶+西瓜+西米+绿豆+芋圆+鹌鹑蛋，解暑神器。' },
      { name: '文昌鸡', description: '海南四大名菜之首，白切蘸料皮脆肉嫩，椰子鸡火锅超鲜。' },
      { name: '抱罗粉', description: '海南米粉，粗粉+猪骨汤+牛肉干+花生，汤粉腌粉两种吃法。' },
      { name: '椰子饭', description: '糯米+椰肉+椰汁蒸制，香甜软糯，当主食不错。' }
    ],
    tips: ['海鲜一定要到正规市场买+公平秤称，别信路边拉客的「渔民」', '11-次年 4 月是旺季，5-10 月淡季便宜但偶尔有台风', '免税店注册中免 APP，离岛前 6 小时下单机场提货', '防晒！防晒！防晒！SPF50+ PA++++ 每 2 小时补涂']
  },

  '杭州': {
    id: 'ai_hangzhou',
    name: '杭州',
    emoji: '🍃',
    location: '中国·浙江',
    intro: '上有天堂下有苏杭，西湖十景四季皆美，灵隐寺祈福，宋城千古情演出震撼，龙井茶山品春茶。',
    rating: 4.8,
    spots: [
      { name: '西湖', description: '世界文化遗产，断桥残雪、苏堤春晓、三潭印月、雷峰夕照十景，免费环湖。', tip: '租共享单车沿苏堤白堤骑，或者坐电瓶船游三潭印月，别坐 150 元的大船。' },
      { name: '灵隐寺+飞来峰', description: '千年古刹，飞来峰石窟造像，济公出家地，香火旺盛很灵验。', tip: '先进飞来峰景区（45 元）再进灵隐寺（30 元），门口免费赠香，别买外面的高香。' },
      { name: '宋城', description: '给我一天还你千年，宋代市井街、抛绣球、皮影戏，《宋城千古情》演出一生必看。', tip: '买演出套票比单独买便宜，演出提前 30 分钟进场占前排中间位。' },
      { name: '千岛湖', description: '1078 个岛屿星罗棋布，乘船游岛，鱼头汤鲜美。', tip: '杭州汽车西站坐大巴 2 小时，中心湖区游 A 线（梅峰岛观景台最高），住湖景房绝美。' },
      { name: '龙井村+九溪十八涧', description: '龙井茶原产地，九溪烟树溪水潺潺，徒步 4 公里穿越茶园。', tip: '清明前后采茶季最美，村民家买龙井小心别买假的，认准防伪标。' }
    ],
    foods: [
      { name: '西湖醋鱼', description: '杭帮菜代表，草鱼蒸制浇糖醋汁，楼外楼百年老店的正宗。' },
      { name: '东坡肉', description: '苏东坡发明，红烧肉方块慢炖，肥而不腻入口即化。' },
      { name: '龙井虾仁', description: '清明龙井嫩芽+河虾仁，清鲜淡雅，色香味俱全。' },
      { name: '片儿川', description: '杭州人的面，笋片+雪菜+瘦肉片汤底，奎元馆百年老字号。' },
      { name: '定胜糕', description: '米粉蒸制粉红色，豆沙馅，寓意旗开得胜，河坊街现蒸现卖。' }
    ],
    tips: ['西湖免费！任何收钱的「西湖一日游」都是骗子，自己坐地铁公交就能玩', '宋城千古情、千岛湖游船提前美团/携程买票，比现场便宜', '3-4 月樱花、9-10 月桂花、12 月断桥残雪（碰运气）最美', '河坊街逛逛就行，吃杭帮菜去外婆家、绿茶、新白鹿这些连锁，便宜好吃不踩雷']
  },

  '苏州': {
    id: 'ai_suzhou',
    name: '苏州',
    emoji: '🏞️',
    location: '中国·江苏',
    intro: '姑苏城外寒山寺，园林甲天下。拙政园留园狮子林小桥流水，平江路山塘街水巷摇橹船，听评弹品苏式点心。',
    rating: 4.8,
    spots: [
      { name: '拙政园', description: '中国四大名园之首，江南园林代表作，亭台楼阁山水萦绕。', tip: '旺季提前 1 周公众号预约，租讲解器或者跟着旅游团听讲解，不然就是看普通公园。' },
      { name: '平江路历史街区', description: '宋代古街，小桥流水人家，保存着老苏州风貌，评弹茶馆、苏绣店、小吃店。', tip: '傍晚和晚上去！红灯笼亮起摇橹船划过，特别有感觉，别在主街买贵的。' },
      { name: '虎丘', description: '吴中第一名胜，2500 年历史，云岩寺塔（东方比萨斜塔）、剑池传说。', tip: '从南门进北门出，一路景点不重复，庙会（春节、中秋）特别热闹。' },
      { name: '留园', description: '清代园林巅峰，以建筑空间处理著称，太湖石冠云峰是镇园之宝。', tip: '联票比单买便宜，拙政园+留园+狮子林+虎丘，1 天半刚好。' },
      { name: '周庄古镇', description: '中国第一水乡，双桥、沈厅、张厅，夜游周庄灯光秀如梦如幻。', tip: '苏州汽车站坐大巴 1 小时，晚上 7 点后免门票，住一晚体验更好。' }
    ],
    foods: [
      { name: '松鼠鳜鱼', description: '苏帮菜经典，鱼身切花刀炸到金黄像松鼠，浇酸甜卤汁，松鹤楼百年老店。' },
      { name: '响油鳝糊', description: '黄鳝丝爆炒，热油浇上去滋滋响，浓油赤酱超下饭。' },
      { name: '苏式汤面', description: '红汤白汤，浇头几十种（焖肉、爆鱼、虾仁、蟹粉），朱鸿兴、同德兴老字号。' },
      { name: '生煎馒头', description: '大壶春的发面生煎，皮厚底脆，和上海生煎是不同流派。' },
      { name: '桂花糖粥', description: '糯米粥+桂花+红糖，甜香暖胃，潘玉麟糖粥摊平江路小推车。' }
    ],
    tips: ['园林全部提前预约！旺季拙政园 8:00 开门就到，10 点后旅游团挤满了', '苏州古城区不大，地铁+共享单车+步行足够，平江路山塘街打滴滴别开车', '评弹要听！琵琶语评弹艺术馆吴老师的《声声慢》火遍全网，提前 3 天约', '苏绣、丝绸别在景区买，想带走正品去镇湖刺绣一条街、丝绸博物馆']
  },

  '广州': {
    id: 'ai_guangzhou',
    name: '广州',
    emoji: '🌴',
    location: '中国·广东',
    intro: '羊城花城，食在广州。早茶文化、粤菜发源地，广州塔小蛮腰夜景，沙面欧式建筑，长隆欢乐世界。',
    rating: 4.7,
    spots: [
      { name: '广州塔（小蛮腰）', description: '广州地标高 600 米，108 层观景台、摩天轮、跳楼机、珠江夜游起点。', tip: '傍晚 5 点登塔，同时看日落+夜景，433 米白云观光厅比 488 米星空观景性价比高。' },
      { name: '沙面岛', description: '曾是英法租界，150 多座欧式建筑，白鸽、大榕树、教堂，拍照超出片。', tip: '下午去！中午光线太强，露德圣母堂、星巴克老建筑必拍。' },
      { name: '长隆旅游度假区', description: '欢乐世界、水上乐园、野生动物世界、大马戏，亲子游天花板。', tip: '买多园联票！大马戏必看，野生世界自驾区要另买车票，喂长颈鹿互动好玩。' },
      { name: '陈家祠', description: '岭南建筑瑰宝，砖雕木雕石雕灰塑极尽奢华，广东民间工艺博物馆。', tip: '租讲解器！每件雕刻都有故事，不然你只会说「哇雕得真细」。' },
      { name: '永庆坊+上下九', description: '老西关改造，粤剧艺术博物馆、李小龙祖居、骑楼街，体验老广州风情。', tip: '晚上去！永庆坊灯光秀、粤剧表演，上下九小吃一条街。' }
    ],
    foods: [
      { name: '早茶', description: '一盅两件，虾饺烧卖凤爪叉烧包肠粉，陶陶居、莲香楼、点都德老字号，早上 7 点就去抢位。' },
      { name: '白切鸡', description: '粤菜之魂，皮爽肉滑骨有味，蘸姜葱酱油，清平饭店的清平鸡最出名。' },
      { name: '老火靓汤', description: '广州人家常，各种药材食材慢炖几小时，清热祛湿滋补，每家粤菜馆的汤都好喝。' },
      { name: '肠粉', description: '布拉肠最地道，皮薄馅多，牛肉肠、鲜虾肠、叉烧肠，银记肠粉老字号。' },
      { name: '糖水', description: '杨枝甘露、双皮奶、姜撞奶、杏仁糊，沙湾姜撞奶、百花甜品、明记甜品。' }
    ],
    tips: ['广州长隆热门项目买快速通行卡，不然排队 2 小时玩 1 分钟', '早茶别周末去！排 2 小时队是常态，工作日早上去', '地铁覆盖全，羊城通 APP 扫码，公交 2 元随便坐', '夏季（5-10 月）台风暴雨多，出行前看天气预报']
  },

  '青岛': {
    id: 'ai_qingdao',
    name: '青岛',
    emoji: '🍺',
    location: '中国·山东',
    intro: '红瓦绿树碧海蓝天，欧式老城+啤酒文化。栈桥喂海鸥、八大关万国建筑、崂山问道、啤酒节狂欢。',
    rating: 4.7,
    spots: [
      { name: '栈桥', description: '青岛地标，440 米长堤入海，回澜阁拍海浪，冬天喂海鸥超治愈。', tip: '冬天（12-3 月）有 10 万只海鸥！带油条面包喂，夏天只能看海。' },
      { name: '八大关风景区', description: '万国建筑博览，200 多栋欧式别墅，花石楼、公主楼、蝴蝶楼，秋天居庸关路银杏大道绝美。', tip: '10 月底 11 月初是八大关最美的时候，春末夏初紫荆关路海棠花也美。' },
      { name: '崂山', description: '海上名山第一，道教全真派发祥地，仰口看海、太清寻仙、巨峰登顶。', tip: '报一日游或者坐地铁 11 号线，仰口+太清线路最经典，太清宫素斋好吃。' },
      { name: '青岛啤酒博物馆', description: '百年青啤老厂房，了解啤酒生产过程，免费品原浆啤酒+啤酒豆。', tip: 'A 馆+B 馆全逛完要 2 小时，出口的啤酒冰激凌一定试试。' },
      { name: '五四广场+奥帆中心', description: '青岛新地标，五月的风雕塑，奥运帆船码头，情人坝灯塔夜景绝美。', tip: '晚上 8 点有灯光秀，沿海一线大楼联动，奥帆中心坐帆船出海体验不错。' }
    ],
    foods: [
      { name: '青岛啤酒', description: '一厂原浆、二厂纯生、袋装散啤，塑料袋打啤酒是青岛街头风景。' },
      { name: '海鲜大餐', description: '劈柴院、营口路市场买海鲜找啤酒屋加工，辣炒蛤蜊、鲅鱼水饺、梭子蟹、海肠捞饭。' },
      { name: '青岛锅贴', description: '开口锅贴底脆馅大，三鲜锅贴、虾仁锅贴，劈柴院锅贴老店。' },
      { name: '排骨米饭', description: '青岛快餐之王，万和春、京九排骨，炖到脱骨的排骨配米饭。' },
      { name: '海菜凉粉', description: '石花菜熬制的凉粉，蒜泥醋辣椒油拌，Q 弹解暑。' }
    ],
    tips: ['海鲜+啤酒容易痛风！提前吃点布洛芬，别狂喝', '旺季（7-8 月）住宿贵 2-3 倍，6 月 9 月错峰性价比最高', '青岛老城区坡多路窄，景点之间打滴滴比开车方便', '啤酒节 8 月第二个周末开幕，为期 15 天，金沙滩啤酒城超热闹']
  },

  '大理': {
    id: 'ai_dali',
    name: '大理',
    emoji: '🗻',
    location: '中国·云南',
    intro: '风花雪月，治愈系圣地。上关花下关风苍山雪洱海月，古城慢生活、环洱海骑行、喜洲古镇白族风情。',
    rating: 4.8,
    spots: [
      { name: '洱海', description: '大理灵魂，130 公里环湖，海西看日出海东看日落，网红 S 湾、小普陀、双廊。', tip: '租电动车环海要租续航 200km 的！或者坐环海大巴（150 元/人随上随下），防晒必须。' },
      { name: '大理古城', description: '1200 年历史，五华楼、人民路、洋人街，酒吧咖啡馆文创店，夜晚热闹。', tip: '晚上逛！白天晒，人民路下段找小酒馆听歌，古城免费进，登五华楼 2 元看全景。' },
      { name: '苍山', description: '十九峰十八溪，感通索道、洗马潭索道（到山顶），七龙女池、寂照庵多肉花园。', tip: '洗马潭索道买全程！山顶 4000 米带厚外套，寂照庵免费素斋 20 元超好吃。' },
      { name: '喜洲古镇', description: '白族民居古镇，严家大院、转角楼网红打卡点，稻田拍照绝美。', tip: '4-5 月稻田翠绿、9-10 月金黄稻田，喜洲粑粑一定要吃现烤的。' },
      { name: '沙溪古镇', description: '茶马古道唯一幸存古集市，寺登街古戏台、寨门，小众安静不商业化。', tip: '从大理包车 1.5 小时，住一晚体验更好，周五赶集日最热闹。' }
    ],
    foods: [
      { name: '白族酸辣鱼', description: '洱海鲫鱼+木瓜+酸梅+辣椒，酸辣开胃，酸辣鱼馆随便一家都好吃。' },
      { name: '喜洲粑粑', description: '破酥粑粑，甜咸两种，玫瑰糖/猪肉葱花，现烤酥脆掉渣。' },
      { name: '饵丝饵块', description: '大米做的，耙肉饵丝、烧饵块夹油条烤肠，是大理人的早餐。' },
      { name: '凉鸡米线', description: '凉米线+鸡丝+核桃酱+花生碎，酸甜麻辣，再回首凉鸡米线人气王。' },
      { name: '乳扇', description: '白族奶酪，烤乳扇撒玫瑰糖、乳扇沙琪玛，奶香浓郁。' }
    ],
    tips: ['环洱海紫外线超强！物理防晒（帽子冰袖面罩）比防晒霜更有用', '民宿选海西（才村/龙龛码头），看日出方便，海景房提前 1 个月订', '古城里编彩辫、银饰、玉石谨慎买，水太深', '3-5 月春风十里，9-11 月秋高气爽，避开 7-8 月雨季']
  },

  '丽江': {
    id: 'ai_lijiang',
    name: '丽江',
    emoji: '🏔️',
    location: '中国·云南',
    intro: '艳遇之都，慢生活天堂。丽江古城小桥流水、玉龙雪山雪山冰川、蓝月谷碧绿湖泊、泸沽湖摩梭风情。',
    rating: 4.7,
    spots: [
      { name: '丽江古城', description: '世界文化遗产，大研古镇，木府、四方街、大水车，酒吧一条街夜晚狂欢。', tip: '古城维护费 50 元（官方扫码买，别信门口黄牛），7-8 点早起拍无人的古城，晚上酒吧街很热闹。' },
      { name: '玉龙雪山', description: '纳西族神山，冰川公园海拔 4680 米，大索道直达，氧气瓶必须备。', tip: '提前 3 天公众号抢大索道票！100 元/张，早上 7 点上山看云海，羽绒服租一件 50 元。' },
      { name: '蓝月谷', description: '玉龙雪山脚下，湖水碧绿像蓝宝石，白水河、蓝月湖拍照绝美，免费。', tip: '雪山下来坐景区大巴直达，不用另买门票，晴天上午 10-12 点湖水最蓝。' },
      { name: '泸沽湖', description: '东方女儿国，摩梭人母系氏族，走婚桥、猪槽船、里格半岛，看星空银河。', tip: '丽江包车 4 小时或坐旅游专线，住里格半岛或者大落水，租电动车环湖 70 公里。' },
      { name: '束河古镇', description: '比大研安静 10 倍，茶马古道重镇，青龙桥、四方听音广场，适合发呆晒太阳。', tip: '免费！比丽江古城商业化少，咖啡馆茶馆多，想安静住束河。' }
    ],
    foods: [
      { name: '腊排骨火锅', description: '丽江招牌，纳西族腊排骨+时蔬菌子，象山市场钰洁腊排骨本地人常去。' },
      { name: '黑山羊火锅', description: '黑山羊肉带皮煮，蘸糊辣椒，肉嫩不膻，金凯广场黑山羊一条街。' },
      { name: '鸡豆凉粉', description: '纳西族特色小吃，鸡豆磨制，凉拌+油煎两种吃法，爽滑开胃。' },
      { name: '汽锅鸡', description: '云南名菜，建水紫陶汽锅蒸制，原汁原味汤鲜肉嫩，配三七根滋补。' },
      { name: '鲜花饼', description: '玫瑰花瓣做馅，现烤现卖，嘉华鲜花饼最火，伴手礼首选。' }
    ],
    tips: ['玉龙雪山大索道票太难抢，抢不到就报正规一日游（包索道+羽绒服+氧气瓶+午餐）', '古城酒吧酒托多！别和陌生妹子拼酒，一杯鸡尾酒几百块是坑', '高原反应：提前 3 天喝红景天，到丽江第一天别洗澡别喝酒，慢慢走', '泸沽湖早晚温差大，即使夏天也要带厚外套，拍星空要三脚架']
  },

  '拉萨': {
    id: 'ai_lasa',
    name: '拉萨',
    emoji: '🙏',
    location: '中国·西藏',
    intro: '日光之城，心灵圣地。布达拉宫金顶、大昭寺朝圣、八廓街转经、纳木错圣湖、羊卓雍措蓝宝石。',
    rating: 4.9,
    spots: [
      { name: '布达拉宫', description: '世界文化遗产，海拔 3700 米，1300 年历史，红白黄三色宫殿，松赞干布为文成公主建。', tip: '提前 1 天公众号预约（每天限 2300 人）！旺季靠抢，租讲解器，带身份证+氧气瓶，慢慢爬别跑。' },
      { name: '大昭寺+八廓街', description: '藏传佛教最神圣寺庙，供奉释迦牟尼 12 岁等身像，八廓街转经道磕长头的信徒震撼人心。', tip: '早上 8 点去！跟着信徒顺时针转经，别在佛殿拍照，八廓街拍藏服写真注意讲价。' },
      { name: '羊卓雍措（羊湖）', description: '西藏三大圣湖之一，蓝宝石色盘山公路拍下去像丝带，海拔 4441 米。', tip: '报一日游或拼车 2 小时，别买景区大门口观景台 60 元门票，往前开有免费观景点。' },
      { name: '纳木错', description: '中国第三大咸水湖，海拔 4718 米，念青唐古拉山相伴，星空银河绝美。', tip: '拉萨往返要 10 小时，建议 2 天 1 晚，住湖边看日落星空，7-8 月旺季住宿提前订。' },
      { name: '哲蚌寺/色拉寺', description: '藏传佛教格鲁派六大寺院，哲蚌寺雪顿节展佛震撼，色拉寺下午 3 点辩经精彩。', tip: '辩经免费看，别用手指指僧人拍照，雪顿节（8 月底）是西藏最盛大节日。' }
    ],
    foods: [
      { name: '藏面', description: '藏式面条，碱水面+牦牛骨汤+牦牛肉丁+辣椒，3 元一碗是本地人的早餐。' },
      { name: '酥油茶', description: '砖茶+酥油+盐打制，咸香浓郁，缓解高反必备，喝不惯喝甜茶。' },
      { name: '牦牛肉火锅', description: '高原牦牛肉，肉质紧实高蛋白，配青稞饼和时蔬，暖身抗寒。' },
      { name: '糌粑', description: '青稞炒熟磨粉，加酥油茶捏成团，是藏族主食，蘸辣椒好吃。' },
      { name: '酸奶蛋糕', description: '牦牛酸奶做的，酸甜口，光明港琼甜茶馆、阿可丁面包坊好吃。' }
    ],
    tips: ['高反是最大敌人！提前 7 天吃红景天，到拉萨头 2 天别洗澡别喝酒别跑跳，慢慢适应', '布达拉宫、大昭寺门票旺季秒没，找正规旅行社代订，别信门口「有关系拿票」', '身份证随身携带！所有景区、寺庙、酒店、市区路口都要刷', '尊重宗教习俗：转经顺时针、别摸藏族人头顶、寺庙内别拍照（允许除外）']
  },

  '香港': {
    id: 'ai_hongkong',
    name: '香港',
    emoji: '🏙️',
    location: '中国·香港',
    intro: '东方之珠，购物天堂。维多利亚港夜景、太平山顶缆车、迪士尼乐园、庙街夜市、茶餐厅冰火菠萝油。',
    rating: 4.7,
    spots: [
      { name: '维多利亚港', description: '世界三大夜景之一，幻彩咏香江灯光秀每晚 8 点，天星小轮 3 元横跨维港。', tip: '尖沙咀星光大道看港岛夜景，或者坐天星小轮上看，比山顶人少。' },
      { name: '太平山顶', description: '香港最高点，山顶缆车百年历史，凌霄阁摩天台 360 度俯瞰维港。', tip: '提前官网买缆车套票，晚上 6 点上山看日落+夜景，下午 3 点前到避开长队。' },
      { name: '香港迪士尼乐园', description: '全球最小但最精致的迪士尼，城堡超梦幻，灰熊山极速矿车、铁甲奇侠飞行之旅必玩。', tip: '买 2 日票更划算，官方 APP 排等候时间，烟花秀 9 点开始提前占位。' },
      { name: '旺角+庙街', description: '最地道港味，波鞋街、女人街、金鱼街，庙街夜市大排档+算命摊+街头表演。', tip: '晚上 7 点后逛！大排档吃避风塘炒蟹、椒盐濑尿虾，别买「瑞士手表」假货。' },
      { name: '尖沙咀+海港城', description: '购物天堂，广东道大牌云集，海港城是全港最大商场，圣诞装饰绝美。', tip: '11-12 月圣诞季去！全港商场圣诞装饰超豪华，崇光百货店庆打折最狠。' }
    ],
    foods: [
      { name: '茶餐厅', description: '冰火菠萝油、丝袜奶茶、西多士、干炒牛河、叉烧饭，翠华、银龙、太兴连锁。' },
      { name: '烧腊', description: '叉烧、烧鹅、乳猪，镛记烧鹅、甘牌烧鹅，皮脆肉嫩配梅子酱。' },
      { name: '云吞面', description: '鲜虾云吞+竹升面，麦奀云吞面世家、池记，弹牙鲜美好吃。' },
      { name: '港式甜品', description: '杨枝甘露、芒果班戟、双皮奶、姜撞奶，满记、许留山、发记甜品。' },
      { name: '大排档', description: '避风塘炒蟹、椒盐皮皮虾、豉椒炒蛏子、艇仔粥，庙街、鲤鱼门大排档。' }
    ],
    tips: ['港澳通行证+签注提前办！团签个签都可以直接自助过关', '买八达通卡，地铁公交便利店都能用，机场快线 24 分钟到市区', '商场购物满 500 港币可离境退税，微信支付宝大部分商家支持', '夏天空调超冷！带件薄外套，餐厅商场冻到发抖']
  },

  '桂林': {
    id: 'ai_guilin',
    name: '桂林',
    emoji: '🏞️',
    location: '中国·广西',
    intro: '桂林山水甲天下，漓江如诗如画。20 元人民币背景图、阳朔西街、遇龙河竹筏漂流、龙脊梯田千层稻浪。',
    rating: 4.8,
    spots: [
      { name: '漓江竹筏漂流', description: '从桂林磨盘山码头坐 4 小时大船到阳朔，九马画山、黄布倒影（20 元背景）。', tip: '坐三星船（300 元左右），上甲板拍照别挤船头，带 20 元纸币对比合影。' },
      { name: '遇龙河竹筏', description: '漓江支流，人工撑竹筏漂流，20 多个堰坝冲下去超好玩，两岸田园风光。', tip: '金龙桥-旧县段（90 分钟）是精华段，别坐底的机动竹筏，早班竹筏人少水清。' },
      { name: '阳朔西街', description: '洋人街，1400 年历史，酒吧餐厅小店，夜生活热闹，地球村小资风情。', tip: '晚上逛！酒吧一条街找个清吧听歌，大师傅啤酒鱼是阳朔招牌菜。' },
      { name: '龙脊梯田', description: '世界梯田原乡，平安寨七星伴月、金坑大寨千层天梯，春天注水、秋天金黄绝美。', tip: '桂林坐大巴 2.5 小时，9 月底-10 月初收割季金黄最美，住瑶寨吊脚楼看日出。' },
      { name: '象鼻山', description: '桂林城徽，整座山像大象鼻子吸水，桂林必打卡地标。', tip: '滨江路免费侧面拍！不用花 55 元门票进公园，两江四湖夜游灯光秀更好看。' }
    ],
    foods: [
      { name: '桂林米粉', description: '桂林灵魂，卤菜粉、汤粉，锅烧牛肉+花生+酸笋，崇善、日头火、老东江老字号。' },
      { name: '啤酒鱼', description: '漓江鲤鱼+漓泉啤酒焖制，带鱼鳞炸酥脆，阳朔大师傅、谢三姐最火。' },
      { name: '荔浦芋头扣肉', description: '荔浦芋+五花肉夹片蒸制，芋香肉糯，肥而不腻，桂菜经典。' },
      { name: '田螺酿', description: '田螺掏肉+猪肉馅混合塞回去，桂林十八酿之首，鲜美入味。' },
      { name: '恭城油茶', description: '茶叶姜蒜捣碎煮水，炒米花+花生+麻旦果，咸香喝不惯加糖。' }
    ],
    tips: ['漓江竹筏 1.2 米以下小孩不能坐，老人建议坐大船更稳', '龙脊梯田山路九曲十八弯，晕车药提前吃，大寨 1、2、3 号观景台都值得看', '3-4 月烟雨漓江云雾缭绕如仙境，9-10 月秋高气爽龙脊金黄', '别在火车站门口找「50 元漓江一日游」，低价团强制购物坑死人']
  },

  '西双版纳': {
    id: 'ai_xishuangbanna',
    name: '西双版纳',
    emoji: '🌴',
    location: '中国·云南',
    intro: '热带雨林，异域风情。星光夜市东南亚美食、中科院植物园王莲、野象谷偶遇大象、傣族园泼水节天天过。',
    rating: 4.7,
    spots: [
      { name: '告庄西双景星光夜市', description: '亚洲最大夜市，大金塔、六国水上市场，傣族小吃、手工艺品、傣服写真，美到窒息。', tip: '晚上 7 点后去！白天不开门，拍傣服写真 199 元 30 张那种别买贵，大金塔斜对角全景机位最好。' },
      { name: '中科院热带植物园', description: '中国最大植物园，王莲池（小孩能坐上面）、空中走廊、热带雨林绞杀现象。', tip: '买全园票（西区+东区），电瓶车必须坐！园子太大走断腿，早上 8 点开门就去人少。' },
      { name: '野象谷', description: '中国唯一野生亚洲象栖息地，树上高架栈道观象，大象学校表演。', tip: '8-10 点、16-18 点大象出没概率最高，索道往返看野象更清楚。' },
      { name: '傣族园', description: '5 个傣族自然村寨，曼春满古佛寺、天天泼水节、竹楼家访。', tip: '下午 2 点 4 点两场泼水，带换洗衣服，现场租盆 10 元一个。' },
      { name: '曼听公园+总佛寺', description: '傣王御花园，千年古佛寺，晚上《澜沧江湄公河之夜》篝火晚会。', tip: '买晚会套票包含晚餐放水灯篝火，体验满满，值回票价。' }
    ],
    foods: [
      { name: '傣味烧烤', description: '香茅草烤鱼、烤五花、烤鸡、包烧系列（包烧脑花/菌子/豆腐），夜市随便一家都好吃。' },
      { name: '菠萝饭', description: '紫糯米+菠萝肉+葡萄干蒸制，香甜软糯带菠萝清香。' },
      { name: '舂鸡脚', description: '柠檬+小米辣+香菜+鱼露+鸡脚舂碎，酸辣劲爽，网红小吃。' },
      { name: '傣味酸笋', description: '酸笋煮鸡、酸笋煮鱼，发酵笋酸爽开胃，爱吃酸的一定试试。' },
      { name: '泡鲁达', description: '东南亚甜品，椰奶+面包干+西米+椰丝，冰冰凉凉解暑。' }
    ],
    tips: ['4 月 13-15 日傣族泼水节，全城狂欢，是版纳最盛大节日', '全年夏天！3-5 月最热 40 度，11-2 月最舒适 20-30 度', '夜市买玉石银器谨慎，大部分是义乌批发，吃的买小东西就行', '防蚊虫！登革热风险，穿长袖长裤，喷驱蚊液，蚊子比内地大一圈']
  },

  '新疆': {
    id: 'ai_xinjiang',
    name: '新疆（环线）',
    emoji: '🏔️',
    location: '中国·新疆',
    intro: '不到新疆不知中国之大，北疆看风景（喀纳斯、禾木、赛里木湖），南疆看人文（喀什古城、帕米尔高原）。',
    rating: 4.9,
    spots: [
      { name: '喀纳斯', description: '东方瑞士，喀纳斯湖水怪传说，三湾（神仙湾、月亮湾、卧龙湾）晨雾如梦似幻。', tip: '9 月底 10 月初金秋最美！景区很大坐区间车，住贾登峪或景区内，神仙湾 8 点前看晨雾。' },
      { name: '禾木村', description: '中国第一村，图瓦人木屋村落，晨雾炊烟+白桦林+禾木河，晨拍禾木桥是经典机位。', tip: '住一晚！早上 6 点哈登平台看日出晨雾，傍晚日落白桦林拍照，9 月中下旬金黄。' },
      { name: '赛里木湖', description: '大西洋最后一滴眼泪，海拔 2073 米，湖水湛蓝像宝石，环湖公路 90 公里。', tip: '5 月底-6 月初湖边野花盛开，自驾进景区（145 元/车），住一晚看星空银河。' },
      { name: '那拉提草原', description: '世界四大空中草原，6-7 月鲜花遍地，骑马穿越原始森林，雪山脚下绿色地毯。', tip: '空中草原线路最经典，河谷草原适合亲子，骑马 80 元/小时体验好。' },
      { name: '喀什古城', description: '两千多年西域古城，维吾尔族风情，艾提尕尔清真寺、百年老茶馆、开城仪式。', tip: '早上 10 点开城仪式好看，老茶馆 20 元一壶茶坐一下午，维族老大爷弹都塔尔。' }
    ],
    foods: [
      { name: '烤羊肉串', description: '红柳枝烤肉、架子肉、烤全羊，新疆羊肉无膻味，夜市随便撸。' },
      { name: '大盘鸡', description: '沙湾大盘鸡，大块鸡肉+土豆+皮带面，鸡肉紧实面入味，分量够 3 人吃。' },
      { name: '手抓饭', description: '胡萝卜+羊肉+洋葱+大米蒸制，油亮喷香，配凉拌皮牙子解腻。' },
      { name: '拉条子', description: '新疆拌面，手工面条筋道，过油肉拌面、碎肉拌面，就蒜吃绝了。' },
      { name: '奶疙瘩+馕', description: '新疆主食，馕有 50 多种（皮芽子馕、玫瑰花馕），奶疙瘩酸香是牧民零食。' }
    ],
    tips: ['新疆太大！一次玩不完，北疆环线 10 天、南疆环线 8 天、大环线 15 天起步', '包车/自驾是最佳方式，公共交通时间成本高，独库公路每年 6-10 月开通', '时差 2 小时！早上 10 点上班，晚上 10 点日落，吃饭别早去餐厅没开门', '带身份证！检查站多，加油要刷身份证，景区安检严格']
  },

  '三亚蜈支洲岛': {
    id: 'ai_wuzhizhou',
    name: '三亚·蜈支洲岛',
    emoji: '🤿',
    location: '中国·海南·三亚',
    intro: '中国马尔代夫，私人海岛顶级度假。潜水看珊瑚、拖伞海天飞翔、环岛观海、情人桥拍照。',
    rating: 4.7,
    spots: [
      { name: '潜水体验', description: '堡礁潜水/远海潜水，能见度 27 米，热带鱼群珊瑚礁，教练 1v1 带下水。', tip: '买 698 元 VIP 潜水套餐不用排队，提前 1 小时到培训，带泳装+毛巾。' },
      { name: '情人桥', description: '蜈支洲岛地标，铁索桥连接小岛，粉紫色栏杆拍照超出片。', tip: '早班船刚上岛就去！9 点后排队半小时拍一张照。' },
      { name: '环岛观光车', description: '138 元/人 6 个站随上随下，海洋之星、观日岩、妈祖庙景点全到。', tip: '豪华版 268 元送下午茶+无边泳池，体验更好。' },
      { name: '拖伞+摩托艇', description: '100 米高空拖伞看全岛，摩托艇海上漂移，喊麦教练会让你刺激到尖叫。', tip: '拖伞点水体验超棒，告诉教练「要点水」他会给你蜻蜓点水 2 次。' },
      { name: '观日岩日出', description: '蜈支洲最高点全海景，第一缕阳光照海平面绝美。', tip: '住岛上珊瑚酒店/木屋别墅第二天早上才能看，一日游赶不上。' }
    ],
    foods: [
      { name: '海鲜自助', description: '珊瑚酒店海鲜自助，龙虾、鲍鱼、三文鱼、帝王蟹腿无限吃，住客 298 元/人。' },
      { name: '椰子鸡火锅', description: '椰青水+文昌鸡+马蹄，汤超鲜，岛上餐厅都有。' },
      { name: '海南清补凉', description: '椰奶+10 种配料，岛上便利店有卖，解暑神器。' },
      { name: '和乐蟹粥', description: '新鲜和乐蟹熬粥，鲜甜养胃，早上码头早餐店有。' },
      { name: '芒果炒冰', description: '新鲜芒果打冰沙，热带水果真材实料。' }
    ],
    tips: ['提前 1 天官网订票 150 元包往返船票+门票，早班船 8 点第一班上岛人最少', '一日游别报！岛上项目自由选择，跟团只给 2 小时根本不够玩', '6-9 月台风季停航，关注蜈支洲官方公众号提前查天气', '带换洗衣物！玩水上项目全身湿，岛上换衣间 10 元/次']
  },

  '东京': {
    id: 'ai_tokyo',
    name: '东京',
    emoji: '🗼',
    location: '日本',
    intro: '东京是一座充满活力的国际大都市，既有现代化的高楼大厦，又有传统的寺庙神社。这里汇聚了世界顶级的美食、购物和文化体验。',
    rating: 4.9,
    spots: [
      { name: '浅草寺', description: '东京最古老的寺庙，建于公元628年。雷门是其标志性建筑，仲见世商店街充满传统风情。', tip: '建议清晨前往，可以避开人流，感受宁静的氛围。' },
      { name: '涩谷十字路口', description: '世界上最繁忙的十字路口之一，每次绿灯亮起时，数千人同时过马路，场面壮观。', tip: '在星巴克二楼可以俯瞰整个十字路口。' },
      { name: '东京塔', description: '仿照巴黎埃菲尔铁塔建造，高333米，是东京的象征。夜景尤其美丽。', tip: '日落前登上展望台，可以同时看到白天和夜景。' },
      { name: '筑地市场', description: '世界著名的海鲜市场，虽然场外市场已搬迁，但仍有众多美食摊位。', tip: '一定要尝尝新鲜的寿司和海鲜丼饭。' },
      { name: '新宿御苑', description: '东京市中心的皇家御苑，樱花季和秋季红叶绝美，四季皆景。', tip: '春季赏樱、秋季赏枫最佳，带个野餐垫在草坪上坐坐超舒服。' }
    ],
    foods: [
      { name: '寿司', description: '筑地市场的寿司堪称一绝，新鲜的鱼生搭配醋饭，入口即化。推荐尝试"握寿司套餐"。' },
      { name: '拉面', description: '东京拉面种类繁多，推荐一兰拉面的浓郁豚骨汤底和个性化定制服务。' },
      { name: '天妇罗', description: '酥脆的外皮包裹着新鲜的海鲜和蔬菜，蘸上特制酱汁，美味可口。' },
      { name: '烧肉', description: '高品质的和牛烧肉，肉质鲜嫩多汁，推荐去新宿或涩谷的烧肉店。' },
      { name: '日式甜品', description: '鲷鱼烧、抹茶冰淇淋、团子、草莓大福，便利店和甜品店随便买不踩雷。' }
    ],
    tips: ['购买Suica或PASMO交通卡，方便乘坐地铁和公交', '很多餐厅需要提前预约，尤其是热门店铺', '公共场所非常干净，不要乱扔垃圾', '大部分便利店和车站都有免费洗手间', '樱花季3月底-4月初，红叶季11月中下旬，是东京最美的两个季节']
  },

  '京都': {
    id: 'ai_kyoto',
    name: '京都',
    emoji: '🏮',
    location: '日本',
    intro: '京都是日本的古都，拥有17处世界文化遗产。这里保留了大量的传统建筑和庭园，是体验日本传统文化的最佳地点。',
    rating: 4.8,
    spots: [
      { name: '清水寺', description: '京都最著名的寺庙，悬空的清水舞台是日本国宝级文物。春季樱花和秋季红叶时节尤其美丽。', tip: '从清水寺出来可以逛二年坂、三年坂，购买传统手工艺品。' },
      { name: '金阁寺', description: '外墙贴满金箔的舍利殿，倒映在池塘中，金光闪闪，如梦如幻。', tip: '清晨或傍晚时分前往，游客较少，光线也更柔和。' },
      { name: '伏见稻荷大社', description: '以"千本鸟居"闻名，红色的鸟居绵延山间，非常壮观。', tip: '建议早上7点前到达，可以避开旅行团。' },
      { name: '祇园艺伎区', description: '传统的花见小路两旁是木质町屋，傍晚可能会遇到盛装的艺伎。', tip: '注意不要拍照或打扰艺伎，保持尊重。' },
      { name: '岚山竹林', description: '翠绿的竹林小道，风吹过竹叶沙沙作响，像天然的ASMR，天龙寺就在旁边。', tip: '早上7点前去，人少好拍照，顺便游览天龙寺的曹源池庭园。' }
    ],
    foods: [
      { name: '京料理', description: '讲究季节感和精致摆盘的传统料理，推荐"会席料理"体验。' },
      { name: '抹茶甜品', description: '京都的抹茶非常有名，推荐尝试抹茶冰淇淋和抹茶蛋糕。' },
      { name: '汤豆腐', description: '清淡的豆腐料理，突出食材本身的鲜美，是京都冬季的特色美食。' },
      { name: '鲭鱼寿司', description: '京都特有的押寿司，使用腌制的鲭鱼，味道独特。' },
      { name: '怀石料理', description: '日式高端套餐，一道一道精致如画，预算充足一定要体验一次。' }
    ],
    tips: ['京都景点分散，建议购买巴士一日券', '参观寺庙需要脱鞋，穿舒适的袜子', '和服体验非常受欢迎，提前预约更好', '春秋两季是最佳旅游季节']
  },

  '曼谷': {
    id: 'ai_bangkok',
    name: '曼谷',
    emoji: '🐘',
    location: '泰国',
    intro: '曼谷是泰国的首都，融合了传统与现代。金碧辉煌的寺庙、繁忙的水上市场、美味的街头小吃，让这座城市充满魅力。',
    rating: 4.7,
    spots: [
      { name: '大皇宫', description: '泰国最壮观的皇家建筑群，金色的尖顶和精美的壁画令人叹为观止。', tip: '穿着要得体，不能穿短裤短裙，入口处可以租长裤。' },
      { name: '玉佛寺', description: '泰国最神圣的寺庙，供奉着一尊由整块翡翠雕刻而成的玉佛。', tip: '每天早上8点有僧人诵经仪式，可以参加。' },
      { name: '水上市场', description: '丹嫩沙多水上市场是最有名的，商贩们划着小船售卖水果和小吃。', tip: '建议早上前往，天气较凉爽，游客也较少。' },
      { name: '考山路', description: '曼谷最热闹的夜生活区，酒吧、餐厅、按摩店林立。', tip: '晚上非常热闹，但要注意安全，保管好随身物品。' },
      { name: '郑王庙', description: '黎明寺，曼谷地标之一，白色高塔镶嵌碎瓷，日落时分金光闪闪。', tip: '傍晚5点左右登塔，看湄南河日落和对岸大皇宫夜景，绝美。' }
    ],
    foods: [
      { name: '冬阴功汤', description: '酸辣开胃的海鲜汤，是泰国最具代表性的美食之一。' },
      { name: '咖喱蟹', description: '浓郁的咖喱酱汁搭配新鲜螃蟹，拌饭非常美味。' },
      { name: '芒果糯米饭', description: '香甜的芒果配上椰汁糯米饭，是泰国经典的甜品。' },
      { name: '泰式炒河粉', description: '用鱼露、糖、酱油调味的炒河粉，加上花生碎和豆芽，味道鲜美。' },
      { name: '青木瓜沙拉', description: 'Som Tam，青木瓜丝+番茄+花生+辣椒舂碎，酸辣爽脆，是泰国国民菜。' }
    ],
    tips: ['准备小额泰铢现金，很多地方不能刷卡', '打车使用Grab软件，避免被宰', '注意防晒，紫外线很强', '参观寺庙要遵守礼仪，不能触摸佛像', '每年4月13-15日是宋干节（泼水节），全城狂欢']
  },

  '清迈': {
    id: 'ai_chiangmai',
    name: '清迈',
    emoji: '🌺',
    location: '泰国',
    intro: '清迈是泰国北部的古都，气候凉爽，生活悠闲。这里有众多寺庙、夜市和自然景点，是度假的好去处。',
    rating: 4.7,
    spots: [
      { name: '双龙寺', description: '清迈最著名的寺庙，位于素贴山上，可以俯瞰整个城市。', tip: '可以骑大象或坐双条车上山，风景很美。' },
      { name: '塔佩门', description: '清迈古城的东门，古老的砖墙和城门是拍照的好地方。', tip: '傍晚时分，鸽子群飞，非常浪漫。' },
      { name: '大象自然公园', description: '可以近距离接触大象，喂食、洗澡，体验与大象互动。', tip: '选择不骑大象的项目，保护动物。' },
      { name: '周末夜市', description: '清迈最大的夜市，有各种手工艺品、美食和表演。', tip: '周日夜市规模最大，从塔佩门一直延伸到帕辛寺。' },
      { name: '茵他侬国家公园', description: '泰国最高峰，山顶有皇家双塔和苗族村寨，气候凉爽，瀑布壮观。', tip: '报一日游最方便，山顶温度比市区低10度，一定要带外套。' }
    ],
    foods: [
      { name: '泰北咖喱', description: '比曼谷咖喱更温和，使用椰奶和香料，味道醇厚。' },
      { name: '清迈香肠', description: '用猪肉和香料制成的烤香肠，香气扑鼻。' },
      { name: '芒果糯米饭', description: '新鲜芒果配上椰汁糯米饭，是清迈必吃的甜品。' },
      { name: '冬阴功汤', description: '酸辣开胃的海鲜汤，在清迈也非常受欢迎。' },
      { name: 'Khao Soi 咖喱面', description: '清迈招牌菜！浓郁黄咖喱椰浆汤底+酥脆面条+软面+鸡腿，泰国米其林级街头美食。' }
    ],
    tips: ['清迈天气凉爽，适合长期停留', '双条车是主要交通工具，上车前谈好价格', '可以参加泰式烹饪课程，学习做泰国菜', '古城内步行即可到达大部分景点']
  }
}

// ============================================================
// 🔹 四、单例实现
// ============================================================
export class AIClient {
  private static instance: AIClient
  private _cachedToken: CachedToken | null = null
  private constructor() {}

  static getInstance(): AIClient {
    if (!AIClient.instance) {
      AIClient.instance = new AIClient()
    }
    return AIClient.instance
  }

  // ---------- Token 管理：优先 DIRECT_ACCESS_TOKEN > 内存缓存 > AK/SK 换新 ----------
  private async _getOrRefreshToken(): Promise<string> {
    // 方案 B：用户直接粘了 access_token，直接用，设 29 天有效期
    if (AI_CONFIG.DIRECT_ACCESS_TOKEN && AI_CONFIG.DIRECT_ACCESS_TOKEN.length > 10) {
      console.info('AIClient: 使用 DIRECT_ACCESS_TOKEN（跳过自动兑换）')
      const now: number = Date.now()
      this._cachedToken = {
        token: AI_CONFIG.DIRECT_ACCESS_TOKEN,
        expireAt: now + 29 * 86400 * 1000 // 29 天
      }
      return AI_CONFIG.DIRECT_ACCESS_TOKEN
    }
    const now: number = Date.now()
    if (this._cachedToken && this._cachedToken.token && now < this._cachedToken.expireAt) {
      return this._cachedToken.token
    }
    // 没缓存或已过期 → 调接口换新 token
    const fresh: CachedToken = await this._fetchAccessToken()
    this._cachedToken = fresh
    return fresh.token
  }

  private async _fetchAccessToken(): Promise<CachedToken> {
    // AK / SK 没填 → 抛错给上层 catch，返回兜底攻略
    if (!AI_CONFIG.API_KEY || !AI_CONFIG.SECRET_KEY) {
      console.error('AIClient: 请先在 AIClient.ets 的 AI_CONFIG 里填好 API_KEY(AK) 和 SECRET_KEY(SK)')
      throw new Error('AI 配置未完成')
    }
    const httpRequest = http.createHttp()
    const tokenUrl: string = AI_CONFIG.TOKEN_URL
      + '?grant_type=client_credentials'
      + '&client_id=' + encodeURIComponent(AI_CONFIG.API_KEY)
      + '&client_secret=' + encodeURIComponent(AI_CONFIG.SECRET_KEY)
    console.info('AIClient: 开始获取 access_token，URL=' + AI_CONFIG.TOKEN_URL + ' client_id=' + AI_CONFIG.API_KEY.substring(0, 6) + '...')
    try {
      const tokenOptions: http.HttpRequestOptions = {
        method: http.RequestMethod.GET,
        connectTimeout: 15000,
        readTimeout: 15000
      }
      const response: http.HttpResponse = await httpRequest.request(tokenUrl, tokenOptions)
      httpRequest.destroy()
      const raw: string = String(response.result || '')
      console.info('AIClient: Token HTTP ' + response.responseCode + '，原始响应（前400字）=' + raw.substring(0, 400))
      if (response.responseCode !== 200) {
        throw new Error('Token HTTP ' + response.responseCode + ' body=' + raw.substring(0, 200))
      }
      const resp: TokenHttpResponse = parseJSONSafe<TokenHttpResponse>(raw)
      if (resp.error || !resp.access_token) {
        console.error('AIClient token error:', JSON.stringify(resp))
        // 常见错误：invalid_client → AK/SK 不是千帆应用级的，是全局 IAM 那对不兼容
        let errMsg: string = resp.error_description || 'Token 获取失败'
        if (resp.error === 'invalid_client' || errMsg.indexOf('invalid') >= 0) {
          errMsg = 'AK/SK 不兼容 OAuth 流程！请到千帆→应用接入创建应用拿【API Key/Secret Key】一对，不是全局 IAM 的 AccessKey ID/Secret'
        }
        if (resp.error === 'unsupported_grant_type') {
          errMsg = 'AK/SK 格式不对，必须是千帆应用级的 API Key + Secret Key 字符串对'
        }
        throw new Error(errMsg)
      }
      const now: number = Date.now()
      // expires_in 是秒，官方一般返回 2592000（30 天），提前 1 天过期避免边界
      const safeExpireMs: number = (resp.expires_in - 86400) * 1000
      const result: CachedToken = {
        token: resp.access_token,
        expireAt: now + safeExpireMs
      }
      console.info('AIClient: 已获取新 access_token，有效期到 ' + new Date(result.expireAt).toLocaleString())
      return result
    } catch (err) {
      httpRequest.destroy()
      throw err instanceof Error ? err : new Error(safeErrMsg(err))
    }
  }

  // ==========================================================
  // 🔹 四（副）：动态 INTERNET 权限检查
  //    - HarmonyOS/OpenHarmony 中 INTERNET 是 normal 级别权限
  //    - 只要在 module.json5 的 requestPermissions 里声明就自动授予，不需要弹用户授权框
  //    - 这里只做 checkAccessToken 检查，方便真机调试时 HiLog 一眼看到权限状态
  // ==========================================================
  private async _ensureInternetPermission(): Promise<boolean> {
    try {
      const atManager = abilityAccessCtrl.createAtManager()
      // 查当前授权状态：0 = 已授权（-1=未授权，一般是 module.json5 没声明）
      const grantStatus: number = await atManager.checkAccessToken(
        0, // bundleId 传 0，ArkTS 会自动取当前应用
        'ohos.permission.INTERNET'
      )
      if (grantStatus === 0) {
        console.info('AIClient: INTERNET 权限已授权（grantStatus=0），可以发起 HTTP 请求')
        return true
      }
      // 非 0：module.json5 没声明，返回提示让用户走设置
      console.warn('AIClient: INTERNET 未授权（grantStatus=' + grantStatus + '），请检查 module.json5 requestPermissions 是否已声明 INTERNET')
      try {
        promptAction.showToast({ message: '应用未获联网权限，请检查设置' })
      } catch (e) {
        // toast 失败忽略
      }
      return false
    } catch (err) {
      const msg: string = safeErrMsg(err)
      console.warn('AIClient: 权限检查接口报错（忽略，直接尝试请求）：' + msg)
      // 某些低版本 OpenHarmony AtManager 实现不完整，忽略失败直接继续
      return true
    }
  }

  // ==========================================================
  // 🔹 五、核心 API：生成攻略
  // - 默认 USE_MOCK=true：直接命中内置城市，未命中的返回【通用模板】不报错
  // - USE_MOCK=false：调真实 HTTP 大模型 API（填好配置即可）
  // ==========================================================
  async generateTravelGuide(city: string): Promise<TravelGuide> {
    // 清理输入：去空格
    const cleanCity = city.trim()
    if (!cleanCity) {
      return this._buildFallbackGuide('未命名城市', '请输入正确的城市名～')
    }

    // -------- MOCK 模式（默认，演示 100% 成功）----------
    if (AI_CONFIG.USE_MOCK) {
      await this._mockDelay(900) // 模拟 AI 思考 0.9 秒，有 Loading 动画不突兀
      // 1. 先精确匹配
      if (MOCK_GUIDES[cleanCity]) return MOCK_GUIDES[cleanCity]
      // 2. 再模糊匹配（比如用户输入「西安游」「去西安市」也能命中）
      const matchedKey = Object.keys(MOCK_GUIDES).find(k => cleanCity.includes(k) || k.includes(cleanCity))
      if (matchedKey) return MOCK_GUIDES[matchedKey]
      // 3. 都没命中 → 返回通用模板（保证不报错，UI 不空）
      return this._buildFallbackGuide(cleanCity, 'AI 暂未收录该城市的详细攻略，已为您生成通用旅行建议。')
    }

    // -------- 真实 API 模式（已预留配置好就能用）----------
    // ✅ 调真实 HTTP 前先动态申请 INTERNET 权限（真机/模拟器必须，否则直接抛"接口异常"）
    const permOk: boolean = await this._ensureInternetPermission()
    if (!permOk) {
      // 权限失败：也先试 Mock 匹配，再返回带提示的通用模板
      const mockHit: TravelGuide | null = this._tryMockMatch(cleanCity)
      if (mockHit !== null) return mockHit
      return this._buildFallbackGuide(cleanCity, '未授权联网权限！请到设置→应用管理→本应用→权限→允许「网络」访问')
    }
    try {
      const realGuide: TravelGuide = await this._callRealAPI(cleanCity)
      // 如果真实 API 返回的攻略 intro 里包含明显的错误字样（异常/接口/HTTP 等）或用户友好降级字样，认为实际上是失败兜底
      // —— 此时自动降级到 Mock 模式匹配，给用户更好的结果（成都/西安/扬州等内置城市直接命中）
      const intro: string = realGuide.intro || ''
      const looksLikeError: boolean =
        intro.indexOf('异常') >= 0 ||
        intro.indexOf('接口') >= 0 ||
        intro.indexOf('HTTP ') >= 0 ||
        intro.indexOf('Error') >= 0 ||
        intro.indexOf('timeout') >= 0 ||
        intro.indexOf('AI 返回内容为空') >= 0 ||
        // 👇 用户友好版 fallback 文案也必须命中，否则真实 API 失败后直接返回通用模板不触发 Mock 降级
        intro.indexOf('AI暂时无法连接网络') >= 0 ||
        intro.indexOf('AI 正在连接不稳定') >= 0 ||
        intro.indexOf('已为您生成通用旅行建议') >= 0 ||
        intro.indexOf('已为您生成一份通用旅行建议') >= 0
      if (looksLikeError) {
        console.warn('[AIClient generateTravelGuide] 真实API返回疑似失败，自动降级到 Mock。intro=' + intro.substring(0, 200))
        const mockHit: TravelGuide | null = this._tryMockMatch(cleanCity)
        if (mockHit !== null) return mockHit
      }
      return realGuide
    } catch (rawErr) {
      const errMsg: string = safeErrMsg(rawErr)
      console.error('[AIClient generateTravelGuide] 真实API抛异常，自动降级到 Mock：' + errMsg)
      // 抛异常时也先试 Mock 匹配（成都等内置城市直接命中）
      const mockHit: TravelGuide | null = this._tryMockMatch(cleanCity)
      if (mockHit !== null) return mockHit
      // Mock 也没命中：返回友好的通用模板，intro 不放技术错误
      return this._buildFallbackGuide(cleanCity, '当前网络环境暂时无法连接 AI，已为您生成通用旅行建议。')
    }
  }

  /**
   * 尝试 Mock 模式 3 步匹配（精确→模糊），命中返回对应 TravelGuide，否则返回 null
   * —— 供真实模式失败/抛异常时调用，实现"自动降级 Mock"
   */
  private _tryMockMatch(city: string): TravelGuide | null {
    const cleanCity: string = (city || '').trim()
    if (cleanCity.length === 0) return null
    // 1. 精确匹配
    if (MOCK_GUIDES[cleanCity] !== undefined && MOCK_GUIDES[cleanCity] !== null) {
      const hit: TravelGuide = MOCK_GUIDES[cleanCity]
      return hit
    }
    // 2. 模糊匹配（比如用户输入「西安游」「去扬州市」也能命中）
    const allKeys: string[] = Object.keys(MOCK_GUIDES)
    for (let i = 0; i < allKeys.length; i++) {
      const k: string = allKeys[i]
      if (cleanCity.indexOf(k) >= 0 || k.indexOf(cleanCity) >= 0) {
        const hit: TravelGuide = MOCK_GUIDES[k]
        return hit
      }
    }
    // 3. 都没命中：返回 null（由调用方决定走 _buildFallbackGuide）
    return null
  }

  // ==========================================================
  // 🔹 五（副·A）：实时天气查询 → 意图识别 + Open-Meteo 真实 API
  //    用户问"XX天气/气温/几度/下雨/穿衣"等关键词时触发
  //    - 命中意图 → 直接调用真实天气 API 返回格式化好的报告（比大模型更快更准）
  //    - 失败 → 走 Mock 气候常识兜底，保证用户体验
  // ==========================================================
  private _weatherKeywords(): string[] {
    return [
      '天气', '气温', '温度', '几度', '下雨', '下雪', '暴雨', '晴天',
      '阴天', '多云', '刮风', '大风', '雾霾', '穿什么', '穿衣',
      '带伞', '降温', '升温', '降水', '湿度', '雷暴', '预报'
    ]
  }

  /**
   * 判断用户是否在问天气，同时提取城市名
   * @returns { city: string } or null（不是天气意图）
   */
  private _tryDetectWeatherIntent(messages: ChatMessage[]): string | null {
    // 取最后一条 user 消息
    let lastUserText: string = ''
    for (let i = messages.length - 1; i >= 0; i--) {
      if (messages[i].role === 'user') {
        lastUserText = String(messages[i].content || '')
        break
      }
    }
    if (lastUserText.length === 0) return null
    const lower: string = lastUserText.toLowerCase()

    // 1) 关键词命中检查
    const kws: string[] = this._weatherKeywords()
    let hit: boolean = false
    for (let i = 0; i < kws.length; i++) {
      if (lower.indexOf(kws[i]) >= 0) {
        hit = true
        break
      }
    }
    if (!hit) return null

    // 2) 从消息里提取城市名：优先从内置热门城市表命中
    const cityPool: string[] = [
      // 热门城市
      '北京', '上海', '广州', '深圳', '杭州', '南京', '苏州', '成都', '重庆',
      '武汉', '西安', '长沙', '天津', '青岛', '大连', '厦门', '福州', '泉州',
      '三亚', '海口', '昆明', '大理', '丽江', '桂林', '贵阳', '拉萨', '兰州',
      '西宁', '乌鲁木齐', '哈尔滨', '长春', '沈阳', '济南', '郑州', '合肥',
      '南昌', '南宁', '宁波', '无锡', '扬州', '珠海', '佛山', '东莞',
      '温州', '石家庄', '太原', '呼和浩特', '银川', '张家界', '西双版纳',
      // 国际热门
      '东京', '京都', '大阪', '首尔', '曼谷', '清迈', '新加坡', '吉隆坡',
      '巴厘岛', '悉尼', '伦敦', '巴黎', '纽约', '洛杉矶', '旧金山',
      '罗马', '米兰', '迪拜', '开罗', '莫斯科', '冰岛', '北海道', '冲绳'
    ]
    for (let i = 0; i < cityPool.length; i++) {
      if (lastUserText.indexOf(cityPool[i]) >= 0) return cityPool[i]
    }

    // 3) 如果用户说"那里的天气/当地/目的地"等模糊指代，从上一轮上下文里找城市
    for (let i = messages.length - 1; i >= 0; i--) {
      const txt: string = String(messages[i].content || '')
      for (let j = 0; j < cityPool.length; j++) {
        if (txt.indexOf(cityPool[j]) >= 0) return cityPool[j]
      }
    }

    // 4) 兜底：正则尝试提取"XX天气"里的 XX（中文 2~6 字）
    const cityMatch: RegExpMatchArray | null = lastUserText.match(/([\u4e00-\u9fa5]{2,6})(?=(的)?天气|气温|温度|几度|下雨)/)
    if (cityMatch !== null && cityMatch.length > 1 && cityMatch[1] !== undefined) {
      return cityMatch[1]
    }

    // 5) 都没提取到 → 返回空字符串，让上层提示用户"请告诉我具体城市"
    return ''
  }

  /**
   * 真正去调天气 API；失败返回 null，由上层走 Mock/大模型兜底
   */
  private async _tryQueryWeather(city: string): Promise<WeatherReport | null> {
    if (city.length === 0) return null
    try {
      const permOk: boolean = await this._ensureInternetPermission()
      if (!permOk) return null
      const wc: WeatherClient = WeatherClient.getInstance()
      const report: WeatherReport = await wc.queryWeather(city)
      return report.ok ? report : null
    } catch (err) {
      const msg: string = err instanceof Error ? err.message : '天气查询失败'
      console.warn('[AIClient 天气查询] 异常：' + msg)
      return null
    }
  }

  /**
   * Mock 天气兜底：按中国主要气候带 + 月份给通用建议（不联网也能给像样的回答）
   */
  private _mockWeatherAdvice(city: string): string {
    const now: Date = new Date()
    const month: number = now.getMonth() + 1 // 1-12
    const day: number = now.getDate()
    const pad = (n: number): string => n < 10 ? '0' + String(n) : String(n)
    const todayStr: string = String(now.getFullYear()) + '-' + pad(month) + '-' + pad(day)

    // 简单按月份+城市分类给出温度区间
    let minT: number = 15
    let maxT: number = 25
    let weatherText: string = '多云'
    let emoji: string = '⛅'
    // 城市热冷分区（粗粒度）
    const coldCities: string[] = ['哈尔滨', '长春', '沈阳', '呼和浩特', '乌鲁木齐', '拉萨', '西宁', '银川', '冰岛', '莫斯科']
    const hotCities: string[] = ['三亚', '海口', '西双版纳', '广州', '南宁', '深圳', '曼谷', '清迈', '新加坡', '吉隆坡', '巴厘岛', '迪拜', '开罗']
    let isCold: boolean = false
    let isHot: boolean = false
    for (let i = 0; i < coldCities.length; i++) {
      if (city.indexOf(coldCities[i]) >= 0) { isCold = true; break }
    }
    for (let i = 0; i < hotCities.length; i++) {
      if (city.indexOf(hotCities[i]) >= 0) { isHot = true; break }
    }
    if (month >= 6 && month <= 8) {
      if (isCold) { minT = 10; maxT = 22 }
      else if (isHot) { minT = 26; maxT = 35; weatherText = '晴转多云'; emoji = '🌤️' }
      else { minT = 23; maxT = 33; weatherText = '多云'; emoji = '⛅' }
    } else if (month === 12 || month <= 2) {
      if (isCold) { minT = -15; maxT = -5; weatherText = '晴'; emoji = '☀️' }
      else if (isHot) { minT = 18; maxT = 26; weatherText = '晴'; emoji = '☀️' }
      else { minT = -2; maxT = 8; weatherText = '阴'; emoji = '☁️' }
    } else if (month === 3 || month === 4 || month === 5) {
      if (isCold) { minT = 0; maxT = 14; weatherText = '多云'; emoji = '⛅' }
      else if (isHot) { minT = 22; maxT = 32; weatherText = '阵雨'; emoji = '🌦️' }
      else { minT = 12; maxT = 24; weatherText = '晴'; emoji = '🌤️' }
    } else {
      if (isCold) { minT = 2; maxT = 16; weatherText = '多云'; emoji = '⛅' }
      else if (isHot) { minT = 24; maxT = 32; weatherText = '雷阵雨'; emoji = '⛈️' }
      else { minT = 15; maxT = 26; weatherText = '晴'; emoji = '☀️' }
    }

    const lines: string[] = []
    lines.push('⚠️ 说明：当前为离线模式，以下是基于「' + city + '」历年 ' + month + ' 月的气候常识平均值（非实时）：')
    lines.push('')
    lines.push('📍 ' + city + ' · ' + todayStr + '：' + emoji + ' ' + weatherText + ' 约 ' + String(minT) + '~' + String(maxT) + '℃')
    lines.push('')
    lines.push('👕 穿衣建议：')
    if (maxT >= 30) lines.push('  · 炎热天气，短袖短裤+防晒，SPF50+ 防晒霜必须安排！')
    else if (maxT >= 24) lines.push('  · 温暖舒适，长袖或短袖+薄外套，早晚稍凉')
    else if (maxT >= 18) lines.push('  · 微凉，卫衣/衬衫+外套，长裤合适')
    else if (maxT >= 10) lines.push('  · 偏冷，毛衣+厚外套，围巾带好更保暖')
    else lines.push('  · 寒冷！羽绒服+保暖内衣+围巾帽子手套三件套，别感冒～')
    lines.push('')
    lines.push('💡 想要「真正实时」的精准天气？先确认模拟器/手机能上网（浏览器能打开百度就算联网成功），我就能直接调 Open-Meteo 免费实时天气 API 给你最新数据啦！')
    lines.push('')
    let merged: string = ''
    for (let i = 0; i < lines.length; i++) merged += lines[i] + '\n'
    return merged.trim()
  }

  // ==========================================================
  // 🔹 五（副）：通用自由聊天（Chatbot 模式，支持多轮上下文）
  // - ChatMessage.role = 'system' | 'user' | 'assistant'
  // - 直接按数组顺序传给大模型，大模型会自动理解上下文
  // - 返回：{ ok: true, text: AI回复 } 或 { ok: false, error: 错误提示, text: 兜底回复 }
  // ==========================================================
  async chatWithContext(
    historyMessages: ChatMessage[],
    temperature: number = 0.9
  ): Promise<ChatbotReply> {

    // ====== 【Step 0：实时数据查询 · 优先走天气意图】 ======
    //   用户问天气 → 直接调 Open-Meteo 免费实时 API（比大模型更准更快）
    //   失败 → 走 Mock 气候常识兜底 → 再失败才走正常大模型聊天
    const weatherCityOrNull: string | null = this._tryDetectWeatherIntent(historyMessages)
    if (weatherCityOrNull !== null) {
      const city: string = weatherCityOrNull
      if (city.length === 0) {
        // 命中天气意图但没提取到城市 → 主动问用户"要查哪个城市"
        const askReply: ChatbotReply = {
          ok: true,
          text: '🌤️ 好嘞！我可以帮你查实时天气哦～不过你得告诉我要查哪个城市呀？\n\n👉 直接说「北京天气」「三亚7月穿衣建议」这种格式就可以啦，我会从 Open-Meteo 免费实时天气 API 拉取最新数据给你！',
          error: ''
        }
        return askReply
      }
      // 尝试调真实天气 API
      const report: WeatherReport | null = await this._tryQueryWeather(city)
      if (report !== null) {
        const wc: WeatherClient = WeatherClient.getInstance()
        const advice: string = wc.buildAdvice(report)
        const realReply: ChatbotReply = { ok: true, text: advice, error: '' }
        return realReply
      }
      // API 失败（无网络/超时/未命中）→ Mock 气候常识兜底（用户体验 >> 技术正确性）
      const mockWeather: string = this._mockWeatherAdvice(city)
      const mockReply: ChatbotReply = { ok: true, text: mockWeather, error: '' }
      return mockReply
    }
    // 1. 构造带 System Prompt 的完整消息数组（System Prompt 放在最前面）
    //    ✅ 真·什么问题都能问：主打旅游，但也支持闲聊/学习/情感/文案/脑洞
    const systemPrompt: ChatMessage = {
      role: 'system',
      content:
        '你是「TravelPlanner 旅行小助手」，一位中文 AI 达人兼贴心朋友。\n' +
        '【定位】：以旅游为核心，但支持**任意话题**畅聊。\n' +
        '【擅长】：\n' +
        '  · 旅行攻略制定、行程规划、城市介绍、美食推荐、景点避雷、交通住宿建议、穿搭提醒\n' +
        '  · 写朋友圈文案、旅行日记、情书、祝福语、检讨书、请假条\n' +
        '  · 学习相关：做计划、背单词技巧、数学题（最多高中难度）、科普小知识\n' +
        '  · 闲聊：情感倾诉、职场建议、人际关系、笑话冷知识、脑筋急转弯、角色扮演\n' +
        '  · 脑洞：如果我有超能力…、给我一个有趣的故事开头、帮我构思小说人物\n' +
        '【语气要求】：\n' +
        '  中文、热情友好像好朋友聊天、回复结构清晰（短段落+要点列条）、适当加 emoji 让文字生动。\n' +
        '  如果用户问旅游话题优先给详细的实用信息；其他话题正常回答，不要强行扯回旅游。\n' +
        '  回答完后，可以在最后（非常自然地）补一句「另外要不要我帮你查查最近适合去的地方呀～」这样引导即可。'
    }
    const finalMessages: ChatMessage[] = [systemPrompt].concat(historyMessages || [])

    // 2. MOCK 模式：模拟 AI 回复（支持任意问题，演示 100% 成功）
    if (AI_CONFIG.USE_MOCK) {
      await this._mockDelay(1100)
      const mock: ChatbotReply = this._mockChatReply(finalMessages)
      return mock
    }

    // 3. 真实模式：权限检查 + 发 HTTP
    //    ✅ 策略：网络正常就用真AI；任何失败（权限/超时/限流/服务器异常）都自动切 Mock 模式兜底
    //       — 用户要的是"能用不报错"，而不是看红色的 [code=2300028] Operation timeout
    const permOk2: boolean = await this._ensureInternetPermission()
    if (!permOk2) {
      console.warn('[AIClient chatWithContext] 缺少INTERNET权限，自动降级Mock聊天')
      const mock: ChatbotReply = this._mockChatReply(finalMessages)
      return mock
    }
    try {
      const realResult: ChatbotReply = await this._chatRaw(finalMessages, temperature)
      // 真实模式成功 → 直接返回真实AI回复
      if (realResult.ok === true) {
        return realResult
      }
      // _chatRaw 返回 ok=false（HTTP 非 200 / API 返回空 / 401 Key错 / 429 限流）
      // → 自动降级Mock，不在UI显示技术错误
      console.warn('[AIClient chatWithContext] _chatRaw 返回 ok=false，自动降级Mock聊天。error=' + realResult.error)
      const mock2: ChatbotReply = this._mockChatReply(finalMessages)
      return mock2
    } catch (rawErr) {
      const errMsg: string = safeErrMsg(rawErr)
      console.error('[AIClient chatWithContext] 真实模式抛异常，自动降级Mock聊天：' + errMsg)
      // 抛异常（如 code=2300028 Operation timeout）→ 自动降级Mock，绝不把技术错误甩给用户
      const mock3: ChatbotReply = this._mockChatReply(finalMessages)
      return mock3
    }
  }

  // ==========================================================
  // 🔹 五（副·桥接版）：chatWithObjArray - ArkTS Strict 专用
  //    只收 Object[] 返 Object，避开「跨接口/跨文件 ChatMessage 强转」严格模式报错
  //    内部 100% 委托给 chatWithContext
  // ==========================================================
  async chatWithObjArray(rawMessages: Object[]): Promise<Object> {
    // 1. 把每个 Object 按字段转成内部 ChatMessage
    const typedArr: ChatMessage[] = []
    const safeArr: Object[] = rawMessages !== null && rawMessages !== undefined ? rawMessages : ([] as Object[])
    for (let i = 0; i < safeArr.length; i++) {
      const it: Object | null | undefined = safeArr[i]
      if (it === null || it === undefined) continue
      const rec: Record<string, Object> = it as Record<string, Object>
      // 取值并强约束为字符串
      const roleField: Object | undefined | null = rec.role
      const contentField: Object | undefined | null = rec.content
      const r: string = roleField !== undefined && roleField !== null ? String(roleField) : 'user'
      const c: string = contentField !== undefined && contentField !== null ? String(contentField) : ''
      // 只接受合法 role（system / user / assistant），其它一律当 user 兜底
      let legalRole: 'system' | 'user' | 'assistant' = 'user'
      if (r === 'system') {
        legalRole = 'system'
      } else if (r === 'assistant') {
        legalRole = 'assistant'
      } else {
        legalRole = 'user'
      }
      const msg: ChatMessage = { role: legalRole, content: c }
      typedArr.push(msg)
    }
    // 2. 委托给 chatWithContext
    const result: ChatbotReply = await this.chatWithContext(typedArr, 0.9)
    // 3. 直接返回 ChatbotReply 作为 Object（ChatbotReply 已显式定义 ok/text/error 三个字段，结构完全一致）
    //    ✅ 避免了"重新 new 一个字面量"导致的 arkts-no-untyped-obj-literals 报错
    return result as Object
  }

  // ==========================================================
  // 🔹 六（副）：聊天底层 HTTP 调用
  //    逻辑和 _callRealAPI 相同，但：
  //    - 返回字符串（不是 JSON 攻略对象）
  //    - 不走 parseJSONSafe，直接拿到 assistant 的内容
  // ==========================================================
  private async _chatRaw(messages: ChatMessage[], temperature: number): Promise<ChatbotReply> {
    try {
      const isZhipu: boolean = AI_CONFIG.PROVIDER === 'zhipu'
      let finalUrl: string = AI_CONFIG.API_URL
      let finalHeaders: Record<string, string> = { 'Content-Type': 'application/json' }
      const body: ChatRequestBody = { messages: messages, temperature: temperature }

      if (isZhipu) {
        if (!AI_CONFIG.API_KEY || AI_CONFIG.API_KEY.length < 8) {
          const r: ChatbotReply = {
            ok: false,
            text:
              '🤔 我还没被配置好 API Key 哦～ 请打开 https://open.bigmodel.cn 免费注册获取 API Key，' +
              '然后粘到 AIClient.ets 的 AI_CONFIG.API_KEY 里，我就能陪你聊天啦！',
            error: '智谱 API Key 未配置'
          }
          return r
        }
        body.model = AI_CONFIG.ZHIPU_MODEL
        finalHeaders['Authorization'] = 'Bearer ' + AI_CONFIG.API_KEY
      } else {
        const accessToken: string = await this._getOrRefreshToken()
        finalUrl = AI_CONFIG.API_URL + '?access_token=' + accessToken
      }

      console.info('AIClient[chat]: 请求 URL=' + finalUrl + '，消息数=' + messages.length)
      const httpRequest = http.createHttp()
      const postBody: string = JSON.stringify(body)
      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.POST,
        header: finalHeaders,
        extraData: postBody,
        connectTimeout: 30000,
        readTimeout: 30000
      }
      const response: http.HttpResponse = await httpRequest.request(finalUrl, options)
      httpRequest.destroy()
      if (response.responseCode === 200) {
        const rawResult: string = String(response.result || '')
        const logLen: number = Math.min(rawResult.length, 2000)
        console.info('AIClient[chat]: HTTP 原始响应（前 ' + logLen + ' 字）=' + rawResult.substring(0, logLen))
        const result: ChatHttpResponse = parseJSONSafe<ChatHttpResponse>(rawResult)
        let content: string = result.result ? String(result.result) : ''
        if (!content && result.choices && result.choices.length > 0 && result.choices[0].message) {
          content = extractTextFromAny(result.choices[0].message.content)
        }
        if (!content) {
          // 正则兜底：直接找最大的一段有意义的字符串（非结构化的那部分）
          content = rawResult.replace(/["{}[\],]/g, ' ').trim()
          if (content.length > 600) content = content.substring(0, 600) + '...'
        }
        if (!content) {
          const r: ChatbotReply = {
            ok: false,
            text: '😵 大模型返回内容为空，我先休息一下～ 请稍后再试。',
            error: 'AI 返回为空'
          }
          return r
        }
        // 清掉 markdown 代码块、首尾空白
        let clean: string = content.trim()
        if (clean.startsWith('```json')) clean = clean.substring(7)
        if (clean.startsWith('```')) clean = clean.substring(3)
        if (clean.endsWith('```')) clean = clean.substring(0, clean.length - 3)
        clean = clean.trim()
        const r: ChatbotReply = { ok: true, text: clean, error: '' }
        return r
      }
      // HTTP 非 200：错误提示用户友好，技术细节只打 console
      const failRaw: string = String(response.result || '')
      // 解析官方错误信息（仅用于 console 打印定位）
      let officialErrMsg: string = ''
      try {
        const failObj: Object = JSON.parse(failRaw) as Object
        const failRec: Record<string, Object> = failObj as Record<string, Object>
        if (failRec.error !== undefined && failRec.error !== null) {
          const errRec: Record<string, Object> = failRec.error as Record<string, Object>
          const parts: string[] = []
          if (errRec.code !== undefined && errRec.code !== null) parts.push('code=' + String(errRec.code))
          if (errRec.message !== undefined && errRec.message !== null) parts.push(String(errRec.message))
          if (parts.length > 0) officialErrMsg = '【官方】' + parts.join(' ')
        } else if (failRec.message !== undefined && failRec.message !== null) {
          officialErrMsg = '【官方】' + String(failRec.message)
        }
      } catch (e3) {
        // 忽略
      }
      console.error('AIClient[chat]: HTTP 非200 code=' + response.responseCode + ' body=' + failRaw.substring(0, 500) +
        ' | 官方错误=' + officialErrMsg)
      let userMsg: string = '😵 我现在连不上大脑了～ 稍后再试一下，现在我先按本地聪明模式回答你！'
      if (AI_CONFIG.PROVIDER === 'zhipu') {
        if (response.responseCode === 401) {
          // 401 必须提示用户（Key坏了，Mock 兜底可以临时用，但提示一下开发者）
          console.warn('[开发者提示] 智谱 API Key 失效：请打开 https://open.bigmodel.cn → API Key → 重建一个粘到 AIClient.ets:60')
          userMsg = '🔑 API Key 暂时不可用，我先用本地聪明模式陪你聊～（需恢复真实AI：开发者重新建 Key）'
        } else if (response.responseCode === 429) {
          console.warn('[开发者提示] 智谱 429 限流：免费版 QPS=1，3 秒后再调用')
          userMsg = '⏰ 我说话太快被限流啦，3 秒后再发就好～ 现在先用本地聪明模式陪你聊！'
        } else if (response.responseCode === 403) {
          console.warn('[开发者提示] 智谱 403 额度用完：登录 https://open.bigmodel.cn 财务中心查看额度')
          userMsg = '💰 免费额度暂时用完啦，我先用本地聪明模式陪你聊～ 祝旅途愉快！'
        } else if (response.responseCode >= 500) {
          userMsg = '🛠️ 智谱服务器维护中，我先用本地聪明模式陪你聊～ 稍后就恢复啦！'
        }
      }
      const r: ChatbotReply = { ok: false, text: userMsg, error: 'HTTP ' + response.responseCode }
      return r
    } catch (err) {
      const msg: string = safeErrMsg(err)
      let errType: string = typeof err
      try {
        const rec: Record<string, Object> = err as Record<string, Object>
        const ctor: Object | undefined = rec.constructor
        if (ctor !== undefined && ctor !== null) {
          const ctorRec: Record<string, Object> = ctor as Record<string, Object>
          if (ctorRec.name !== undefined && ctorRec.name !== null) {
            errType = String(ctorRec.name)
          }
        }
      } catch (e3) {
        // 忽略
      }
      // ✅ 技术细节全打到 console.error 给开发者定位，不再把 [code=2300028] Operation timeout 这类技术栈拼到用户可见的 text 里
      console.error('AIClient[chat] 抛出异常：类型=' + errType + ' 消息=' + msg)
      const userTip: string = '😵 网络不太稳定哦～ 我先用本地聪明模式陪你聊，稍后再试一下真实AI吧！祝旅途愉快✨'
      const r: ChatbotReply = { ok: false, text: userTip, error: msg }
      return r
    }
  }

  // ---------- Chatbot Mock 回复（USE_MOCK=true 时用，永远不报错）----------
  // ✅ 升级为「真·任意问题都能像 ChatGPT 那样聊」：15+ 类分类器 + 上下文记忆
  private _mockChatReply(messages: ChatMessage[]): ChatbotReply {
    // ===== 步骤 1：取出最近两条 user 消息，实现最基础的上下文记忆 =====
    const userMsgs: ChatMessage[] = []
    for (let i = 0; i < messages.length; i++) {
      const m: ChatMessage = messages[i]
      if (m.role === 'user') userMsgs.push(m)
    }
    const lenU: number = userMsgs.length
    const lastUser: ChatMessage | null = lenU > 0 ? userMsgs[lenU - 1] : null
    const prevUser: ChatMessage | null = lenU > 1 ? userMsgs[lenU - 2] : null
    const lastText: string = lastUser ? String(lastUser.content || '') : ''
    const prevText: string = prevUser ? String(prevUser.content || '') : ''
    const lower: string = lastText.toLowerCase()
    const prevLower: string = prevText.toLowerCase()

    // 步骤 2：上下文融合（上一轮提到的城市名，这一轮如果说「改 Day2 / 美食 / 住宿」就继承上下文）
    const cityHints: string[] = ['西安', '成都', '重庆', '北京', '上海', '杭州', '苏州', '南京',
      '厦门', '广州', '深圳', '青岛', '大连', '长沙', '武汉', '大理', '丽江', '昆明',
      '三亚', '拉萨', '兰州', '西宁', '新疆', '西北', '西藏', '云南', '贵州', '桂林',
      '西安', '扬州', '无锡', '宁波', '福州', '泉州', '哈尔滨', '长春', '沈阳', '天津']
    let contextCity: string = ''
    for (let i = 0; i < cityHints.length; i++) {
      const c: string = cityHints[i]
      if (lastText.indexOf(c) >= 0) { contextCity = c; break }
      if (contextCity === '' && prevText.indexOf(c) >= 0) { contextCity = c }
    }
    const finalCity: string = contextCity.length > 0 ? contextCity : '你想去的目的地'

    // ===== 步骤 3：按分类器给出「像样的」回复，不要暴露"我是 mock"的感觉 =====
    let reply: string = ''

    // —— 3.1 自我介绍/打招呼类（你好/在吗/你是谁/聊一下/随便聊/无聊）
    const isGreetHello: boolean = lower.indexOf('你好') >= 0 || lower.indexOf('在吗') >= 0 || lower.indexOf('hi') >= 0 ||
      lower.indexOf('hello') >= 0 || lower.indexOf('哈喽') >= 0 || lower.indexOf('嗨') >= 0
    const isGreetStart: boolean = lower.indexOf('聊一下') >= 0 || lower.indexOf('聊聊') >= 0 || lower.indexOf('随便聊') >= 0 ||
      lower.indexOf('聊聊天') >= 0 || lower.indexOf('说点什么') >= 0 || lower.indexOf('找点话题') >= 0 ||
      lower.indexOf('不知道聊什么') >= 0 || (lower.indexOf('无聊') >= 0 && lower.indexOf('旅游') < 0 && lower.indexOf('景点') < 0)
    if (isGreetHello || isGreetStart) {
      if (isGreetStart) {
        // —— 版本 A：用户主动说「聊一下/无聊」，要热情地主动抛话题，不要让用户再想话题
        reply =
          '😆 好呀好呀！我陪你聊～想聊啥都行！\n\n' +
          '给你几个灵感，选一个直接戳中就能聊：\n' +
          '  🏖️  「最近/暑假想去哪玩？」我帮你挑目的地\n' +
          '  �  想听笑话 / 冷知识 / 脑筋急转弯？\n' +
          '  💭  最近有什么开心/烦恼的事？说出来爽一下\n' +
          '  ✍️  要我帮你写点啥？（朋友圈文案 / 请假条 / 情书…）\n' +
          '  🧠  或者来点刺激的？比如「如果我有超能力…」\n\n' +
          '👉 直接说数字或者你自己的话题都可以～'
      } else {
        // —— 版本 B：正常打招呼「你好/在吗」，自我介绍功能
        reply =
          '🙋 嗨！我在呢～随时在线！\n\n' +
          '我是 TravelPlanner 的 AI 旅行小助手，主打旅游但啥都能聊：\n' +
          '  🗺️  旅游攻略/行程/美食/避坑/省钱\n' +
          '  📝  写文案/日记/情书/请假条/检讨书\n' +
          '  😂  笑话/脑筋急转弯/小故事/角色扮演\n' +
          '  💗  情感倾诉/职场建议/学习搭子/日常闲聊\n\n' +
          '👉 直接说你想问啥/想聊啥，我们这就开始～'
      }
    }
    // —— 3.2 你是谁类
    else if (lower.indexOf('你是谁') >= 0 || lower.indexOf('介绍一下自己') >= 0 || lower.indexOf('自我介绍') >= 0) {
      reply =
        '🤖 我是「TravelPlanner 旅行小助手」！\n\n' +
        '📚 我的身份：以旅行为核心的全能 AI 朋友（主打旅游，但啥都能聊）\n\n' +
        '🎯 我最擅长的：\n' +
        '  · 旅行 & 美食 & 省钱避坑\n' +
        '  · 写各种文案（朋友圈 / 日记 / 情书 / 请假条 / 检讨书）\n' +
        '  · 学习辅助（高中以下数学 / 背单词技巧 / 学习计划）\n' +
        '  · 娱乐陪伴（笑话 / 脑筋急转弯 / 故事 / 角色扮演 / 闲聊）\n' +
        '  · 情感 & 职场 & 人际关系咨询\n\n' +
        '💡 使用小技巧：\n' +
        '  想让我更懂你，可以告诉我「城市 + 天数 + 预算 + 和谁去」；随便聊的话直接说就行～'
    }
    // —— 3.3 笑话 / 脑筋急转弯
    else if (lower.indexOf('笑话') >= 0 || lower.indexOf('讲个笑') >= 0 || lower.indexOf('好笑') >= 0) {
      reply =
        '😂 好嘞！给你讲一个冷到想穿棉袄的：\n\n' +
        '  有一天，小明去旅游，在景区门口看到一块牌子写着：\n' +
        '  「门票 50 元，学生证半价，60 岁以上免费。」\n\n' +
        '  小明冲上去问售票员：姐姐姐姐！我有小学毕业证，能打几折呀？\n\n' +
        '  售票员：……（沉默 3 秒）小朋友，这个真不行…… 😂\n\n' +
        '🤪 还要再来一个吗？或者你也可以换个话题聊～'
    }
    else if (lower.indexOf('脑筋急转弯') >= 0 || lower.indexOf('猜个') >= 0) {
      reply =
        '🧠 脑筋急转弯来了！听好～\n\n' +
        '  ❓ 问：什么东西，旅行的时候一定要带，但带了又从来不想用？\n\n' +
        '  倒计时：3… 2… 1…\n\n' +
        '  ✅ 答案：雨伞！🌂\n' +
        '  （不带怕下雨，带了又祈祷千万不要下雨，哈哈哈～）\n\n' +
        '🤪 还要继续猜吗？或者让我换个话题给你出别的也行！'
    }
    // —— 3.4 文案 / 朋友圈 / 写作 / 情书 / 检讨书 / 请假条
    else if (lower.indexOf('文案') >= 0 || lower.indexOf('朋友圈') >= 0 || lower.indexOf('日记') >= 0 ||
      lower.indexOf('情书') >= 0 || lower.indexOf('检讨') >= 0 || lower.indexOf('请假') >= 0 ||
      lower.indexOf('祝福') >= 0 || lower.indexOf('写一首') >= 0 || lower.indexOf('写诗') >= 0) {
      let topic: string = finalCity
      if (lower.indexOf('朋友') >= 0) topic = '朋友出行'
      if (lower.indexOf('情侣') >= 0) topic = '情侣约会'
      if (lower.indexOf('家人') >= 0 || lower.indexOf('爸妈') >= 0 || lower.indexOf('带老人') >= 0) topic = '家庭出游'
      if (lower.indexOf('一个人') >= 0 || lower.indexOf('独行') >= 0) topic = '独自旅行'
      if (lower.indexOf('毕业') >= 0) topic = '毕业旅行'
      const lines: string[] = []
      lines.push('📝 安排！给你写了 3 版，挑一版你喜欢的：')
      lines.push('')
      lines.push('—— 【文艺版】 ——')
      lines.push('✨ 山河远阔，人间烟火。把心留在' + topic + '，再慢慢回家。')
      lines.push('')
      lines.push('—— 【吃货版】 ——')
      lines.push('🍜 来' + topic + '三天，胖了三斤，但是好开心！好吃的太多了呜呜呜～下次还来！')
      lines.push('')
      lines.push('—— 【搞怪版】 ——')
      lines.push('🌚 出来旅游的意义：换个地方玩手机，顺便拍几百张照片，然后回去慢慢删。')
      lines.push('')
      lines.push('👉 想要更有味道的？告诉我具体城市 + 你的心情（开心/难过/治愈/炫耀），我能写得更戳人哦！')
      let merged: string = ''
      for (let k = 0; k < lines.length; k++) merged += (lines[k] + '\n')
      reply = merged
    }
    // —— 3.5 学习 / 计划 / 背单词 / 数学（简单题）
    else if (lower.indexOf('学习') >= 0 || lower.indexOf('计划') >= 0 || lower.indexOf('单词') >= 0 ||
      lower.indexOf('英语') >= 0 || lower.indexOf('数学') >= 0 || lower.indexOf('期末') >= 0 ||
      lower.indexOf('考试') >= 0 || lower.indexOf('备考') >= 0) {
      reply =
        '� 好嘞！我来当你的学习搭子～\n\n' +
        '⭐ 30 天高效学习通用计划（任何考试都能套）：\n' +
        '  第 1-7 天：扫盲期 —— 过一遍所有知识点，不懂的地方圈出来做标记。\n' +
        '  第 8-21 天：刷题期 —— 刷真题 + 专项薄弱点（哪科差多花时间）。\n' +
        '  第 22-28 天：复盘期 —— 错题本重做 3 遍，背高频考点。\n' +
        '  第 29-30 天：冲刺期 —— 模拟考试（掐时间做！），调整作息，早睡早起。\n\n' +
        '💡 背单词技巧（亲测有效）：\n' +
        '  · 「艾宾浩斯 1/2/4/7/15 天」复习法，每个单词 5 次重复 = 真正记住\n' +
        '  · 用「词以类记」（例如旅游类、学习类…），不要按字母顺序 A 开始背，背到 C 就放弃了\n\n' +
        '🧮 数学题（高中以下都能帮你！）直接把题目发我～我一步步给你写思路！'
    }
    // —— 3.6 情感 / 心情 / 失恋 / 压力 / 焦虑
    else if (lower.indexOf('难过') >= 0 || lower.indexOf('失恋') >= 0 || lower.indexOf('压力') >= 0 ||
      lower.indexOf('焦虑') >= 0 || lower.indexOf('不开心') >= 0 || lower.indexOf('郁闷') >= 0 ||
      lower.indexOf('委屈') >= 0 || lower.indexOf('分手') >= 0 || lower.indexOf('伤心') >= 0) {
      reply =
        '💗 抱抱你～说出来就已经很勇敢啦！🫂\n\n' +
        '我在听，你可以慢慢说。什么让你最近感觉这么累呀？\n\n' +
        '给你三个当下就能用的「心情急救小药丸」：\n' +
        '  1️⃣  深呼吸 1 分钟（吸 4 秒 → 憋 4 秒 → 呼 6 秒，连做 10 次）\n' +
        '  2️⃣  给自己倒一杯温水，慢慢喝，感受温水流过喉咙的温度\n' +
        '  3️⃣  去窗边/阳台看 3 分钟天空，不管是白天的云还是晚上的星星\n\n' +
        '✨ 请你一定记得：你已经做得超级棒了！偶尔累一下、哭一下，完全没关系的～\n\n' +
        '想具体聊聊的话，我 24 小时随时在线陪你说。'
    }
    // —— 3.7 职场 / 人际关系
    else if (lower.indexOf('工作') >= 0 || lower.indexOf('职场') >= 0 || lower.indexOf('同事') >= 0 ||
      lower.indexOf('老板') >= 0 || lower.indexOf('领导') >= 0 || lower.indexOf('面试') >= 0 ||
      lower.indexOf('辞职') >= 0 || lower.indexOf('上班') >= 0) {
      reply =
        '💼 职场话题我最懂啦！有什么具体烦恼可以直接说～\n\n' +
        '先给你一份职场通用「避雷+加分」清单：\n\n' +
        '【✅ 加分三件套】\n' +
        '  1️⃣  凡事有交代，件件有着落，事事有回音（收到=回一句「收到，XX 点前给你」）\n' +
        '  2️⃣  汇报工作先说结论，再说 123 条要点，最后说需要什么支持\n' +
        '  3️⃣  重要邮件/消息 24 小时内必须回，哪怕回一句「我看看稍后答复」也行\n\n' +
        '【❌ 踩雷三件套】\n' +
        '  1️⃣  不在公开场合抱怨（茶水间也不行，隔墙永远有耳）\n' +
        '  2️⃣  不抢别人功劳，也别让别人抢你的——成果用邮件白纸黑字留痕\n' +
        '  3️⃣  不要跟同事聊你的薪资 / 感情 / 上一家公司的坏话\n\n' +
        '👉 有具体场景（想辞职 / 和同事吵架 / 要面试 / 写周报）直接说，我帮你写话术！'
    }
    // —— 3.8 故事 / 脑洞 / 角色扮演
    else if (lower.indexOf('故事') >= 0 || lower.indexOf('如果我有') >= 0 || lower.indexOf('超能力') >= 0 ||
      lower.indexOf('角色扮演') >= 0 || lower.indexOf('编一个') >= 0) {
      reply =
        '📖 好！给你讲一个超治愈的小故事～\n\n' +
        '🌆 【开在深夜 11 点的旅行便利店】\n\n' +
        '  在一个你从没听过名字的小城市，有一家只在晚上 11 点到凌晨 3 点开门的便利店。\n' +
        '  店里不卖方便面，不卖矿泉水，卖的是：「一段 20 分钟的旅行」。\n\n' +
        '  货架上整整齐齐摆着透明玻璃罐，标签写着：\n' +
        '  · 「北海道冬日雪地上踩出的第一个脚印」\n' +
        '  · 「海边傍晚 6 点咸咸的晚风」\n' +
        '  · 「重庆老火锅刚煮开时的第一口麻辣香气」\n' +
        '  · 「黄山清晨看到的第一缕云海日出」\n\n' +
        '  你只要掏出手机里一张曾经让你开心过的照片，老板就会笑着给你对应的罐子。\n' +
        '  打开盖子的那一刻，你就能真的回到那一瞬间——20 分钟，刚刚好治愈最近的坏心情。\n\n' +
        '  🌙 今晚 11 点，你要不要也来逛一下呀～\n\n' +
        '👉 还想听什么类型的？甜宠 / 科幻 / 悬疑 / 校园 / 古风，随便挑！'
    }
    // —— 3.9 天气 / 穿搭 / 带什么东西
    else if (lower.indexOf('天气') >= 0 || lower.indexOf('穿搭') >= 0 || lower.indexOf('穿什么') >= 0 ||
      lower.indexOf('带什么') >= 0) {
      reply =
        '🌤️ 旅行穿搭&打包小助手上线啦！\n\n' +
        '�️ 按季节给你一份万能清单（' + finalCity + '通用）：\n\n' +
        '  🌸 春（3-5月）：薄外套 + 长袖 T 恤 2 件 + 长裤 + 舒服的运动鞋 + 折叠雨伞\n' +
        '  ☀️ 夏（6-8月）：短袖 3 件 + 薄外套（机场/高铁空调用！）+ 短裤/裙子 + 防晒衣 + 帽子 + 墨镜 + SPF50+ 防晒霜\n' +
        '  🍁 秋（9-11月）：卫衣 + 薄外套 + 长裤 + 风衣 + 一双好走的鞋（走路多的话运动鞋最保命）\n' +
        '  ❄️ 冬（12-2月）：羽绒服 + 毛衣 2 件 + 加绒打底裤 + 围巾帽子手套 + 暖宝宝 10 片！\n\n' +
        '� 必带 5 件灵魂物品：\n' +
        '  · 身份证 / 学生证（很多地方半价！）\n' +
        '  · 充电宝 20000mAh（坐飞机不能超过这个容量哦）\n' +
        '  · 常用药（肠胃药 / 感冒药 / 创可贴 / 晕车药）\n' +
        '  · 一次性内裤 & 一次性毛巾（旅游神器，不用洗！）\n' +
        '  · 耳机（漫长高铁/飞机的救命恩人）\n\n' +
        '👉 告诉我具体季节 + 目的地，我帮你把行李箱按天气配得刚刚好～'
    }
    // —— 3.10 避坑 / 省钱 / 省钱小贴士
    else if (lower.indexOf('避雷') >= 0 || lower.indexOf('坑') >= 0 || lower.indexOf('防') >= 0 ||
      lower.indexOf('省钱') >= 0 || lower.indexOf('学生党') >= 0 || lower.indexOf('穷游') >= 0 ||
      lower.indexOf('预算') >= 0) {
      reply =
        '⚠️ 旅行避坑 & 省钱 12 大铁律（亲测踩过的坑全告诉你）：\n\n' +
        '【🚫 千万别做的 6 件事】\n' +
        '  1️⃣  别在景区门口打黑车！用正规平台（高德/滴滴）贵一点但安心\n' +
        '  2️⃣  别信「99 元一日游全包」—— 全程 8 个购物点，景点只看 20 分钟\n' +
        '  3️⃣  别在景区门口的特产店买（淘宝/拼多多便宜 50% 还包邮）\n' +
        '  4️⃣  别穿新鞋去旅游！（第一天磨出血泡，后面几天全泡汤）\n' +
        '  5️⃣  别在节假日去热门景点（人挤人 + 房价翻倍，照片全是后脑勺）\n' +
        '  6️⃣  别在公共场合露贵重物品（相机/名牌包/钱包容易被盯上）\n\n' +
        '【💰 一定能省到钱的 6 个技巧】\n' +
        '  7️⃣  景区门票提前 1-3 天在官方公众号买（比现场便宜 10-30 元，免排队）\n' +
        '  8️⃣  住宿选地铁口附近 500 米内的（贵 50 块省 1 小时通勤，值！）\n' +
        '  9️⃣  学生证一定要带！（半价门票/半价火车，累计能省好几百）\n' +
        '  🔟  本地苍蝇馆子 > 网红打卡店（好吃 + 便宜一半，看点评里本地口音评论多的就冲）\n' +
        '  1️⃣1️⃣  机票周二凌晨/周日下午最便宜；高铁 15 天开售当天抢最合适\n' +
        '  1️⃣2️⃣  团购 APP 搜「城市名 + 本地攻略」，很多 9.9 元小吃体验券，本地人都在用！\n\n' +
        '👉 告诉我具体「预算多少 + 几个人 + 几天」，我帮你算一份 1 毛钱都不浪费的预算表！'
    }
    // —— 3.11 美食 / 必吃 / 推荐菜
    else if (lower.indexOf('吃') >= 0 || lower.indexOf('美食') >= 0 || lower.indexOf('菜') >= 0 ||
      lower.indexOf('餐馆') >= 0 || lower.indexOf('必吃') >= 0 || lower.indexOf('火锅') >= 0 ||
      lower.indexOf('烧烤') >= 0) {
      const cityTag: string = finalCity
      reply =
        '🍜 安排！给你一份「' + cityTag + '本地人都盖章的」6 大必吃清单：\n\n' +
        '  1️⃣  【早餐王者】本地老字号早茶/早餐店（秘诀：看哪家老人排队多就冲！准没错）\n' +
        '  2️⃣  【夜市灵魂】小吃一条街（烤串 / 臭豆腐 / 糖水 / 卤味 / 锅贴… 每样少点，能吃的种类多！）\n' +
        '  3️⃣  【招牌必点】城市特色菜（比如' + cityTag + '火锅/烤鸭/早茶/本帮菜，问老板「你们家招牌是什么」，别自己瞎点）\n' +
        '  4️⃣  【本地人私藏】苍蝇馆子（点评 4.5 星 + 人均 50 元左右 + 评论里说「从小吃到大」的，闭眼冲）\n' +
        '  5️⃣  【下午歇脚】网红咖啡馆 / 老茶馆 / 甜品铺（拍照 + 歇脚 + 聊聊天，旅游节奏慢下来超治愈）\n' +
        '  6️⃣  【最地道风味】菜市场熟食铺 + 街边手推车（最真实的本地味，便宜量大还好吃！）\n\n' +
        '👉 告诉我具体「城市 + 口味（辣 / 不辣 / 甜 / 清淡 / 素食）+ 预算」，我能列出具体店名 + 人均 + 必点菜名哦！'
    }
    // —— 3.12 攻略 / 行程 / 玩几天 / 路线
    else if (lower.indexOf('攻略') >= 0 || lower.indexOf('路线') >= 0 || lower.indexOf('行程') >= 0 ||
      lower.indexOf('玩') >= 0 || lower.indexOf('几天') >= 0 || lower.indexOf('天') >= 0 ||
      lower.indexOf('西北') >= 0 || lower.indexOf('去') >= 0) {
      const cityTag: string = finalCity
      // 上下文记忆：上一轮问过攻略，这一轮说「改 Day2 / 亲子 / 情侣」的话，体现记忆
      const hasContext: boolean = prevLower.indexOf('攻略') >= 0 || prevLower.indexOf('行程') >= 0
      const contextTag: string = hasContext
        ? '（我还记得你上一轮问过' + (contextCity.length > 0 ? contextCity : '攻略') + '，这次给你改得更灵活～）'
        : ''
      reply =
        '🗺️ 安排！' + cityTag + ' 3 天 2 夜高性价比行程思路 ' + contextTag + '：\n\n' +
        '📍 Day 1 · 经典打卡日\n' +
        '  · 上午：必去地标（博物馆/城楼/古城/最有名的景点）—— 建议 9 点开门就去，没那么热还不用排队\n' +
        '  · 中午：景点附近本地人常去的老字号（别在景点大门正对面的餐馆吃，多走 500 米便宜一半）\n' +
        '  · 下午：文化街区/古街/步行街逛吃逛吃\n' +
        '  · 晚上：夜市！（小吃 + 拍照 + 感受本地夜生活，人均 50-100 元吃到扶墙）\n\n' +
        '📍 Day 2 · 自然风光 / 网红出片日\n' +
        '  · 上午：海边/山脉/郊野公园/湖景（选一个最有代表性的自然景点）—— 带防晒！带防晒！带防晒！\n' +
        '  · 中午：景区附近农家乐 / 咖啡馆简餐\n' +
        '  · 下午：网红打卡点 + 本地手冲咖啡馆探店（拍照 + 吹空调 + 歇脚）\n' +
        '  · 晚上：江景/海景/城市夜景观景台 + 附近小酒吧（不点酒也能点果汁，气氛超棒）\n\n' +
        '📍 Day 3 · 深度慢生活日（别安排太满！旅游最忌赶场）\n' +
        '  · 上午：睡到自然醒 + 本地早茶/早餐铺（慢慢吃，别赶时间）\n' +
        '  · 中午：菜市场/特产批发城买点伴手礼（淘宝买不到的本地特产才值得带）\n' +
        '  · 下午：返程\n\n' +
        '💰 预算参考（每人）：\n' +
        '  · 穷游：500-800 / 天（青旅 + 小吃 + 地铁公交）\n' +
        '  · 正常：1000-1500 / 天（连锁酒店 3 星 + 苍蝇馆子 + 打车）\n' +
        '  · 度假：2000+ / 天（四星以上酒店 + 特色餐厅 + 景点深度游）\n\n' +
        '👉 要「亲子友好版」「情侣浪漫版」「带老人慢节奏版」「学生穷游版」，告诉我哪种，我帮你重新排！'
    }
    // —— 3.13 带老人 / 亲子 / 带小孩 / 情侣 / 独行
    else if (lower.indexOf('老人') >= 0 || lower.indexOf('爸妈') >= 0 || lower.indexOf('带老人') >= 0 ||
      lower.indexOf('小孩') >= 0 || lower.indexOf('亲子') >= 0 || lower.indexOf('孩子') >= 0 ||
      lower.indexOf('情侣') >= 0 || lower.indexOf('一个人') >= 0 || lower.indexOf('独自') >= 0 ||
      lower.indexOf('朋友') >= 0 || lower.indexOf('闺蜜') >= 0 || lower.indexOf('兄弟') >= 0) {
      let typeName: string = '家庭亲子'
      if (lower.indexOf('老人') >= 0 || lower.indexOf('爸妈') >= 0) typeName = '带老人出行'
      if (lower.indexOf('情侣') >= 0) typeName = '情侣浪漫'
      if (lower.indexOf('一个人') >= 0 || lower.indexOf('独自') >= 0) typeName = '独自旅行'
      if (lower.indexOf('朋友') >= 0 || lower.indexOf('闺蜜') >= 0 || lower.indexOf('兄弟') >= 0) typeName = '闺蜜/兄弟出行'
      reply =
        '👨‍👩‍👧 「' + typeName + '」专属旅游注意事项（踩过坑给你的血泪教训）：\n\n' +
        '  ✅ 每天只安排 2 个核心景点（别贪多！走累了全家都不开心，心情 > 打卡数量）\n' +
        '  ✅ 行程节奏「2 小时玩 + 1 小时歇」，中午必须回酒店午休\n' +
        '  ✅ 交通选打车/包车（别让老人小孩挤地铁公交，省 50 块换 1 小时好心情，值！）\n' +
        '  ✅ 酒店/民宿选「市中心 + 电梯 + 离最近医院 3 公里以内」—— 紧急情况救命\n' +
        '  ✅ 常备药小包：晕车药 / 肠胃药 / 感冒药 / 创可贴 / 降压药（带老人一定要提前问清楚病史！）\n' +
        '  ✅ 吃的东西口味偏清淡，少辣少冰，多喝温水（旅游最容易拉肚子）\n\n' +
        '💡 ' + typeName + '最佳目的地推荐：\n' +
        '  · 带老人：江南城市（苏州/杭州/扬州）、成都、厦门（节奏慢 + 吃得舒服 + 医疗好）\n' +
        '  · 亲子：珠海长隆 / 上海迪士尼 / 三亚海边 / 北京（自然+博物馆多，孩子能学东西）\n' +
        '  · 情侣：大理 / 丽江 / 三亚 / 厦门鼓浪屿（浪漫 + 出片 + 慢节奏）\n' +
        '  · 独自：重庆 / 成都 / 长沙 / 西安（好吃多 + 青旅多 + 安全性高）\n' +
        '  · 闺蜜兄弟：西北大环线 / 三亚 / 云南 / 海边（拍照好看 + 玩得开！）\n\n' +
        '👉 告诉我你们几个人 + 预算 + 时间，我帮你定制专属行程！'
    }
    // —— 3.14 通用「谢谢/再见/好的」礼貌话
    else if (lower === '好' || lower === '好的' || lower === '嗯嗯' || lower === '嗯' || lower === '知道了' ||
      lower === '谢谢' || lower.indexOf('谢谢') >= 0 || lower.indexOf('感谢') >= 0 || lower.indexOf('拜拜') >= 0 ||
      lower.indexOf('再见') >= 0 || lower.indexOf('拜拜啦') >= 0) {
      reply =
        '� 嘿嘿～不客气呀！随时找我聊～\n\n' +
        '对了，给你一个小提醒：出去玩的时候，别忘了多拍点照片哦！\n' +
        '不是为了发朋友圈，是为了 3 年后回头看，还能想起当时那个开心的自己～ 🌈\n\n' +
        '下次旅游/写文案/想聊天，直接来找我就行！💗'
    }
    // —— 3.15 通用兜底（啥都没匹配上的任意问题）：
    //   · 按长度分 3 档，控制在 7 行以内避免截断
    //   · 优先复述用户问题证明我看懂了，再给引导
    else {
      const userWords: string = lastText.length > 0 ? lastText : '（空）'
      const uLen: number = userWords.length
      if (uLen <= 4) {
        // —— 超短（哈哈/666/？/嗯）：直接抛话题
        reply =
          '😆 收到！要不我们聊聊这些？\n' +
          '  🏖️  最近想去哪旅游？我帮你做攻略\n' +
          '  ✍️  要写朋友圈文案/请假条/情书？\n' +
          '  😂  想听笑话还是猜脑筋急转弯？\n' +
          '  💭  或者有什么想聊的直接说～'
      } else if (uLen <= 12) {
        // —— 短问题（你喜欢猫吗/吃啥好）：轻松接话 + 抛旅游梗
        reply =
          '🤔 关于「' + userWords + '」——我觉得没有标准答案哈哈哈～\n\n' +
          '不过说到好玩的，我最近发现好多小众目的地超级出片！\n' +
          '要不要我给你推荐 3 个预算 1000 以内就能玩嗨的地方呀？🏝️'
      } else {
        // —— 长问题（认真问的但没匹配分类）：认真复述 + 短思路 + 引导
        reply =
          '� 关于「' + userWords + '」，我先给你一个通用小思路：\n' +
          '  ① 先搞清你最想要的 1 个核心结果\n' +
          '  ② 拆成 2-3 步小行动，做完一步就有反馈\n' +
          '  ③ 卡住了就换个角度，别死磕\n\n' +
          '👉 说的越具体我答的越准～（比如时间/预算/目标）\n' +
          '顺便问一句：和旅游相关吗？我最拿手旅游啦！🗺️'
      }
    }

    // 构造回复（ChatbotReply 已显式定义 ok/text/error 字段，满足 ArkTS 严格模式）
    const finalResult: ChatbotReply = { ok: true, text: reply, error: '' }
    return finalResult
  }

  // ==========================================================
  // 🔹 六、真实 HTTP 大模型调用
  //    - zhipu（智谱）：默认推荐，只要 1 条 API Key，粘进去直接用，无需换 token
  //    - ernie（文心）：需要千帆应用级 API Key + Secret Key 换 access_token
  // ==========================================================
  private async _callRealAPI(city: string): Promise<TravelGuide> {
    // ✅ 强化版 Prompt（强制详细 + 真实数据，避免套话）：
    //   - 字数翻倍（景点 120 字+/美食 80 字+）
    //   - 强制真实字段：门票价、开放时间、地铁/公交、人均消费、最佳季度、行程天数
    //   - 景点 6+ / 美食 6+ / 贴士 6+
    const prompt = `你是一位资深中文旅行博主，刚实地旅游过【${city}】，现在要写一份【干货超多、数据真实、绝不写套话】的详细旅行攻略。
严格按以下 JSON 格式返回（不要任何多余文字、不要 markdown、不要代码块，只返回一个完整 JSON 对象）：
{
  "id": "ai_custom",
  "name": "${city}",
  "emoji": "一个最能代表该城市的 emoji，如🏯🌆🏝️🍜🗿",
  "location": "国家·省份·${city}",
  "intro": "120-180字的城市深度介绍，包含：最佳旅游季节、推荐游玩天数、城市最核心的 1 张名片/标签",
  "rating": 4.0到4.9之间的number类型小数（一位小数即可，不要加引号）,
  "spots": [
    { "name":"景点全名（如：颐和园，而不是「XX公园」这种套话名）",
      "description":"120-180字的真实游玩介绍，必须包含：门票价格（人民币）、开放时间段、看点亮点 2-3 个、拍照打卡点。禁止写「值得一去」「风景优美」这种空洞废话！",
      "tip":"80-120字的避坑/省钱干货，必须包含：具体地铁线路号+公交站名+打车定位地址+最佳到达时间段+至少1个本地人私藏提醒"
    },
    ... 必须至少 6 个景点，覆盖历史/自然/网红3种风格，别都列同一类型的
  ],
  "foods": [
    { "name":"具体菜名/小吃名（禁止写「当地小吃」「特色菜」这种套话，必须是真实能搜到的名字）",
      "description":"80-120字介绍，必须包含：人均消费区间（人民币）、推荐 1-2 家具体的本地人常去老字号/苍蝇馆子名字+大致在哪条街/商圈、口味标注辣/甜/咸+适合什么人群（游客/本地人/情侣/老人）"
    },
    ... 必须至少 6 种美食，覆盖正餐+小吃+甜品3种类型
  ],
  "tips": [
    "至少 1 条交通贴士（机场/高铁怎么去市区，坐几路地铁/大巴票价多少）",
    "至少 1 条住宿贴士（推荐住哪条街/商圈，为什么住那里，价格区间）",
    "至少 1 条避坑贴士（哪个景点千万别节假日去/千万别门口打车/千万别买什么特产）",
    "至少 1 条省钱贴士（本地公交APP/景区年卡/学生票怎么用/团购怎么买最划算）",
    "至少 1 条天气穿搭贴士（最佳季节穿什么，带什么必备品）",
    "至少 1 条安全贴士（随身物品保管/景区常见套路怎么防）",
    ... 可以再多写几条，越多越加分，越具体越加分
  ]
}
【重要规则】所有「」里面的话都是举例和说明，不是让你照抄的！返回内容里禁止再出现「值得一去」「风景优美」「不容错过」「建议前往」「打卡胜地」这类空洞套话！所有内容必须有具体数字（30元/地铁2号线/14:00）、具体名字（张三面馆/解放路/大雁塔北广场）、具体街道。`
    try {
      // 🔹 智谱 zhipu：最简单！直接用 Bearer Token，不需要兑换
      const isZhipu: boolean = AI_CONFIG.PROVIDER === 'zhipu'
      let finalUrl: string = AI_CONFIG.API_URL
      let finalHeaders: Record<string, string> = { 'Content-Type': 'application/json' }
      const msg: ChatMessage = { role: 'user', content: prompt }
      const messagesArr: ChatMessage[] = [msg]
      const body: ChatRequestBody = {
        messages: messagesArr,
        temperature: 0.9 // ✅ 提高温度：内容更丰富、更有创造性、少套话
      }

      if (isZhipu) {
        if (!AI_CONFIG.API_KEY || AI_CONFIG.API_KEY.length < 8) {
          console.error('AIClient: 智谱 API_KEY 为空，请打开 https://open.bigmodel.cn 免费获取后粘到 AIClient.ets 第 57 行')
          return this._buildFallbackGuide(city, '请先配置智谱 API Key（https://open.bigmodel.cn 免费获取）')
        }
        body.model = AI_CONFIG.ZHIPU_MODEL
        finalHeaders['Authorization'] = 'Bearer ' + AI_CONFIG.API_KEY
        console.info('AIClient: 智谱模式，模型=' + AI_CONFIG.ZHIPU_MODEL + '，城市=' + city)
      } else {
        // 🔹 文心一言 ernie：走 AK/SK 兑换 access_token（兼容原逻辑）
        const accessToken: string = await this._getOrRefreshToken()
        finalUrl = AI_CONFIG.API_URL + '?access_token=' + accessToken
        console.info('AIClient: token 获取成功，调文心一言，城市=' + city)
      }

      console.info('AIClient: 请求 URL=' + finalUrl + ' body前200字=' + JSON.stringify(body).substring(0, 200))
      const httpRequest = http.createHttp()
      const postBody: string = JSON.stringify(body)
      // ✅ 本项目 ArkTS 版本 POST 字段名是 extraData（不是 body）
      //    加 as http.HttpRequestOptions 断言解决"重载 1/3 匹配 AsyncCallback"导致的类型推导错误
      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.POST,
        header: finalHeaders,
        extraData: postBody,
        connectTimeout: 30000,
        readTimeout: 30000
      }
      const response: http.HttpResponse = await httpRequest.request(finalUrl, options)
      httpRequest.destroy()
      console.info('AIClient: HTTP 响应码=' + response.responseCode)
      if (response.responseCode === 200) {
        const rawResult: string = response.result as string
        // 打全日志前 2000 字，方便定位任何结构异常
        const logLen: number = Math.min(rawResult.length, 2000)
        console.info('AIClient: HTTP 原始响应（前 ' + logLen + ' 字）=' + rawResult.substring(0, logLen))
        const result: ChatHttpResponse = parseJSONSafe<ChatHttpResponse>(rawResult)
        let content: string = result.result ? String(result.result) : ''
        // ✅ 兼容智谱新版本：choices[0].message.content 可能是 Array<{type,text}>（OpenAI 多模态格式）
        if (!content && result.choices && result.choices.length > 0 && result.choices[0].message) {
          content = extractTextFromAny(result.choices[0].message.content)
        }
        if (!content) {
          // 最后兜底：遍历整段 rawResult，用正则挖看起来像 JSON 对象的最大一段（{...}）
          const matchArr: RegExpMatchArray | null = rawResult.match(/\{[\s\S]*"name"[\s\S]*"spots"[\s\S]*\}/)
          if (matchArr && matchArr.length > 0) {
            console.warn('AIClient: 标准结构解析失败，用正则兜底挖到疑似攻略 JSON')
            content = matchArr[0]
          }
        }
        if (!content) {
          console.error('AIClient: 大模型返回内容为空，rawResult=' + rawResult)
          return this._buildFallbackGuide(city, 'AI 返回内容为空，已为您返回通用攻略。')
        }
        // 文心一言/智谱偶尔会在 JSON 外面包一层 ```json ... ``` 代码块，这里要剥掉
        let cleanContent: string = content.trim()
        if (cleanContent.startsWith('```json')) {
          cleanContent = cleanContent.substring(7)
        }
        if (cleanContent.startsWith('```')) {
          cleanContent = cleanContent.substring(3)
        }
        if (cleanContent.endsWith('```')) {
          cleanContent = cleanContent.substring(0, cleanContent.length - 3)
        }
        cleanContent = cleanContent.trim()
        console.info('AIClient: 最终解析内容（前500字）=' + cleanContent.substring(0, 500))
        const parsed: TravelGuide = parseJSONSafe<TravelGuide>(cleanContent)
        // 字段校验，防止大模型返回的字段不完整
        if (!parsed.id) parsed.id = 'ai_custom_' + Date.now()
        if (!parsed.name) parsed.name = city
        if (!parsed.emoji) parsed.emoji = '🌍'
        if (!parsed.location) parsed.location = city
        if (!parsed.intro) parsed.intro = 'AI 为您生成的旅行攻略。'
        if (!parsed.rating) parsed.rating = 4.5
        if (!parsed.spots || parsed.spots.length === 0) {
          const defaultSpot: GuideSpot = {
            name: '建议自行查询景点',
            description: 'AI 返回数据中未包含景点信息，请以当地实际景点为准。',
            tip: '出发前做好攻略准备。'
          }
          parsed.spots = [defaultSpot]
        }
        if (!parsed.foods || parsed.foods.length === 0) {
          const defaultFood: GuideFood = {
            name: '当地特色美食',
            description: '推荐到当地人气餐厅品尝特色菜肴。'
          }
          parsed.foods = [defaultFood]
        }
        if (!parsed.tips || parsed.tips.length === 0) {
          parsed.tips = ['出行前查看天气预报', '保管好随身贵重物品', '提前预订车票和酒店', '尊重当地风俗习惯']
        }
        return parsed
      }
      // HTTP 非 200 的详细错误打印
      const failRaw: string = String(response.result || '')
      console.error('AIClient: HTTP 非200，responseCode=' + response.responseCode + ' body=' + failRaw.substring(0, 500))
      // ✅ 优先从返回体里挖智谱官方返回的真实错误文案（格式：{"error":{"code":"XXX","message":"具体说明"}}）
      let officalErrMsg: string = ''
      try {
        const failObj: Object = JSON.parse(failRaw) as Object
        const failRec: Record<string, Object> = failObj as Record<string, Object>
        if (failRec.error !== undefined && failRec.error !== null) {
          const errRec: Record<string, Object> = failRec.error as Record<string, Object>
          const parts: string[] = []
          if (errRec.code !== undefined && errRec.code !== null) parts.push('code=' + String(errRec.code))
          if (errRec.message !== undefined && errRec.message !== null) parts.push(String(errRec.message))
          if (parts.length > 0) officalErrMsg = '【官方】' + parts.join(' ')
        } else if (failRec.message !== undefined && failRec.message !== null) {
          officalErrMsg = '【官方】' + String(failRec.message)
        }
      } catch (e3) {
        // 解析失败忽略，下面 code 判断会补通用提示
      }
      let httpTip: string = 'AI 正在连接不稳定，已为您生成一份通用旅行建议，建议出行前以当地实际资讯为准哦～'
      // 👉 智谱/文心一言各错误码的详细建议只打到 console.error 给开发者定位，不返回给用户（避免像"报错"）
      if (AI_CONFIG.PROVIDER === 'zhipu') {
        let advice: string = ''
        if (response.responseCode === 401) {
          advice = '[401 开发者提示] 打开 https://open.bigmodel.cn → 右上角「API Key」→ 创建新 Key 后粘到 AIClient.ets 第 60 行'
        } else if (response.responseCode === 429) {
          advice = '[429 开发者提示] 免费版 QPS=1 限流了，等 3 秒后再点一次（或升级付费版）'
        } else if (response.responseCode === 403) {
          advice = '[403 开发者提示] 登录 https://open.bigmodel.cn → 财务中心 → 检查额度是否用尽'
        } else if (response.responseCode === 400) {
          advice = '[400 开发者提示] 请求参数格式有问题，升级模型版本'
        } else if (response.responseCode >= 500) {
          advice = '[5xx 开发者提示] 智谱服务器异常，稍后重试即可'
        }
        if (advice.length > 0) {
          console.error('AIClient: ' + advice + ' | 官方错误=' + officalErrMsg)
        }
      } else {
        // 文心一言兼容：错误详情只打 console
        if (failRaw.indexOf('error_code') >= 0) {
          if (failRaw.indexOf('336000') >= 0 || failRaw.indexOf('IAM Certification') >= 0) {
            console.error('AIClient: 文心一言模型未开通权限！请到千帆控制台→模型广场→开通 ERNIE-3.5-turbo 服务')
          } else if (failRaw.indexOf('unsupported') >= 0 || failRaw.indexOf('invalid') >= 0) {
            console.error('AIClient: 文心一言配置有问题：AK/SK 或 URL 不对，请检查 AIClient.ets')
          }
        }
      }
      return this._buildFallbackGuide(city, httpTip)
    } catch (err) {
      const msg: string = safeErrMsg(err)
      // ✅ safeErrMsg 已按 4 层兜底提取，绝对不会出现 [object Object]
      //    同时取到真实类型名（优先 constructor.name），方便 HiLog 定位
      let errType: string = typeof err
      try {
        const rec: Record<string, Object> = err as Record<string, Object>
        const ctor: Object | undefined = rec.constructor
        if (ctor !== undefined && ctor !== null) {
          const ctorRec: Record<string, Object> = ctor as Record<string, Object>
          if (ctorRec.name !== undefined && ctorRec.name !== null) {
            errType = String(ctorRec.name)
          }
        }
      } catch (e3) {
        // 取不到就保持 typeof
      }
      console.error('AIClient _callRealAPI 抛出异常：类型=' + errType + ' 消息=' + msg)
      // ✅ 用户友好：intro 里不放技术错误码/排查建议，这些只打 console 给开发者看
      //    intro 改为普通用户能看懂的友好文案，避免看起来像"报错"
      let tip: string = 'AI暂时无法连接网络，已为您生成通用旅行建议，祝旅途愉快～'
      return this._buildFallbackGuide(city, tip)
    }
  }

  // ---------- 通用模板（兜底，永远不报错）----------
  private _buildFallbackGuide(city: string, introPrefix: string): TravelGuide {
    const safeName: string = city || '未知城市'
    const s1: GuideSpot = {
      name: safeName + '必游景点',
      description: '建议通过地图 APP 搜索当地 TOP 景点，选择评分高、口碑好的前往。',
      tip: '避开节假日人流高峰，早上去体验更好。'
    }
    const s2: GuideSpot = {
      name: safeName + '人文打卡',
      description: '每个城市都有独特的历史文化街区，逛一逛能感受当地的风土人情。',
      tip: '可以提前在短视频平台搜索热门打卡点，做个简单攻略。'
    }
    const s3: GuideSpot = {
      name: safeName + '公园漫步',
      description: '城市公园是本地人生活的缩影，悠闲散步能看到最真实的城市面貌。',
      tip: '傍晚去公园散步，和本地人聊聊天，会有意外收获。'
    }
    const s4: GuideSpot = {
      name: safeName + '夜景打卡',
      description: '城市的夜晚往往比白天更迷人，夜景是每个城市必看的风景。',
      tip: '查好当地的地标开灯时间，提前到达占位拍照。'
    }
    const spotsArr: GuideSpot[] = [s1, s2, s3, s4]

    const f1: GuideFood = {
      name: safeName + '特色菜',
      description: '每个地方都有自己的招牌菜，一定要找本地人常去的老店吃。'
    }
    const f2: GuideFood = {
      name: safeName + '小吃夜市',
      description: '夜市小吃是最接地气的美食，一条街能吃遍当地特色。'
    }
    const f3: GuideFood = {
      name: safeName + '早餐文化',
      description: '想了解一个城市，一定要从它的早餐开始。'
    }
    const f4: GuideFood = {
      name: safeName + '甜品饮品',
      description: '当地的特色甜品和茶饮，是旅途中的小确幸。'
    }
    const foodsArr: GuideFood[] = [f1, f2, f3, f4]

    const tipsArr: string[] = [
      '出行前 1-3 天预订车票和酒店，旺季越早越好',
      '提前查看目的地天气预报，带好合适的衣物和雨具',
      '身份证、银行卡、手机是三大件，随身保管别弄丢',
      '景区门票尽量在官方公众号或 APP 提前买，有优惠还不用排队',
      '打车用正规平台，别坐路边黑车，安全第一',
      '尊重当地风俗习惯，宗教寺庙参观注意着装礼仪'
    ]
    const guide: TravelGuide = {
      id: 'ai_fallback_' + Date.now(),
      name: safeName,
      emoji: '🌍',
      location: safeName,
      intro: introPrefix + ' 推荐在出行前通过官方渠道查询最新的景点、交通和住宿信息，祝您旅途愉快！',
      rating: 4.5,
      spots: spotsArr,
      foods: foodsArr,
      tips: tipsArr
    }
    return guide
  }

  // ---------- Mock 延迟：模拟 AI 思考时间 ----------
  private _mockDelay(ms: number): Promise<void> {
    return new Promise((resolve: () => void) => {
      setTimeout(resolve, ms)
    })
  }
}