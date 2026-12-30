# 示例

在仓库根目录运行（需要 MoonBit 工具链，`moon` 在 PATH 中）：

```sh
moon run cmd/main -- explain "ss -lntp"
moon run cmd/main -- preview "ss -lntp"
moon run cmd/main -- explain "ps aux | grep nginx > out.txt"
moon run cmd/main -- complete "systemctl st"
moon run cmd/main -- search 监听
moon run cmd/main -- --version
```

或跑一键演示脚本：

```sh
sh examples/demo/run.sh
```
