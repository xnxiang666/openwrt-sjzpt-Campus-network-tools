# 🚀 Release v1.1.1

## ✨ 版本内容

在 `v1.1.0` 基础上修复并增强：

- 🛠️ 修复自动登录成功后“最近 5 次成功登录记录”可能为空的问题
- 📄 新增操作日志文件 `/tmp/campus_portal.log`
- 🧾 LuCI 页面新增最近日志展示

保留能力：

- 🌐 使用 `ping cn.bing.com` 做联网检测
- 🔍 检测失败后在线状态查询
- 🔐 未登录自动重新认证
- 🧠 终端 IPv4 / MAC 自动识别
- 🧭 LuCI 中文管理页面

## 📄 文件列表

- `luci-app-campus-portal_1.1.1-1_all.ipk`
- `luci-app-campus-portal_1.1.1-1_all.ipk.sha256`

## 🛠️ 安装方式

```sh
opkg install luci-app-campus-portal_1.1.1-1_all.ipk
/etc/init.d/campus_portal enable
/etc/init.d/campus_portal start
```

## 📝 日志文件

- 成功登录历史：`/tmp/campus_portal_login_history.log`
- 操作日志文件：`/tmp/campus_portal.log`

成功登录历史仅保留最近 5 条。
