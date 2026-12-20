# TinyUI

TinyUI 是《魔兽世界：无限》的游戏内设置中心，内置频道快捷条、饰品换装、攻击计时、召唤雄鹰计时和出发前清单。插件总览显示常用插件和简中补丁的版本、启用与加载状态，并提供各自的设置入口。

配套的 TinyPerf 在界面上显示帧数、本地和世界延迟、本机时间。TinyUI 的「性能与时间」页可即时预览显示项、字号、背景不透明度和位置。

## 源码与维护

本仓库维护 3 个功能插件和 6 个独立简中补丁。开发时从下表找到对应实现，游戏内从同一行的入口验证。各模块的版本、依赖和加载顺序见目录里的同名 `.toc`。

### 功能插件

| 模块 | 游戏内入口 | 当前维护的实现 |
| --- | --- | --- |
| [TinyUI](TinyUI/) | `/tui`、`/tinyui`、小地图齿轮或插件收纳 | [设置中心与分组导航](TinyUI/Core.lua)、[公共控件](TinyUI/Widgets.lua)、[窗口偏好](TinyUI/General.lua)、[小地图按钮](TinyUI/Minimap.lua)、[频道快捷条](TinyUI/ChannelBar/Bar.lua)、[主题绘制](TinyUI/ChannelBar/Themes.lua)和[外观设置](TinyUI/ChannelBar/Settings.lua)、[饰品条](TinyUI/Trinkets.lua)、[召唤雄鹰计时](TinyUI/Hawk.lua)、[插件总览](TinyUI/Overview.lua)、[EasyMarks 标记轮盘设置页](TinyUI/EasyMarks.lua) |
| [TinyPerf](TinyPerf/) | `/tinyperf`，或 TinyUI 的「性能与时间」 | [帧数、延迟、本地时间与位置](TinyPerf/TinyPerf.lua)、[设置与预览](TinyPerf/Settings.lua)、[采样测试](TinyPerf/tests/Sampling_test.lua) |
| [TinySkills](TinySkills/) | `/tinyskills` 或 `/tks` | [技能升阶、新技能上栏、保护与撤销](TinySkills/Actions.lua)、[命令与存档](TinySkills/Core.lua)、[行为测试](TinySkills/tests/Actions_test.lua) |

### 独立简中补丁

| 模块 | 游戏内入口 | 当前维护的实现 |
| --- | --- | --- |
| [ProcDoc_zhCN](ProcDoc_zhCN/) | `/procdoc`，或从 TinyUI 总览打开 ProcDoc | [界面和提示](ProcDoc_zhCN/Main.lua)、[命令反馈](ProcDoc_zhCN/Chat.lua)，适配 ProcDoc 4.22.0，已核对 4.22.2 的设置入口、向导和聊天前缀 |
| [NytheraFonts_zhCN](NytheraFonts_zhCN/) | `/nfont`，或从 TinyUI 总览打开 NytheraFonts | [界面和提示](NytheraFonts_zhCN/Main.lua)、[命令反馈](NytheraFonts_zhCN/Chat.lua)，适配 NytheraFonts 1.1.3 |
| [TipTac_zhCN](TipTac_zhCN/) | `/tip` 打开设置，`/tipzh` 查看补丁状态 | [设置与搜索汉化](TipTac_zhCN/Main.lua)、[中文词表](TipTac_zhCN/Translations.lua)、[手动应用样式与备份](TipTac_zhCN/StylePreset.lua) |
| [ExperienceForever_zhCN](ExperienceForever_zhCN/) | `/ef` | [经验条、声望提示与设置汉化](ExperienceForever_zhCN/Main.lua)、[中文词表](ExperienceForever_zhCN/Translations.lua) |
| [GoodRange_zhCN](GoodRange_zhCN/) | `/grange` 或 `/goodrange` | [标尺、字体和设置窗口](GoodRange_zhCN/Main.lua)、[命令反馈](GoodRange_zhCN/Chat.lua)、[中文词表](GoodRange_zhCN/Translations.lua) |
| [EasyMarksForever_zhCN](EasyMarksForever_zhCN/) | `/emf help`、`/emf status` | [快捷键名称与聊天反馈](EasyMarksForever_zhCN/Main.lua)、[帮助与状态词表](EasyMarksForever_zhCN/Translations.lua) |

日常在本仓库修改、验证和提交源码，再将改动的插件同步到游戏 `_forever_/Interface/AddOns` 下的同名目录。第三方主插件由各自的发布渠道更新，角色配置由游戏保存在 `WTF` 目录。

## 安装

