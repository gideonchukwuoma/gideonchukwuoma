#!/usr/bin/env bash
# Rewrites the analytics block in README.md from public WakaTime stats.
# Exits without touching the README if the data is missing or incomplete.
set -euo pipefail
cd "$(dirname "$0")/../.."

url=https://wakatime.com/api/v1/users/90acafa5-8b31-4fad-9c88-c6780ccb35cf/stats/all_time
json=$(curl -fsSL --retry 3 --max-time 30 "$url")

table=$(jq -er '
  def hours: if . > 0 then "\(. / 3600 | floor) hrs" else error("no time recorded") end;
  def editor($re): [.editors[] | select(.name | test($re; "i")) | .total_seconds] | add // 0 | hours;
  .data
  | if .percent_calculated != 100 then error("stats still calculating") else . end
  | (.languages | max_by(.total_seconds)) as $top
  | "| All coding | \($top.name) | Claude Code | Codex | Daily average |",
    "| :---: | :---: | :---: | :---: | :---: |",
    "| **\(.total_seconds_including_other_language | hours)** | **\($top.total_seconds | hours)** | **\(editor("claude"))** | **\(editor("codex"))** | **\(.human_readable_daily_average_including_other_language)** |",
    "",
    "<sub>Tracked by WakaTime \(.human_readable_range). Refreshed weekly.</sub>"
' <<<"$json")

grep -q '<!-- analytics:start -->' README.md && grep -q '<!-- analytics:end -->' README.md
TABLE=$table perl -0pi -e 's/(<!-- analytics:start -->\n).*?(<!-- analytics:end -->)/$1\n$ENV{TABLE}\n\n$2/s' README.md
