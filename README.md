# openwrt-sjzpt-Campus-network-tools
OpenWrt-石家庄职业技术学院校园网自动认证工具/适用于Dr.COM系统/OpenWrt-Shijiazhuang Vocational Technology College Campus Network Automatic Authentication Tool
# 🏫 Campus Portal for OpenWrt

> 🌐 一个适用于 OpenWrt 的校园网自动登录 LuCI 插件  
> 📦 提供源码、发行版 `ipk` 和发布说明  
> 🧭 支持 Web 管理页面、自动检测、掉线自动重登

> ✅ 适用于 `dr.com / eportal` 体系的校园网认证环境

## ✨ 项目简介

这个项目基于本地校园网门户 `html + JS` 登录逻辑分析整理而来，封装为一个适合 OpenWrt 使用的 LuCI 软件包。

适用范围：

- `dr.com` 校园网系统
- `eportal` 风格门户认证系统
- 典型接口路径包含 `/eportal/portal/login`、`/eportal/portal/online_list`
- 需要 `program_index`、`page_index`、`wlan_user_ip`、`wlan_user_mac` 等参数的认证环境

核心目标：

- 🌐 每 `5` 秒使用 `ping cn.bing.com` 检测外网连通性
- 🔍 检测失败后查询校园网在线状态
- 🔐 如果判断为未登录，则自动发起登录
- 🧾 在 LuCI 页面显示当前登录状态、最近一次联网检查结果、最近动作说明
- 📝 显示最近 `5` 次成功登录记录
- 📄 记录并展示最近操作日志
- ⚙️ 提供账号、密码、网关、IP、MAC、接口路径等配置项
- 🧠 终端 IPv4 / MAC 支持自动识别

## 🧠 工作原理

### 适用认证体系

本项目面向 `dr.com / eportal` 校园网门户。

从现有门户页面和脚本分析结果看，认证体系的典型特征包括：

- 登录接口为 `GET + JSONP`
- 登录入口通常是 `/eportal/portal/login`
- 在线状态查询接口通常是 `/eportal/portal/online_list`
- 登录依赖终端 IP、终端 MAC、页面索引和方案索引

已确认的校园网核心接口：

- 登录接口：`/eportal/portal/login`
- 在线状态接口：`/eportal/portal/online_list`
- 网关示例：`http://10.22.245.1:801`

登录时使用的关键参数包括：

- `user_account`
- `user_password`
- `wlan_user_ip`
- `wlan_user_ipv6`
- `wlan_user_mac`
- `program_index`
- `page_index`
- `login_method`
- `terminal_type`
- `lang`
- `jsVersion`

### 登录原理

插件运行时按下面的顺序工作：

1. 每 `5` 秒执行一次 `ping cn.bing.com`
2. 如果 `ping` 成功，则认为当前外网正常可达
3. 如果 `ping` 失败，则调用 `/eportal/portal/online_list` 查询当前校园网登录状态
4. 如果在线状态接口返回未登录，则调用 `/eportal/portal/login` 发起登录
5. 登录请求成功后，再通过在线状态接口复核当前是否真的在线
6. 登录确认成功后，写入“最近 5 次成功登录记录”
7. 重要操作会写入日志文件，供 LuCI 页面和排障使用

也就是说，插件不是“盲目定时登录”，而是：

- 先检测外网
- 再判断门户登录态
- 最后才在确实掉线时发起登录

### 自动识别终端身份

为了适配 OpenWrt 旁路、中继、无线 STA 等场景，插件会自动识别用于认证的终端接口：

- 优先读取路由器 `wan` 侧实际接口
- 同时兼顾 `phy1-sta0`、`phy1-ap0`
- 终端 IPv4 只取 `10.*` 网段地址
- 如果拿不到有效 IPv4，则留空
- MAC 地址使用已识别接口的 MAC，拿不到则留空

## 📂 仓库结构

```text
github-campus-portal-openwrt/
├─ README.md
├─ .gitignore
├─ LICENSE
├─ package/
│  └─ luci-app-campus-portal/
│     ├─ Makefile
│     ├─ README.md
│     └─ root/
└─ releases/
   ├─ README.md
   ├─ v1.1.1/
   │  ├─ luci-app-campus-portal_1.1.1-1_all.ipk
   │  ├─ luci-app-campus-portal_1.1.1-1_all.ipk.sha256
   │  └─ RELEASE_NOTES.md
   ├─ v1.1.0/
   │  ├─ luci-app-campus-portal_1.1.0-1_all.ipk
   │  ├─ luci-app-campus-portal_1.1.0-1_all.ipk.sha256
   │  └─ RELEASE_NOTES.md
   └─ v1.0.0/
      ├─ luci-app-campus-portal_1.0.0-1_all.ipk
      ├─ luci-app-campus-portal_1.0.0-1_all.ipk.sha256
      └─ RELEASE_NOTES.md
```

## 🚀 使用方法

### 方式一：直接安装发行版

将 `releases/v1.1.1/` 里的 `ipk` 上传到路由器，然后执行：

```sh
opkg install luci-app-campus-portal_1.1.1-1_all.ipk
/etc/init.d/campus_portal enable
/etc/init.d/campus_portal start
```
或直接上传ipk进行安装
<img width="1349" height="863" alt="{AB57ABA5-47AD-4FF8-9C47-9D004C12D34F}" src="https://github.com/user-attachments/assets/71f4b453-d2f0-4c7c-bb9e-d33f27f5d1d8" />

LuCI 菜单位置：

```text
服务 -> 校园网自动登录
```

### 方式二：放入 OpenWrt SDK / 源码树重新编译

把 [package/luci-app-campus-portal](./package/luci-app-campus-portal) 放入 OpenWrt 源码树的 `package/` 目录后执行：

```sh
./scripts/feeds update -a
./scripts/feeds install -a
make package/luci-app-campus-portal/compile V=s
```

## 🖥️ LuCI 页面功能

- 📶 当前登录状态
- 🧪 最后一次联网检查
- 🕒 最后动作与说明
- 🧭 自动识别接口
- 🧠 自动识别终端 IPv4 / MAC
- 📝 最近 5 次成功登录记录
- 📄 最近日志
- 👤 账号输入
- 🔑 密码输入
- 💾 保存配置

## 📦 发行版说明

当前内置发行版：

- `v1.1.1`
- 架构：`all`
- 文件：`luci-app-campus-portal_1.1.1-1_all.ipk`

详细说明见：

- [releases/README.md](./releases/README.md)
- [releases/v1.1.1/RELEASE_NOTES.md](./releases/v1.1.1/RELEASE_NOTES.md)

## 🛠️ 开发说明

源码位于：

- [package/luci-app-campus-portal/Makefile](./package/luci-app-campus-portal/Makefile)
- [package/luci-app-campus-portal/root/usr/sbin/campus_portal_daemon.sh](./package/luci-app-campus-portal/root/usr/sbin/campus_portal_daemon.sh)
- [package/luci-app-campus-portal/root/usr/lib/lua/luci/model/cbi/campus_portal.lua](./package/luci-app-campus-portal/root/usr/lib/lua/luci/model/cbi/campus_portal.lua)

## 💡 专属表情说明

为了统一仓库风格，这个项目固定使用以下表情作为视觉标识：

- 🏫 校园场景
- 🌐 联网与门户
- 🔐 登录认证
- 🧭 管理页面
- 📦 发行包

## 📜 许可

本项目仓库按 `MIT` 许可整理发布，详见 [LICENSE](./LICENSE)。
