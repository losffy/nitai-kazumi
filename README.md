# 拟态kazumi

基于 [Predidit/Kazumi](https://github.com/Predidit/Kazumi) 修改的桌面优先真便携番剧播放器，采用 GNU GPL v3 协议。

## 项目说明

- 原项目地址：[https://github.com/Predidit/Kazumi](https://github.com/Predidit/Kazumi)
- 本项目地址：[https://github.com/losffy/%E6%8B%9F%E6%80%81kazumi](https://github.com/losffy/%E6%8B%9F%E6%80%81kazumi)
- 本项目下载地址：[https://github.com/losffy/%E6%8B%9F%E6%80%81kazumi/releases](https://github.com/losffy/%E6%8B%9F%E6%80%81kazumi/releases)

本项目不是原项目的匿名改包版本，而是在明确保留原项目署名和来源的前提下，围绕桌面端使用体验、真便携分发和界面风格做的定制版本。

## 当前版本主要修改

- 真便携模式
  程序目录下存在 `portable_mode.flag` 时，配置、缓存、临时文件统一写入 `portable_data`，不写用户目录。
- 桌面端交互重构
  增强了导航结构、窗控逻辑、关闭行为和历史记录入口，整体更偏向 PC 使用。
- 界面风格重构
  整体改为 `Glassmorphism + Soft UI` 的柔和玻璃态风格，并补充了自选背景图能力。
- 收藏与信息结构调整
  原有多状态追番入口收敛成单一收藏，导航与设置层级按当前定制版重新组织。
- 弱打扰方向
  已移除软件更新检测、更新提示、免责声明弹窗和一键诊断。

## Windows 真便携版安装与使用

1. 到 [Releases](https://github.com/losffy/%E6%8B%9F%E6%80%81kazumi/releases) 下载最新的 Windows 便携压缩包。
2. 解压后保留整个目录，不要只单独取出 `kazumi.exe`。
3. 首次启动后，程序会在同目录生成 `portable_data`。
4. 如需迁移配置或查看数据目录，可在软件内进入 `我的 -> 播放器设置 -> 便携与数据管理`。

## 协议与原项目说明

- 本项目采用 [GNU GPL v3](./LICENSE) 协议发布。
- 本项目修改自 [Predidit/Kazumi](https://github.com/Predidit/Kazumi)。
- 原项目及其相关致谢、第三方依赖和版权说明仍然重要，不会因本项目独立发布而被隐藏或抹去。
- 若你继续分发或修改本项目，也应保留对原项目的明确说明，并遵守 GPL v3 的相应要求。

## 致谢

- 感谢 [Predidit/Kazumi](https://github.com/Predidit/Kazumi) 提供原始项目基础。
- 感谢 [XpathSelector](https://github.com/simonkimi/xpath_selector)、[Bangumi](https://bangumi.tv/)、[DandanPlay](https://www.dandanplay.com/)、[Anime4K](https://github.com/bloc97/Anime4K) 等原项目所依赖的开源项目和服务。
