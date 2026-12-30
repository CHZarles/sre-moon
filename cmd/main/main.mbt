///| sre-moon CLI entry point. All logic lives in the core package;

///| this file only parses argv and prints.

///|
fn usage() -> String {
  "sre-moon — 在正在输入的命令上学运维（纯 MoonBit 核心）\n" +
  "\n" +
  "用法:\n" +
  "  sre-moon explain \"ss -lntp\"     逐参数解释一行命令（不执行）\n" +
  "  sre-moon preview \"ss -lntp\"     一行预览，供 shell 行内提示\n" +
  "  sre-moon complete \"systemctl st\" 补全候选（每行一个）\n" +
  "  sre-moon search 监听             按关键词查命令/参数知识卡\n" +
  "  sre-moon --version               版本与本地索引规模\n" +
  "  sre-moon --help                  本帮助\n" +
  "\n" +
  "不带子命令时，参数整体按 explain 处理：sre-moon ss -lntp"
}

///|
fn join_args(args : Array[String], from : Int32) -> String {
  let mut out = ""
  for i in from..<args.length() {
    if i > from {
      out = out + " "
    }
    out = out + args[i]
  }
  out
}

///|
fn main {
  let args = @env.args()
  // args[0] is the executable path
  if args.length() < 2 {
    println(usage())
    return
  }
  let sub = args[1]
  if sub == "--help" || sub == "-h" || sub == "help" {
    println(usage())
  } else if sub == "--version" || sub == "version" {
    let (cmds, opts) = @core.index_stats()
    println("sre-moon 0.1.0 (MoonBit core, native)")
    println("本地索引: \{cmds} 条命令, \{opts} 条参数解释")
  } else if sub == "explain" {
    println(@core.explain(join_args(args, 2)))
  } else if sub == "preview" {
    println(@core.preview(join_args(args, 2)))
  } else if sub == "complete" {
    for candidate in @core.complete(join_args(args, 2)) {
      println(candidate)
    }
  } else if sub == "search" {
    let hits = @core.search(join_args(args, 2))
    if hits.length() == 0 {
      println(
        "本地索引未找到；换个关键词，或查本机 --help / man。",
      )
    } else {
      for hit in hits {
        println(hit)
      }
    }
  } else {
    println(@core.explain(join_args(args, 1)))
  }
}
