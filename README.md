# TinyUI

TinyUI 是《魔兽世界：无限》的游戏内设置中心。插件总览显示常用插件和简中补丁的版本、启用与加载状态，并提供各自的设置入口。

配套的 TinyPerf 在界面上显示帧数、本地和世界延迟、本机时间。TinyUI 的「性能与时间」页可即时预览显示项、字号、背景不透明度和位置。

## 源码与维护

本仓库维护 3 个功能插件和 4 个独立简中补丁。开发时从下表找到对应实现，游戏内从同一行的入口验证。各模块的版本、依赖和加载顺序见目录里的同名 `.toc`。

### 功能插件

| 模块 | 游戏内入口 | 当前维护的实现 |
| --- | --- | --- |
| [TinyUI](TinyUI/) | `/tui`、`/tinyui`、小地图齿轮或插件收纳 | [设置中心与页面注册](TinyUI/Core.lua)、[插件总览](TinyUI/Overview.lua)、[小地图入口](TinyUI/Minimap.lua)、[EasyMarks 标记轮盘设置页](TinyUI/EasyMarks.lua) |
| [TinyPerf](TinyPerf/) | `/tinyperf`，或 TinyUI 的「性能与时间」 | [帧数、延迟、本地时间与位置](TinyPerf/TinyPerf.lua)、[设置与预览](TinyPerf/Settings.lua)、[采样测试](TinyPerf/tests/Sampling_test.lua) |
| [TinySkills](TinySkills/) | `/tinyskills` 或 `/tks` | [技能升阶、新技能上栏、保护与撤销](TinySkills/Actions.lua)、[命令与存档](TinySkills/Core.lua)、[行为测试](TinySkills/tests/Actions_test.lua) |

### 独立简中补丁

| 模块 | 游戏内入口 | 当前维护的实现 |
| --- | --- | --- |
| [TipTac_zhCN](TipTac_zhCN/) | `/tip` 打开设置，`/tipzh` 查看补丁状态 | [设置与搜索汉化](TipTac_zhCN/Main.lua)、[中文词表](TipTac_zhCN/Translations.lua)、[手动应用样式与备份](TipTac_zhCN/StylePreset.lua) |
| [ExperienceForever_zhCN](ExperienceForever_zhCN/) | `/ef` | [经验条、声望提示与设置汉化](ExperienceForever_zhCN/Main.lua)、[中文词表](ExperienceForever_zhCN/Translations.lua) |
| [GoodRange_zhCN](GoodRange_zhCN/) | `/grange` 或 `/goodrange` | [标尺、字体和设置窗口](GoodRange_zhCN/Main.lua)、[命令反馈](GoodRange_zhCN/Chat.lua)、[中文词表](GoodRange_zhCN/Translations.lua) |
| [EasyMarksForever_zhCN](EasyMarksForever_zhCN/) | `/emf help`、`/emf status` | [快捷键名称与聊天反馈](EasyMarksForever_zhCN/Main.lua)、[帮助与状态词表](EasyMarksForever_zhCN/Translations.lua) |

日常在本仓库修改、验证和提交源码，再将改动的插件同步到游戏 `_forever_/Interface/AddOns` 下的同名目录。第三方主插件由各自的发布渠道更新，角色配置由游戏保存在 `WTF` 目录。

## 安装

支持《魔兽世界：无限》客户端接口版本 `16001`，当前设置中心版本为 TinyUI 0.2.3。

1. 下载源码或克隆仓库，把 `TinyUI` 和需要的配套插件目录放到游戏的 `_forever_/Interface/AddOns` 下。中文补丁分别与各自的原插件目录并排安装。
2. 首次加入新插件目录后完全退出并重新启动游戏，在角色选择界面的插件列表中启用 TinyUI、需要的原插件和相应补丁。
3. 进入游戏输入 `/tui`，或左键点击小地图边缘的齿轮。客户端提供「插件收纳」时，也能从菜单里的「TinyUI 设置中心」打开。升级时会读取已有的 TinyPerf 设置，包括信息条位置。

## Good Range 与 EasyMarks Forever

| 原插件与适配版本 | 简体中文补丁 | TinyUI 入口 |
| --- | --- | --- |
| Good Range v0.11.3 | `GoodRange_zhCN` 1.0.1 | 在「插件总览」点击 Good Range 的「打开设置」。在原窗口调整姓名板、单位框体、显示条件和技能范围。中文标签使用游戏字体，距离数字沿用所选字体。 |
| EasyMarks Forever 0.1.11-rc1 | `EasyMarksForever_zhCN` 1.0.0 | 在「插件总览」点击 EasyMarks Forever 的「打开设置」，或选择左侧「标记轮盘」。可启停轮盘、调整缩放和双击间隔、查看已绑定的键，并打开游戏快捷键设置。战斗中可以查看配置，脱战后可修改。 |

向下滚动「插件总览」可查看两个补丁各自的版本与加载状态。两个补丁都只在简体中文客户端翻译显示文字。轮盘缩放、双击间隔和启用状态通过 EasyMarks 自己的命令保存到 `EasyMarksForeverDB`，距离显示使用 `GoodRangeDB`。

## 聊天插件入口

在 `/tui` 的「插件总览」点「打开设置」。这三个插件都可独立启停，只有当前角色已启用并完成加载的插件才显示入口。重新打开总览时会更新列表，停用并重载后其余各行自动补上空位。

| 插件 | 打开的设置 |
| --- | --- |
| Chattynator | 主聊天窗口的全局设置，对应 `/chatty`。 |
| QuickChannels | 频道快捷条上可见按钮的原生右键菜单。全部按钮隐藏时，TinyUI 提供锁定、竖排和「显示全部频道按钮」，由 QuickChannels 保存。 |
| ChatForever | 密语设置页，对应 `/cf options`。 |

频道快捷条打开游戏的聊天输入框。普通密语默认还会出现在主聊天窗口；想只在独立密语窗口阅读时，可在 ChatForever 设置里勾选「密语只在插件中显示，不在普通聊天窗口显示」。

## 游戏内命令

| 命令 | 功能 |
| --- | --- |
| `/tui` | 打开或关闭设置中心，`/tinyui` 仍可用 |
| `/tinyperf` | 打开「性能与时间」。单独安装 TinyPerf 时打开独立设置 |
| `/tinyperf reset` | 恢复 TinyPerf 默认设置 |
| `/goodrange` 或 `/grange` | 打开 Good Range 设置窗口 |
| `/emf`、`/emf world` | 分别打开或关闭目标标记轮盘、世界标记轮盘 |
| `/emf help`、`/emf status` | 查看 EasyMarks 的操作帮助、加载状态和快捷键信息 |

小地图齿轮初始在左下侧，按住左键可沿边缘拖动，位置会在下次登录时恢复。TinyPerf 信息条解锁后，按住 Shift 并拖动左键可移动信息条，右键打开设置。关闭全部显示项会停止采样，重新勾选后自动恢复。

## 验证与审查

在有 Lua 5.1 的开发环境中，从仓库根目录运行技能助手、性能信息条和设置总览的定向测试。

```sh
cd TinySkills
lua tests/Actions_test.lua
cd ../TinyPerf
lua tests/Sampling_test.lua
cd ../TinyUI
lua tests/Overview_test.lua
```

2026-11-28，用户在无限服客户端确认 GoodRange_zhCN 1.0.1 改善了操作设置时的卡顿。其余模块的复现条件和优化验证见[仓库代码审查与处理结果](docs/reviews/2026-11-28.md)。
