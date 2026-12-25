# Ctrl

<p align="center">
  <img src="docs/app-icon.jpg" alt="Ctrl 应用图标" width="128" height="128">
</p>

Ctrl 是一款自律打卡 iOS 应用。Xcode 工程名、target 和 scheme 都是 `f1`，Bundle ID 是 `com.zhanan.f1`。首页右上角写着「J工作室出品」。应用内可在 **戒色**、**戒烟**、**戒酒** 三种模式之间切换，每种模式各自保存打卡、日记、金币和测评结果。

---

## 中文说明

### 这是什么

Ctrl 是一个用 SwiftUI 写的 iPhone 应用，用来按天记录戒断进度。打开后进入五个标签页：

| 标签 | 作用 |
| --- | --- |
| 首页（标题随模式变为「戒色 / 戒烟 / 戒酒」） | 连续天数、当日签到、破戒、等级、金币、保护卡、当日箴言 |
| 战绩 | 累计打卡、近 14 天趋势、金币商店、阶段里程碑 |
| 日记 | 月历、当天感想、YUAN 对话入口 |
| 工具 | 冥想、当前模式的人格/体质测试、呼吸练习 |
| 我的 | 头像、用户名、作战计划、模式切换、提醒、深色模式、失败记录、清空数据 |

数据保存在本机：打卡和日记用 SwiftData，模式进度、金币、主题等用 UserDefaults。工程里没有账号系统，也没有自建后端。

### 三种模式怎么工作

在「我的 → 模式选择」里切换：

- **戒色**：正向按钮「开始戒色」，失败按钮「破戒」
- **戒烟**：正向按钮「开始戒烟」，失败按钮「复吸」
- **戒酒**：正向按钮「开始戒酒」，失败按钮「复饮」

三种模式的连续天数、经验、等级、金币、保护卡、日记、打卡日历、作战计划和深色模式开关分开存储。切换模式时会先保存当前模式，再载入目标模式。旧版未加前缀的戒色数据会迁移到戒色模式。

首页圆环显示当前模式的连续正向打卡天数。默认目标 30 天；如果已经激活作战计划，圆环目标改成计划天数。

### 首页

- 每天每个模式只能正向签到一次。签到后增加经验值和金币，并弹出对应连续天数的提示。
- 当天如果已经点过破戒 / 复吸 / 复饮，当天不能再正向签到。
- 失败操作需要确认。确认后写入失败记录。若持有保护卡，会消耗 1 张且不扣金币；否则扣除 15 金币。
- 连续天数按当前模式的打卡记录计算：从最近一天往前数连续的正向打卡。
- 可刷新当前模式的箴言。戒色、戒烟、戒酒各有一组文案。
- 右上角图标打开当前模式对应的扣子（Coze）页面，需要网络。

### 战绩

- 汇总当前连续天数、总打卡、失败次数、等级、金币、保护卡和打卡占比。
- 近 14 天折线：当天每条正向打卡 `+1`，每条失败记录 `-2`。
- 趋势摘要根据近 7 天正向打卡和失败次数给出一句判断。
- 金币商店可用 80 金币购买 1 张保护卡。每个模式初始金币为 30。
- 里程碑为 3 / 7 / 14 / 30 / 90 天。

### 日记

- 月历可前后翻月，也可跳到指定年月。
- 当天有正向打卡时格子为绿色，有失败记录时为红色。写过感想的日期带红圈。
- 点某一天可记录、阅读或重写当天感想。感想只属于当前模式。未来日期不能写。
- 页面下方可打开 YUAN 对话页（扣子发布页，标语为「你的毒舌损友AI助手」），需要网络。

### 工具

三种模式共用：

- **冥想放松**：森林、小溪、瀑布、寺庙四个场景，带本地图片和循环音效，可播放 / 暂停。
- **呼吸练习**：吸气、停顿、呼气，节奏可选 4 / 5 / 6 / 8 秒。

按模式出现的测试：

- 戒色：**JSTI 人格测试**，12 题，结果对应 9 种人格（圣人、榜样、智者、和尚、老爹、西格玛、笑川、野人、小电影欣赏者），并有图鉴解锁。
- 戒烟：**JYTI 戒烟体质**，12 题，匹配 15 种体质画像，并有图鉴。
- 戒酒：**JJTI 戒酒体质**，14 题，匹配 12 种体质画像，并有图鉴。

