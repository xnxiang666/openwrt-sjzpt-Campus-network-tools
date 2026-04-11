# 📦 Releases

这个目录用于存放已经编译好的 OpenWrt 发行包和对应说明文件。

当前版本：

- [v1.1.1](./v1.1.1/RELEASE_NOTES.md)
- [v1.1.0](./v1.1.0/RELEASE_NOTES.md)
- [v1.0.0](./v1.0.0/RELEASE_NOTES.md)

包含内容：

- `ipk` 安装包
- `sha256` 校验文件
- 版本说明

建议安装前先校验哈希值，并在路由器上执行：

```sh
opkg install luci-app-campus-portal_1.1.1-1_all.ipk
```
