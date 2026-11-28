# TinyUI

TinyUI 是《魔兽世界：无限》的游戏内设置中心。插件总览显示常用插件和简中补丁的版本、启用与加载状态，并提供各自的设置入口。

配套的 TinyPerf 在界面上显示帧数、本地和世界延迟、本机时间。TinyUI 的「性能与时间」页可即时预览显示项、字号、背景不透明度和位置。

## 源码与维护

这个 Git 仓库是自维护插件的统一源码目录。每个顶层插件目录可独立安装，版本和加载顺序见目录里的同名 `.toc`。

| 源码目录 | 用途 |
| --- | --- |
| [TinyUI](TinyUI/) | 无限服设置中心，集中打开各插件设置 |
| [TinyPerf](TinyPerf/) | 帧数、延迟与本地时间 |
| [TinySkills](TinySkills/) | 技能升阶、动作条整理与撤销，含行为测试 |
| [MapQuestFont](MapQuestFont/) | 世界地图右侧任务列表的字号和缩放 |
| [TipTac_zhCN](TipTac_zhCN/) | TipTac Forever 的设置汉化 |
| [ExperienceForever_zhCN](ExperienceForever_zhCN/) | Experience Forever 的经验条、设置和提示汉化 |
| [GoodRange_zhCN](GoodRange_zhCN/) | Good Range 的距离标尺、范围标签和设置汉化 |
| [EasyMarksForever_zhCN](EasyMarksForever_zhCN/) | EasyMarks Forever 的快捷键、操作帮助和状态汉化 |

日常在本仓库修改、验证和提交源码，再将改动的插件同步到游戏 `_forever_/Interface/AddOns` 下的同名目录。第三方主插件由各自的发布渠道更新，角色配置由游戏保存在 `WTF` 目录。

## 安装

支持《魔兽世界：无限》客户端接口版本 `16001`，当前设置中心版本为 TinyUI 0.2.1。

1. 下载源码或克隆仓库，把 `TinyUI` 和需要的配套插件目录放到游戏的 `_forever_/Interface/AddOns` 下。中文补丁分别与各自的原插件目录并排安装。
2. 首次加入新插件目录后完全退出并重新启动游戏，在角色选择界面的插件列表中启用 TinyUI、需要的原插件和相应补丁。
3. 进入游戏输入 `/tui`，或左键点击小地图边缘的齿轮。客户端提供「插件收纳」时，也能从菜单里的「TinyUI 设置中心」打开。升级时会读取已有的 TinyPerf 设置，包括信息条位置。

## Good Range 与 EasyMarks Forever

| 原插件与适配版本 | 简体中文补丁 | TinyUI 入口 |
| --- | --- | --- |
| Good Range v0.11.3 | `GoodRange_zhCN` 1.0.1 | 在「插件总览」点击 Good Range 的「打开设置」。在原窗口调整姓名板、单位框体、显示条件和技能范围。中文标签使用游戏字体，距离数字沿用所选字体。 |
| EasyMarks Forever 0.1.11-rc1 | `EasyMarksForever_zhCN` 1.0.0 | 在「插件总览」点击 EasyMarks Forever 的「打开设置」，或选择左侧「标记轮盘」。可启停轮盘、调整缩放和双击间隔、查看已绑定的键，并打开游戏快捷键设置。战斗中可以查看配置，脱战后可修改。 |

向下滚动「插件总览」可查看两个补丁各自的版本与加载状态。两个补丁都只在简体中文客户端翻译显示文字。轮盘缩放、双击间隔和启用状态通过 EasyMarks 自己的命令保存到 `EasyMarksForeverDB`，距离显示使用 `GoodRangeDB`。

## 游戏内命令

| 命令 | 功能 |
| --- | --- |
| `/tui` | 打开或关闭设置中心，`/tinyui` 仍可用 |
| `/tinyperf` | 打开「性能与时间」。单独安装 TinyPerf 时打开独立设置 |
| `/tinyperf reset` | 恢复 TinyPerf 默认设置 |
| `/mqfont` | 打开「地图任务字号」，也可从 TinyUI 的「插件总览」进入 |
| `/goodrange` 或 `/grange` | 打开 Good Range 设置窗口 |
| `/emf`、`/emf world` | 分别打开或关闭目标标记轮盘、世界标记轮盘 |
| `/emf help`、`/emf status` | 查看 EasyMarks 的操作帮助、加载状态和快捷键信息 |

小地图齿轮初始在左下侧，按住左键可沿边缘拖动，位置会在下次登录时恢复。TinyPerf 信息条解锁后，按住 Shift 并拖动左键可移动信息条，右键打开设置。
