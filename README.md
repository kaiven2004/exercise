# Excise - 健身训练应用

> 当前版本: v22 (2026-11-02) | 231 个训练动作 | 157 个动作示范 GIF

力量训练 · 功能训练 · 瑜伽训练 · 自定义计划

## 功能

### 三大训练板块
- 力量训练 - 按部位分类（上肢/下肢/核心），细分到肌肉群
- 功能训练 - 核心稳定、平衡、灵敏训练
- 瑜伽训练 - 哈他、流瑜伽、阿斯汤加、恢复瑜伽

### 自定义训练计划
- 在自定义标签页创建个性化训练方案
- 自由添加任意多个动作，可从力量/功能/瑜伽三个板块选择
- 每个动作可自定义组数、次数、组间休息
- 支持拖拽排序动作顺序
- 训练时显示进度条、倒计时、完成统计

### 饮食计划
- 从计划页顶部进入饮食板块，本地保存，不依赖账号或网络
- 骨架模板：减脂计划、碳循环（7 天）、碳水渐降（4 周）、空白计划
- 只搭结构，热量与三大营养素默认留空，按自己的方案逐天、逐餐填写
- 每天可设目标值；留空时自动回落到当天餐次合计
- 支持新建、编辑、复制、删除与详情查看
- 内置基础代谢计算器，按 Mifflin-St Jeor 公式估算 BMR、TDEE 与减脂/维持/增肌热量区间
- 天然食物库：70+ 种常见食物，可搜索、按分类筛选，查看每 100g 热量与三大营养素，并按克数换算
- 我的菜谱：选择食物并填克数，自动汇总总热量、总重和每 100g 热量

### 本地账号（可选）
- 用户名 + 密码注册，注册成功自动登录，登录状态重启后保持
- 密码使用 PBKDF2-HMAC-SHA256（随机盐、12,000 次迭代）哈希后保存在本机，不存明文、不上传
- 账号入口在「我的」页顶部；未登录也能正常使用全部训练和饮食功能
- 仓库层已抽出 `AuthRepository` 接口，后续接入服务端账号时页面无需重写

### 数据备份
- 「我的 → 数据备份」把训练记录、计划、饮食、菜谱、身体数据、设置和账号导出为一个 JSON 文件
- 换手机、重装或误清数据时可从文件恢复；恢复会覆盖本机现有数据
- 备份文件只包含密码哈希，不含明文密码

### 其他功能
- 搜索动作（名称/部位/要领）
- 收藏动作
- 训练历史记录
- 动作详情页含视频播放器（可插入讲解视频）
- 纯 SVG 图标，无 Emoji

## 添加视频

将 MP4 视频放入 assets/videos/ 目录，然后在 sample_repository.dart 中为动作设置 videoPath。

## 技术栈

- Flutter 3.x
- video_player + chewie（视频播放）
- shared_preferences（本地存储）
- flutter_svg（图标）

## 构建

    flutter build apk --debug
    adb install -r build/app/outputs/flutter-apk/app-debug.apk

## 发布签名

release 构建会读取 `android/key.properties`：

1. 复制 `android/key.properties.example` 为 `android/key.properties`
2. 把 `storeFile` 指向自己的 `.jks`，填写密码与别名
3. 文件不存在时自动退回 debug 签名，本地仍可正常构建

`android/key.properties` 和 `.jks` 已在 `.gitignore` 中，请单独备份。丢失签名后无法覆盖升级已发布的应用。

## 持续集成

推送和 PR 会运行 `.github/workflows/ci.yml`：`flutter analyze --no-fatal-infos` 与 `flutter test`。

## 动作素材来源

- 动作示范图来自 [yuhonas/free-exercise-db](https://github.com/yuhonas/free-exercise-db)，以 Unlicense（公共领域）发布。
- 每个动作取该库的两张示范照片（起始位、结束位），合成两帧 GIF 并由首帧生成列表缩略图。
- 抽检发现示范图与动作不符的条目会回退为 SVG 占位，不放错图。