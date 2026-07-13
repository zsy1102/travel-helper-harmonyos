# TravelPlanner - 个人旅行规划助手

## 项目简介

TravelPlanner 是一款基于 HarmonyOS 开发的个人旅行规划助手应用，为用户提供全方位的旅行管理服务。该应用集成了行程规划、费用管理、行李清单、景点推荐、AI 助手等多项功能，帮助用户轻松规划和记录每一次旅行。

## 技术栈

- **开发框架**: HarmonyOS (API 10+)
- **开发语言**: ArkTS (TypeScript 扩展)
- **UI 框架**: ArkUI 声明式开发范式
- **构建工具**: Hvigor
- **应用架构**: 单 Entry 模块架构

## 核心功能

### 1. 行程管理 (Itinerary)
- 创建和管理多个旅行行程
- 行程时间线展示
- 行程详情编辑
- 行程状态跟踪

### 2. 账单管理 (Bill)
- 旅行费用记录
- 支出分类统计
- 费用预算管理
- 分账结算功能 (Split Settlement)

### 3. 行李清单 (Luggage)
- 行李物品清单管理
- 打包状态跟踪
- 物品分类整理
- 智能提醒功能

### 4. 景点推荐 (Attraction)
- 热门景点浏览
- 景点详情查看
- 景点收藏功能
- 个性化推荐

### 5. AI 助手 (Chatbot)
- 智能旅行建议
- 行程优化推荐
- 实时问答交互
- 个性化服务

### 6. 相册管理 (Album)
- 旅行照片管理
- 照片时间线展示
- 照片分类浏览
- 照片详情查看

### 7. 足迹地图 (Footprint)
- 旅行足迹记录
- 地点标记管理
- 足迹可视化展示

### 8. 心情日记 (Mood Diary)
- 旅行心情记录
- 日记时间线
- 心情统计分析

### 9. 个人中心 (My)
- 用户信息管理
- 主题切换 (支持适老化模式)
- 数据本地存储
- 应用设置

## 项目结构

```
TravelPlanner/
├── AppScope/              # 应用全局配置
│   └── app.json5          # 应用配置文件
├── entry/                 # 主模块
│   └── src/main/
│       ├── ets/           # ArkTS 源码
│       │   ├── common/    # 公共常量和工具
│       │   ├── components/ # UI 组件
│       │   ├── pages/     # 页面
│       │   └── utils/     # 工具类
│       └── resources/     # 资源文件
│           ├── base/      # 基础资源
│           └── rawfile/   # 原始文件
├── build-profile.json5    # 构建配置
├── hvigorfile.ts          # 构建脚本
└── oh-package.json5       # 依赖管理
```

## 主要组件

- **Index**: 主页面，包含底部导航和 Tab 切换
- **LoginPage**: 登录注册页面
- **BottomNavigation**: 底部导航栏
- **BillPage**: 账单页面
- **LuggagePage**: 行李清单页面
- **AttractionPage**: 景点推荐页面
- **ChatbotPage**: AI 助手页面
- **MyPage**: 个人中心页面
- **AlbumPage**: 相册页面
- **FootprintPage**: 足迹地图页面
- **MoodDiaryPage**: 心情日记页面
- **ItineraryPage**: 行程管理页面

## 权限说明

应用需要以下系统权限：

- `ohos.permission.INTERNET`: 网络访问权限，用于获取在线数据和 AI 服务
- `ohos.permission.READ_MEDIA`: 读取媒体文件权限，用于从系统相册选择照片
- `ohos.permission.WRITE_MEDIA`: 写入媒体文件权限，用于保存旅行照片到应用相册

## 特色功能

### 1. 适老化模式
- 支持大字体显示
- 简化界面操作
- 高对比度主题
- 易读性优化

### 2. 主题管理
- 多种主题切换
- 自定义颜色配置
- 圆角和阴影配置
- 响应式设计

### 3. 数据持久化
- 本地数据存储
- 用户偏好保存
- 离线数据访问
- 数据同步机制

### 4. 智能推荐
- AI 驱动的景点推荐
- 个性化行程建议
- 智能费用分析
- 行李清单优化

## 开发环境

- DevEco Studio 4.0+
- HarmonyOS SDK API 10+
- Node.js 14+
- Hvigor 构建工具

## 安装与运行

1. 克隆项目到本地
```bash
git clone [项目地址]
```

2. 使用 DevEco Studio 打开项目

3. 同步项目依赖
```bash
ohpm install
```

4. 连接 HarmonyOS 设备或启动模拟器

5. 点击运行按钮安装应用

## 版本信息

- **应用版本**: 1.0.0
- **版本代码**: 1000000
- **构建版本**: 1
- **Bundle ID**: com.example.travelplanner

## 开发团队

- **开发方**: example
- **应用名称**: 旅行规划助手

## 许可证

本项目遵循相关开源协议，具体请查看 LICENSE 文件。

## 联系方式

如有问题或建议，欢迎通过以下方式联系：
- 提交 Issue
- 发送邮件

---

**注意**: 本项目为 HarmonyOS 应用，需要在 HarmonyOS 设备或模拟器上运行。
