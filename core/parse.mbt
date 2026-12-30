///| Tokenizer and index lookup for sre-moon.
///

///| Ported from sretool's `words()` / `unwrap()` / `options()` in

///| sretool/commands.py. Pure MoonBit: no shell evaluation, ever —

///| unknown programs are reported as unknown, never executed.

///|
/// Shell operators we recognise and explain instead of treating as words.
pub let operators : Array[(String, String)] = [
  (
    "2>&1", "把标准错误指向此时的标准输出；重定向的顺序很重要",
  ),
  ("|&", "合并标准错误与输出后传给右侧"),
  ("||", "前一条失败才运行下一条"),
  ("&&", "前一条成功才运行下一条"),
  (">>", "追加写入目标文件"),
  (
    "|", "将左侧标准输出送到右侧标准输入（默认不含错误输出）",
  ),
  (";", "顺序执行，不检查前一条是否成功"),
  ("&", "让前一条在后台运行"),
  (">", "覆盖写入目标文件，可能丢失内容"),
  ("<", "从文件读取输入"),
]

///|
pub fn operator_desc(op : String) -> String? {
  for (name, desc) in operators {
    if name == op {
      return Some(desc)
    }
  }
  None
}

///|
fn is_space(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\n' || c == '\r'
}

///|
/// Split one typed command line into words and operators.
/// Single/double quotes group words (quotes are stripped, like shlex);
/// `|`, `||`, `&&`, `;`, `&`, `>`, `>>`, `<`, `|&` and a trailing
/// `2>&1` become their own tokens. Unterminated quotes keep the
/// partial word instead of failing — the user is still typing.
pub fn tokenize(line : String) -> Array[String] {
  let chars : Array[Char] = []
  for c in line {
    chars.push(c)
  }
  let tokens : Array[String] = []
  let n = chars.length()
  let mut i = 0
  let mut cur = ""
  let mut has_cur = false
  while i < n {
    let c = chars[i]
    if is_space(c) {
      if has_cur {
        tokens.push(cur)
        cur = ""
        has_cur = false
      }
      i += 1
    } else if c == '\'' || c == '"' {
      let quote = c
      has_cur = true
      i += 1
      while i < n && chars[i] != quote {
        cur = cur + "\{chars[i]}"
        i += 1
      }
      if i < n {
        i += 1 // closing quote
      }
    } else if c == '\\' && i + 1 < n {
      has_cur = true
      cur = cur + "\{chars[i + 1]}"
      i += 2
    } else if c == '|' || c == '&' || c == ';' || c == '>' || c == '<' {
      if has_cur {
        tokens.push(cur)
        cur = ""
        has_cur = false
      }
      // two-character operators first
      if i + 1 < n {
        let two = "\{c}\{chars[i + 1]}"
        if two == "||" || two == "&&" || two == ">>" || two == "|&" {
          tokens.push(two)
          i += 2
          continue
        }
      }
      tokens.push("\{c}")
      i += 1
    } else {
      has_cur = true
      cur = cur + "\{c}"
      i += 1
    }
  }
  if has_cur {
    tokens.push(cur)
  }
  // fold a trailing `2 > & 1` back into the `2>&1` operator
  let m = tokens.length()
  if m >= 4 &&
    tokens[m - 4] == "2" &&
    tokens[m - 3] == ">" &&
    tokens[m - 2] == "&" &&
    tokens[m - 1] == "1" {
    let folded : Array[String] = []
    for j in 0..<(m - 4) {
      folded.push(tokens[j])
    }
    folded.push("2>&1")
    return folded
  }
  tokens
}

///|
pub fn command_desc(cmd : String) -> String? {
  for (name, desc) in commands {
    if name == cmd {
      return Some(desc)
    }
  }
  None
}

///|
pub fn is_known_command(cmd : String) -> Bool {
  command_desc(cmd) is Some(_)
}

///|
fn first_word(cmd : String) -> String {
  let parts : Array[StringView] = cmd.split(" ").collect()
  if parts.length() > 0 {
    parts[0].to_owned()
  } else {
    cmd
  }
}