支持《魔兽世界：无限》客户端接口版本 `16001`，当前设置中心版本为 TinyUI 0.15.0。

1. 下载源码或克隆仓库，把 `TinyUI` 和需要的配套插件目录放到游戏的 `_forever_/Interface/AddOns` 下。中文补丁分别与各自的原插件目录并排安装。
2. 首次安装或从 0.12.0 及更早版本升级后完全退出并重新启动游戏，在角色选择界面的插件列表中启用 TinyUI、需要的原插件和相应补丁。
3. 进入游戏输入 `/tui`，或左键点击小地图边缘的齿轮。客户端提供「插件收纳」时，也能从菜单里的「TinyUI 设置中心」打开。升级时会读取已有的 TinyPerf 设置，包括信息条位置。

## 设置中心

左侧按战斗辅助、日常辅助、系统设置分组。页面标题旁标明设置范围。只有猎人有「召唤雄鹰」。标记轮盘、技能助手、性能与时间随对应插件启用。

- **通用设置**可调整窗口比例（80%–125%），松开滑块后生效。可用空间不足时临时缩小，保留指定比例。拖动顶边或左上标志移动窗口，点击「窗口居中」复位。
- **启动页**默认回到本次登录中上次打开的页面。勾选「每次从插件总览开始」后，使用 `/tui` 或小地图入口时总是打开总览。独立命令仍直达各自页面。
- **技能助手**由 TinySkills 提供。输入 1–180 的动作槽编号并点击「保护格位」，再次点击列表中的编号可取消保护。手动升级会替换未保护的低阶技能，请先保护需要的格位。未启用 TinyUI 时，TinySkills 和 TinyPerf 仍有独立窗口。
- **页面资源**随插件提供。[图集](TinyUI/Artwork.tga)包含导航图标和山景。需要重新生成时，在安装 Pillow 的 Python 3 环境从仓库根目录运行 `python3 scripts/build-settings-art.py`。游戏运行不依赖 Python。

## 小地图按钮

在 `/tui` →「小地图按钮」查看当前角色的入口。点击「全部」「已显示」「已隐藏」筛选，再输入插件名、功能或命令查找，多个词用空格分隔。点击勾选框切换显隐。隐藏图标不会停用插件，隐藏 TinyUI 齿轮后仍可输入 `/tui`。

- 打开页面会读取 LibDBIcon 已注册的按钮。页面打开期间，新注册的按钮自动加入，没有每帧扫描。新增插件若使用其他方式创建按钮，需要单独适配。原插件单独修改配置后可点「刷新列表」。
- 标准按钮的开关写回注册时提供的配置，保存范围和重载行为取决于原插件。未提供可写配置的按钮只显示状态，能找到原生设置页时提供入口。列表不执行未知按钮的点击动作，不移动任务点或采集点。
- 已适配 TinyUI、QuestItemCleaner、Experience Forever、Forever Bestiary、DBM、Questie、Good Range、TipTac、Lueur、ProcDoc、无限副本手册、GearInsight 无限版、Nythera Fonts、Dungeon Maps、OpenMap、Polestar、Grid2、Leatrix Plus 和 PostaForever。Grid2 需要 Grid2LDB。TipTac 和 Experience Forever 跟随当前配置，Good Range 的图标选择按角色保存。
- Leatrix Plus 由原插件接管显隐，在 `/ltp` →「设置」勾选「显示小地图按钮」。PostaForever 登录时未创建按钮的情况下，请从「原插件设置」或 `/pf options` 打开「小地图按钮」，创建后即可在 TinyUI 切换。未启用或尚未加载的插件仅显示状态。

[按钮适配及自动发现](TinyUI/MinimapButtons.lua)和[管理页](TinyUI/MinimapSettings.lua)与[齿轮和位置恢复](TinyUI/Minimap.lua)分开维护。

QuestItemCleaner 1.4.14 会在读取存档前创建按钮。TinyUI 在插件就绪后恢复已保存的隐藏、尺寸和位置，适配方形与圆形小地图。仍可使用 `/qi` 打开原面板、`/qi minimap` 切换显隐。恢复逻辑仅针对这个版本，不会执行物品清理或写入删除记录。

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
- **战斗提醒**。可分别开启移动变色、延迟读数、大字、屏幕边缘及提示音。比如 `+0.42` 表示比上次攻击的预计结束时间晚约 0.42 秒收到射击事件。预览不会播放声音，开启提示音后点选音效可试听。
- **外观与颜色**。暴雪原生、TinyUI 极简、深色可以随时切换。其他职业仅提供主手、副手和远程计时条外观，不启用射击提醒。

