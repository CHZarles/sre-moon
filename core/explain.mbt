///| `explain`: turn one typed command line into a per-token Chinese

///| breakdown. Ported from sretool's explain() in commands.py.

///|
fn join_lines(lines : Array[String]) -> String {
  let mut out = ""
  for i, line in lines {
    if i > 0 {
      out = out + "\n"
    }
    out = out + line
  }
  out
}

///|
fn flag_part(arg : String) -> String {
  // "--max-time=5" -> "--max-time"; anything else is itself
  let chars : Array[Char] = []
  for c in arg {
    chars.push(c)
  }
  for i, c in chars {
    if c == '=' && i > 0 {
      return arg[0:i].to_owned()
    }
  }
  arg
}

///|
fn is_combined_short(arg : String) -> Bool {
  // -lntp but not -l, --long, -4, +short
  if arg.length() < 3 || !arg.has_prefix("-") || arg.has_prefix("--") {
    return false
  }
  let mut idx = 0
  for c in arg {
    if idx > 0 && !((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) {
      return false
    }
    idx += 1
  }
  true
}

///|
fn explain_segment(segment : Array[String], out : Array[String]) -> Unit {
  if segment.length() == 0 {
    return
  }
  if segment[0] == "sudo" {
    match command_desc("sudo") {
      Some(desc) => out.push("! sudo  " + desc)
      None => ()
    }
  }
  let (cmd, args) = unwrap(segment)
  if cmd == "" {
    return
  }
  match command_desc(cmd) {
    Some(desc) => out.push("▸ " + cmd + "  " + desc)
    None =>
      out.push(
        "▸ " +
        cmd +
        "  本地未收录；先核对本机帮助（--help / man）",
      )
  }
  let mut positional = false
  for arg in args {
    let flag = flag_part(arg)
    if !positional && flag == "--" {
      out.push("  --  结束选项，后面通常按位置参数处理")
      positional = true
    } else if !positional && option_desc(cmd, flag) is Some(_) {
      let desc = option_desc(cmd, flag).unwrap()
      out.push("  " + arg + "  " + desc)
    } else if !positional && is_combined_short(arg) && all_short_known(cmd, arg) {
      out.push("  " + arg + "  " + expand_short(cmd, arg))
    } else if !positional && flag.has_prefix("--") {
      let hits = complete(cmd + " " + flag)
      if hits.length() == 1 {
        let desc = option_desc(cmd, hits[0]).unwrap_or("选项含义待确认")
        out.push("  " + arg + "  可能是 " + hits[0] + "：" + desc)
      } else {
        out.push("  " + arg + "  选项含义待确认，请核对本机帮助")
      }
    } else if cmd == "grep" {
      out.push("  " + arg + "  匹配模式或文件名")
    } else {
      out.push("  " + arg + "  参数或操作对象")
    }
  }
}

///|
fn all_short_known(cmd : String, arg : String) -> Bool {
  let mut idx = 0
  for c in arg {
    if idx > 0 && option_desc(cmd, "-\{c}") is None {
      return false
    }
    idx += 1
  }
  true
}

///|
/// "-lntp" -> "-l 只看监听…；-n 显示数字地址…；…"
fn expand_short(cmd : String, arg : String) -> String {
  let parts : Array[String] = []
  let mut idx = 0
  for c in arg {
    if idx > 0 {
      let flag = "-\{c}"
      parts.push(flag + " " + option_desc(cmd, flag).unwrap_or(""))
    }
    idx += 1
  }
  let mut out = ""
  for i, part in parts {
    if i > 0 {
      out = out + "；"
    }
    out = out + part
  }
  out
}

///|
/// Explain one command line. Pipelines and redirections are split
/// into segments; each segment is explained on its own and the
/// operator between them is explained too. Nothing is executed.
pub fn explain(line : String) -> String {
  if line.trim() == "" {
    return "先输入命令，再请求解释；不必按回车。"
  }
  let tokens = tokenize(line)
  let out : Array[String] = []
  if line.contains("$(") ||
    line.contains("`") ||
    line.contains("${") ||
    line.contains("<<") {
    out.push(
      "注意：含替换或多行语法，下方仅拆解常见部分，不做安全判定。",
    )
  }
  let segment : Array[String] = []
  let mut redirect_target = false
  for token in tokens {
    match operator_desc(token) {
      Some(desc) => {
        explain_segment(segment.copy(), out)
        segment.clear()
        out.push(token + "  " + desc)
        redirect_target = token == ">" || token == ">>" || token == "<"
      }
      None =>
        if redirect_target {
          out.push("  文件  " + token)
          redirect_target = false
        } else {
          segment.push(token)
        }
    }
  }
  explain_segment(segment, out)
  if out.length() == 0 {
    "无法拆解这段输入。"
  } else {
    join_lines(out)
  }
}

///|
/// One-line preview for shell ghost text: "ss -lntp" ->
/// "-l 只看监听或等待接收的套接字  -n 显示数字地址和端口  …"
/// Only flags already typed are shown; empty when nothing is known.
pub fn preview(line : String) -> String {
  let tokens = tokenize(line)
  let segment : Array[String] = []
  for token in tokens {
    if operator_desc(token) is Some(_) {
      segment.clear()
    } else {
      segment.push(token)
    }
  }
  let (cmd, args) = unwrap(segment)
  if cmd == "" {
    return ""
  }
  let parts : Array[String] = []
  for arg in args {
    let flag = flag_part(arg)
    match option_desc(cmd, flag) {
      Some(desc) => parts.push(arg + " " + desc)
      None =>
        if is_combined_short(arg) && all_short_known(cmd, arg) {
          let mut idx = 0
          for c in arg {
            if idx > 0 {
              let f = "-\{c}"
              parts.push(f + " " + option_desc(cmd, f).unwrap_or(""))
            }
            idx += 1
          }
        }
    }
  }
  let mut out = ""
  for i, part in parts {
    if i > 0 {
      out = out + "  "
    }
    out = out + part
  }
  out
}