///|
/// Option explanation for `cmd`. Subcommands inherit the options of
/// their first word (e.g. `ip route` still knows `ip -br`), matching
/// sretool's option_sources(). `--help` is offered for every command
/// except the macOS network tools that do not support it.
pub fn option_desc(cmd : String, flag : String) -> String? {
  for (owner, name, desc) in options {
    if owner == cmd && name == flag {
      return Some(desc)
    }
  }
  let head = first_word(cmd)
  if head != cmd {
    for (owner, name, desc) in options {
      if owner == head && name == flag {
        return Some(desc)
      }
    }
  }
  if flag == "--help" &&
    head != "ipconfig" &&
    head != "ifconfig" &&
    head != "networksetup" {
    return Some("查看该命令的帮助（具体支持取决于工具）")
  }
  None
}

///|
/// All flags known for `cmd` (own + inherited + --help), unsorted.
pub fn known_flags(cmd : String) -> Array[String] {
  let head = first_word(cmd)
  let flags : Array[String] = []
  for (owner, name, _) in options {
    if (owner == cmd || owner == head) && !flags.contains(name) {
      flags.push(name)
    }
  }
  if head != "ipconfig" &&
    head != "ifconfig" &&
    head != "networksetup" &&
    !flags.contains("--help") {
    flags.push("--help")
  }
  flags
}

///|
fn basename(path : String) -> String {
  let parts : Array[StringView] = path.split("/").collect()
  if parts.length() > 0 {
    parts[parts.length() - 1].to_owned()
  } else {
    path
  }
}

///|
fn is_env_assignment(token : String) -> Bool {
  // NAME=value before the command word
  let mut seen_eq = false
  let mut idx = 0
  for c in token {
    if c == '=' && idx > 0 {
      seen_eq = true
      break
    }
    if !((c >= 'A' && c <= 'Z') ||
      (c >= 'a' && c <= 'z') ||
      c == '_' ||
      (idx > 0 && c >= '0' && c <= '9')) {
      return false
    }
    idx += 1
  }
  seen_eq
}

///|
/// Resolve one pipeline segment to (command path, remaining args).
/// Skips env assignments and `env`/`command`/`time`/`sudo` wrappers
/// (sudo's own -u/-g/-h arguments are consumed too), then greedily
/// extends the command path while `cmd + " " + next` is a known
/// command or a prefix of one (`systemctl status`, `ip route get`).
/// `ip` global display flags may precede the object (`ip -br addr`).
pub fn unwrap(tokens : Array[String]) -> (String, Array[String]) {
  let n = tokens.length()
  let mut i = 0
  while i < n {
    let t = tokens[i]
    if is_env_assignment(t) ||
      t == "env" ||
      t == "command" ||
      t == "time" ||
      t == "sudo" {
      i += 1
      if t == "sudo" {
        while i < n && tokens[i].has_prefix("-") {
          if tokens[i] == "-u" || tokens[i] == "-g" || tokens[i] == "-h" {
            i += 2
          } else {
            i += 1
          }
        }
      }
    } else {
      break
    }
  }
  if i >= n {
    return ("", [])
  }
  let mut cmd = basename(tokens[i])
  i += 1
  let rest : Array[String] = []
  while i < n {
    rest.push(tokens[i])
    i += 1
  }
  let flags : Array[String] = []
  if cmd == "ip" {
    while rest.length() > 0 &&
          option_desc("ip", rest[0]) is Some(_) &&
          rest[0].has_prefix("-") {
      flags.push(rest[0])
      rest.remove(0) |> ignore
    }
    if rest.length() > 0 && (rest[0] == "a" || rest[0] == "addr") {
      rest[0] = "address"
    }
  }
  while rest.length() > 0 && !rest[0].has_prefix("-") {
    let child = cmd + " " + rest[0]
    let mut known = false
    for (name, _) in commands {
      if name == child || name.has_prefix(child + " ") {
        known = true
        break
      }
    }
    if !known {
      break
    }
    cmd = child
    rest.remove(0) |> ignore
  }
  let args : Array[String] = []
  for f in flags {
    args.push(f)
  }
  for r in rest {
    args.push(r)
  }
  (cmd, args)
}
