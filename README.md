# TinyUI

TinyUI 是《魔兽世界：无限》的游戏内设置中心，内置简体中文频道快捷条。插件总览显示常用插件和简中补丁的版本、启用与加载状态，并提供各自的设置入口。

配套的 TinyPerf 在界面上显示帧数、本地和世界延迟、本机时间。TinyUI 的「性能与时间」页可即时预览显示项、字号、背景不透明度和位置。

## 源码与维护

本仓库维护 3 个功能插件和 5 个独立简中补丁。开发时从下表找到对应实现，游戏内从同一行的入口验证。各模块的版本、依赖和加载顺序见目录里的同名 `.toc`。

### 功能插件

| 模块 | 游戏内入口 | 当前维护的实现 |
| --- | --- | --- |
| [TinyUI](TinyUI/) | `/tui`、`/tinyui`、小地图齿轮或插件收纳 | [设置中心与页面注册](TinyUI/Core.lua)、[频道快捷条](TinyUI/ChannelBar/Bar.lua)、[主题绘制](TinyUI/ChannelBar/Themes.lua)和[外观设置](TinyUI/ChannelBar/Settings.lua)、[插件总览](TinyUI/Overview.lua)、[小地图入口](TinyUI/Minimap.lua)、[EasyMarks 标记轮盘设置页](TinyUI/EasyMarks.lua) |
| [TinyPerf](TinyPerf/) | `/tinyperf`，或 TinyUI 的「性能与时间」 | [帧数、延迟、本地时间与位置](TinyPerf/TinyPerf.lua)、[设置与预览](TinyPerf/Settings.lua)、[采样测试](TinyPerf/tests/Sampling_test.lua) |
| [TinySkills](TinySkills/) | `/tinyskills` 或 `/tks` | [技能升阶、新技能上栏、保护与撤销](TinySkills/Actions.lua)、[命令与存档](TinySkills/Core.lua)、[行为测试](TinySkills/tests/Actions_test.lua) |

### 独立简中补丁

| 模块 | 游戏内入口 | 当前维护的实现 |
| --- | --- | --- |
| [RollockHawkTracker_zhCN](RollockHawkTracker_zhCN/) | `/hawk` 或 TinyUI 总览的「召唤雄鹰计时」 | [猎人雄鹰计数、倒计时、位置和缩放设置、施法提示与命令汉化](RollockHawkTracker_zhCN/Main.lua)，适配 Summon Hawk Timer 0.2.3 |
| [TipTac_zhCN](TipTac_zhCN/) | `/tip` 打开设置，`/tipzh` 查看补丁状态 | [设置与搜索汉化](TipTac_zhCN/Main.lua)、[中文词表](TipTac_zhCN/Translations.lua)、[手动应用样式与备份](TipTac_zhCN/StylePreset.lua) |
| [ExperienceForever_zhCN](ExperienceForever_zhCN/) | `/ef` | [经验条、声望提示与设置汉化](ExperienceForever_zhCN/Main.lua)、[中文词表](ExperienceForever_zhCN/Translations.lua) |
| [GoodRange_zhCN](GoodRange_zhCN/) | `/grange` 或 `/goodrange` | [标尺、字体和设置窗口](GoodRange_zhCN/Main.lua)、[命令反馈](GoodRange_zhCN/Chat.lua)、[中文词表](GoodRange_zhCN/Translations.lua) |
| [EasyMarksForever_zhCN](EasyMarksForever_zhCN/) | `/emf help`、`/emf status` | [快捷键名称与聊天反馈](EasyMarksForever_zhCN/Main.lua)、[帮助与状态词表](EasyMarksForever_zhCN/Translations.lua) |

日常在本仓库修改、验证和提交源码，再将改动的插件同步到游戏 `_forever_/Interface/AddOns` 下的同名目录。第三方主插件由各自的发布渠道更新，角色配置由游戏保存在 `WTF` 目录。

## 安装

支持《魔兽世界：无限》客户端接口版本 `16001`，当前设置中心版本为 TinyUI 0.4.0。

