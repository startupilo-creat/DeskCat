<div align="center">

# 同桌猫 · DeskCat

你敲键盘，芝麻也敲键盘。下班之前，记得右键给它一根猫条。

<img src="DeskCat.gif" width="320" alt="黑猫芝麻操作鼠标、敲键盘、舔猫条和吃罐头">

**v0.4.0**　·　[Windows 10 / 11](https://github.com/startupilo-creat/DeskCat/releases/download/v0.4.0/DeskCat-Windows.zip)　·　[macOS 13+](https://github.com/startupilo-creat/DeskCat/releases/download/v0.4.0/DeskCat-macOS-universal.zip)　·　[版本与校验值](https://github.com/startupilo-creat/DeskCat/releases/tag/v0.4.0)

</div>

## 发给 AI 助手的一句话

```text
请从 https://github.com/startupilo-creat/DeskCat 安装并启动同桌猫，自动识别本机是 Windows 还是 macOS，按 README 下载对应版本并校验，保留已有设置，遇到系统安全提示请停下让我确认。
```

适合有本机下载、文件操作及启动应用权限的 WorkBuddy、豆包工作等桌面助手。如果助手只能在云端执行，请手动下载。首次启动可能有系统提示，Windows 版尚未做发行者签名，Mac 版使用临时签名，尚未经过 Apple 公证。请勿关闭系统安全保护。

## 用 npx 一行安装并启动

Windows 和 macOS 使用同一条命令。请先安装 Node.js 18 或更新版本、npm 和 Git，在本机终端执行。

```sh
npx -y --allow-git=all github:startupilo-creat/DeskCat
```

- 直接从本项目运行，不需要全局安装 npm 包。这里的 Git 选项只对本次命令生效。若设备管理策略限制 Git 依赖，请改用下方手动安装步骤。
- 在命令末尾加 `--check` 仅做完整性校验，加 `--no-open` 只安装不启动。如果 Windows PowerShell 阻止运行 `npx.ps1`，可在命令提示符中使用同一条命令。
- 安装入口固定使用 v0.4.0 的 ZIP 和 SHA-256，不会覆盖已有的不同文件。Mac 如已安装其他版本，请先退出并备份旧版再更新。

## 安装步骤

1. 识别用户的本机系统。Windows 10 / 11 使用 .NET Framework 4.8，Mac 支持 macOS 13 及以上的 Apple 芯片和 Intel 机型。其他系统请停止。
2. 从本仓库 [v0.4.0 的发布页](https://github.com/startupilo-creat/DeskCat/releases/tag/v0.4.0) 下载对应的 ZIP 和 [SHA256SUMS.txt](https://github.com/startupilo-creat/DeskCat/releases/download/v0.4.0/SHA256SUMS.txt)。Windows 用 PowerShell 的 `Get-FileHash -Algorithm SHA256`，Mac 用 `shasum -a 256`，逐字核对对应 ZIP 的摘要。下载失败或摘要不一致时请停止。
3. **Windows** 将 `DeskCat-Windows.zip` 解压到当前用户的 `%LOCALAPPDATA%\Programs\DeskCat\0.4.0`，运行其中的 `DeskCat.exe`。应用运行时，任务栏通知区域会出现芝麻的图标。右键图标可以退出。
4. **macOS** 解压 `DeskCat-macOS-universal.zip`，把 `同桌猫.app` 放进当前用户的 `~/Applications` 并打开。可从菜单栏爪印退出。
5. 遇到同名旧版先退出并保留备份，不覆盖不同的文件，不清除偏好设置。出现权限或安全提示时，交由用户确认。不要使用管理员权限，不要自动添加开机启动。打开后检查小猫或菜单栏图标是否出现。

也可以查看本仓库的 [Windows 安装脚本](install.ps1) 和 [Mac 安装脚本](install.sh)。从发布页下载脚本时请先核对摘要。Windows 支持 `-Check`、`-NoOpen`，Mac 支持 `--check`、`--no-open`。不带参数会安装并请求启动。

## 今天想和哪只猫一起工作？

第一次打开会见到黑猫**芝麻**。右键「换一只猫」，第一只是芝麻，后面还有糯米、饭团、桃酥、泡芙、豆花、摩卡和雪饼。下次启动会记住你的选择。

| 操作 | 小猫的反应 |
| --- | --- |
| 移动鼠标 | 目光跟随，爪子搭上小鼠标 |
| 连续打字 | 交替敲键，彩色字母从两侧飘起 |
| 右键投喂 | 舔猫条、抱罐头、冒爱心 |
| 双击或拖动 | 摸摸头，或挪到桌面其他位置 |
| 拖入猫咪照片 | 提取毛色和花纹，生成卡通小猫，可导出透明 PNG |

Windows 版通过最近输入时间和鼠标状态估算打字节奏，滚轮等操作偶尔也会触发。Mac 版使用键鼠事件计数。两版都不会记录实际输入文字，飘字随机生成。菜单可关闭飘字或暂停跟随。

照片在本机处理。请选正脸居中的单猫照片，优先使用 JPG 或 PNG。Windows 版保留一份简化花纹，替换前会提醒。Mac 版支持手动校准眼睛和鼻尖，也可保存多只自定义猫咪。卸载时从菜单退出并删除应用即可，配置和简化花纹会保留。

## 从源码构建

- **Mac** 需要 Swift 和 macOS 14 或更高版本 SDK。在仓库根目录运行 `bash test.sh` 和 `bash build.sh`。脚本生成通用架构的桌面应用，只做临时签名。
- **Windows** 使用 .NET Framework 4.8 桌面环境，在允许执行本地脚本的 PowerShell 中运行 `.\build-windows.ps1`。脚本编译 [DeskCat.cs](DeskCat.cs) 并运行离屏绘制测试。
