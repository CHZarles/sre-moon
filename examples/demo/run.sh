#!/bin/sh
# sre-moon 一键演示：只解释，不执行被解释的命令。
set -eu
cd "$(dirname "$0")/../.."

run() {
  echo "\$ sre-moon $*"
  moon run cmd/main -- "$@"
  echo
}

run explain "ss -lntp"
run preview "ss -lntp"
run explain "ps aux | grep nginx > out.txt"
run explain "sudo systemctl restart nginx"
run complete "systemctl st"
run search 监听
run --version
