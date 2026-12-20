# NytheraFonts 简体中文补丁

适配《魔兽世界：无限》的 NytheraFonts 1.1.3。将 NytheraFonts 和 NytheraFonts_zhCN 放在游戏的 `Interface/AddOns` 下并排安装。完全退出游戏后重新打开，在角色选择界面启用两项。

在游戏内输入 `/nfont`，也可以从 TinyUI 的「插件总览」打开 NytheraFonts。补丁在简体中文客户端翻译设置页内容、下拉选项、预览说明、配置方案、提示和常用命令反馈。字体原名、配置方案名、预览输入和命令参数按原样使用。

Andika、Roboto Condensed 等内置字体只覆盖部分文字。预览内容包含中文时，补丁会用游戏界面字体显示。游戏内要显示中文躲闪、治疗等文字，可在 NytheraFonts 选择包含中文字形的字体，并开启自身战斗飘字。

更换敌人头顶的伤害数字字体后，按 NytheraFonts 的说明完全退出游戏再打开。主插件可独立更新，升级后可先查看补丁适配版本。停用简中补丁并重载界面即可查看英文。

从补丁目录运行 `lua tests/Localization_test.lua`，检查设置页、动态下拉、预览、删除确认和聊天反馈。
