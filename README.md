# Server Bootstrap

`install.sh` 是私有节点安装器的公开引导脚本。它不包含节点密钥、GitHub Token、节点证书或其他部署配置。

在受支持的 Debian/Ubuntu amd64 VPS 上以 root 用户执行：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/YCarlB/server-bootstrap/main/install.sh)
```

脚本会隐藏读取一次具备私有仓库 Contents 读取权限的 GitHub Token，用它下载私有安装器，并通过一次性文件描述符把同一个 Token 交给安装器下载私有 Release。Token 不会写入 URL、环境文件或磁盘。

运行节点安装前，证书平台必须已经写入：

```text
/etc/agent/cert/cert.pem
/etc/agent/cert/cert.key
```
