# 🚀 Release v1.0.0

## ✨ 版本内容

首个可用版本，提供：

- 🌐 校园网自动登录守护进程
- 🧪 每 5 秒使用 `ping cn.bing.com` 联网检测
- 🔍 检测失败后在线状态查询
- 🔐 未登录自动重新认证
- 🧭 LuCI 中文管理页面
- 🧠 终端 IPv4 / MAC 自动识别
- 📦 `all` 架构 `ipk` 安装包

## 📄 文件列表

- `luci-app-campus-portal_1.0.0-1_all.ipk`
- `luci-app-campus-portal_1.0.0-1_all.ipk.sha256`

## 🛠️ 安装方式

```sh
opkg install luci-app-campus-portal_1.0.0-1_all.ipk
/etc/init.d/campus_portal enable
/etc/init.d/campus_portal start
```

## 🧭 管理入口

```text
服务 -> 校园网自动登录
```

## 📝 备注

如果 `终端 IPv4` 和 `终端 MAC` 留空，插件会自动从路由器 `wan` 侧接口中识别，并兼顾 `phy1-sta0`、`phy1-ap0` 场景。

如果校园网环境中的网关地址、`program_index`、`page_index` 与默认值不同，请在 LuCI 页面中修改后保存。
