<div align="center">

# Antigravity汉化工具（反重力汉化）

**Google Antigravity 更新后又变回英文？双击一键恢复中文。**

第一次汉化和更新后重新汉化，都用同一个入口。工具自动匹配当前版本的社区汉化补丁，省去手动查版本、找下载的步骤。

[![下载 Windows 版 ZIP](https://img.shields.io/badge/↓_下载_Windows_版-ZIP-087F66?style=for-the-badge)](https://github.com/CZjack-2001/Antigravity-Chinese-Hanhua/archive/refs/heads/main.zip)

[直接下载 ZIP](https://github.com/CZjack-2001/Antigravity-Chinese-Hanhua/archive/refs/heads/main.zip) · [报告问题](https://github.com/CZjack-2001/Antigravity-Chinese-Hanhua/issues/new) · [查看社区适配版本](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization/releases)

Windows 桌面版 · 免装 Node.js · 不驻留后台 · 可还原英文

</div>

## 第一次用，三步就好

1. 下载 ZIP，右键选择 **全部解压**，保留文件夹里的所有文件。
2. 保存工作并完全退出 Antigravity，双击 **一键汉化.bat**。
3. 看到「中文补丁安装成功」后，重新打开 Antigravity。

**下次更新后**，如果界面变回英文，直接重复第 2、3 步。可以给批处理文件创建桌面快捷方式，别单独移走它。

| 遇到的情况 | 工具怎么处理 |
| --- | --- |
| 已经是中文 | 识别社区汉化标记，跳过重复安装 |
| 更新到了新版本 | 读取本机版本，只查找同版本补丁，校验 SHA-256、包内版本和汉化标记 |
| 暂无适配或校验失败 | 停止安装，保留当前文件。稍后再试即可 |
| 想切回英文 | 退出客户端，双击 **还原英文.bat**，使用同版本备份 |

## 常见问题

**找不到安装目录？** 把含有 `Antigravity.exe` 的文件夹拖到对应的 BAT 文件上。需要安装目录写入权限和 Windows PowerShell 5.1。企业设备请遵循组织的软件策略。

**需要联网吗？** 首次获取补丁需要能访问 GitHub。补丁缓存在 `%LOCALAPPDATA%\Antigravity-ZH`。2.41.1 内置校验值，可复用已验证的缓存离线安装。其他版本需要联网获取校验值。工具不会在后台监控更新。

**想先检查？** 在解压目录打开 PowerShell，运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Antigravity.ps1 -DryRun`。只检查当前状态和匹配信息，不下载补丁、不替换文件。

**支持哪些版本？** 本仓库面向使用 `resources\app.asar` 的 Windows 桌面稳定版。已用 2.41.1 文件副本验证安装和还原。新版本取决于社区适配。macOS、Linux 和 VS Code 侧边栏请查看[上游项目](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization)。

## 文件改动与来源

这是非官方工具。汉化包包含可执行的应用代码，校验值用于确认文件与上游发布一致。请确认信任来源后再使用。工具在替换 `resources\app.asar` 前，将原文件备份为同目录下的 `app.asar.bak.版本号`。卸载工具前如需切回英文，请先还原。备份丢失时可用官方安装包修复。

感谢 [aabbWei 和 antigravity-cn-community 贡献者](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization) 提供汉化引擎与补丁。本项目基于社区方案精简 Windows 操作流程，按版本备份，提供独立还原入口。脚本沿用 [MIT 许可](LICENSE)，仓库不打包客户端或补丁。

如果它帮你省下了又一次找补丁的时间，欢迎点个 **Star**，下次更新也方便找到这里。反馈问题时请附客户端版本和报错文字，记得隐去个人路径。
