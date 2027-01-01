# Outline · Kook 修改版

基于 [tickcount/luci-theme-outline](https://github.com/tickcount/luci-theme-outline) 的 v1.5.1，遵循 Apache-2.0，保留原作者、许可证及原有功能。

## 同步的修改

- iStoreOS：主题顶栏样式限定在自身 header，避免与 QuickStart 卡片冲突；移动端选项卡自动换行，并修复首页 PC/手机顶部留白和型号区域排版。
- 简体中文：独立 LuCI LMO 翻译目录，补齐 152 项原版缺失文案；登录页及跳转状态也随语言显示。源文件 .dev/i18n/outline.zh-cn.po，编译后的目录位于 root/usr/lib/lua/luci/i18n/outline.zh-cn.lmo。更新 PO 后，可用 OpenWrt SDK 的 po2lmo 重新生成。
- iOS：出厂图标包含 180×180 Apple touch PNG、192×192/512×512 PWA PNG 和 ICO。修改配色时仍保留 SVG favicon，并生成所有尺寸；旧的只含 SVG 的自定义图标在下次保存时补齐。使用标准 LuCI 图标槽和 manifest。
- 源码安装器及内置更新器默认指向本 Fork；保留原作者链接。当前源码同步尚不代表已发布自有安装包。

## 验证

使用上游开发流程 cd .dev && pnpm install --frozen-lockfile && pnpm build && pnpm test。本地兼容样式保持加载预算，实际主软路由验证了中文翻译接口及登录页、180/192/512 PNG 和 manifest 的公网访问，未改动路由网络配置。iPhone 主屏幕预览需实际设备确认。

仓库只包含主题源码、通用图片和译文，不包含任何路由器配置、账户、私钥、用户上传的个性化图标或业务数据。
