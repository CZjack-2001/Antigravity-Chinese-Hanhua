<div align="center">

# Antigravity汉化工具（反重力汉化）

<img src="docs/images/advantages.svg" width="310" alt="体积小 · 操作简 · 恢复快" />

**Google Antigravity 更新后又变回英文？双击一键恢复中文。**

第一次汉化和更新后重新汉化，都用同一个入口。工具自动匹配当前版本的社区汉化补丁，省去手动查版本、找下载的步骤。

[![下载 Windows 版 ZIP](https://img.shields.io/badge/↓_下载_Windows_版-ZIP-087F66?style=for-the-badge)](https://github.com/CZjack-2001/Antigravity-Chinese-Hanhua/archive/refs/heads/main.zip)

[直接下载 ZIP](https://github.com/CZjack-2001/Antigravity-Chinese-Hanhua/archive/refs/heads/main.zip) · [报告问题](https://github.com/CZjack-2001/Antigravity-Chinese-Hanhua/issues/new) · [查看社区适配版本](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization/releases)

Windows 桌面版 · 免装 Node.js · 不驻留后台 · 可还原英文

</div>

## 第一次汉化，跟着截图操作

**更新后又变回英文？** 如果还保留着解压后的文件夹，直接从第 3 步开始。

### 1. 下载 ZIP

点击上方的 **直接下载 ZIP**，或在仓库首页点击绿色 **Code** 按钮，选择菜单底部的 **Download ZIP**。

![GitHub 的 Code 菜单，最下方是 Download ZIP](docs/images/01-download.jpg)

### 2. 解压整个文件夹

选中下载的 `Antigravity-Chinese-Hanhua-main.zip`，点击 **全部解压缩**。解压完成后打开黄色文件夹，直到看到两个 BAT 文件。请勿直接在压缩包里运行。

![Windows 资源管理器中选中的 ZIP、上方的全部解压缩按钮和解压后的文件夹](docs/images/02-extract.jpg)

### 3. 退出 Antigravity，双击「一键汉化」

先保存工作，完全退出 Antigravity。双击下图选中的 **一键汉化.bat**。上面的 **还原英文.bat** 只在想切回英文时使用。

![两个启动文件中选中的是下方的一键汉化.bat](docs/images/03-run.jpg)

首次运行需要联网。等窗口出现 **中文补丁安装成功**，再重新打开客户端。下面是用 2.41.1 文件副本测试时的实际输出节选。

```text
[11:59:23] 正在匹配同版本的社区汉化包…
[11:59:23] 中文补丁安装成功。请重新打开 Antigravity。
```

### 4. 打开设置，确认汉化效果

点击 Antigravity 左下角的 **设置**，在 **通用** 中检查「界面布局」「知识工作」「软件工程」是否已显示为中文。

![Antigravity 中文通用设置，含界面布局、知识工作和软件工程](docs/images/04-settings.jpg)

再点击左侧的 **外观**，可以看到「主题」「对比度」「字体」「字号」等中文选项。两张效果图均截自 Windows 版 Antigravity 2.41.1，其他版本的布局可能不同。

![Antigravity 中文外观设置，显示主题、对比度、字体和字号](docs/images/05-appearance.jpg)

## 更新后怎么处理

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