再次打开同一测试时，会显示上一次完成的结果，也可以重新测试。

### 我的

- 可改用户名，可从相册选头像。默认用户名是「修行者」。
- 等级称号随等级变化：意志力觉醒者、初级戒士、高级戒者、大师级戒圣、肉身成圣。
- **作战计划**：先做 10 题测评，再给出轻 / 中 / 重三档和目标天数。确认「继续」后，首页圆环改用该目标天数。
  - 戒色：30 / 14 / 7 天
  - 戒烟：15 / 7 / 3 天
  - 戒酒：60 / 25 / 10 天
- 可设置每日「危险时段提醒」的时间和开关。首次启动会请求通知权限。
- 可开关深色模式。该开关按模式分别保存。
- 失败记录显示最近 5 条，可展开查看清零前连续天数和金币变化。
- 「清除全部数据」会删除三种模式的本地打卡、日记、进度和测评图鉴。

### 技术

- SwiftUI、SwiftData、UserDefaults、UserNotifications、PhotosUI、WebKit、AVFoundation
- 部署目标：iOS 18.6
- 设备：iPhone（`TARGETED_DEVICE_FAMILY = 1`）
- 工程创建工具版本：Xcode 26.4.1
- 版本号：1.0（`MARKETING_VERSION`）

冥想素材在 `f1/MeditationMedia/`。源文件注释写明：森林、小溪、寺庙图片来自 Unsplash，瀑布图片来自 Pexels，音效来自 Mixkit 免费预览。

### 目录

```
f1.xcodeproj/          Xcode 工程
f1/                    应用源码、资源目录、冥想音视频
f1Tests/               单元测试
f1UITests/             UI 测试
docs/app-icon.jpg      工程内 App Icon
prototype/             HTML 原型（标题：净心 · 戒色助手）
```

### 在 Xcode 中打开

1. 用一台安装了 Xcode 的 Mac，打开 `f1.xcodeproj`。
2. 选中 target `f1`，在 Signing & Capabilities 里选择自己的开发团队。工程里留有原来的 `DEVELOPMENT_TEAM`，换机器后通常需要改掉。
3. 选择 iPhone 模拟器或已连接的 iPhone，运行。
4. 首次运行会请求通知权限。YUAN 和首页右上角页面需要网络。相册选头像走系统照片选择器。

命令行编译示例（需本机已安装 Xcode）：

```bash
xcodebuild -project f1.xcodeproj -scheme f1 -destination 'platform=iOS Simulator,name=iPhone 16' build
```

模拟器名称按本机已安装的设备改。

---

## English

<p align="center">
  <img src="docs/app-icon.jpg" alt="Ctrl app icon" width="128" height="128">
</p>

Ctrl is a local iOS self-discipline check-in app. The Xcode project, target, and scheme are named `f1`. The bundle identifier is `com.zhanan.f1`. The home screen credit reads 「J工作室出品」. Inside the app you can switch among three modes: **戒色** (quit pornography / compulsive sexual behavior), **戒烟** (quit smoking), and **戒酒** (quit drinking). Each mode keeps its own check-ins, journal, coins, and quiz results.

### What the app does

Ctrl is written in SwiftUI and records daily abstinence progress on iPhone. It has five tabs:

| Tab | Role |
| --- | --- |
| Home (title follows the current mode) | Streak, daily check-in, relapse, level, coins, protection cards, daily quote |
| 战绩 (progress) | Totals, 14-day trend, coin shop, milestones |
| 日记 (journal) | Month calendar, daily notes, YUAN chat entry |
| 工具 (tools) | Meditation, mode-specific quiz, breathing exercise |
| 我的 (profile) | Avatar, name, battle plan, mode switch, reminder, dark mode, failure log, reset |

Check-ins and journal entries are stored with SwiftData. Mode progress, coins, and theme flags are stored in UserDefaults. There is no account system and no first-party backend in this project.

### How the modes work

Switch modes from 我的 → 模式选择:

- **戒色**: positive button 「开始戒色」, failure button 「破戒」
- **戒烟**: positive button 「开始戒烟」, failure button 「复吸」
- **戒酒**: positive button 「开始戒酒」, failure button 「复饮」

Streak, XP, level, coins, protection cards, journal, calendar, battle plan, and the dark-mode switch are stored separately for each mode. Switching saves the current mode, then loads the next one. Older unprefixed quit-porn data is migrated into the 戒色 mode.

