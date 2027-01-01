# Outline · Kook 修改版

**v1.5.1 自用修改版（2027-01-01）**，基于 [tickcount/luci-theme-outline](https://github.com/tickcount/luci-theme-outline) 的 v1.5.1，遵循 Apache-2.0，保留原作者、许可证及原有功能。

## 修改说明

- **iStoreOS 排版兼容**：修复手机、PC 顶栏与 QuickStart 卡片冲突、首页顶部留白、型号区域排版；手机端选项卡自动换行。
- **完整简体中文化**：独立 LuCI 翻译目录，补齐 152 项主题设置、更新、外观和登录提示；保留原语言与品牌名称。
- **暗黑模式图标**：QuickStart 的设备管理、IP 显示/隐藏和其他固定深色单色 SVG 自动适配暗色前景；保留彩色状态、插图及日间模式（主软路由实机确认）。
- **iPhone 主屏幕图标**：保留 SVG favicon，生成 Apple touch 180×180、PWA 192×192/512×512 和 ICO；Apple touch PNG 使用透明底，实机验证可随 iOS 主屏幕外观适配。已有白底自定义图标在下次保存品牌设置时重新生成。
- **安装与升级**：安装脚本和更新器默认指向 Kook 仓库；保留已设置的其他自定义更新源，新增只读校验模式，包下载后校验 SHA-256，保持原有设置。

## 安装地址

SSH 登录 OpenWrt / ImmortalWrt / iStoreOS 后执行：

```sh
wget -qO- https://raw.githubusercontent.com/Kook-9527/luci-theme-outline/master/install.sh | sh
```

- [IPK / APK 安装包及校验文件](https://github.com/Kook-9527/luci-theme-outline/releases/latest)
- 支持使用新版 ucode LuCI 的 OpenWrt 24.10/iStoreOS（opkg）和 OpenWrt 25.12（apk）；不支持旧版 Lua LuCI（如 ImmortalWrt 21.02），不要强行安装。安装器自动选择包格式。
- 只检查下载及 SHA-256，不修改配置或安装：在命令最后改为 sh -s -- --check。
- 指定版本：sh -s -- --version v1.5.1。
- 安装但保留现有主题：sh -s -- --no-activate。
- 卸载：sh -s -- --uninstall；--purge 会同时删除该主题的设置和上传图片。

## 验证与源码

使用上游开发流程 cd .dev && pnpm install --frozen-lockfile && pnpm build && pnpm test。主软路由已实际验证中文翻译接口、登录页以及图标的公网访问；透明底图标由 iPhone 实机确认。译文源文件位于 .dev/i18n/outline.zh-cn.po，可使用 OpenWrt SDK 的 po2lmo 重新生成目录。

仓库只包含主题源码、通用图片和译文，不包含任何路由器配置、账号、私钥、用户上传的个性化图标或业务数据。
