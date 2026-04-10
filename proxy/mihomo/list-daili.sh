#!/bin/bash
# 走机场 - 默认全部不走代理，用 px 命令才走
# 在这里维护你的白名单（注释用）
# google.com
# github.com
# 8.8.8.8

# 用法: px curl https://google.com
#       px wget https://github.com/...
px() {
    http_proxy=http://127.0.0.1:7890 https_proxy=http://127.0.0.1:7890 "$@"
}
export -f px
