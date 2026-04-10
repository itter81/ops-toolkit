# Mihomo 代理工具

## 概述

服务器端代理工具，基于 Mihomo（Clash Meta），用于访问 GitHub 等国外资源。默认不走代理，按需调用。

---

## 目录结构

```
/opt/mihomo/
├── mihomo              # 二进制文件
├── config.yaml         # 机场订阅配置
├── country.mmdb        # IP 地理数据库
├── geosite.dat         # 域名分类数据库
└── list-daili.sh       # 按需代理脚本
```

---

## 部署步骤

### 1. 下载二进制

```bash
wget https://github.com/MetaCubeX/mihomo/releases/download/v1.18.9/mihomo-linux-amd64-compatible-v1.18.9.gz
gzip -d mihomo-linux-amd64-compatible-v1.18.9.gz
mv mihomo-linux-amd64-compatible-v1.18.9 /opt/mihomo/mihomo
chmod +x /opt/mihomo/mihomo
```

> 使用 `compatible` 版本，兼容不支持 v3 微架构的老机器（CentOS 7）

### 2. 准备 IP 数据库

```bash
# Country.mmdb
wget -O /opt/mihomo/Country.mmdb https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/country.mmdb

# GeoSite.dat
wget -O /opt/mihomo/GeoSite.dat https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geosite.dat
```

> 服务器无法访问 GitHub 时，在本地下载后用 scp 传到服务器

### 3. 机场配置文件

```
/opt/mihomo/config.yaml
```

来源：电脑 Clash Verge 导入订阅正常使用后，导出配置文件，重命名为 `config.yaml` 传到服务器。

### 4. 启动测试

```bash
# 确认文件齐全
ls -lh /opt/mihomo/

# 前台测试启动
/opt/mihomo/mihomo -d /opt/mihomo

# 新开终端验证是否通
curl -x http://127.0.0.1:7890 https://www.google.com -I --connect-timeout 10
# 返回 HTTP/1.1 200 OK 即正常
```

### 5. 配置 systemd 服务

```bash
cat <<EOF > /etc/systemd/system/mihomo.service
[Unit]
Description=Mihomo Proxy
After=network.target

[Service]
Type=simple
ExecStart=/opt/mihomo/mihomo -d /opt/mihomo
Restart=always
User=root

[Install]
WantedBy=multi-user.target
EOF

# 注意：stop 再 restart 是为了避免前台测试时端口占用冲突
systemctl daemon-reload && systemctl enable --now mihomo && systemctl stop mihomo && systemctl restart mihomo
```

---

## 代理使用方式

### 方式一：git 永久走代理

```bash
git config --global http.proxy http://127.0.0.1:7890
git config --global https.proxy http://127.0.0.1:7890
```

### 方式二：按需代理（推荐）

默认所有流量不走代理，只有加了 `px` 前缀的命令才走 mihomo。

创建脚本：

```bash
cat > /opt/mihomo/list-daili.sh <<'EOF'
#!/bin/bash
# 走机场 - 默认全部不走代理，用 px 命令才走
# 用法: px curl https://google.com
#       px wget https://github.com/...
#       px git clone ...
px() {
    http_proxy=http://127.0.0.1:7890 https_proxy=http://127.0.0.1:7890 "$@"
}
export -f px
EOF
```

软链到 profile.d 使登录自动加载：

```bash
ln -s /opt/mihomo/list-daili.sh /etc/profile.d/list-daili.sh
source /etc/profile.d/list-daili.sh
```

使用示例：

```bash
px wget https://github.com/...
px curl https://google.com
px git clone https://github.com/...
```

> 注意：使用方式二时，不要在 `/etc/profile` 里设置全局 `http_proxy`，两者会冲突

---

## 说明

- mihomo 内部已有分流规则，国内域名直连，国外走节点，进入 mihomo 的流量不会全部走机场
- `http_proxy` 环境变量不支持按域名白名单分流，只能全走或全不走，因此推荐方式二按需调用
- 订阅到期后重新导出 `config.yaml` 替换即可，服务不需要重新部署
- 这里有个问题,如果默认全部走mihomo代理,网络会一层转发点,虽然mihomo会引用它的数据库进行判定是否会走国外,但是会多了一层,生产环境勿配置会造成性能问题?
- country.mmdb geosite.dat mihomo文件是文本文件我经过了替换,请勿直接启动