设置按角色保存在 `TinyUIShotWindowDB`。关闭功能保留设置。「恢复默认」保留开关和拖动位置，位置可在「计时样式」单独重置。输入 `/shotwin debug` 查看当前状态。

基于 jonlipin 的 [Shot Window 0.3.1](https://www.curseforge.com/wow/addons/shot-window/files/9225841)，保留[原作者版权与 MIT 许可](TinyUI/ShotWindow/LICENSE)。[计时逻辑](TinyUI/ShotWindow/Clock.lua)、[显示与预览](TinyUI/ShotWindow/Displays.lua)、[计时条外观](TinyUI/ShotWindow/Styles.lua)、[设置与命令](TinyUI/ShotWindow/Settings.lua)均随 TinyUI 加载。

## 频道快捷条

在 TinyUI 左侧选择「频道快捷条」，或输入 `/qch`。左键选发言频道，右键编辑当前按钮，解锁后可以拖动整条位置。锁定后按住 Alt 仍可拖动。

- 在「主题」或任意按钮的右键菜单里选择「经典彩线」「细线文字」「分组按钮」或「金边页签」。经典彩线就是原来的外观，也是升级时的默认主题。切换立即生效并保存，沿用已设定的频道名称、颜色、字号和位置。
- 细线文字只给当前发言频道加短下划线。分组按钮把本地聊天、队伍与公会、密语、编号频道分别放在同一组。金边页签用细金边标出当前发言频道。横排和竖排都支持换行或换列。圆角和金边使用随插件分发的静态图集，维护时可用[生成脚本](scripts/build-channel-themes.py)重建。
- 在「频道按钮」中选择队伍、公会或已加入的世界频道，输入文字，按回车、切换页面或移开焦点保存，Esc 放弃。别名随实际频道名称保存，频道号变化后仍向同一频道发言。每个按钮可独立隐藏，也可从设置页找回。
- 在「外观」中调整字号、字体、描边、文字颜色、背景颜色和不透明度。按钮会随中文文字宽度扩展。可调整整条缩放、按钮高度与间距，选择横排或竖排。
- 勾选「切换时保留草稿」后，切到队伍、公会或已加入的频道会带上输入框里的文字。点击密语会打开收件人输入。关闭「启用频道快捷条」会隐藏整条并停止监听频道与队伍变化。

内置模块基于 [QuickChannels v1.1.1](https://github.com/itsindolence/quickchannelswow)，随 TinyUI 保留[原作者和 MIT 许可](TinyUI/ChannelBar/LICENSE)。设置保存在 `TinyUIDB.chatChannels`，首次启用使用默认值。安装 TinyUI 后即可移除独立 QuickChannels。如果两个版本同时加载，设置页会提示停用独立版，避免出现两条快捷栏。

## 饰品条

在 `/tui` 左侧打开「饰品条」。三个页签分别管理「饰品条设置」「骑乘换装」「海加尔扣环」。左键使用当前装备的饰品，右键点按要换的格子，从背包列表中选择饰品。列表按名称排序，显示打开时的剩余冷却秒数。按住 Shift 左键点选可收藏或取消收藏，同种饰品一起标星并排到最前。列表默认向上展开，也可选下方、左侧或右侧。

战斗中选中的饰品会标记为「待换」，脱战后自动装备。两格分别预选，同一格以最后一次选择为准。再次右键点该格可改选或取消。选中同一件饰品时，以最后选择的槽位为准。左键和快捷键始终使用当前装备。预选只在本次登录生效，关闭饰品条或重载界面会清除预选。

脱战时若鼠标正拿着物品或技能，先放下即可继续。饰品暂时锁定时会等它解锁，找不到时会提示并取消该次预选。手动选择优先于同一格的自动换装。

饰品条默认在屏幕下方居中横排，图标大小为 38，可调至 24–64，也可切换成竖排。脱战后右键拖动任一格，或点「移动位置」拖动把手。勾选「锁定位置」会禁用移动和重置，仍可右键更换饰品。位置、外观和收藏保存在 `TinyUIDB.trinkets`。

点「打开快捷键设置」，在游戏按键绑定的「TinyUI 饰品条」下给两个槽位绑键。设置页可查看当前绑定、关闭饰品条或重置位置。关闭后，饰品条及其使用快捷键停用。

勾选「上马换胡萝卜」，选择上方或下方饰品格。默认关闭，默认选下方。背包里有「棍子上的胡萝卜」时，上马会自动换上，下马或关闭功能时换回原饰品。战斗中等脱战再按当前骑乘状态换装。骑乘中手动换过的槽位会保留到下次上马，包括同一次骑乘中的进出水。扣环只能使用其他符合条件的槽位。如果胡萝卜已经自动换上，更改槽位后仍从原槽位换回，下次上马才用新选的槽位。

「上马换骑乘手套」和「上马换马刺靴」各自独立，默认关闭。可以先勾选，等背包里有带骑乘附魔的手套或带秘银马刺的靴子再自动换上。下马或关闭对应开关时换回原装备。战斗中等脱战再处理，骑乘中手动换过的槽位保留到下次上马。

「自动换装」区显示当前装备、骑乘装备和待恢复的原装备。点击「恢复原装备」可在脱战时换回所有仍由 TinyUI 管理的槽位。手动恢复后，当前条件持续期间不会强制换回加速装备。原装备暂时找不到时，TinyUI 会保留恢复记录，放回背包后重试。恢复时优先匹配物品 GUID，旧存档按物品链接匹配，忽略角色等级与专精变化。

### 海加尔邮政扣环

在 `/tui` →「饰品条」→「海加尔扣环」中设置。背包或身上有海加尔邮政扣环（物品 ID `260308`）时，TinyUI 可按下列条件自动换装。各项默认开启，可单独关闭，无需安装 GearInsight，也无需开启「上马换胡萝卜」。

| 开关 | 换装条件 |
| --- | --- |
| 游泳时 | 持续游泳约 1.5 秒换上，离水约 3 秒后再判断是否换回。没有扣环或关闭该项时停止检测游泳。 |
| 猎豹守护、豹群守护 | 仅猎人显示。未骑乘时，开启对应守护就换上，普通跑步不触发。 |

游泳优先于骑乘，骑乘优先于猎人守护。仍有任一扣环条件生效时会继续佩戴。切换加速饰品时保留最初的装备记录，所有条件都结束后再恢复。战斗、死亡、读条、引导或乘坐飞行点时暂停换装，结束后按当时的状态处理。

扣环优先使用空槽，其次是被动饰品槽。同等条件下优先使用「胡萝卜槽位」。两个槽位都是主动饰品时跳过扣环换装。手动在饰品条换下扣环后，当前条件持续期间不会自动戴回。

## 召唤雄鹰计时

猎人输入 `/hawk`，或在 `/tui` 左侧打开「召唤雄鹰」。默认开启。当前天赋学会「召唤雄鹰」后，战斗中显示技能冷却、在场数量和最多两只雄鹰各自的倒计时。左键点击图标施放已学会的最高等级技能。切换到没有该技能的天赋时，计时框会隐藏。

脱战后可以开关计时、调整大小和位置，或点「重置位置和大小」。按住 Shift 拖动预览框即可移动，离开设置页结束预览。关闭功能后不再计时，点击施法也会停用。开关、大小和位置按角色保存在 `TinyUIHawkDB`。

本机整合版基于 Rollock 的 [Summon Hawk Timer 0.2.3](https://www.curseforge.com/wow/addons/summon-hawk-timer/files/9777590)，保留原作者署名和权利声明。升级时从游戏的 `Interface/AddOns` 中移除独立版 `RollockHawkTracker` 和旧补丁 `RollockHawkTracker_zhCN`，完全退出游戏再启动。中文界面已内置，初始大小和位置采用原版默认值。

## 出发前清单

在 `/tui` 左侧打开「出发前清单」。默认启用，进入主城、旅店等休息区时，聊天窗口只提示低于 25% 的最低装备耐久、4 格及以下的普通背包空格，以及猎人少于 400 发或支的可用弹药。弹药按已装备远程武器的种类和角色等级统计，箭袋里的合用弹药也计入。战斗中进入休息区会等脱战检查。阈值按回车、切页或移开焦点保存，Esc 放弃，填 0 停用单项。登录时已经在休息区也会检查一次。背包或弹药数据暂未就绪时会短暂等待，只补查未确定项，超时只报告已确认的问题。点击「重新检查」可预览结果，既不发消息，也不占用本次到访的提醒次数。

## Questie 任务悬浮提示

在 `/tui` →「插件总览」→「任务与地图」的 Questie 行勾选或取消「任务悬浮提示」。默认开启，改动立即生效，所有角色共用。关闭后保留 Questie 的组队进度、聊天链接和点击操作。

开启后，鼠标停在追踪栏的任务标题上即可查看与聊天中任务链接相同的提示。单人时提示跟随鼠标，组队时详情显示在标题左侧，原有队伍进度保留在上方。Questie 缺少任务资料时改用游戏自带的任务链接提示。

[任务提示模块](TinyUI/QuestieTooltip.lua) 适配无限版 Questie 12.20.0，沿用 Questie 的点击和导航快捷键。未启用 Questie 时无需配置。

## 插件设置入口

在 `/tui` 的「插件总览」查看已安装插件的加载状态。频道快捷条和出发前清单也可以从总览打开。点击「打开设置」可直达 Auctionator、Baganator、BasicMinimap、BlizzMove、DBM、Details!、Dialogue UI、Dungeon Maps、无限副本手册、Forever Bestiary、GearInsight 无限版、Leatrix Plus、Lueur、NytheraFonts、OpenMap、Polestar、ProcDoc、Questie、QuestieTrace、Syndicator、ThreatClassic2、Waypoint UI 等插件的原有设置。QuestItemCleaner 的「打开面板」只显示任务物品列表，清理操作由你在原插件内选择。

总览按战斗与团队、任务与地图、界面与聊天、背包与交易、简中补丁分组。点击星标把条目移到「常用」，再次点击取消，所有角色共用。分类与「已启用」「已禁用」「未加载」筛选可叠加。独立插件和内置功能分开计数，状态筛选只列出已安装插件和补丁。「未加载」也包含已安装、因禁用而未加载的插件。灰色按钮可悬停查看原因。总览将加载状态与版本放在同一列，说明文字较长时自动换行，向下滚动可查看完整列表。

右侧「聊天命令」显示各插件自己的斜杠命令，例如 `/bmm` 或 `/polestar options`。支持按名称、功能、命令或中文别名搜索，如「目标头像」「任务清理」。多个词用空格分隔，需同时匹配。未列出命令时，可使用该行提供的「打开设置」。

入口在当前角色加载对应插件后可用。各插件自带的资料模块、数据库和扩展从主插件管理。Bulk Goods 可直接在商人窗口使用。

## 聊天插件入口

在 `/tui` 的「插件总览」点「打开设置」。当前角色启用并加载 Chattynator 时，这里可打开主聊天框设置（`/chatty`）。启用并加载 ChatForever 时，可打开密语设置（`/cf options`）。内置频道快捷条直接打开游戏聊天输入框，可以配合 Chattynator 或游戏原生聊天窗口使用。

## 游戏内命令

| 命令 | 功能 |
| --- | --- |
| `/tui` | 打开或关闭设置中心，`/tinyui` 仍可用 |
| `/hawk` | 打开「召唤雄鹰」。脱战后用 `/hawk move` 进入拖动模式，`/hawk lock` 锁定位置 |
| `/shotwin`、`/shotwindow` | 打开内置攻击计时设置 |
| `/qch` | 打开内置频道快捷条设置；`/qch showall` 恢复隐藏的按钮 |
| `/tks`、`/tinyskills` | 打开技能助手，独立安装时打开原窗口 |
| `/tinyperf` | 打开「性能与时间」。单独安装 TinyPerf 时打开独立设置 |
| `/tinyperf reset` | 恢复 TinyPerf 默认设置 |
| `/goodrange` 或 `/grange` | 打开 Good Range 设置窗口 |
| `/emf`、`/emf world` | 分别打开或关闭目标标记轮盘、世界标记轮盘 |
| `/emf help`、`/emf status` | 查看 EasyMarks 的操作帮助、加载状态和快捷键信息 |

小地图齿轮初始在左下侧，按住左键可沿边缘拖动，位置会在下次登录时恢复。TinyPerf 信息条解锁后，按住 Shift 并拖动左键可移动信息条，右键打开设置。关闭全部显示项会停止采样，重新勾选后自动恢复。

## 验证与审查

在有 Lua 5.1 的开发环境中，从仓库根目录运行对应模块的定向测试。雄鹰计时测试直接加载 TinyUI 的设置中心和内置计时模块。

```sh
cd TinySkills
lua tests/Actions_test.lua
cd ../TinyPerf
lua tests/Sampling_test.lua
cd ../TinyUI
lua tests/Window_test.lua
lua tests/Minimap_test.lua
lua tests/Overview_test.lua
lua tests/ChannelBar_test.lua
lua tests/ShotWindow_test.lua
lua tests/Trinkets_test.lua
lua tests/Hawk_test.lua
lua tests/Departure_test.lua
```

2026-11-28，用户在无限服客户端确认 GoodRange_zhCN 1.0.1 改善了操作设置时的卡顿。其余模块的复现条件和优化验证见[仓库代码审查与处理结果](docs/reviews/2026-11-28.md)。
