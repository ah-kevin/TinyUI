# ProcDoc 简体中文补丁

适配《魔兽世界：无限》的 ProcDoc 4.22.0。把 ProcDoc 和 ProcDoc_zhCN 并排放入游戏的 `Interface/AddOns` 目录。完全退出游戏再启动，在角色选择界面启用两项。

输入 `/procdoc` 或从 TinyUI 的「插件总览」打开设置。补丁翻译触发列表、各设置页、常用下拉项、设置向导、小地图提示和常用聊天反馈。美术资源名和诊断日志可继续按英文查找。

已对照 ProcDoc 4.22.2 源码核对设置窗口、向导和聊天前缀。向导可从「设置 → 常规 → 运行设置向导」或 `/procdoc setup` 打开。

本补丁依赖 ProcDoc 主插件，适用于简体中文客户端。主插件由原发布渠道维护。

从补丁目录运行 `lua tests/Localization_test.lua`，检查设置入口、动态下拉、向导和聊天过滤。
