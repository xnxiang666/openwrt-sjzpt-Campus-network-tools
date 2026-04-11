# 🚀 Release v1.1.0

## ✨ 版本内容

在 `v1.0.0` 基础上新增：

- 📝 最近 5 次成功登录记录
- 🌐 联网检测改为 `ping cn.bing.com`
- 🧠 终端 IPv4 / MAC 自动识别逻辑增强

保留能力：

- 🔍 检测失败后在线状态查询
- 🔐 未登录自动重新认证
- 🧭 LuCI 中文管理页面
- 📦 `all` 架构 `ipk` 安装包

## 📄 文件列表

- `luci-app-campus-portal_1.1.0-1_all.ipk`
- `luci-app-campus-portal_1.1.0-1_all.ipk.sha256`

## 🛠️ 安装方式

```sh
opkg install luci-app-campus-portal_1.1.0-1_all.ipk
/etc/init.d/campus_portal enable
/etc/init.d/campus_portal start
```

## 🧭 管理入口

```text
服务 -> 校园网自动登录
```

## 📝 备注

如果 `终端 IPv4` 和 `终端 MAC` 留空，插件会自动从路由器 `wan` 侧接口中识别，并兼顾 `phy1-sta0`、`phy1-ap0` 场景。

成功登录历史仅保留最近 5 条，用于 LuCI 页面展示。
