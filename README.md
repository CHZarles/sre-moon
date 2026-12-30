# sre-moon · 在正在输入的命令上学运维

`sre-moon` 是 [sretool](#移植来源) 的 MoonBit 版概念验证：输入一条命令、**先别回车**，
它就在本地把每个参数拆开解释——组合短选项逐个展开、管道和重定向说清去向、
`sudo` 先提醒再看后续动作。看懂了，再决定回不回车。

核心全部是纯 MoonBit：不执行被解释的命令、不联网、不用 AI，
本地索引 89 条命令、185 条参数解释，未知命令如实报告「本地未收录」。

![概念图](docs/concept.svg)

## 它解决什么问题

学 Linux 运维时最常见的卡点不是不会敲命令，而是**不敢回车**：
`ss -lntp` 里四个字母各是什么意思？`ps aux | grep nginx > out.txt`
数据到底流向哪、会不会覆盖文件？查 man 太重、问 AI 要联网还慢。
sre-moon 把解释放到正在输入的那一行上，本地、即时、离线。

## 架构

```
shell 输入（不回车）
  └─ 薄 shell 钩子（shell/init.zsh，几十行，只传当前行）
       └─ MoonBit core（core/，纯 MoonBit，无 FFI）
            ├─ parse.mbt    分词、运算符识别、sudo/env/子命令 unwrap、索引查询
            ├─ data.mbt     命令/参数索引数据（移植自 sretool）
            ├─ explain.mbt  逐参数解释、一行预览
            └─ complete.mbt 子命令/参数补全、知识卡搜索
  └─ cmd/main/main.mbt  CLI 入口，只解析 argv 和打印
```

业务逻辑 100% 在 MoonBit；shell 钩子只做按键绑定和传参，
这是 shell 集成绕不开的宿主边界，不含任何解释逻辑。

## 构建与运行

需要 MoonBit 工具链（`moon` 在 PATH 中）：

```sh
moon check
moon build
moon test
moon run cmd/main -- explain "ss -lntp"
```

## 用法（真实输出）

逐参数解释，组合短选项自动展开：

```console
$ sre-moon explain "ss -lntp"
▸ ss  查看 Linux 套接字
  -lntp  -l 只看监听或等待接收的套接字；-n 显示数字地址和端口；-t TCP 套接字；-p 尝试显示进程，可能受权限限制
```

一行预览，供 shell 行内提示：

```console
$ sre-moon preview "ss -lntp"
-l 只看监听或等待接收的套接字  -n 显示数字地址和端口  -t TCP 套接字  -p 尝试显示进程，可能受权限限制
```

管道与重定向逐段解释，不执行：

```console
$ sre-moon explain "ps aux | grep nginx > out.txt"
▸ ps  查看进程快照
  aux  BSD 风格：列出几乎所有进程并展示用户及资源占用
|  将左侧标准输出送到右侧标准输入（默认不含错误输出）
▸ grep  按模式筛选文本行；无文件参数时读取标准输入
  nginx  匹配模式或文件名
>  覆盖写入目标文件，可能丢失内容
  文件  out.txt
```

`sudo` 先提醒权限，再解释真实命令：

```console
$ sre-moon explain "sudo systemctl restart nginx"
! sudo  以其他用户（通常是 root）权限执行；先核对后续动作
▸ systemctl restart  变更：停止再启动服务，可能中断连接
  nginx  参数或操作对象
```

补全与知识卡搜索：

```console
$ sre-moon complete "systemctl st"
stop
status

$ sre-moon search 监听
ssh -L  在本地监听并经远端转发，注意绑定地址
ss -l  只看监听或等待接收的套接字
ss -a  同时显示监听及非监听套接字
netstat -a  包含监听套接字
```

未知命令不编造：

```console
$ sre-moon explain "foobarxyz --wat"
▸ foobarxyz  本地未收录；先核对本机帮助（--help / man）
  --wat  选项含义待确认，请核对本机帮助
```

更多示例见 [examples/demo](examples/demo/)，`sh examples/demo/run.sh` 一键演示。

## 移植来源

本项目移植自作者本人的 sretool（Python 版，约 3860 行，含 shell 集成、
TUI、GUI 与 AI 解释）。本次移植的是其核心：命令解析逻辑与
`commands.py` 中的命令/参数索引数据，逐项翻译为 MoonBit 并补了测试。
原项目与本项目同为作者本人作品，许可证均为 MIT（见 [LICENSE](LICENSE)）。

## 路线图

- [x] 纯 MoonBit core：解释 / 预览 / 补全 / 搜索 + 测试 + CI
- [x] 薄 zsh 钩子示例（Esc h 解释当前行）
- [ ] 完整 shell 集成：行内灰字预览、补全菜单（对齐 sretool 体验）
- [ ] 索引扩充与本机 `--help` 兜底解析
- [ ] TUI 知识地图、GUI 工作台
- [ ] 可选 AI 解释（默认关，本地优先不变）
- [ ] 发布到 mooncakes.io（`CHZarles/sre-moon`）

## 许可证

MIT，见 [LICENSE](LICENSE)。
