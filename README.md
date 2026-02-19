# CashFint - 个人记账应用

一款基于 Flutter 开发的个人财务管理应用，支持多账本、多钱包、分类统计等功能。

## 功能特性

### 📊 统计分析

#### 时间视图
- **日视图**：查看当日收支明细，支持日期选择
- **周视图**：按周统计收支数据，支持周选择弹窗
- **月视图**：按月统计收支数据，年份和月份分离选择
- **年视图**：按年统计收支数据，支持年份网格选择
- **自定义时间区间**：使用滚动选择器自定义开始和结束日期

#### 数据筛选
- 按账本筛选
- 按钱包筛选
- 按分类筛选（支持父分类和子分类）
- 按标签筛选

#### 数据展示
- 财务概览卡片（今日收入/支出、区间收入/支出/结余、总资产）
- 分类Top3排行
- 饼图/柱状图/折线图展示
- 分类明细列表（支持按金额、名称排序）
- 同比/环比变化显示

### 💰 记账功能

- 快速记账（支持数字键盘输入）
- 收入/支出/转账类型
- 多级分类管理
- 标签管理
- 备注和附件
- 定期记账（周期性交易）

### 📒 账本管理

- 多账本支持
- 默认账本设置
- 账本加密（密码保护）
- 账本排序和隐藏

### 💳 钱包管理

- 多钱包支持
- 钱包余额统计
- 钱包间转账
- 默认钱包设置
- 钱包加密

### 🏷️ 分类管理

- 两级分类结构
- 自定义分类图标和颜色
- 分类排序

### 📱 界面特性

- 新拟态（Neumorphism）设计风格
- 深色/浅色主题支持
- 流畅的动画效果
- 响应式布局

## 技术栈

- **框架**：Flutter 3.x
- **状态管理**：Provider
- **本地数据库**：SQLite (sqflite)
- **图表**：fl_chart
- **本地存储**：shared_preferences

## 项目结构

```
lib/
├── core/
│   ├── theme/          # 主题配置
│   ├── utils/          # 工具类
│   └── constants/      # 常量定义
├── models/             # 数据模型
├── providers/          # 状态管理
├── screens/            # 页面
│   ├── home/           # 首页
│   ├── statistics/     # 统计分析
│   ├── add_record/     # 记账页面
│   ├── account_book/   # 账本管理
│   ├── wallet/         # 钱包管理
│   └── settings/       # 设置页面
├── services/           # 服务层
│   └── database_service.dart  # 数据库服务
├── widgets/            # 公共组件
└── main.dart           # 应用入口
```

## 数据库结构

### 主要表

- `account_books` - 账本表
- `wallets` - 钱包表
- `transactions` - 交易记录表
- `categories` - 分类表
- `tags` - 标签表
- `wallet_transfers` - 钱包转账表

## 开始使用

### 环境要求

- Flutter SDK 3.0+
- Dart SDK 2.17+
- Android Studio / VS Code

### 安装步骤

1. 克隆项目
```bash
git clone git@github.com:chistoiy/CashFint.git
cd CashFint
```

2. 安装依赖
```bash
flutter pub get
```

3. 运行应用
```bash
flutter run
```

### 构建APK

```bash
flutter build apk --release
```

## 最近更新

### v1.0.0
- ✅ 统计页面优化
  - 移除支出/收入切换TabBar
  - 周视图添加周选择弹窗
  - 月视图年份月份分离选择
  - 年视图添加年份网格选择
  - 新增自定义时间区间功能（滚动选择器）
  - 修复数据筛选逻辑（分类、钱包、账本筛选）
  - 修复日期比较逻辑
- ✅ 数据库升级
  - 修复wallets表isEncrypted列缺失问题
  - 数据库版本升级到v6

## 许可证

MIT License

## 联系方式

如有问题或建议，请提交 Issue 或 Pull Request。
