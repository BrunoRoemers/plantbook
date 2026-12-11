#!/bin/sh
# Claude Code status line: context tokens, session (5-hour) and weekly usage with time to reset.
# Reads the session JSON that Claude Code pipes on stdin. Makes no API calls and uses no tokens.

input=$(cat)

dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty' 2>/dev/null)
[ -n "$dir" ] || dir=$PWD
# Empty outside a git repo and on a detached HEAD. --no-optional-locks: never take git's index lock.
branch=$(git --no-optional-locks -C "$dir" branch --show-current 2>/dev/null)

printf '%s' "$input" | jq -r --arg dir "${dir##*/}" --arg branch "$branch" '
  def tokens: if . >= 1000 then "\((. / 100 | floor) / 10)k" else tostring end;
  def pct: if . == null then "-" else "\(. | round)%" end;
  def left: (. - now | floor) as $s
    | if $s <= 0 then "now"
      elif $s < 3600 then "\($s / 60 | floor)m"
      elif $s < 86400 then "\($s / 3600 | floor)h\(($s % 3600) / 60 | floor)m"
      else "\($s / 86400 | floor)d\(($s % 86400) / 3600 | floor)h" end;
  def window: (.used_percentage | pct)
    + (if .resets_at then " resets in \(.resets_at | left)" else "" end);

  $dir
  + (if $branch != "" then ", \($branch)" else "" end)
  + ", \(.context_window.total_input_tokens // 0 | tokens) tokens"
  + ", \(.rate_limits.five_hour // {} | window)"
  + ", \(.rate_limits.seven_day // {} | window)"
' 2>/dev/null || echo "status line: jq failed"
