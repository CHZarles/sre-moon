# sre-moon 薄 shell 钩子（概念版）：只把当前行传给 MoonBit 二进制，
# 所有解析/索引/解释逻辑都在 MoonBit core 里。
# 用法：先构建二进制并放到 PATH，或设置 SRE_MOON_BIN 指向它，然后 source 本文件。
# 按 Esc 后按 h：解释当前行（不执行）；原命令保持可编辑。

typeset -g SRE_MOON_BIN="${SRE_MOON_BIN:-sre-moon}"

_sre_moon_explain() {
  local out
  out="$("$SRE_MOON_BIN" explain "$BUFFER" 2>/dev/null)"
  zle -M "$out"
}
zle -N _sre_moon_explain
bindkey '\eh' _sre_moon_explain