The home ring shows consecutive positive check-in days for the current mode. The default goal is 30 days. If a battle plan is active, the ring uses that plan’s target instead.

### Home

- Each mode allows one positive check-in per day. A successful check-in adds XP and coins.
- After a relapse / smoking slip / drinking slip on that day, a positive check-in is blocked until the next day.
- A failure action asks for confirmation, then writes a failure record. If a protection card is available, one card is consumed and coins are not deducted; otherwise 15 coins are deducted.
- The streak is computed from the current mode’s check-in records, counting consecutive positive days backward from the latest record.
- The daily quote can be refreshed. Each mode has its own quote list.
- The icon at the top right opens a mode-specific Coze page and needs a network connection.

### Progress

- Shows current streak, total check-ins, failure count, level, coins, protection cards, and check-in ratio.
- The 14-day chart adds `+1` for each positive check-in and `-2` for each failure record on that day.
- A short trend sentence is based on the last 7 days.
- The shop sells one protection card for 80 coins. Each mode starts with 30 coins.
- Milestones are 3 / 7 / 14 / 30 / 90 days.

### Journal

- The month calendar can move by month or jump to a chosen year and month.
- A day is green after a positive check-in and red after a failure record. Days with a saved note have a red ring.
- Tapping a day lets you write, read, or rewrite that day’s note. Notes belong to the current mode only. Future dates cannot be edited.
- The card at the bottom opens the YUAN chat page (a Coze published page tagged 「你的毒舌损友AI助手」) and needs a network connection.

### Tools

Shared by all modes:

- **Meditation**: four scenes — forest, stream, waterfall, and temple — with bundled images and looping audio, plus play / pause.
- **Breathing**: inhale, hold, exhale, with 4 / 5 / 6 / 8 second pacing.

Mode-specific quizzes:

- 戒色: **JSTI**, 12 questions, 9 personality results, plus a gallery of unlocked results.
- 戒烟: **JYTI**, 12 questions, 15 profiles, plus a gallery.
- 戒酒: **JJTI**, 14 questions, 12 profiles, plus a gallery.

Reopening a quiz shows the last completed result. The quiz can also be retaken.

### Profile

- The display name and photo can be changed. The default name is 「修行者」.
- Level titles are 意志力觉醒者, 初级戒士, 高级戒者, 大师级戒圣, and 肉身成圣.
- **Battle plan**: a 10-question assessment assigns a light / medium / heavy tier and a target day count. After 「继续」, the home ring uses that target.
  - 戒色: 30 / 14 / 7 days
  - 戒烟: 15 / 7 / 3 days
  - 戒酒: 60 / 25 / 10 days
- A daily “danger window” reminder can be scheduled. The app asks for notification permission on launch.
- Dark mode can be toggled and is stored per mode.
- The failure log shows the latest 5 records.
- 「清除全部数据」 deletes local check-ins, journal entries, progress, and quiz gallery data for all three modes.

### Tech

- SwiftUI, SwiftData, UserDefaults, UserNotifications, PhotosUI, WebKit, AVFoundation
- Deployment target: iOS 18.6
- Device family: iPhone (`TARGETED_DEVICE_FAMILY = 1`)
- Created with Xcode tools version 26.4.1
- Marketing version: 1.0

Meditation files live in `f1/MeditationMedia/`. Source comments say the forest, stream, and temple images come from Unsplash, the waterfall image from Pexels, and the audio from Mixkit free previews.

### Layout

```
f1.xcodeproj/          Xcode project
f1/                    App source, asset catalog, meditation media
f1Tests/               Unit tests
f1UITests/             UI tests
docs/app-icon.jpg      Project App Icon
prototype/             HTML prototype (title: 净心 · 戒色助手)
```

### Open in Xcode

1. On a Mac with Xcode, open `f1.xcodeproj`.
2. Select the `f1` target and choose your own development team under Signing & Capabilities. The project still contains the original `DEVELOPMENT_TEAM` value, which usually needs to be changed on another machine.
3. Run on an iPhone simulator or a connected iPhone.
4. The first launch asks for notification permission. YUAN and the home-screen Coze page need a network connection. Avatar picking uses the system photo picker.

Example build command, if Xcode is installed:

```bash
xcodebuild -project f1.xcodeproj -scheme f1 -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Change the simulator name to one installed on that Mac.