1. 下载源码或克隆仓库，把 `TinyUI` 和需要的配套插件目录放到游戏的 `_forever_/Interface/AddOns` 下。中文补丁分别与各自的原插件目录并排安装。
2. 首次加入新插件目录后完全退出并重新启动游戏，在角色选择界面的插件列表中启用 TinyUI、需要的原插件和相应补丁。
3. 进入游戏输入 `/tui`，或左键点击小地图边缘的齿轮。客户端提供「插件收纳」时，也能从菜单里的「TinyUI 设置中心」打开。升级时会读取已有的 TinyPerf 设置，包括信息条位置。

## Good Range 与 EasyMarks Forever

| 原插件与适配版本 | 简体中文补丁 | TinyUI 入口 |
| --- | --- | --- |
| Good Range v0.11.3 | `GoodRange_zhCN` 1.0.1 | 在「插件总览」点击 Good Range 的「打开设置」。在原窗口调整姓名板、单位框体、显示条件和技能范围。中文标签使用游戏字体，距离数字沿用所选字体。 |
| EasyMarks Forever 0.1.11-rc1 | `EasyMarksForever_zhCN` 1.0.0 | 在「插件总览」点击 EasyMarks Forever 的「打开设置」，或选择左侧「标记轮盘」。可启停轮盘、调整缩放和双击间隔、查看已绑定的键，并打开游戏快捷键设置。战斗中可以查看配置，脱战后可修改。 |

向下滚动「插件总览」可查看两个补丁各自的版本与加载状态。两个补丁都只在简体中文客户端翻译显示文字。轮盘缩放、双击间隔和启用状态通过 EasyMarks 自己的命令保存到 `EasyMarksForeverDB`，距离显示使用 `GoodRangeDB`。

## 攻击计时

完全退出并重新启动游戏后，输入 `/shotwin` 或进入 `/tui` →「攻击计时」。无需安装独立版 Shot Window。如果已加载独立版，内置模块会让出计时和命令。要使用内置版，请在插件列表停用独立版并重载界面。

- **射击时机**。猎人使用自动射击，法师、牧师、术士使用魔杖射击。先在游戏高级选项开启攻击计时，再在编辑模式显示远程计时条。进入停步区时站定，射出后再移动。默认前摇 0.50 秒，另计世界延迟，可调整前摇和额外提前量。移动会中断魔杖射击。
- **计时样式**。默认只标记系统计时条，也可以点选 11 种独立样式。顶部演示正常射击、移动和延迟。取消「锁定位置」后拖动独立显示，或勾选「附着到原生条」让它跟随系统位置。
- **战斗提醒**。可分别开启移动变色、延迟读数、大字、屏幕边缘及提示音。比如 `+0.42` 表示比计时结束晚约 0.42 秒射出。预览不会播放声音，开启提示音后点选音效可试听。
- **外观与颜色**。暴雪原生、TinyUI 极简、深色可以随时切换。其他职业仅提供主手、副手和远程计时条外观，不启用射击提醒。

设置按角色保存在 `TinyUIShotWindowDB`。关闭功能保留设置。「恢复默认」保留开关和拖动位置，位置可在「计时样式」单独重置。输入 `/shotwin debug` 查看当前状态。

