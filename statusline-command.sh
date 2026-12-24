#!/usr/bin/env bash
# Claude Code statusLine — multi-line dashboard
# Line 1: model | ctx% | dir (branch*) | ● effort | 👤 account
# Line 2: current  <bar> N%  ⟳ reset   (5-hour session rate limit, N = % used)
# Line 3: weekly   <bar> N%  ⟳ reset   (7-day rate limit, N = % used)

input=$(cat)

# ---- colors ------------------------------------------------------------
BLUE=$'\033[38;5;75m'
GREEN=$'\033[38;5;78m'
YELLOW=$'\033[38;5;221m'
RED=$'\033[38;5;203m'
WHITE=$'\033[38;5;252m'
DIM=$'\033[38;5;244m'
FAINT=$'\033[38;5;240m'
RST=$'\033[0m'
SEP="${FAINT} │ ${RST}"

j() { echo "$input" | jq -r "$1 // empty" 2>/dev/null; }

# ---- line 1 fields -----------------------------------------------------
model=$(j '.model.display_name')
model=${model#Claude }                      # drop "Claude " prefix → "Sonnet 4.6"
cwd=$(j '.cwd'); [ -z "$cwd" ] && cwd=$(j '.workspace.current_dir')
dir=$(basename "${cwd:-$PWD}")

# context usage: percentage (1 decimal) + token count
ctx_pct=$(j '.context_window.used_percentage')
ctx_tok=$(echo "$input" | jq -r '
  (.context_window.current_usage // {}) as $u
  | ($u.input_tokens // 0) + ($u.cache_creation_input_tokens // 0)
    + ($u.cache_read_input_tokens // 0) + ($u.output_tokens // 0)
  | if . > 0 then . else empty end' 2>/dev/null)
if [ -z "$ctx_tok" ]; then
  ctx_tok=$(echo "$input" | jq -r '
    ((.context_window.total_input_tokens // 0) + (.context_window.total_output_tokens // 0))
    | if . > 0 then . else empty end' 2>/dev/null)
fi
fmt_tok() {                                  # 117400 → "117.4k", 850 → "850"
  [ -z "$1" ] && return
  if [ "$1" -ge 1000 ] 2>/dev/null; then awk "BEGIN{printf \"%.1fk\", $1/1000}"
  else printf '%d' "$1"; fi
}

# git branch + dirty marker (JSON has no branch; compute it)
branch=""
if git -C "${cwd:-.}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  b=$(git -C "${cwd:-.}" branch --show-current 2>/dev/null)
  [ -z "$b" ] && b=$(git -C "${cwd:-.}" rev-parse --short HEAD 2>/dev/null)
  if [ -n "$b" ]; then
    dirty=""
    [ -n "$(git -C "${cwd:-.}" status --porcelain 2>/dev/null)" ] && dirty="*"
    branch=" ${FAINT}(${GREEN}${b}${dirty}${FAINT})${RST}"
  fi
fi

# activity indicator: effort level only
effort=$(j '.effort.level')
status=""
[ -n "$effort" ] && status="${DIM}● ${effort}${RST}"

# logged-in account — not in stdin JSON; read from .claude.json, which lives in
# $CLAUDE_CONFIG_DIR when set (e.g. Orca account profiles), else in $HOME
# displayName = account profile name; fall back to email local-part
acct=$(jq -r '.oauthAccount.displayName // .oauthAccount.emailAddress // empty' "${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json" 2>/dev/null)
acct=${acct%@*}                              # if email fallback, keep local part only

line1="${BLUE}${model}${RST}"
line1+="${SEP}📁 ${GREEN}${dir}${RST}${branch}"
if [ -n "$ctx_pct" ]; then
  line1+="${SEP}📝 ${WHITE}$(printf '%.1f' "$ctx_pct")%${RST}"
  tok=$(fmt_tok "$ctx_tok")
  [ -n "$tok" ] && line1+="${DIM} · ${tok} tokens${RST}"
fi
[ -n "$status" ] && line1+="${SEP}${status}"
[ -n "$acct" ] && line1+="${SEP}${DIM}👤 ${acct}${RST}"

printf '%s\n' "$line1"

# ---- rate-limit rows ---------------------------------------------------
# 10-segment dot bar: filled (color) + empty (faint)
bar() {
  local pct=$1 color=$2 filled out="" i pint
  pint=$(printf '%.0f' "$pct" 2>/dev/null); pint=${pint:-0}
  filled=$(( (pint + 5) / 10 ))            # round to nearest tenth, no bc
  [ "$filled" -gt 10 ] && filled=10
  [ "$filled" -lt 0 ] && filled=0
  for ((i=1;i<=10;i++)); do
    if [ "$i" -le "$filled" ]; then out+="${color}●"; else out+="${FAINT}○"; fi
  done
  printf '%s%s' "$out" "$RST"
}

# epoch → "7:00pm" (intraday) or "mar 10, 10:00am" (multi-day)
# Works on both macOS/BSD (date -r) and Linux/GNU (date -d @).
fmt_reset() {
  local epoch=$1 fmt=$2 out
  [ -z "$epoch" ] && return
  epoch=${epoch%.*}
  out=$(date -r "$epoch" "+$fmt" 2>/dev/null)          # BSD / macOS
  [ -z "$out" ] && out=$(date -d "@$epoch" "+$fmt" 2>/dev/null)  # GNU / Linux
  echo "$out" | tr '[:upper:]' '[:lower:]'
}

# usage-style: show % USED (0 = just reset, 100 = fully consumed),
# bar fills by usage, color shifts green → yellow → red as it fills.
row() {
  local label=$1 used=$2 epoch=$3 fmt=$4
  [ -z "$used" ] && return
  local uint color
  uint=$(printf '%.0f' "$used" 2>/dev/null); uint=${uint:-0}
  [ "$uint" -lt 0 ] && uint=0
  if   [ "$uint" -lt 50 ]; then color=$GREEN
  elif [ "$uint" -lt 80 ]; then color=$YELLOW
  else color=$RED; fi
  local reset; reset=$(fmt_reset "$epoch" "$fmt")
  printf '%s%-8s%s %s %s%3s%%%s' \
    "$WHITE" "$label" "$RST" "$(bar "$uint" "$color")" "$WHITE" "$uint" "$RST"
  [ -n "$reset" ] && printf '  %s⟳  %s%s' "$DIM" "$reset" "$RST"
  printf '\n'
}

cur_pct=$(j '.rate_limits.five_hour.used_percentage')
cur_rst=$(j '.rate_limits.five_hour.resets_at')
wk_pct=$(j '.rate_limits.seven_day.used_percentage')
wk_rst=$(j '.rate_limits.seven_day.resets_at')

row "current" "$cur_pct" "$cur_rst" '%-I:%M%p'
row "weekly"  "$wk_pct"  "$wk_rst"  '%b %-d, %-I:%M%p'
