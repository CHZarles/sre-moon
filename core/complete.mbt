///| `complete` and `search`: completion candidates and knowledge-card

///| matching over the local index. Ported from sretool's suggest()

///| in commands.py; search is the text form of its knowledge map.

///|
fn sort_strings(items : Array[String]) -> Array[String] {
  // insertion sort: candidate lists are tiny
  let out = items.copy()
  for i in 1..<out.length() {
    let mut j = i
    while j > 0 && out[j] < out[j - 1] {
      let tmp = out[j]
      out[j] = out[j - 1]
      out[j - 1] = tmp
      j -= 1
    }
  }
  out
}

///|
fn last_word(line : String) -> (String, String) {
  // (head including trailing space, word being typed)
  let chars : Array[Char] = []
  for c in line {
    chars.push(c)
  }
  let mut i = chars.length()
  while i > 0 {
    let c = chars[i - 1]
    if c == ' ' || c == '\t' || c == '|' || c == ';' || c == '&' {
      break
    }
    i -= 1
  }
  (line[0:i].to_owned(), line[i:chars.length()].to_owned())
}

///|
/// Completion candidates for the word being typed at the end of
/// `line`. Completes command names, subcommands (`systemctl st…`)
/// and flags (`ss -…`, `curl --si…`); flags already typed are not
/// offered again. Returns candidates only, never a replacement
/// command — the shell hook decides how to insert them.
pub fn complete(line : String) -> Array[String] {
  if line.contains("\n") || line.length() > 8192 {
    return []
  }
  let (head, start) = last_word(line)
  let head_tokens = tokenize(head)
  let segment : Array[String] = []
  for token in head_tokens {
    if operator_desc(token) is Some(_) {
      segment.clear()
    } else {
      segment.push(token)
    }
  }
  let (cmd, rest) = unwrap(segment)
  if rest.contains("--") {
    return []
  }
  let pool : Array[String] = []
  if start.has_prefix("-") && cmd != "" {
    for flag in known_flags(cmd) {
      if !rest.contains(flag) {
        pool.push(flag)
      }
    }
  } else if cmd == "" && segment.length() == 0 {
    for (name, _) in commands {
      let head_word = name.split(" ").collect()[0].to_owned()
      if !pool.contains(head_word) {
        pool.push(head_word)
      }
    }
  } else if rest.length() == 0 {
    // subcommands of cmd: "systemctl " -> status/show/restart/…
    let base = cmd + " "
    for (name, _) in commands {
      if name.has_prefix(base) {
        let tail = name[base.length():name.length()].to_owned()
        let word = tail.split(" ").collect()[0].to_owned()
        if !pool.contains(word) {
          pool.push(word)
        }
      }
    }
  } else {
    return []
  }
  let hits : Array[String] = []
  for candidate in pool {
    if candidate.has_prefix(start) {
      hits.push(candidate)
    }
  }
  sort_strings(hits)
}

///|
/// Knowledge search: find commands and options whose name or Chinese
/// explanation contains `keyword` (case-insensitive for ASCII).
/// Each hit is one display line; empty when nothing matches.
pub fn search(keyword : String) -> Array[String] {
  let needle = keyword.trim().to_lower()
  if needle == "" {
    return []
  }
  let hits : Array[String] = []
  for (name, desc) in commands {
    if name.to_lower().contains(needle) || desc.contains(keyword.trim()) {
      hits.push(name + "  " + desc)
    }
  }
  for (owner, flag, desc) in options {
    if flag.to_lower().contains(needle) || desc.contains(keyword.trim()) {
      hits.push(owner + " " + flag + "  " + desc)
    }
  }
  hits
}

///|
/// Index size, for `sre-moon --version` / doctor-style output.
pub fn index_stats() -> (Int32, Int32) {
  (commands.length(), options.length())
}