基于 jonlipin 的 [Shot Window 0.3.1](https://www.curseforge.com/wow/addons/shot-window/files/9225841)，保留[原作者版权与 MIT 许可](TinyUI/ShotWindow/LICENSE)。[计时逻辑](TinyUI/ShotWindow/Clock.lua)、[显示与预览](TinyUI/ShotWindow/Displays.lua)、[计时条外观](TinyUI/ShotWindow/Styles.lua)、[设置与命令](TinyUI/ShotWindow/Settings.lua)均随 TinyUI 加载。

## 频道快捷条

在 TinyUI 左侧选择「频道快捷条」，或输入 `/qch`。左键选发言频道，右键编辑当前按钮，解锁后可以拖动整条位置。锁定后按住 Alt 仍可拖动。

- 在「主题」或任意按钮的右键菜单里选择「经典彩线」「细线文字」「分组按钮」或「金边页签」。经典彩线就是原来的外观，也是升级时的默认主题。切换立即生效并保存，沿用已设定的频道名称、颜色、字号和位置。
- 细线文字只给当前发言频道加短下划线。分组按钮把本地聊天、队伍与公会、密语、编号频道分别放在同一组。金边页签用细金边标出当前发言频道。横排和竖排都支持换行或换列。圆角和金边使用随插件分发的静态图集，维护时可用[生成脚本](scripts/build-channel-themes.py)重建。
- 在「频道按钮」中选择队伍、公会或已加入的世界频道，输入要显示的文字并按回车。别名随实际频道名称保存，频道号变化后仍向同一频道发言。每个按钮可独立隐藏，也可从设置页找回。
- 在「文字和背景」中调整字号、字体、描边、文字颜色、背景颜色和不透明度。按钮会随中文文字宽度扩展。可调整整条缩放、按钮高度与间距，选择横排或竖排。
- 勾选「切换时保留草稿」后，切到队伍、公会或已加入的频道会带上输入框里的文字。点击密语会打开收件人输入。关闭「启用频道快捷条」会隐藏整条并停止监听频道与队伍变化。

内置模块基于 [QuickChannels v1.1.1](https://github.com/itsindolence/quickchannelswow)，随 TinyUI 保留[原作者和 MIT 许可](TinyUI/ChannelBar/LICENSE)。设置保存在 `TinyUIDB.chatChannels`，首次启用使用默认值。安装 TinyUI 后即可移除独立 QuickChannels。如果两个版本同时加载，设置页会提示停用独立版，避免出现两条快捷栏。

## 聊天插件入口

在 `/tui` 的「插件总览」点「打开设置」。当前角色启用并加载 Chattynator 时，这里可打开主聊天框设置（`/chatty`）。启用并加载 ChatForever 时，可打开密语设置（`/cf options`）。内置频道快捷条直接打开游戏聊天输入框，可以配合 Chattynator 或游戏原生聊天窗口使用。

## 游戏内命令

| 命令 | 功能 |
| --- | --- |
| `/tui` | 打开或关闭设置中心，`/tinyui` 仍可用 |
| `/shotwin`、`/shotwindow` | 打开内置攻击计时设置 |
| `/qch` | 打开内置频道快捷条设置；`/qch showall` 恢复隐藏的按钮 |
| `/tinyperf` | 打开「性能与时间」。单独安装 TinyPerf 时打开独立设置 |
| `/tinyperf reset` | 恢复 TinyPerf 默认设置 |
| `/goodrange` 或 `/grange` | 打开 Good Range 设置窗口 |
| `/emf`、`/emf world` | 分别打开或关闭目标标记轮盘、世界标记轮盘 |
| `/emf help`、`/emf status` | 查看 EasyMarks 的操作帮助、加载状态和快捷键信息 |

小地图齿轮初始在左下侧，按住左键可沿边缘拖动，位置会在下次登录时恢复。TinyPerf 信息条解锁后，按住 Shift 并拖动左键可移动信息条，右键打开设置。关闭全部显示项会停止采样，重新勾选后自动恢复。

## 验证与审查

在有 Lua 5.1 的开发环境中，从仓库根目录运行技能助手、性能信息条、设置总览和频道快捷条的定向测试。

```sh
cd TinySkills
lua tests/Actions_test.lua
cd ../TinyPerf
lua tests/Sampling_test.lua
cd ../TinyUI
lua tests/Overview_test.lua
lua tests/ChannelBar_test.lua
lua tests/ShotWindow_test.lua
```

猎人雄鹰计时的汉化测试直接加载已安装的 Summon Hawk Timer 0.2.3。以下命令从本仓库根目录运行。

```sh
cd RollockHawkTracker_zhCN
lua tests/Localization_test.lua "/Applications/World of Warcraft/_forever_/Interface/AddOns/RollockHawkTracker/RollockHawkTracker.lua"
```

2026-11-28，用户在无限服客户端确认 GoodRange_zhCN 1.0.1 改善了操作设置时的卡顿。其余模块的复现条件和优化验证见[仓库代码审查与处理结果](docs/reviews/2026-11-28.md)。
