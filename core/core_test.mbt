///|
test "tokenize splits words and operators" {
  assert_eq(tokenize("ss -lntp"), ["ss", "-lntp"])
  assert_eq(tokenize("ps aux | grep nginx > out.txt"), [
    "ps", "aux", "|", "grep", "nginx", ">", "out.txt",
  ])
  assert_eq(tokenize("  df   -h  "), ["df", "-h"])
}

///|
test "combined short flags expand one by one" {
  let out = explain("ss -lntp")
  assert_true(out.contains("-l 只看监听"))
  assert_true(out.contains("-n 显示数字地址"))
  assert_true(out.contains("-t TCP"))
  assert_true(out.contains("-p 尝试显示进程"))
  let line = preview("ss -lntp")
  assert_true(line.contains("-l 只看监听"))
  assert_true(line.contains("-p 尝试显示进程"))
}

///|
test "pipeline and redirection are explained, never executed" {
  let out = explain("ps aux | grep nginx > out.txt")
  assert_true(out.contains("ps"))
  assert_true(out.contains("将左侧标准输出送到右侧标准输入"))
  assert_true(out.contains("覆盖写入目标文件"))
  assert_true(out.contains("out.txt"))
}

///|
test "unknown command is reported as unknown" {
  let out = explain("foobarxyz --wat")
  assert_true(out.contains("本地未收录"))
  assert_true(!is_known_command("foobarxyz"))
  assert_true(is_known_command("ss"))
}

///|
test "sudo unwrap keeps the real command" {
  let out = explain("sudo systemctl restart nginx")
  assert_true(out.contains("sudo"))
  assert_true(out.contains("systemctl restart"))
}

///|
test "complete subcommands and flags" {
  let subs = complete("systemctl st")
  assert_true(subs.contains("status"))
  assert_true(subs.contains("stop"))
  let flags = complete("ss -")
  assert_true(flags.length() > 0)
}

///|
test "search finds knowledge cards by keyword" {
  let hits = search("监听")
  assert_true(hits.length() > 0)
  let (cmds, opts) = index_stats()
  assert_true(cmds >= 80)
  assert_true(opts >= 150)
}
